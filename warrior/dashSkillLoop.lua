-- ===== 配置 =====
local DASHES_PER_DIRECTION = 8   -- 每个方向连续突刺多少次；这里就是 x
local DASH_INTERVAL = 0.5      -- 每次突刺后的后摇时间（秒）；后摇结束后才做下个动作
local ATTACK_AT_END = true       -- 每次突刺到结尾后是否追加攻击
local ATTACKS_AT_END = 4         -- 结尾追加攻击次数；这里就是 y
local ATTACK_INTERVAL = 1     -- 每次追加攻击后的后摇时间（秒）；后摇结束后才做下个动作
local TURN_AFTER_ATTACK_DELAY = 0.1 -- 结尾攻击完成后等多久再转向（秒）

local DASH_KEY = "w"             -- 向前突刺技能键
local ATTACK_KEY = "q"           -- 普通攻击键
local MOVE_KEYS = { "left", "right" }
local KEY_HOLD = 0.1            -- 点按时按住的时长（秒）；太短游戏会采样不到导致丢键
local TURN_TAP_HOLD = 0.1       -- 每轮突刺开始前点按方向键转向的时长

-- ===== 状态 =====
local running = false
local dashTimer = nil
local attackTimer = nil
local turnTimer = nil
local directionIndex = 1 -- 当前突刺方向在 MOVE_KEYS 中的下标

-- ===== 按键辅助 =====
local function pressKey(key)
    hs.eventtap.event.newKeyEvent({}, key, true):post()
end

local function releaseKey(key)
    hs.eventtap.event.newKeyEvent({}, key, false):post()
end

local function clickKey(key, hold)
    hold = hold or KEY_HOLD
    pressKey(key)
    hs.timer.usleep(math.floor(hold * 1000000))
    releaseKey(key)
end

local function releaseMoveKeys()
    for _, key in ipairs(MOVE_KEYS) do
        releaseKey(key)
    end
end

local function stopTimers()
    if dashTimer then dashTimer:stop(); dashTimer = nil end
    if attackTimer then attackTimer:stop(); attackTimer = nil end
    if turnTimer then turnTimer:stop(); turnTimer = nil end
end

local function releaseAllKeys()
    releaseMoveKeys()
    releaseKey(DASH_KEY)
    releaseKey(ATTACK_KEY)
end

-- ===== 左右突刺 =====
local function nextDirection()
    directionIndex = directionIndex % #MOVE_KEYS + 1
end

local function clickDash()
    if not running then return end
    clickKey(DASH_KEY)
end

local function attackAtEnd(done)
    if not ATTACK_AT_END or ATTACKS_AT_END <= 0 then
        done()
        return
    end

    local attackCount = 0

    local function attackOnce()
        if not running then return end

        attackCount = attackCount + 1
        clickKey(ATTACK_KEY)

        attackTimer = hs.timer.doAfter(ATTACK_INTERVAL, function()
            if not running then return end

            if attackCount < ATTACKS_AT_END then
                attackOnce()
                return
            end

            done()
        end)
    end

    attackOnce()
end

local function startDashCurrent()
    if not running then return end

    local moveKey = MOVE_KEYS[directionIndex]
    print("dash " .. moveKey)

    releaseMoveKeys()
    clickKey(moveKey, TURN_TAP_HOLD)

    local dashCount = 0

    local function dashOnce()
        if not running then return end

        dashCount = dashCount + 1
        clickDash()

        dashTimer = hs.timer.doAfter(DASH_INTERVAL, function()
            if not running then return end

            if dashCount < DASHES_PER_DIRECTION then
                dashOnce()
                return
            end

            attackAtEnd(function()
                if not running then return end

                turnTimer = hs.timer.doAfter(TURN_AFTER_ATTACK_DELAY, function()
                    if not running then return end

                    nextDirection()
                    startDashCurrent()
                end)
            end)
        end)
    end

    dashOnce()
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("warrior-dash-skill-loop started")
    running = true
    directionIndex = 1

    startDashCurrent()
end

local function stop()
    print("warrior-dash-skill-loop end")
    running = false
    stopTimers()
    releaseAllKeys()
end

hs.hotkey.bind({}, "-", function()
    if running then stop() else start() end
end)

-- 防止崩溃残留按键（兜底）
hs.shutdownCallback = function()
    stopTimers()
    releaseAllKeys()
end

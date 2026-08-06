-- 飞龙地图底部循环挂机：
-- 原地攻击 -> 按住上并跳跃 -> 按住下并跳跃 -> 循环

-- ===== 配置 =====
local ATTACK_DURATION = 60          -- 每轮原地输出时长（秒）
local ATTACK_REFRESH_INTERVAL = 3   -- 定期重按攻击键，避免受击后停止攻击
local ATTACK_REFRESH_DELAY = 0.1    -- 松开攻击键后多久重新按住（秒）
local ATTACK_END_DELAY = 1          -- 攻击结束后等待多久再开始向上跳（秒）
local R_INTERVAL = 15               -- R 技能使用间隔（秒）
local R_ATTACK_END_DELAY = 0.5      -- 停止攻击后等待攻击后摇结束（秒）
local JUMPS_PER_DIRECTION = 4       -- 每个方向跳跃次数
local JUMP_INTERVAL = 0.5           -- 两次跳跃之间的间隔（秒）
local KEY_HOLD = 0.05               -- 点按按键时按住的时长（秒）
local ATTACK_START_DELAY = 0.1      -- 下跳松开方向键后，等待游戏识别再攻击（秒）

local ATTACK_KEY = "q"
local R_KEY = "r"
local JUMP_KEY = "space"
local UP_KEY = "up"
local DOWN_KEY = "down"

-- ===== 状态 =====
local running = false
local attacking = false
local usingR = false
local actionTimer = nil
local attackRefreshTimer = nil
local rTimer = nil
local rDelayTimer = nil

-- ===== 按键辅助 =====
local function pressKey(key)
    hs.eventtap.event.newKeyEvent({}, key, true):post()
end

local function releaseKey(key)
    hs.eventtap.event.newKeyEvent({}, key, false):post()
end

local function clickKey(key)
    pressKey(key)
    hs.timer.usleep(math.floor(KEY_HOLD * 1000000))
    releaseKey(key)
end

local function stopAttackTimers()
    if attackRefreshTimer then
        attackRefreshTimer:stop()
        attackRefreshTimer = nil
    end

    if rTimer then
        rTimer:stop()
        rTimer = nil
    end

    if rDelayTimer then
        rDelayTimer:stop()
        rDelayTimer = nil
    end
end

local function stopTimers()
    if actionTimer then
        actionTimer:stop()
        actionTimer = nil
    end

    stopAttackTimers()
end

local function releaseAllKeys()
    releaseKey(ATTACK_KEY)
    releaseKey(R_KEY)
    releaseKey(JUMP_KEY)
    releaseKey(UP_KEY)
    releaseKey(DOWN_KEY)
end

local startAttack

-- ===== 方向跳跃 =====
local function jumpInDirection(directionKey, done)
    if not running then return end

    releaseKey(UP_KEY)
    releaseKey(DOWN_KEY)
    pressKey(directionKey)

    local jumpCount = 0

    local function jumpOnce()
        if not running then return end

        jumpCount = jumpCount + 1
        clickKey(JUMP_KEY)

        if jumpCount < JUMPS_PER_DIRECTION then
            actionTimer = hs.timer.doAfter(JUMP_INTERVAL, jumpOnce)
        else
            actionTimer = hs.timer.doAfter(JUMP_INTERVAL, function()
                releaseKey(directionKey)
                if running then done() end
            end)
        end
    end

    jumpOnce()
end

local function startDownJumps()
    jumpInDirection(DOWN_KEY, function()
        -- 不能在松开下方向键的同一时刻攻击，否则游戏可能仍判定为按住下。
        actionTimer = hs.timer.doAfter(ATTACK_START_DELAY, function()
            if running then startAttack() end
        end)
    end)
end

local function startUpJumps()
    jumpInDirection(UP_KEY, startDownJumps)
end

-- ===== R 技能 =====
-- 先松开 Q，等待攻击后摇结束，再使用 R 并重新按住 Q
local function useR()
    if not running or not attacking or usingR then return end

    usingR = true
    releaseKey(ATTACK_KEY)

    rDelayTimer = hs.timer.doAfter(R_ATTACK_END_DELAY, function()
        rDelayTimer = nil
        if not running or not attacking then
            usingR = false
            return
        end

        clickKey(R_KEY)
        usingR = false

        if running and attacking then
            pressKey(ATTACK_KEY)
        end
    end)
end

-- ===== 原地输出 =====
startAttack = function()
    if not running then return end

    attacking = true
    usingR = false
    releaseKey(UP_KEY)
    releaseKey(DOWN_KEY)
    pressKey(ATTACK_KEY)

    attackRefreshTimer = hs.timer.doEvery(ATTACK_REFRESH_INTERVAL, function()
        if not running or not attacking or usingR then return end

        releaseKey(ATTACK_KEY)
        hs.timer.usleep(math.floor(ATTACK_REFRESH_DELAY * 1000000))

        if running and attacking and not usingR then
            pressKey(ATTACK_KEY)
        end
    end)

    -- 每轮输出开始时先使用一次 R，之后按间隔重复使用
    useR()
    rTimer = hs.timer.doEvery(R_INTERVAL, useR)

    actionTimer = hs.timer.doAfter(ATTACK_DURATION, function()
        attacking = false
        usingR = false
        stopAttackTimers()
        releaseKey(ATTACK_KEY)

        actionTimer = hs.timer.doAfter(ATTACK_END_DELAY, function()
            if running then startUpJumps() end
        end)
    end)
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("crossbow-fly-dragon-bottom-loop started")
    running = true
    startAttack()
end

local function stop()
    print("crossbow-fly-dragon-bottom-loop end")
    running = false
    attacking = false
    usingR = false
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

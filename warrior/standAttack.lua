-- ===== 配置 =====
local ATTACK_INTERVAL = 0.4 -- 连续点击 Q 的间隔（秒）
local ATTACK_KEY = "q"      -- 攻击键
local KEY_HOLD = 0.03       -- 每次点按的按住时长（秒）

-- ===== 状态 =====
local running = false
local attackTimer = nil

-- ===== 按键辅助 =====
local function pressKey(key)
    hs.eventtap.event.newKeyEvent({}, key, true):post()
end

local function releaseKey(key)
    hs.eventtap.event.newKeyEvent({}, key, false):post()
end

local function clickAttack()
    if not running then return end

    pressKey(ATTACK_KEY)
    hs.timer.usleep(math.floor(KEY_HOLD * 1000000))
    releaseKey(ATTACK_KEY)
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("warrior-stand-attack started")
    running = true
    clickAttack()
    attackTimer = hs.timer.doEvery(ATTACK_INTERVAL, clickAttack)
end

local function stop()
    print("warrior-stand-attack end")
    running = false

    if attackTimer then
        attackTimer:stop()
        attackTimer = nil
    end

    releaseKey(ATTACK_KEY)
end

hs.hotkey.bind({}, "-", function()
    if running then stop() else start() end
end)

-- 防止崩溃残留按键（兜底）
hs.shutdownCallback = function()
    if attackTimer then attackTimer:stop() end
    releaseKey(ATTACK_KEY)
end

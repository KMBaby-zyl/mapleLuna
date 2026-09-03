-- ===== 配置 =====
local ATTACK_KEY = "q"             -- 攻击键
local R_KEY = "r"                  -- R 技能键
local W_KEY = "w"                  -- W 技能键
local ATTACK_INTERVAL = 0.15       -- 连续点击 Q 的间隔（秒）
local KEY_HOLD_DURATION = 0.05     -- 每次点按的按住时长（秒）
local R_INTERVAL = 20              -- R 技能使用间隔（秒）
local R_ATTACK_END_DELAY = 0.5     -- 停止攻击后等待攻击后摇结束（秒）
local W_ENABLED = true              -- 是否使用 W；不需要时改为 false
local W_INTERVAL = 11               -- W 技能使用间隔（秒）
local W_HOLD_DURATION = 1           -- W 按住时长（秒）
local R_HOLD_DURATION = 1           -- R 按住时长（秒）

-- ===== 状态 =====
local running = false
local usingR = false
local attackTimer = nil
local rTimer = nil
local rDelayTimer = nil
local rReleaseTimer = nil
local wTimer = nil
local wReleaseTimer = nil

-- ===== 按键辅助 =====
local function pressKey(key)
    hs.eventtap.event.newKeyEvent({}, key, true):post()
end

local function releaseKey(key)
    hs.eventtap.event.newKeyEvent({}, key, false):post()
end

local function releaseAllKeys()
    releaseKey(ATTACK_KEY)
    releaseKey(R_KEY)
    releaseKey(W_KEY)
end

local function clickKey(key)
    pressKey(key)
    hs.timer.usleep(math.floor(KEY_HOLD_DURATION * 1000000))
    releaseKey(key)
end

local startAttackCycle

local function stopAttackCycle()
    if attackTimer then
        attackTimer:stop()
        attackTimer = nil
    end
    releaseKey(ATTACK_KEY)
end

startAttackCycle = function()
    if not running or usingR then return end

    clickKey(ATTACK_KEY)
    attackTimer = hs.timer.doAfter(ATTACK_INTERVAL, function()
        attackTimer = nil
        if not running or usingR then return end
        startAttackCycle()
    end)
end

local function stopTimers()
    stopAttackCycle()
    if rTimer then rTimer:stop(); rTimer = nil end
    if rDelayTimer then rDelayTimer:stop(); rDelayTimer = nil end
    if rReleaseTimer then rReleaseTimer:stop(); rReleaseTimer = nil end
    if wTimer then wTimer:stop(); wTimer = nil end
    if wReleaseTimer then wReleaseTimer:stop(); wReleaseTimer = nil end
end

-- ===== 站立攻击 =====
-- 先停止攻击 0.5 秒，等待攻击后摇结束，再使用 R 并恢复攻击
local function useR()
    if not running or usingR then return end

    usingR = true
    stopAttackCycle()

    rDelayTimer = hs.timer.doAfter(R_ATTACK_END_DELAY, function()
        rDelayTimer = nil
        if not running then return end

        pressKey(R_KEY)
        rReleaseTimer = hs.timer.doAfter(R_HOLD_DURATION, function()
            rReleaseTimer = nil
            releaseKey(R_KEY)
            usingR = false

            if running then startAttackCycle() end
        end)
    end)
end

-- W 不需要等待攻击后摇，直接在攻击过程中按住 1 秒
local function useW()
    if not running or not W_ENABLED or wReleaseTimer then return end

    pressKey(W_KEY)
    wReleaseTimer = hs.timer.doAfter(W_HOLD_DURATION, function()
        wReleaseTimer = nil
        releaseKey(W_KEY)
    end)
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("crossbow-stand-attack started")
    running = true

    useR()
    rTimer = hs.timer.doEvery(R_INTERVAL, useR)
    if W_ENABLED then
        wTimer = hs.timer.doEvery(W_INTERVAL, useW)
    end
end

local function stop()
    print("crossbow-stand-attack end")
    running = false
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

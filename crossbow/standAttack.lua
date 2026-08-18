-- ===== 配置 =====
local ATTACK_KEY = "q"             -- 攻击键
local R_KEY = "r"                  -- R 技能键
local W_KEY = "w"                  -- W 技能键
local REFRESH_INTERVAL = 3         -- 定期重按攻击键，避免受击后停止攻击
local REFRESH_RELEASE_HOLD = 0.1   -- 松开后等待多久再重新按住（秒）
local R_INTERVAL = 20              -- R 技能使用间隔（秒）
local R_ATTACK_END_DELAY = 0.5     -- 停止攻击后等待攻击后摇结束（秒）
local W_ENABLED = true              -- 是否使用 W；不需要时改为 false
local W_INTERVAL = 11               -- W 技能使用间隔（秒）
local W_HOLD_DURATION = 1           -- W 按住时长（秒）
local R_HOLD_DURATION = 1           -- R 按住时长（秒）

-- ===== 状态 =====
local running = false
local usingR = false
local refreshTimer = nil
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

local function holdAttack()
    pressKey(ATTACK_KEY)
end

local function releaseAttack()
    releaseKey(ATTACK_KEY)
end

local function stopTimers()
    if refreshTimer then refreshTimer:stop(); refreshTimer = nil end
    if rTimer then rTimer:stop(); rTimer = nil end
    if rDelayTimer then rDelayTimer:stop(); rDelayTimer = nil end
    if rReleaseTimer then rReleaseTimer:stop(); rReleaseTimer = nil end
    if wTimer then wTimer:stop(); wTimer = nil end
    if wReleaseTimer then wReleaseTimer:stop(); wReleaseTimer = nil end
end

local function releaseAllKeys()
    releaseKey(ATTACK_KEY)
    releaseKey(R_KEY)
    releaseKey(W_KEY)
end

-- ===== 站立攻击 =====
local function refreshAttackHold()
    if not running or usingR then return end

    releaseAttack()
    hs.timer.usleep(math.floor(REFRESH_RELEASE_HOLD * 1000000))

    if running and not usingR then
        holdAttack()
    end
end

-- 先停止攻击 0.5 秒，等待攻击后摇结束，再使用 R 并恢复攻击
local function useR()
    if not running or usingR then return end

    usingR = true
    releaseAttack()

    rDelayTimer = hs.timer.doAfter(R_ATTACK_END_DELAY, function()
        rDelayTimer = nil
        if not running then return end

        pressKey(R_KEY)
        rReleaseTimer = hs.timer.doAfter(R_HOLD_DURATION, function()
            rReleaseTimer = nil
            releaseKey(R_KEY)
            usingR = false

            if running then holdAttack() end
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
    refreshTimer = hs.timer.doEvery(REFRESH_INTERVAL, refreshAttackHold)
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

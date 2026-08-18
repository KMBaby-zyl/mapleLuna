-- ===== 配置 =====
local ATTACK_KEY = "q"              -- 攻击键
local BUFF_KEY = "r"                -- buff 键
local REFRESH_INTERVAL = 3          -- 每隔多少秒松开再按住，避免被打断后不继续攻击
local REFRESH_RELEASE_HOLD = 0.1   -- 松开后等待多久再重新按住（秒）
local BUFF_INTERVAL = 15            -- 每隔多少秒使用一次 buff
local BUFF_PRE_DELAY = 0.2          -- 停止攻击后等待多久再使用 R（秒）
local BUFF_ATTACK_RESUME_DELAY = 0.2 -- 使用 R 后等待多久重新按住 Q（秒）

-- ===== 状态 =====
local running = false
local usingBuff = false
local refreshTimer = nil
local buffTimer = nil
local buffDelayTimer = nil
local buffResumeTimer = nil

-- ===== 按键辅助 =====
local function pressKey(key)
    hs.eventtap.event.newKeyEvent({}, key, true):post()
end

local function releaseKey(key)
    hs.eventtap.event.newKeyEvent({}, key, false):post()
end

local function stopTimer()
    if refreshTimer then
        refreshTimer:stop()
        refreshTimer = nil
    end

    if buffTimer then
        buffTimer:stop()
        buffTimer = nil
    end

    if buffDelayTimer then
        buffDelayTimer:stop()
        buffDelayTimer = nil
    end

    if buffResumeTimer then
        buffResumeTimer:stop()
        buffResumeTimer = nil
    end
end

local function holdAttack()
    pressKey(ATTACK_KEY)
end

local function releaseAttack()
    releaseKey(ATTACK_KEY)
end

local function tapBuff()
    pressKey(BUFF_KEY)
    hs.timer.usleep(30000)
    releaseKey(BUFF_KEY)
end

-- ===== 站桩攻击 =====
local function refreshAttackHold()
    if not running or usingBuff then return end

    releaseAttack()
    hs.timer.usleep(math.floor(REFRESH_RELEASE_HOLD * 1000000))

    if running and not usingBuff then
        holdAttack()
    end
end

local function useBuff()
    if not running or usingBuff then return end

    usingBuff = true
    releaseAttack()

    buffDelayTimer = hs.timer.doAfter(BUFF_PRE_DELAY, function()
        buffDelayTimer = nil
        if not running then return end

        tapBuff()
        buffResumeTimer = hs.timer.doAfter(BUFF_ATTACK_RESUME_DELAY, function()
            buffResumeTimer = nil
            if not running then return end

            usingBuff = false
            holdAttack()
        end)
    end)
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("archer-stand-attack started")
    running = true
    useBuff()
    refreshTimer = hs.timer.doEvery(REFRESH_INTERVAL, refreshAttackHold)
    buffTimer = hs.timer.doEvery(BUFF_INTERVAL, useBuff)
end

local function stop()
    print("archer-stand-attack end")
    running = false
    usingBuff = false
    stopTimer()
    releaseAttack()
    releaseKey(BUFF_KEY)
end

hs.hotkey.bind({}, "-", function()
    if running then stop() else start() end
end)

-- 防止崩溃残留按键（兜底）
hs.shutdownCallback = function()
    stopTimer()
    releaseAttack()
    releaseKey(BUFF_KEY)
end

-- ===== 配置 =====
local ATTACK_KEY = "q"              -- 攻击键
local BUFF_KEY = "r"                -- buff 键
local REFRESH_INTERVAL = 3          -- 每隔多少秒松开再按住，避免被打断后不继续攻击
local REFRESH_RELEASE_HOLD = 0.03   -- 松开后等待多久再重新按住（秒）
local BUFF_INTERVAL = 10            -- 每隔多少秒使用一次 buff

-- ===== 状态 =====
local running = false
local refreshTimer = nil
local buffTimer = nil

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
    if not running then return end

    releaseAttack()
    hs.timer.usleep(math.floor(REFRESH_RELEASE_HOLD * 1000000))

    if running then
        holdAttack()
    end
end

local function useBuff()
    if not running then return end

    tapBuff()
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("archer-stand-attack started")
    running = true
    holdAttack()
    refreshTimer = hs.timer.doEvery(REFRESH_INTERVAL, refreshAttackHold)
    buffTimer = hs.timer.doEvery(BUFF_INTERVAL, useBuff)
end

local function stop()
    print("archer-stand-attack end")
    running = false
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

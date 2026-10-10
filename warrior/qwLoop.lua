-- 战士：
-- Q 攻击 2 秒 -> 点按一下 W -> 循环

-- ===== 配置 =====
local ATTACK_KEY = "q"
local W_KEY = "w"

local ATTACK_DURATION = 2       -- 每轮 Q 攻击时长（秒）
local ATTACK_INTERVAL = 0.4     -- 连续点击 Q 的间隔（秒）
local KEY_HOLD = 0.5           -- 点按时按住的时长（秒）

-- ===== 状态 =====
local running = false
local attackTimer = nil
local actionTimer = nil

-- 用两参数 newKeyEvent(key, isDown)。带 {} 修饰键的 keyUp 经常发不出去，
-- 系统会以为按键还按着，从而一直连发。
local function pressKey(key)
    hs.eventtap.event.newKeyEvent(key, true):post()
end

local function releaseKey(key)
    hs.eventtap.event.newKeyEvent(key, false):post()
end

local function clickKey(key)
    pressKey(key)
    hs.timer.usleep(math.floor(KEY_HOLD * 1000000))
    releaseKey(key)
end

local function releaseAllKeys()
    releaseKey(ATTACK_KEY)
    releaseKey(W_KEY)
end

local function stopTimers()
    if attackTimer then
        attackTimer:stop()
        attackTimer = nil
    end
    if actionTimer then
        actionTimer:stop()
        actionTimer = nil
    end
end

local function clickAttack()
    if not running then return end
    clickKey(ATTACK_KEY)
end

local startCycle

startCycle = function()
    if not running then return end

    clickAttack()
    attackTimer = hs.timer.doEvery(ATTACK_INTERVAL, clickAttack)

    actionTimer = hs.timer.doAfter(ATTACK_DURATION, function()
        actionTimer = nil
        if attackTimer then
            attackTimer:stop()
            attackTimer = nil
        end
        if not running then return end

        clickKey(W_KEY)
        startCycle()
    end)
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("warrior-qw-loop started")
    running = true
    releaseAllKeys()
    startCycle()
end

local function stop()
    print("warrior-qw-loop end")
    running = false
    stopTimers()
    releaseAllKeys()
end

hs.hotkey.bind({}, "-", function()
    if running then stop() else start() end
end)

hs.shutdownCallback = function()
    stopTimers()
    releaseAllKeys()
end

releaseAllKeys()

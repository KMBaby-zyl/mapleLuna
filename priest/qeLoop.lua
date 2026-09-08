-- 牧师：
-- 点按 Q -> 点按 E -> 立刻重复

-- ===== 配置 =====
local Q_KEY = "q"
local E_KEY = "e"
local Q_DURATION = 0.5
local E_DURATION = 0.5
local TAP_DURATION = 0.5

-- ===== 状态 =====
local running = false
local cycleTimer = nil

-- 用两参数 newKeyEvent(key, isDown)。带 {} 修饰键的 keyUp 经常发不出去，
-- 系统会以为按键还按着，从而一直连发。
local function pressKey(key)
    hs.eventtap.event.newKeyEvent(key, true):post()
end

local function releaseKey(key)
    hs.eventtap.event.newKeyEvent(key, false):post()
end

local function releaseAllKeys()
    releaseKey(Q_KEY)
    releaseKey(E_KEY)
end

local function stopTimers()
    if cycleTimer then
        cycleTimer:stop()
        cycleTimer = nil
    end
end

local function after(sec, fn)
    cycleTimer = hs.timer.doAfter(sec, function()
        cycleTimer = nil
        if running then fn() end
    end)
end

local stepQ, stepE

stepQ = function()
    releaseKey(E_KEY)
    pressKey(Q_KEY)
    after(TAP_DURATION, function()
        releaseKey(Q_KEY)
        after(math.max(0, Q_DURATION - TAP_DURATION), stepE)
    end)
end

stepE = function()
    releaseKey(Q_KEY)
    pressKey(E_KEY)
    after(TAP_DURATION, function()
        releaseKey(E_KEY)
        after(math.max(0, E_DURATION - TAP_DURATION), stepQ)
    end)
end

local function start()
    if running then return end

    print("priest-qe-loop started")
    running = true
    releaseAllKeys()
    stepQ()
end

local function stop()
    print("priest-qe-loop end")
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

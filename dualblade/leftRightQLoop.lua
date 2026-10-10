-- 双刀：
-- 按住 Q 攻击
-- 隔 3 秒点两下左键（每次按住 0.3 秒）
-- 再隔 3 秒点两下右键
-- 循环

-- ===== 配置 =====
local ATTACK_KEY = "q"
local LEFT_KEY = "left"
local RIGHT_KEY = "right"

local MOVE_INTERVAL = 3             -- 左右移动之间的间隔（秒）
local MOVE_HOLD = 0.3               -- 每次方向键按住时长（秒）
local MOVE_TAPS = 2                 -- 每个方向连续点按次数
local TAP_GAP = 0.05                -- 两次点按之间的间隔（秒）

-- ===== 状态 =====
local running = false
local actionTimer = nil

-- 用两参数 newKeyEvent(key, isDown)。带 {} 修饰键的 keyUp 经常发不出去，
-- 系统会以为按键还按着，从而一直连发。
local function pressKey(key)
    hs.eventtap.event.newKeyEvent(key, true):post()
end

local function releaseKey(key)
    hs.eventtap.event.newKeyEvent(key, false):post()
end

local function releaseAllKeys()
    releaseKey(ATTACK_KEY)
    releaseKey(LEFT_KEY)
    releaseKey(RIGHT_KEY)
end

local function stopActionTimer()
    if actionTimer then
        actionTimer:stop()
        actionTimer = nil
    end
end

local function after(sec, fn)
    actionTimer = hs.timer.doAfter(sec, function()
        actionTimer = nil
        if running then fn() end
    end)
end

local function holdQ()
    if not running then return end
    pressKey(ATTACK_KEY)
end

local tapDirection, startCycle, stepLeft, stepRight

tapDirection = function(key, remaining, onDone)
    if not running then return end

    pressKey(key)
    after(MOVE_HOLD, function()
        releaseKey(key)
        if remaining <= 1 then
            onDone()
            return
        end

        after(TAP_GAP, function()
            tapDirection(key, remaining - 1, onDone)
        end)
    end)
end

stepLeft = function()
    after(MOVE_INTERVAL, function()
        tapDirection(LEFT_KEY, MOVE_TAPS, stepRight)
    end)
end

stepRight = function()
    after(MOVE_INTERVAL, function()
        tapDirection(RIGHT_KEY, MOVE_TAPS, stepLeft)
    end)
end

startCycle = function()
    if not running then return end
    holdQ()
    stepLeft()
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("dualblade-left-right-q-loop started")
    running = true
    releaseAllKeys()
    startCycle()
end

local function stop()
    print("dualblade-left-right-q-loop end")
    running = false
    stopActionTimer()
    releaseAllKeys()
end

hs.hotkey.bind({}, "-", function()
    if running then stop() else start() end
end)

hs.shutdownCallback = function()
    stopActionTimer()
    releaseAllKeys()
end

releaseAllKeys()

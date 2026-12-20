-- 双刀：
-- 按住 Q 攻击
-- 向左移动 5 次（每次间隔 2 秒，每次点两下左键）
-- 再向右移动 5 次（每次间隔 2 秒，每次点两下右键）
-- 循环

-- ===== 配置 =====
local ATTACK_KEY = "a"
local LEFT_KEY = "left"
local RIGHT_KEY = "right"

local MOVE_INTERVAL = 2             -- 每次移动之间的间隔（秒）
local MOVES_PER_SIDE = 2            -- 每个方向移动次数（向左 5 次，再向右 5 次）
local MOVE_HOLD = 0.3               -- 每次方向键按住时长（秒）
local MOVE_TAPS = 2                 -- 每次移动连续点按次数（2 次为双击位移；若需要单击可改为 1）
local TAP_GAP = 0.05                -- 同一次移动里，两次点按之间的间隔（秒）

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

local tapDirection, moveDirection, startCycle, stepLeft, stepRight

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

moveDirection = function(key, times, onDone)
    if not running then return end

    after(MOVE_INTERVAL, function()
        tapDirection(key, MOVE_TAPS, function()
            if not running then return end

            if times <= 1 then
                onDone()
                return
            end

            moveDirection(key, times - 1, onDone)
        end)
    end)
end

stepLeft = function()
    moveDirection(LEFT_KEY, MOVES_PER_SIDE, stepRight)
end

stepRight = function()
    moveDirection(RIGHT_KEY, MOVES_PER_SIDE, stepLeft)
end

startCycle = function()
    if not running then return end
    holdQ()
    stepLeft()
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("dualblade-left-right-5-q-loop started")
    running = true
    releaseAllKeys()
    startCycle()
end

local function stop()
    print("dualblade-left-right-5-q-loop end")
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

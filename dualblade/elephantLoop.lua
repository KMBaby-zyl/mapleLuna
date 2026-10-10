-- 双刀刷大象：
-- 按住 Q 攻击
-- 隔 3 秒点两下左键（每次按住 0.3 秒），再隔 3 秒点两下右键
-- 左右这样重复 6 次后，向右移动 2 次、向左移动 1 次
-- 一次移动 = 点两下方向键。再继续左右 6 次，循环

-- ===== 配置 =====
local ATTACK_KEY = "q"
local LEFT_KEY = "left"
local RIGHT_KEY = "right"

local MOVE_INTERVAL = 3             -- 左右移动之间的间隔（秒）
local MOVE_HOLD = 0.3               -- 每次方向键按住时长（秒）
local MOVE_TAPS = 2                 -- 点按几次算往该方向移动一次
local TAP_GAP = 0.05                -- 同一次移动里，两次点按之间的间隔（秒）
local SIDE_CYCLES = 6               -- 左右循环多少次后微调位置
local REPOSITION_RIGHT_MOVES = 2    -- 微调时向右移动次数
local REPOSITION_LEFT_MOVES = 1     -- 微调时向左移动次数

-- ===== 状态 =====
local running = false
local actionTimer = nil
local sideCount = 0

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

local tapDirection, moveDirection, startCycle, stepLeft, stepRight, stepReposition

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
    after(MOVE_INTERVAL, function()
        tapDirection(key, MOVE_TAPS, function()
            if times <= 1 then
                onDone()
                return
            end

            moveDirection(key, times - 1, onDone)
        end)
    end)
end

stepLeft = function()
    moveDirection(LEFT_KEY, 1, stepRight)
end

stepRight = function()
    sideCount = sideCount + 1
    local doneSides = sideCount >= SIDE_CYCLES
    if doneSides then
        sideCount = 0
    end

    moveDirection(RIGHT_KEY, 1, function()
        if doneSides then
            stepReposition()
        else
            stepLeft()
        end
    end)
end

stepReposition = function()
    moveDirection(RIGHT_KEY, REPOSITION_RIGHT_MOVES, function()
        moveDirection(LEFT_KEY, REPOSITION_LEFT_MOVES, stepLeft)
    end)
end

startCycle = function()
    if not running then return end
    sideCount = 0
    holdQ()
    stepLeft()
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("dualblade-elephant-loop started")
    running = true
    releaseAllKeys()
    startCycle()
end

local function stop()
    print("dualblade-elephant-loop end")
    running = false
    sideCount = 0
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

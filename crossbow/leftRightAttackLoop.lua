-- 中间站位循环攻击：
-- 面向左边射两箭 -> 面向右边射两箭 -> 循环
-- 每隔 1 分钟向左走 3 秒，再向右走 3 秒，避免被判定为原地攻击

-- ===== 配置 =====
local ATTACK_KEY = "q"
local LEFT_KEY = "left"
local RIGHT_KEY = "right"

local ARROWS_PER_SIDE = 2           -- 每边射箭数量
local KEY_HOLD_DURATION = 0.05      -- 点按按键的时长（秒）
local TURN_ATTACK_DELAY = 0.1       -- 转向后等待多久射箭（秒）
local ARROW_INTERVAL = 0.8          -- 两箭之间的间隔（秒）
local SIDE_SWITCH_DELAY = 0.2       -- 射完一边后多久切换方向（秒）
local CYCLE_INTERVAL = 0.2          -- 完成左右攻击后多久开始下一轮（秒）

local MOVE_INTERVAL = 60            -- 定时移动间隔（秒）
local LEFT_MOVE_DURATION = 3        -- 向左移动时长（秒）
local RIGHT_MOVE_DURATION = 3       -- 向右移动时长（秒）
local ATTACK_RESUME_DELAY = 0.2     -- 移动结束后多久恢复攻击（秒）

-- ===== 状态 =====
local running = false
local moving = false
local actionTimer = nil
local movementTimer = nil
local moveIntervalTimer = nil

-- ===== 按键辅助 =====
local function pressKey(key)
    hs.eventtap.event.newKeyEvent({}, key, true):post()
end

local function releaseKey(key)
    hs.eventtap.event.newKeyEvent({}, key, false):post()
end

local function clickKey(key)
    pressKey(key)
    hs.timer.usleep(math.floor(KEY_HOLD_DURATION * 1000000))
    releaseKey(key)
end

local function stopTimer(timer)
    if timer then timer:stop() end
end

local function releaseAllKeys()
    releaseKey(ATTACK_KEY)
    releaseKey(LEFT_KEY)
    releaseKey(RIGHT_KEY)
end

local function stopTimers()
    stopTimer(actionTimer)
    stopTimer(movementTimer)
    stopTimer(moveIntervalTimer)
    actionTimer = nil
    movementTimer = nil
    moveIntervalTimer = nil
end

-- ===== 左右攻击循环 =====
local startAttackCycle

local function shootArrows(count, onComplete)
    if not running or moving then return end

    clickKey(ATTACK_KEY)
    if count >= ARROWS_PER_SIDE then
        actionTimer = hs.timer.doAfter(SIDE_SWITCH_DELAY, onComplete)
        return
    end

    actionTimer = hs.timer.doAfter(ARROW_INTERVAL, function()
        shootArrows(count + 1, onComplete)
    end)
end

local function faceAndShoot(directionKey, onComplete)
    if not running or moving then return end

    clickKey(directionKey)
    actionTimer = hs.timer.doAfter(TURN_ATTACK_DELAY, function()
        shootArrows(1, onComplete)
    end)
end

startAttackCycle = function()
    if not running or moving then return end

    faceAndShoot(LEFT_KEY, function()
        if not running or moving then return end

        faceAndShoot(RIGHT_KEY, function()
            if not running or moving then return end

            actionTimer = hs.timer.doAfter(CYCLE_INTERVAL, startAttackCycle)
        end)
    end)
end

-- ===== 定时左右移动 =====
local function startMovement()
    if not running or moving then return end

    moving = true
    stopTimer(actionTimer)
    actionTimer = nil
    releaseAllKeys()
    pressKey(LEFT_KEY)

    movementTimer = hs.timer.doAfter(LEFT_MOVE_DURATION, function()
        movementTimer = nil
        if not running then return end

        releaseKey(LEFT_KEY)
        pressKey(RIGHT_KEY)

        movementTimer = hs.timer.doAfter(RIGHT_MOVE_DURATION, function()
            movementTimer = nil
            releaseKey(RIGHT_KEY)
            if not running then return end

            moving = false
            actionTimer = hs.timer.doAfter(ATTACK_RESUME_DELAY, startAttackCycle)
        end)
    end)
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("crossbow-left-right-attack-loop started")
    running = true
    startAttackCycle()
    moveIntervalTimer = hs.timer.doEvery(MOVE_INTERVAL, startMovement)
end

local function stop()
    print("crossbow-left-right-attack-loop end")
    running = false
    moving = false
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

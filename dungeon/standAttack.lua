-- Generic stationary farming:
-- Hold Q to attack. Every minute, move left for 2 seconds,
-- then right for 2 seconds to return before resuming the attack.

-- ===== Configuration =====
local ATTACK_KEY = "q"
local LEFT_KEY = "left"
local RIGHT_KEY = "right"

local MOVE_INTERVAL = 90
local RIGHT_MOVE_DURATION = 2
local LEFT_MOVE_DURATION = 2
local ATTACK_END_DELAY = 1
local ATTACK_RESUME_DELAY = 0.1
local TURN_KEY_HOLD = 0.05

-- ===== State =====
local running = false
local moving = false
local moveIntervalTimer = nil
local movementTimer = nil

-- ===== Key helpers =====
local function pressKey(key)
    hs.eventtap.event.newKeyEvent({}, key, true):post()
end

local function releaseKey(key)
    hs.eventtap.event.newKeyEvent({}, key, false):post()
end

local function releaseAllKeys()
    releaseKey(ATTACK_KEY)
    releaseKey(LEFT_KEY)
    releaseKey(RIGHT_KEY)
end

local function faceLeftAndAttack()
    pressKey(LEFT_KEY)
    hs.timer.usleep(math.floor(TURN_KEY_HOLD * 1000000))
    releaseKey(LEFT_KEY)
    pressKey(ATTACK_KEY)
end

local function stopTimers()
    if moveIntervalTimer then
        moveIntervalTimer:stop()
        moveIntervalTimer = nil
    end

    if movementTimer then
        movementTimer:stop()
        movementTimer = nil
    end
end

-- ===== Scheduled movement =====
local function startMovement()
    if not running or moving then return end

    moving = true
    releaseAllKeys()

    -- 停止攻击后等待 1 秒，让攻击后摇结束
    movementTimer = hs.timer.doAfter(ATTACK_END_DELAY, function()
        movementTimer = nil
        if not running then return end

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

                movementTimer = hs.timer.doAfter(ATTACK_RESUME_DELAY, function()
                    movementTimer = nil
                    if not running then return end

                    moving = false
                    faceLeftAndAttack()
                end)
            end)
        end)
    end)
end

-- ===== Start / stop =====
local function start()
    if running then return end

    print("stand-attack started")
    running = true
    faceLeftAndAttack()
    moveIntervalTimer = hs.timer.doEvery(MOVE_INTERVAL, startMovement)
end

local function stop()
    print("stand-attack end")
    running = false
    moving = false
    stopTimers()
    releaseAllKeys()
end

hs.hotkey.bind({}, "-", function()
    if running then stop() else start() end
end)

-- Release held keys when Hammerspoon shuts down.
hs.shutdownCallback = function()
    stopTimers()
    releaseAllKeys()
end

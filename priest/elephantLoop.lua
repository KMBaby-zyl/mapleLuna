-- 牧师刷大象：
-- 每 1 秒点按 Q 攻击 -> 持续 60 秒 -> 停 2 秒 -> 右走 2 秒 -> 停 1 秒 -> 左走 2 秒回来 -> 停 0.5 秒 -> 空格跳一下 -> 循环

-- ===== 配置 =====
local ATTACK_KEY = "r"
local JUMP_KEY = "space"
local LEFT_KEY = "left"
local RIGHT_KEY = "right"

local ATTACK_INTERVAL = 1           -- 攻击间隔（秒）
local ATTACK_DURATION = 60          -- 每轮攻击时长（秒）
local IDLE_AFTER_ATTACK = 2         -- 攻击结束后停顿（秒）
local RIGHT_MOVE_DURATION = 2       -- 右走时长（秒）
local IDLE_AFTER_RIGHT = 1          -- 右走后停顿（秒）
local LEFT_MOVE_DURATION = 2        -- 左走回来时长（秒）
local IDLE_BEFORE_JUMP = 0.5        -- 左走结束后等待多久再跳（秒）
local KEY_HOLD = 0.05               -- 点按时长（秒）

-- ===== 状态 =====
local running = false
local moving = false
local attackTimer = nil
local actionTimer = nil

-- ===== 按键辅助 =====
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
    releaseKey(JUMP_KEY)
    releaseKey(LEFT_KEY)
    releaseKey(RIGHT_KEY)
end

local startAttackClicks

local function stopAttackClicks()
    if attackTimer then
        attackTimer:stop()
        attackTimer = nil
    end
    releaseKey(ATTACK_KEY)
end

local function stopActionTimer()
    if actionTimer then
        actionTimer:stop()
        actionTimer = nil
    end
end

local function stopTimers()
    stopAttackClicks()
    stopActionTimer()
end

startAttackClicks = function()
    if not running or moving then return end

    clickKey(ATTACK_KEY)
    attackTimer = hs.timer.doAfter(ATTACK_INTERVAL, function()
        attackTimer = nil
        if not running or moving then return end
        startAttackClicks()
    end)
end

-- ===== 移动循环 =====
local startAttackCycle

local function startMovement()
    if not running then return end

    moving = true
    stopAttackClicks()
    releaseKey(LEFT_KEY)
    releaseKey(RIGHT_KEY)

    actionTimer = hs.timer.doAfter(IDLE_AFTER_ATTACK, function()
        actionTimer = nil
        if not running then return end

        pressKey(RIGHT_KEY)
        actionTimer = hs.timer.doAfter(RIGHT_MOVE_DURATION, function()
            actionTimer = nil
            if not running then return end

            releaseKey(RIGHT_KEY)
            actionTimer = hs.timer.doAfter(IDLE_AFTER_RIGHT, function()
                actionTimer = nil
                if not running then return end

                pressKey(LEFT_KEY)
                actionTimer = hs.timer.doAfter(LEFT_MOVE_DURATION, function()
                    actionTimer = nil
                    if not running then return end

                    releaseKey(LEFT_KEY)
                    actionTimer = hs.timer.doAfter(IDLE_BEFORE_JUMP, function()
                        actionTimer = nil
                        if not running then return end

                        clickKey(JUMP_KEY)
                        moving = false
                        startAttackCycle()
                    end)
                end)
            end)
        end)
    end)
end

startAttackCycle = function()
    if not running then return end

    moving = false
    releaseKey(LEFT_KEY)
    releaseKey(RIGHT_KEY)
    startAttackClicks()

    actionTimer = hs.timer.doAfter(ATTACK_DURATION, function()
        actionTimer = nil
        if running then startMovement() end
    end)
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("priest-elephant-loop started")
    running = true
    startAttackCycle()
end

local function stop()
    print("priest-elephant-loop end")
    running = false
    moving = false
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

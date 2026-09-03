-- 飞龙挂机：
-- 原地攻击 60 秒 -> 移动 -> 站立攻击 6 秒 -> 返回原位 -> 回头继续攻击

-- ===== 配置 =====
local ATTACK_KEY = "q"               -- 攻击键
local BUFF_KEY = "r"                 -- buff 键
local LEFT_KEY = "left"
local RIGHT_KEY = "right"
local MOVE_RIGHT_FIRST = true         -- true: 先向右移动；false: 先向左移动
local ATTACK_DURATION = 60           -- 每轮原地攻击时长（秒）
local FIRST_MOVE_DURATION = 2.5      -- 第一段移动时长（秒）
local REMOTE_ATTACK_DURATION = 6     -- 移动后站立攻击时长（秒）
local SECOND_MOVE_DURATION = 3       -- 第二段移动时长（秒）
local TURN_KEY_HOLD = 0.05           -- 点按方向键回头的按住时长（秒）
local ATTACK_RESUME_DELAY = 0.1      -- 回头后等待多久继续攻击（秒）
local ATTACK_INTERVAL = 0.2         -- 连续点击 Q 的间隔（秒）
local KEY_HOLD_DURATION = 0.1       -- 每次点按攻击键的按住时长（秒）
local BUFF_INTERVAL = 15             -- buff 使用间隔（秒）
local BUFF_ATTACK_RESUME_DELAY = 0.2 -- 使用 buff 后等待多久继续攻击（秒）

-- ===== 状态 =====
local running = false
local moving = false
local usingBuff = false
local attackTimer = nil
local buffTimer = nil
local movementTimer = nil
local buffResumeTimer = nil

-- ===== 按键辅助 =====
local function pressKey(key)
    hs.eventtap.event.newKeyEvent({}, key, true):post()
end

local function releaseKey(key)
    hs.eventtap.event.newKeyEvent({}, key, false):post()
end

local function clickKey(key)
    pressKey(key)
    hs.timer.usleep(math.floor(TURN_KEY_HOLD * 1000000))
    releaseKey(key)
end

local function clickAttack()
    pressKey(ATTACK_KEY)
    hs.timer.usleep(math.floor(KEY_HOLD_DURATION * 1000000))
    releaseKey(ATTACK_KEY)
end

local function releaseAllKeys()
    releaseKey(ATTACK_KEY)
    releaseKey(BUFF_KEY)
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

startAttackClicks = function()
    if not running or usingBuff then return end

    clickAttack()
    attackTimer = hs.timer.doAfter(ATTACK_INTERVAL, function()
        attackTimer = nil
        if not running or usingBuff then return end
        startAttackClicks()
    end)
end

local function stopTimers()
    stopAttackClicks()
    if buffTimer then buffTimer:stop(); buffTimer = nil end
    if movementTimer then movementTimer:stop(); movementTimer = nil end
    if buffResumeTimer then buffResumeTimer:stop(); buffResumeTimer = nil end
end

-- ===== 站立攻击 =====
local function useBuff()
    if not running or moving or usingBuff then return end

    usingBuff = true
    stopAttackClicks()
    clickKey(BUFF_KEY)

    buffResumeTimer = hs.timer.doAfter(BUFF_ATTACK_RESUME_DELAY, function()
        buffResumeTimer = nil
        if not running then return end

        usingBuff = false
        startAttackClicks()
    end)
end

-- ===== 定时移动 =====
local startAttackCycle

local function startMovement()
    if not running then return end

    local firstMoveKey = MOVE_RIGHT_FIRST and RIGHT_KEY or LEFT_KEY
    local secondMoveKey = MOVE_RIGHT_FIRST and LEFT_KEY or RIGHT_KEY

    moving = true
    usingBuff = false
    if buffResumeTimer then
        buffResumeTimer:stop()
        buffResumeTimer = nil
    end

    stopAttackClicks()
    releaseKey(LEFT_KEY)
    releaseKey(RIGHT_KEY)
    pressKey(firstMoveKey)

    movementTimer = hs.timer.doAfter(FIRST_MOVE_DURATION, function()
        movementTimer = nil
        if not running then return end

        releaseKey(firstMoveKey)
        startAttackClicks()

        movementTimer = hs.timer.doAfter(REMOTE_ATTACK_DURATION, function()
            movementTimer = nil
            if not running then return end

            stopAttackClicks()
            pressKey(secondMoveKey)

            movementTimer = hs.timer.doAfter(SECOND_MOVE_DURATION, function()
                movementTimer = nil
                if not running then return end

                releaseKey(secondMoveKey)
                clickKey(firstMoveKey)

                movementTimer = hs.timer.doAfter(ATTACK_RESUME_DELAY, function()
                    movementTimer = nil
                    if not running then return end

                    moving = false
                    startAttackCycle()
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

    movementTimer = hs.timer.doAfter(ATTACK_DURATION, function()
        movementTimer = nil
        startMovement()
    end)
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("archer-fly-dragon-loop started")
    running = true
    startAttackCycle()
    useBuff()
    buffTimer = hs.timer.doEvery(BUFF_INTERVAL, useBuff)
end

local function stop()
    print("archer-fly-dragon-loop end")
    running = false
    moving = false
    usingBuff = false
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
q
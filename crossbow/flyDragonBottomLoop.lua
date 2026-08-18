-- 飞龙地图底部循环挂机：
-- 原地攻击 -> 左走 2 秒 -> 攻击 5 秒 -> 右走 3 秒 -> 按左回头 -> 循环

-- ===== 配置 =====
local ATTACK_DURATION = 60          -- 每轮原地输出时长（秒）
local ATTACK_REFRESH_INTERVAL = 3   -- 定期重按攻击键，避免受击后停止攻击
local ATTACK_REFRESH_DELAY = 0.1    -- 松开攻击键后多久重新按住（秒）
local R_INTERVAL = 15               -- R 技能使用间隔（秒）
local R_ATTACK_END_DELAY = 0.5      -- 停止攻击后等待攻击后摇结束（秒）
local LEFT_MOVE_DURATION = 2        -- 向左移动时长（秒）
local MIDDLE_ATTACK_DURATION = 5    -- 两段移动之间的攻击时长（秒）
local RIGHT_MOVE_DURATION = 3       -- 向右移动时长（秒）
local TURN_LEFT_DURATION = 0.3      -- 点按左键回头的时长（秒）
local ATTACK_START_DELAY = 0.1      -- 回头后等待多久继续攻击（秒）
local KEY_HOLD = 0.05               -- 点按技能键时按住的时长（秒）

local ATTACK_KEY = "q"
local R_KEY = "r"
local LEFT_KEY = "left"
local RIGHT_KEY = "right"

-- ===== 状态 =====
local running = false
local attacking = false
local usingR = false
local actionTimer = nil
local attackRefreshTimer = nil
local rTimer = nil
local rDelayTimer = nil

-- ===== 按键辅助 =====
local function pressKey(key)
    hs.eventtap.event.newKeyEvent({}, key, true):post()
end

local function releaseKey(key)
    hs.eventtap.event.newKeyEvent({}, key, false):post()
end

local function clickKey(key)
    pressKey(key)
    hs.timer.usleep(math.floor(KEY_HOLD * 1000000))
    releaseKey(key)
end

local function stopAttackTimers()
    if attackRefreshTimer then
        attackRefreshTimer:stop()
        attackRefreshTimer = nil
    end

    if rTimer then
        rTimer:stop()
        rTimer = nil
    end

    if rDelayTimer then
        rDelayTimer:stop()
        rDelayTimer = nil
    end
end

local function stopTimers()
    if actionTimer then
        actionTimer:stop()
        actionTimer = nil
    end

    stopAttackTimers()
end

local function releaseAllKeys()
    releaseKey(ATTACK_KEY)
    releaseKey(R_KEY)
    releaseKey(LEFT_KEY)
    releaseKey(RIGHT_KEY)
end

local startAttack

-- ===== R 技能 =====
-- 先松开 Q，等待攻击后摇结束，再使用 R 并重新按住 Q
local function useR()
    if not running or not attacking or usingR then return end

    usingR = true
    releaseKey(ATTACK_KEY)

    rDelayTimer = hs.timer.doAfter(R_ATTACK_END_DELAY, function()
        rDelayTimer = nil
        if not running or not attacking then
            usingR = false
            return
        end

        clickKey(R_KEY)
        usingR = false

        if running and attacking then
            pressKey(ATTACK_KEY)
        end
    end)
end

local function startAttackRefresh()
    attackRefreshTimer = hs.timer.doEvery(ATTACK_REFRESH_INTERVAL, function()
        if not running or not attacking or usingR then return end

        releaseKey(ATTACK_KEY)
        hs.timer.usleep(math.floor(ATTACK_REFRESH_DELAY * 1000000))

        if running and attacking and not usingR then
            pressKey(ATTACK_KEY)
        end
    end)
end

-- ===== 移动循环 =====
local function startRightMove()
    if not running then return end

    attacking = false
    releaseKey(ATTACK_KEY)
    releaseKey(LEFT_KEY)
    pressKey(RIGHT_KEY)

    actionTimer = hs.timer.doAfter(RIGHT_MOVE_DURATION, function()
        if not running then return end

        releaseKey(RIGHT_KEY)
        pressKey(LEFT_KEY)

        actionTimer = hs.timer.doAfter(TURN_LEFT_DURATION, function()
            releaseKey(LEFT_KEY)
            if not running then return end

            actionTimer = hs.timer.doAfter(ATTACK_START_DELAY, function()
                if running then startAttack() end
            end)
        end)
    end)
end

local function startMiddleAttack()
    if not running then return end

    attacking = true
    usingR = false
    pressKey(ATTACK_KEY)
    startAttackRefresh()

    actionTimer = hs.timer.doAfter(MIDDLE_ATTACK_DURATION, function()
        attacking = false
        stopAttackTimers()
        releaseKey(ATTACK_KEY)
        if running then startRightMove() end
    end)
end

local function startLeftMove()
    if not running then return end

    attacking = false
    releaseKey(ATTACK_KEY)
    releaseKey(RIGHT_KEY)
    pressKey(LEFT_KEY)

    actionTimer = hs.timer.doAfter(LEFT_MOVE_DURATION, function()
        releaseKey(LEFT_KEY)
        if running then startMiddleAttack() end
    end)
end

-- ===== 原地输出 =====
startAttack = function()
    if not running then return end

    attacking = true
    usingR = false
    releaseKey(LEFT_KEY)
    releaseKey(RIGHT_KEY)
    pressKey(ATTACK_KEY)
    startAttackRefresh()

    -- 每轮输出开始时先使用一次 R，之后按间隔重复使用
    useR()
    rTimer = hs.timer.doEvery(R_INTERVAL, useR)

    actionTimer = hs.timer.doAfter(ATTACK_DURATION, function()
        attacking = false
        usingR = false
        stopAttackTimers()
        releaseKey(ATTACK_KEY)
        if running then startLeftMove() end
    end)
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("crossbow-fly-dragon-bottom-loop started")
    running = true
    startAttack()
end

local function stop()
    print("crossbow-fly-dragon-bottom-loop end")
    running = false
    attacking = false
    usingR = false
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

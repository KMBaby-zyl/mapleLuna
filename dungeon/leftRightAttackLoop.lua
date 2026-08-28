-- 直线地形左右刷图：
-- 左边执行 3 轮「Q -> 左走 3 秒 -> Q」
-- 右边执行 3 轮「Q -> 右走 3 秒 -> Q」
-- 完成后向左回头并循环

-- ===== 配置 =====
local ATTACK_KEY = "q"
local LEFT_KEY = "left"
local RIGHT_KEY = "right"

local ROUNDS_PER_SIDE = 5        -- 每个方向执行的轮数
local MOVE_DURATION = 1.5           -- 每轮走路时长（秒）
local KEY_HOLD = 0.05             -- Q 和转向键的点按时长（秒）
local TURN_ATTACK_DELAY = 0.2     -- 转向后等待多久攻击（秒）
local ATTACK_MOVE_DELAY = 0.5     -- 攻击后等待多久开始走路（秒）
local ROUND_INTERVAL = 0.5        -- 每轮结束后的等待时间（秒）

-- ===== 状态 =====
local running = false
local actionTimer = nil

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

local function stopTimer()
    if actionTimer then
        actionTimer:stop()
        actionTimer = nil
    end
end

local function releaseAllKeys()
    releaseKey(ATTACK_KEY)
    releaseKey(LEFT_KEY)
    releaseKey(RIGHT_KEY)
end

-- ===== 左右刷图循环 =====
local startAttackCycle

local function runRound(directionKey, round, onComplete)
    if not running then return end

    -- 每轮：攻击一次，走 3 秒，再攻击一次
    clickKey(ATTACK_KEY)
    actionTimer = hs.timer.doAfter(ATTACK_MOVE_DELAY, function()
        if not running then return end

        pressKey(directionKey)
        actionTimer = hs.timer.doAfter(MOVE_DURATION, function()
            releaseKey(directionKey)
            if not running then return end

            clickKey(ATTACK_KEY)
            actionTimer = hs.timer.doAfter(ROUND_INTERVAL, function()
                if not running then return end

                if round >= ROUNDS_PER_SIDE then
                    onComplete()
                else
                    runRound(directionKey, round + 1, onComplete)
                end
            end)
        end)
    end)
end

local function faceAndRun(directionKey, onComplete)
    if not running then return end

    clickKey(directionKey)
    actionTimer = hs.timer.doAfter(TURN_ATTACK_DELAY, function()
        runRound(directionKey, 1, onComplete)
    end)
end

startAttackCycle = function()
    if not running then return end

    faceAndRun(LEFT_KEY, function()
        faceAndRun(RIGHT_KEY, function()
            -- 下一轮从向左转向开始
            startAttackCycle()
        end)
    end)
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("warrior-left-right-attack-loop started")
    running = true
    startAttackCycle()
end

local function stop()
    print("warrior-left-right-attack-loop end")
    running = false
    stopTimer()
    releaseAllKeys()
end

hs.hotkey.bind({}, "-", function()
    if running then stop() else start() end
end)

-- 防止崩溃残留按键（兜底）
hs.shutdownCallback = function()
    stopTimer()
    releaseAllKeys()
end

-- 双刀刷怪 2：
-- 前跳 -> 等 0.5 秒 -> Q -> 等 1 秒 -> 前跳 -> 等 0.5 秒 -> Q -> 左走 1 秒 -> 等 0.5 秒 -> Q -> 等 1 秒 -> 左走 1 秒 -> 等 0.5 秒 -> 点一下右 -> 按住 F 0.5 秒
-- 然后原地按住 Q 50 秒，结束后等 1 秒再回到第 1 步
-- 前跳里的「前」用上方向键

-- ===== 配置 =====
local ATTACK_KEY = "e"
local JUMP_KEY = "space"
local LEFT_KEY = "left"
local RIGHT_KEY = "right"
local UP_KEY = "up"
local F_KEY = "f"

local LEFT_MOVE_DURATION = 1        -- 第一次左走时长（秒）
local SECOND_LEFT_MOVE_DURATION = 1 -- 第二次左走时长（秒）
local STAND_ATTACK_DURATION = 50    -- 原地按住 Q 的时长（秒）
local LOOP_GAP = 1                   -- 原地攻击结束后，再开始下一轮前的等待（秒）
local JUMP_HOLD = 0.15              -- 前跳时上方向和空格按住时长（秒）
local STEP_GAP = 0.5                -- 第 1 步每个动作之间的间隔（秒）
local FIRST_ATTACK_GAP = 1          -- 第一次 Q 之后、再前跳前的等待（秒）
local SECOND_ATTACK_GAP = 1         -- 左走后的 Q 再隔多久做第二次左走（秒）
local ATTACK_TAP_HOLD = 0.1         -- 走位过程中点 Q 的按住时长（秒）
local RIGHT_TAP_HOLD = 0.1          -- 点右的按住时长（秒）
local F_HOLD = 0.5                  -- 点右之后按住 F 的时长（秒）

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
    releaseKey(JUMP_KEY)
    releaseKey(LEFT_KEY)
    releaseKey(RIGHT_KEY)
    releaseKey(UP_KEY)
    releaseKey(F_KEY)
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

local function holdFor(key, sec, onDone)
    pressKey(key)
    after(sec, function()
        releaseKey(key)
        onDone()
    end)
end

local startStand, startReposition

local function forwardJump(onDone)
    pressKey(UP_KEY)
    pressKey(JUMP_KEY)
    after(JUMP_HOLD, function()
        releaseKey(JUMP_KEY)
        releaseKey(UP_KEY)
        onDone()
    end)
end

startReposition = function()
    if not running then return end

    releaseKey(ATTACK_KEY)
    forwardJump(function()
        after(STEP_GAP, function()
            holdFor(ATTACK_KEY, ATTACK_TAP_HOLD, function()
                after(FIRST_ATTACK_GAP, function()
                    forwardJump(function()
                        after(STEP_GAP, function()
                            holdFor(ATTACK_KEY, ATTACK_TAP_HOLD, function()
                                holdFor(LEFT_KEY, LEFT_MOVE_DURATION, function()
                                    after(STEP_GAP, function()
                                        holdFor(ATTACK_KEY, ATTACK_TAP_HOLD, function()
                                            after(SECOND_ATTACK_GAP, function()
                                                holdFor(LEFT_KEY, SECOND_LEFT_MOVE_DURATION, function()
                                                    after(STEP_GAP, function()
                                                        holdFor(RIGHT_KEY, RIGHT_TAP_HOLD, function()
                                                            holdFor(F_KEY, F_HOLD, startStand)
                                                        end)
                                                    end)
                                                end)
                                            end)
                                        end)
                                    end)
                                end)
                            end)
                        end)
                    end)
                end)
            end)
        end)
    end)
end

startStand = function()
    if not running then return end

    pressKey(ATTACK_KEY)
    after(STAND_ATTACK_DURATION, function()
        releaseKey(ATTACK_KEY)
        after(LOOP_GAP, startReposition)
    end)
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("dualblade-farm2-loop started")
    running = true
    releaseAllKeys()
    startReposition()
end

local function stop()
    print("dualblade-farm2-loop end")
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

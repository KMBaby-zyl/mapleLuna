-- 双刀：
-- 开局：R -> D -> 起跳 F -> 按住 Q
-- 之后按住 Q 输出 -> 每 3 秒松开再按住
-- 每 20 秒按一次 R（前间隔 1 秒，按住 0.6 秒）
-- 每 90 秒按一次 F（前间隔 1 秒，按住 0.2 秒；JUMP_BEFORE_F 为真时先丢 D 再起跳放 F）

-- ===== 配置 =====
local ATTACK_KEY = "q"
local R_KEY = "r"
local F_KEY = "f"
local D_KEY = "d"
local JUMP_KEY = "space"

local Q_REFRESH_INTERVAL = 3        -- Q 松开再按住的间隔（秒）
local R_INTERVAL = 30               -- R 使用间隔（秒）
local F_INTERVAL = 90               -- F 使用间隔（秒）
local SKILL_PRE_DELAY = 1           -- 按其他技能前的间隔（秒）
local R_HOLD = 0.6                  -- R 按住时长（秒）
local F_HOLD = 0.2                  -- F 按住时长（秒）
local D_HOLD = 0.1                  -- D 点按时长（秒）
local D_TO_JUMP_DELAY = 0.6         -- 使用 D 后到起跳的间隔（秒）
local JUMP_HOLD = 0.1               -- 空格点按时长（秒）
local JUMP_BEFORE_F = true          -- 使用 F 前是否先丢 D 再跳跃
local JUMP_TO_F_DELAY = 0.3         -- 跳跃后多久在空中按 F（秒）

-- ===== 状态 =====
local running = false
local usingSkill = false
local actionTimer = nil
local startTime = nil
local nextQAt = 0
local nextRAt = 0
local nextFAt = 0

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
    releaseKey(R_KEY)
    releaseKey(F_KEY)
    releaseKey(D_KEY)
    releaseKey(JUMP_KEY)
end

local function clickKey(key, hold)
    pressKey(key)
    hs.timer.usleep(math.floor(hold * 1000000))
    releaseKey(key)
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

local function wall()
    return hs.timer.secondsSinceEpoch() - startTime
end

local function holdQ()
    if not running or usingSkill then return end
    pressKey(ATTACK_KEY)
end

local function refreshQ()
    if not running or usingSkill then return end
    releaseKey(ATTACK_KEY)
    pressKey(ATTACK_KEY)
end

local scheduleNext

local function resumeAttackThen(fn)
    holdQ()
    fn()
end

local function pressSkill(key, hold, onDone)
    pressKey(key)
    after(hold, function()
        releaseKey(key)
        usingSkill = false
        onDone()
    end)
end

local function useSkill(key, hold, onDone)
    usingSkill = true
    releaseKey(ATTACK_KEY)

    after(SKILL_PRE_DELAY, function()
        pressSkill(key, hold, onDone)
    end)
end

local function useF(onDone)
    usingSkill = true
    releaseKey(ATTACK_KEY)

    after(SKILL_PRE_DELAY, function()
        if JUMP_BEFORE_F then
            clickKey(D_KEY, D_HOLD)
            after(D_TO_JUMP_DELAY, function()
                clickKey(JUMP_KEY, JUMP_HOLD)
                after(JUMP_TO_F_DELAY, function()
                    pressSkill(F_KEY, F_HOLD, onDone)
                end)
            end)
            return
        end

        pressSkill(F_KEY, F_HOLD, onDone)
    end)
end

scheduleNext = function()
    if not running or usingSkill then return end

    local t = wall()
    local nextAt = math.min(nextQAt, nextRAt, nextFAt)
    local wait = math.max(0, nextAt - t)

    after(wait, function()
        if not running then return end

        local now = wall()

        if now >= nextFAt then
            nextFAt = nextFAt + F_INTERVAL
            useF(function()
                resumeAttackThen(scheduleNext)
            end)
            return
        end

        if now >= nextRAt then
            nextRAt = nextRAt + R_INTERVAL
            useSkill(R_KEY, R_HOLD, function()
                resumeAttackThen(scheduleNext)
            end)
            return
        end

        if now >= nextQAt then
            nextQAt = nextQAt + Q_REFRESH_INTERVAL
            refreshQ()
            scheduleNext()
            return
        end

        scheduleNext()
    end)
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("dualblade-qrf-loop started")
    running = true
    usingSkill = false
    startTime = hs.timer.secondsSinceEpoch()
    nextQAt = math.huge
    nextRAt = math.huge
    nextFAt = math.huge

    releaseAllKeys()
    -- 开局顺序：R -> (D -> 起跳 F) -> 按住 Q，再进入循环（R 与 F 之间不恢复 Q）
    useSkill(R_KEY, R_HOLD, function()
        nextRAt = wall() + R_INTERVAL
        useF(function()
            nextFAt = wall() + F_INTERVAL
            nextQAt = wall() + Q_REFRESH_INTERVAL
            resumeAttackThen(scheduleNext)
        end)
    end)
end

local function stop()
    print("dualblade-qrf-loop end")
    running = false
    usingSkill = false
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

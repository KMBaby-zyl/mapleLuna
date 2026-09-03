-- 牧师挂机：
-- 点按 R 攻击（持续 1 秒）-> 点按 Q 回血（持续 0.3 秒）-> 立刻重复

-- ===== 配置 =====
local ATTACK_KEY = "r"
local HEAL_KEY = "q"
local ATTACK_DURATION = 1.5
local HEAL_DURATION = 0.5
local TAP_DURATION = 0.5

-- ===== 状态 =====
local running = false
local cycleTimer = nil

-- 用两参数 newKeyEvent(key, isDown)。带 {} 修饰键的 keyUp 经常发不出去，
-- 系统会以为 Q 还按着，从而一直连发。
local function pressKey(key)
    hs.eventtap.event.newKeyEvent(key, true):post()
end

local function releaseKey(key)
    hs.eventtap.event.newKeyEvent(key, false):post()
end

local function releaseAllKeys()
    releaseKey(ATTACK_KEY)
    releaseKey(HEAL_KEY)
end

local function stopTimers()
    if cycleTimer then
        cycleTimer:stop()
        cycleTimer = nil
    end
end

local function after(sec, fn)
    cycleTimer = hs.timer.doAfter(sec, function()
        cycleTimer = nil
        if running then fn() end
    end)
end

local stepAttack, stepHeal

stepAttack = function()
    releaseKey(HEAL_KEY)
    pressKey(ATTACK_KEY)
    after(TAP_DURATION, function()
        releaseKey(ATTACK_KEY)
        after(math.max(0, ATTACK_DURATION - TAP_DURATION), stepHeal)
    end)
end

stepHeal = function()
    releaseKey(ATTACK_KEY)
    pressKey(HEAL_KEY)
    after(TAP_DURATION, function()
        releaseKey(HEAL_KEY)
        after(math.max(0, HEAL_DURATION - TAP_DURATION), stepAttack)
    end)
end

local function start()
    if running then return end

    print("priest-stand-attack started")
    running = true
    releaseAllKeys()
    stepAttack()
end

local function stop()
    print("priest-stand-attack end")
    running = false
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

-- 加载时先松开，避免上次残留的 Q 一直连发
releaseAllKeys()

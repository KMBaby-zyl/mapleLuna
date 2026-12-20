-- 通用：每 3 秒点一次按键 2
-- 按 - 开始 / 停止

-- ===== 配置 =====
local KEY = "2"
local INTERVAL = 3                 -- 使用间隔（秒）
local KEY_HOLD = 0.03              -- 点按时按住的时长（秒）

-- ===== 状态 =====
local running = false
local keyTimer = nil

-- 用两参数 newKeyEvent(key, isDown)。带 {} 修饰键的 keyUp 经常发不出去，
-- 系统会以为按键还按着，从而一直连发。
local function pressKey(key)
    hs.eventtap.event.newKeyEvent(key, true):post()
end

local function releaseKey(key)
    hs.eventtap.event.newKeyEvent(key, false):post()
end

local function tapKey()
    if not running then return end

    pressKey(KEY)
    hs.timer.usleep(math.floor(KEY_HOLD * 1000000))
    releaseKey(KEY)
end

local function stopTimer()
    if keyTimer then
        keyTimer:stop()
        keyTimer = nil
    end
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("key2-loop started")
    running = true
    tapKey()
    keyTimer = hs.timer.doEvery(INTERVAL, tapKey)
end

local function stop()
    print("key2-loop end")
    running = false
    stopTimer()
    releaseKey(KEY)
end

hs.hotkey.bind({}, "-", function()
    if running then stop() else start() end
end)

hs.shutdownCallback = function()
    stopTimer()
    releaseKey(KEY)
end

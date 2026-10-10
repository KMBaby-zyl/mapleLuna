-- 弓箭手：每 10 秒点一次按键 2

-- ===== 配置 =====
local KEY2 = "2"
local KEY2_INTERVAL = 10           -- 使用间隔（秒）
local KEY_HOLD = 0.03              -- 点按时按住的时长（秒）

-- ===== 状态 =====
local running = false
local key2Timer = nil

-- ===== 按键辅助 =====
local function pressKey(key)
    hs.eventtap.event.newKeyEvent({}, key, true):post()
end

local function releaseKey(key)
    hs.eventtap.event.newKeyEvent({}, key, false):post()
end

local function tapKey2()
    if not running then return end

    pressKey(KEY2)
    hs.timer.usleep(math.floor(KEY_HOLD * 1000000))
    releaseKey(KEY2)
end

local function stopTimer()
    if key2Timer then
        key2Timer:stop()
        key2Timer = nil
    end
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end

    print("archer-key2-loop started")
    running = true
    tapKey2()
    key2Timer = hs.timer.doEvery(KEY2_INTERVAL, tapKey2)
end

local function stop()
    print("archer-key2-loop end")
    running = false
    stopTimer()
    releaseKey(KEY2)
end

hs.hotkey.bind({}, "-", function()
    if running then stop() else start() end
end)

hs.shutdownCallback = function()
    stopTimer()
    releaseKey(KEY2)
end

-- ===== GUARD 识别停手 =====
-- 按 "=" 启动：先按 "-" 触发 standAttack 开始攻击，同时开始监测 GUARD；
-- 识别到 GUARD 立刻按 "-" 暂停攻击；GUARD 消失后自动按 "-" 恢复攻击。
-- 再按 "=" 停止监测并按 "-" 停掉攻击。
-- 识别：Hammerspoon 截屏 -> Python/OpenCV 多尺度模板匹配（archer/guard/match_one.py）
-- 权限：给 Hammerspoon 开「屏幕录制」+「辅助功能」。

-- ===== 配置 =====
local ATTACK_TOGGLE_KEY = "-"       -- standAttack 的开关
local TOGGLE_KEY = "="              -- 本脚本开关
local THRESHOLD = 0.75              -- 匹配阈值，误触发调高，漏检调低
local CHECK_INTERVAL = 0.3          -- 检测间隔（秒）
local RESUME_AFTER_SEC = 15         -- 暂停后固定等多少秒再恢复（技能持续 10 秒内）
local DRY_RUN = false               -- true 只提示不按键，先验证识别；确认后改 false
local PROJECT_DIR = os.getenv("HOME") .. "/github/mapleLuna"
local MATCHER = PROJECT_DIR .. "/archer/guard/ocr_guard"
local PYTHON = MATCHER
local shotToggle = false

-- ===== 状态 =====
local running = false
local attackOn = false              -- 本脚本认为攻击是否开着
local busy = false
local checkTimer = nil
local clearCount = 0



-- ===== 按键辅助 =====
local function tapKey(key)
    if DRY_RUN then
        print("guard-stop: dry-run, would press " .. key)
        return
    end
    hs.eventtap.event.newKeyEvent({}, key, true):post()
    hs.timer.usleep(30000)
    hs.eventtap.event.newKeyEvent({}, key, false):post()
end

local function setAttack(on, reason)
    if attackOn == on then return end
    attackOn = on
    tapKey(ATTACK_TOGGLE_KEY)
    print(string.format("guard-stop: attack %s (%s)", on and "started" or "paused", reason))
    hs.alert.show(on and "攻击已恢复" or "攻击已暂停", 1)
end

-- ===== 检测 =====
local function checkGuard()
    if busy then return end
    busy = true

    local img = hs.screen.mainScreen():snapshot()
    if not img then
        busy = false
        return
    end
    local size = img:size()
    if size.w > 1280 then
        img = img:setSize({ w = 1280, h = math.floor(size.h * 1280 / size.w) })
    end
    shotToggle = not shotToggle
    local shotPath = PROJECT_DIR .. (shotToggle and "/temp/guard-shot-a.png" or "/temp/guard-shot-b.png")
    os.remove(shotPath)
    img:saveToFile(shotPath)

    hs.task.new(PYTHON, function(code, stdout, stderr)
        if not running then busy = false return end
        local score = tonumber(stdout) or 0
        if score < THRESHOLD then
            -- OCR 没抓到时用模板匹配兜底（全屏 GUARD 较小 OCR 读不出）
            local py = os.getenv("HOME") .. "/Library/Application Support/GuardDetector/venv/bin/python"
            hs.task.new(py, function(c2, out2, err2)
                busy = false
                if not running then return end
                local s2 = tonumber(out2) or 0
                if s2 >= 0.62 then score = 1.0 end
                handleScore(score, code, stderr)
            end, { PROJECT_DIR .. "/archer/guard/match_one.py", shotPath }):start()
            return
        end
        busy = false
        handleScore(score, code, stderr)
    end, { shotPath }):start()
end

function handleScore(score, code, stderr)
        print(string.format("guard-stop: score=%.3f attackOn=%s code=%s stderr=%s", score, tostring(attackOn), tostring(code), tostring(stderr)))

        if score >= THRESHOLD and attackOn then
            setAttack(false, string.format("GUARD score=%.3f", score))
            hs.timer.doAfter(RESUME_AFTER_SEC, function()
                if running and not attackOn then
                    setAttack(true, "15s resume")
                end
            end)
        end
end

-- ===== 启动 / 停止 =====
local function start()
    if running then return end
    print("guard-stop started" .. (DRY_RUN and " (dry-run)" or ""))
    running = true
    clearCount = 0
    setAttack(true, "guard-stop start")   -- 先触发攻击脚本
    checkTimer = hs.timer.doEvery(CHECK_INTERVAL, checkGuard)
    hs.alert.show("监测已开启，攻击已启动" .. (DRY_RUN and "（dry-run）" or ""), 1)
end

local function stop()
    print("guard-stop end")
    running = false
    if checkTimer then
        checkTimer:stop()
        checkTimer = nil
    end
    setAttack(false, "guard-stop stop")   -- 停监测时也停攻击
    hs.alert.show("监测已停止，攻击已停", 1)
end

hs.hotkey.bind({}, TOGGLE_KEY, function()
    if running then stop() else start() end
end)

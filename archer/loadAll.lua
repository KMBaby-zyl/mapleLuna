-- archer 脚本统一加载入口
-- ~/.hammerspoon/init.lua 里只需一行：
--   dofile(os.getenv("HOME") .. "/github/mapleLuna/archer/loadAll.lua")

local ARCHER_DIR = os.getenv("HOME") .. "/github/mapleLuna/archer"

dofile(ARCHER_DIR .. "/standAttack.lua")  -- "-" 开关站桩攻击
dofile(ARCHER_DIR .. "/guardStop.lua")    -- "=" 开关 GUARD 监测（自动触发/暂停攻击）

hs.alert.show("archer 脚本已加载", 1)

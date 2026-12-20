-- 弓箭手：加载站桩攻击 + GUARD 监测
local dir = os.getenv("HOME") .. "/github/mapleLuna"
dofile(dir .. "/archer/standAttack.lua")
dofile(dir .. "/guard/guardStop.lua")
hs.alert.show("archer 脚本已加载", 1)

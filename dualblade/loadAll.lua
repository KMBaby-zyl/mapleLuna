-- 双刀：加载输出循环 + GUARD 监测
local dir = os.getenv("HOME") .. "/github/mapleLuna"
dofile(dir .. "/dualblade/qrfLoop.lua")
dofile(dir .. "/guard/guardStop.lua")
hs.alert.show("dualblade 脚本已加载", 1)

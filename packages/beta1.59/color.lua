RASPUIShared={enabled=function()return true end,db={}}
RAID_CLASS_COLORS={ROGUE={r=1,g=.96,b=.41},MAGE={r=.25,g=.78,b=.92}}
function UnitClass(u) if u=="player" then return "Rogue","ROGUE" elseif u=="party1" then return "Mage","MAGE" end end
dofile("RASPUI_Wintersaber/Config.lua")
local name=RASPUIShared.tigerGang.className
assert(name("player","Javi")=="|cfffff569Javi|r")
assert(name("party1","Mew")=="|cff40c7ebMew|r")
assert(name("party3","Otra")=="Otra")
print("class colors OK")

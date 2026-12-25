local spec=1
UnitClass=function() return "Rogue","ROGUE" end
GetSpecialization=function()return spec end
C_Timer={After=function(_,fn)fn()end}
SlashCmdList={}
local events={}
local R={catalog={{id=1},{id=2},{id=3}},personalList={{id=11},{id=12},{id=13}},db={},personalCfg={}}
R.change=function() end
RASPUIShared={enabled=function()return true end,legacy={},Debuffs=R,cfg={},tools={on=function(e,fn)events[e]=fn end}}
dofile("RASPUI_Debuffs/Order.lua")
events.PLAYER_LOGIN()
assert(R.reorderAura(1,3,1) and R.catalog[1].id==3)
assert(R.reorderAura(2,11,13) and R.personalList[3].id==11)
spec=2 events.ACTIVE_TALENT_GROUP_CHANGED() assert(R.catalog[1].id==1)
spec=1 events.ACTIVE_TALENT_GROUP_CHANGED() assert(R.catalog[1].id==3)
R.restoreOrder(1) assert(R.catalog[1].id==1)
local marks={1,2,3,4,5,6,7,8,9,10,11}
assert(R.moveOrder(marks,11,1)) assert(marks[1]==11 and marks[2]==1 and #marks==11)

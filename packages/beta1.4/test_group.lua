local group,raid,leader,instance,combat,map=true,false,true,false,false,83
local method,changes,notices,timers,refuse=3,0,{}, {},false
RASPUIShared={enabled=function()return true end,db={}}
C_Map={GetBestMapForUnit=function(u)assert(u=="player") return map end}
Enum={LootMethod={Freeforall=0}}
IsInGroup=function()return group end
IsInRaid=function()return raid end
UnitIsGroupLeader=function(u)assert(u=="player")return leader end
IsInInstance=function()return instance end
InCombatLockdown=function()return combat end
C_PartyInfo={GetLootMethod=function()return method end,SetLootMethod=function(v)
 assert(v==0); changes=changes+1
 if refuse then return false end
 method=v return true
end}
C_Timer={After=function(t,f)timers[#timers+1]=f end}
local fire
CreateFrame=function()return {RegisterEvent=function()end,SetScript=function(_,_,f)fire=f end}end
local function flush()
 while #timers>0 do local t=table.remove(timers,1);t() end
end
local function event(e)fire(nil,e or "GROUP_ROSTER_UPDATE");flush()end
dofile("RASPUI_Wintersaber/Config.lua")
local T=RASPUIShared.tigerGang
local cfg=T.cfg
T.say=function(s)notices[#notices+1]=s end
dofile("RASPUI_Wintersaber/Group.lua")
assert(cfg.autoFFA and cfg.onlyWinter and cfg.ffaNotice)
event();assert(changes==1 and method==0 and #notices==1)
event();method=3;event();assert(changes==1) -- do not override manual change
group=false;event("GROUP_LEFT");group=true;map=1;event("GROUP_JOINED");assert(changes==1)
map=83;leader=false;event();assert(changes==1)
leader=true;raid=true;event();assert(changes==1)
raid=false;instance=true;event();assert(changes==1)
instance=false;combat=true;event();assert(changes==1)
combat=false;event("PLAYER_REGEN_ENABLED");assert(changes==2 and #notices==2)
cfg.autoFFA=false;method=3;T.reevaluate();flush();assert(changes==2)
cfg.autoFFA=true;cfg.onlyWinter=false;cfg.ffaNotice=false;map=1;T.reevaluate();flush();assert(changes==3 and #notices==2)
cfg.ffaNotice=true;method=3;refuse=true;T.reevaluate();flush();assert(changes==4 and #notices==3)
event();assert(changes==4)
refuse=false;C_PartyInfo=nil;GetLootMethod=function()return method==0 and "freeforall" or "group" end
SetLootMethod=function(v)assert(v=="freeforall");changes=changes+1;method=0 end
T.reevaluate();flush();assert(changes==5 and #notices==4)
cfg.positionX=200;cfg.ekoDuration=7
dofile("RASPUI_Wintersaber/Config.lua")
assert(RASPUIShared.tigerGang.cfg.positionX==200 and RASPUIShared.tigerGang.cfg.ekoDuration==7)
print("PASS group: modern/legacy, leader, zone, raid, instance, combat, disabled, no repeated changes, refusal, persistence")

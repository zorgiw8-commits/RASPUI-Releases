local frames={}
function CreateFrame()
 local f=setmetatable({},{__index=function()return function()end end})
 function f:SetScript(k,v)self[k]=v end
 function f:CreateTexture()return self end
 function f:CreateFontString()return self end
 function f:Show()self.visible=true end
 function f:Hide()self.visible=false end
 function f:SetText(s)self.text=s end
 function f:SetRotation(a)self.angle=a end
 table.insert(frames,f)
 return f
end
local sent={}
C_ChatInfo={RegisterAddonMessagePrefix=function(p)assert(p=="FWEko1")end,SendAddonMessage=function(p,s,c)assert(p=="FWEko1" and c=="PARTY")table.insert(sent,s) end}
local T={cfg={ekoArrow=true}}
RASPUIShared={tigerGang=T}
local x,t=.5,1000
function GetTime()return t end
GetServerTime=GetTime
function IsInGroup()return true end
function IsInRaid()return false end
function GetNumSubgroupMembers()return 1 end
function UnitFullName()return "Raspu","Sitoh","Realm" end
function GetUnitName()return "Raspu Sitoh-Realm" end
function GetPlayerFacing()return 0 end
function CreateVector2D(a,b)return {x=a,y=b}end
C_Map={GetBestMapForUnit=function()return 1452 end,GetPlayerMapPosition=function()return CreateVector2D(x,.5)end,GetWorldPosFromMapPos=function(m,p)return 1,CreateVector2D(-1000*p.y,-1000*p.x)end}
function GetNumLootItems()return 1 end
function GetLootSlotLink()return "|Hitem:12431:0" end
function GetLootSourceInfo()return "Creature-0-1-2-3-4-AC",1 end
dofile("RASPUI_Wintersaber/EkoArrow.lua")
local e,f=frames[1],frames[2]
local function event(...) e:OnEvent(...)end
event("LOOT_READY") x=.6 event("LOOT_OPENED") event("LOOT_CLOSED") T.reportEko() T.reportEko()
assert(#sent==1 and sent[1]=="D|1000|1452|500000|500000|Creature-0-1-2-3-4-AC")
event("PLAYER_ENTERING_WORLD")
local function rx(msg,who) event("CHAT_MSG_ADDON","FWEko1",msg,"PARTY",who or "RaspuSitoh-Realm")f:OnUpdate(.2)end
rx(sent[1],"Otro") assert(not f.visible)
rx("D|700|1452|500000|500000|U-700-1") assert(not f.visible)
rx(sent[1]) assert(f.text:match("100 yd") and math.abs(f.angle-math.pi/2)<.01)
rx("D|1000|1452|560000|500000|U-1000-1") assert(f.text:match("40 yd"))
assert(f.text:find("+1",1,true))
x=.56 f:OnUpdate(.2) assert(f.text:match("60 yd"))
x=.501 f:OnUpdate(.2) assert(not f.visible)
rx(sent[1]) assert(not f.visible)
rx("D|1000|1452|600000|500000|U-1000-2") assert(f.visible)
t=1121 f:OnUpdate(.2) assert(not f.visible)
print("passed")

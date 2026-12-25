local now,group,raid,complete,active=0,true,false,false,true
local frames,chat,sounds={}, {}, 0
local proto={}
function proto:SetScript(k,v)self[k]=v end
function proto:SetSize(w,h)self.w,self.h=w,h end
function proto:CreateTexture()return setmetatable({},{__index=proto})end
function proto:CreateFontString()return setmetatable({},{__index=proto})end
function proto:SetPoint(...)self.point={...}end
function proto:SetText(s)self.text=s end
function proto:SetTexCoord(a,b,c,d)assert(a==.08 and b==.92 and c==a and d==b)end
function proto:SetAlpha(a)self.alpha=a end
function proto:Show()self.visible=true end
function proto:Hide()self.visible=false end
setmetatable(proto,{__index=function()return function()end end})
CreateFrame=function()local f=setmetatable({},{__index=proto});frames[#frames+1]=f;return f end
RASPUIShared={enabled=function()return true end,db={},bold="Oswald"}
UIParent={}
C_QuestLog={IsOnQuest=function()return active end,IsComplete=function()return complete end}
GetTime=function()return now end
IsInGroup=function()return group end
IsInRaid=function()return raid end
PlaySound=function()sounds=sounds+1 end
SendChatMessage=function(s,c)assert(c=="PARTY");chat[#chat+1]=s end
UnitGUID=function(u)return u end
UnitName=function(u)return u end
GetUnitName=UnitName
dofile("RASPUI_Wintersaber/Config.lua")
dofile("RASPUI_Wintersaber/Ready.lua")
dofile("RASPUI_Wintersaber/Echo.lua")
local T=RASPUIShared.tigerGang
local cfg=T.cfg
local ready,events,eko=frames[1],frames[2],frames[3]
local function quest(e,id)events:OnEvent(e,id)end
local function loot(n,u,id)eko:OnEvent("CHAT_MSG_LOOT","|Hitem:"..id..":",u,nil,nil,nil,nil,nil,nil,nil,nil,n,u)end
quest("PLAYER_ENTERING_WORLD");complete=true;quest("QUEST_WATCH_UPDATE",5201)
assert(ready.visible and chat[1]=="Ready" and sounds==1)
now=2.21;ready:OnUpdate();assert(not ready.visible)
quest("QUEST_LOG_UPDATE");assert(#chat==1 and sounds==1)
cfg.readyScreen=false;cfg.readyChat=false;cfg.readySound=false
quest("QUEST_TURNED_IN",5201);complete=false;quest("QUEST_ACCEPTED",5201);complete=true;quest("QUEST_WATCH_UPDATE",5201)
assert(not ready.visible and #chat==1 and sounds==1)
cfg.readyDuration=4;cfg.positionX=100;cfg.positionY=-20
T.testReady();assert(ready.visible and #chat==1 and sounds==1 and ready.point[4]==100 and ready.point[5]==-20)
now=6.5;ready:OnUpdate();assert(not ready.visible)
cfg.iconSize=88;cfg.ekoDuration=5
loot(1,"player",12431);loot(1,"player",12431)
assert(eko.visible and eko.h==141 and eko.point[4]==100 and eko.point[5]==50 and chat[2]=="EKO" and sounds==2)
loot(2,"party1",12431);assert(#chat==2 and sounds==3)
loot(3,"player",124310);assert(sounds==3)
now=12.1;eko:OnUpdate();assert(not eko.visible)
cfg.ekoScreen=false;cfg.ekoChat=false;cfg.ekoSound=false
loot(4,"player",12431);assert(not eko.visible and #chat==2 and sounds==3)
group=false;T.testEko();assert(eko.visible and #chat==2 and sounds==3)
print("PASS notices: Ready and EKO, duplicate suppression, duration, position, size, toggles, previews without chat")

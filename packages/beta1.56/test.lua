do
local now,x,n=100,.5,2
local function noop()end
local frames={}
local last
function CreateFrame()
 local f=setmetatable({},{__index=function()return noop end})
 function f:SetScript(k,v)self[k]=v end
 function f:CreateTexture()return self end
 function f:CreateFontString()return self end
 function f:SetText(s)last=s end
 function f:GetStringHeight()return 40 end
 frames[#frames+1]=f
 return f
end
function GetTime()return now end
GetServerTime=GetTime
function IsInGroup()return true end
function IsInRaid()return false end
function GetNumSubgroupMembers()return 3 end
function UnitFullName(u)return u,"" end
function UnitName(u)return u end
UnitGUID=UnitName
function UnitIsConnected(u)return u~='party3' end
C_QuestLog={IsUnitOnQuest=function(u)return u~='party2' end}
C_Timer={NewTicker=noop,After=noop}
C_Map={GetBestMapForUnit=function()return 1452 end,GetMapInfo=function()return {name='Winterspring'} end,GetPlayerMapPosition=function()return {x=x,y=.38} end}
Enum={TooltipDataLineType={QuestPlayer=1,QuestObjective=2}}
C_TooltipInfo={GetQuestPartyProgress=function(q)
 if q==5981 then return {lines={{type=1,guid="player",leftText="Javi"},{type=2,numRequired=4,numFulfilled=3,leftText="Frostmaul Giant"},{type=2,numRequired=4,numFulfilled=1,leftText="Frostmaul Preserver"}}} end
 local lines={}
 for _,u in ipairs({'player','party1'}) do
  lines[#lines+1]={type=1,guid=u,leftText=u}
  for _,o in ipairs({'Shaman','Ursa'}) do
   lines[#lines+1]={type=2,numRequired=5,numFulfilled=n,leftText='Winterfall '..o}
  end
 end
 return {lines=lines}
end}
local messages={}
C_ChatInfo={SendChatMessage=function(s,c)assert(c=='PARTY')messages[#messages+1]=s end}
local T={cfg={partyProgress=true,announceVillage=true,announceDone=true,villageMessage="v",doneMessage="d"},inWinter=function()return true end,say=print}
RASPUIShared={tigerGang=T}
dofile('RASPUI_Wintersaber/Progress.lua')
local function tick(i)now=now+i T.refreshProgress()assert(not T.progressError,tostring(T.progressError))end
tick(0)
assert(last:find("Giant 3/4") and last:find("Preserver 1/4"))
assert(last:find('2/5') and last:find('Desconectado') and last:find('Sin misión'),last)
tick(6) x=.68 tick(1) tick(4) assert(messages[1]=='v')
n=nil tick(5) tick(5) assert(#messages==1)
n=5 tick(1) tick(3) tick(45) assert(messages[2]=='d' and #messages==2)
assert(last:find('Todos listos'))
frames[2]:OnEvent('PLAYER_ENTERING_WORLD') tick(1) tick(5) assert(#messages==2)
T.inWinter=function()return false end
local k=#frames
dofile('RASPUI_Wintersaber/Reputation.lua')
local f=frames[k+1]
for _,s in ipairs({105,110,95})do
 f:OnEvent('QUEST_ACCEPTED',1,5201) now=now+s f:OnEvent('QUEST_TURNED_IN',5201)
 assert(RASPUITigerQuestStarts.best==math.min(s,105))
end
print('OK')
end
do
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
end
do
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
local pending
C_Timer={After=function(_,cb)pending=cb end}
function UnitGUID(u)return u end
function UnitName(u)return u end
local px=.5
C_Map.GetPlayerMapPosition=function(_,u)return CreateVector2D(u=="party1" and px or x,.5)end
local hits=0
local function chat() T.ekoPartyIcon("party1",function()hits=hits+1 end)end
local function sync(m)event("CHAT_MSG_ADDON","FWEko1",m,"PARTY","RaspuSitoh-Realm")end
sync(sent[1]) chat() assert(hits==0)
chat() sync((sent[1]:gsub("AC$","BC"))) pending() assert(hits==1)
px=.503 chat() pending() assert(hits==1)
px=.506 chat() pending() assert(hits==2)
sync((sent[1]:gsub("AC$","AC"))) chat() assert(hits==2)
sync("D|1000|1452|504000|500000|U-1000-1") chat() assert(hits==2)
sync("D|1000|1452|512000|500000|U-1000-2") chat() assert(hits==3)
t=1121 px=.5 chat() pending() assert(hits==4)
T.cfg.ekoScreen=true T.cfg.iconSize=72 T.cfg.ekoDuration=3
T.place=function()end
RASPUIShared.enabled=function()return true end
dofile('RASPUI_Wintersaber/Echo.lua')
local icon=frames[3]
local shows=0
function icon:Show()shows=shows+1 end
local function lootMsg(u,n)icon:OnEvent('CHAT_MSG_LOOT','|Hitem:12431:0|h[Eko]|h|r',u,nil,nil,nil,nil,nil,nil,nil,nil,n,u)end
event('LOOT_READY') event('LOOT_CLOSED') lootMsg("player",1) assert(shows==1)
px=x lootMsg('party1',2) pending() assert(shows==1)
px=x+.015 lootMsg('party1',3) pending() assert(shows==2)
print('icon tests OK')
end
do
local frames={}
function CreateFrame()
 local f=setmetatable({},{__index=function()return function()end end})
 function f:CreateFontString()return self end
 function f:SetScript(k,v)self[k]=v end
 frames[#frames+1]=f
 return f
end
RASPUIShared={enabled=function()return true end,tigerGang={place=function()end,cfg={readyChat=true}}}
local done,chat={},{}
C_QuestLog={IsOnQuest=function()return true end,IsComplete=function(id)return done[id] or false end}
function IsInGroup()return true end
function IsInRaid()return false end
function SendChatMessage(m)chat[#chat+1]=m end
dofile('RASPUI_Wintersaber/Ready.lua')
local function tick()frames[2]:OnEvent("QUEST_LOG_UPDATE")end
tick() done[5981]=true tick() tick() done[5201]=true tick() tick()
assert(#chat==2 and chat[1]=="Ready - Rampaging Giants" and chat[2]=="Ready")
print("Ready OK")
end
do
C_QuestLog=nil
local now,shift,trainer,available,chosen,accepted,rewards,active,timers
local f={}
RASPUIShared={enabled=function()return true end,tigerGang={}}
function CreateFrame()return f end
function f:RegisterEvent()end
function f:SetScript(_,cb) self.event=cb end
local function emit(e,id)f:event(e,id)end
function GetTime()return now end
function IsShiftKeyDown()return shift end
function UnitGUID(u) if trainer then return "Creature-0-1-2-3-10618-ABC" end end
function GetQuestID() return active end
function GetNumQuestChoices()return 0 end
function IsQuestCompletable()return true end
function CompleteQuest()emit("QUEST_COMPLETE")end
function GetQuestReward()rewards=rewards+1 emit("QUEST_TURNED_IN",active)end
function AcceptQuest()accepted=accepted+1 emit("QUEST_ACCEPTED",active)end
C_Timer={After=function(t,cb)timers[#timers+1]={t,cb}end}
C_GossipInfo={
 GetActiveQuests=function()return {{questID=active,isComplete=true}}end,
 SelectActiveQuest=function(id)assert(id==active)emit("QUEST_PROGRESS")end,
 GetAvailableQuests=function()return available and {{questID=4970},{questID=active}} or {} end,
 SelectAvailableQuest=function(id)chosen=id emit("QUEST_DETAIL")end}
dofile("RASPUI_Wintersaber/Main.lua")
for _,id in ipairs({5201,5981})do
 for _,mode in ipairs({"delay","closed","shift","detail","greeting","normal"})do
  now,shift,trainer,available,chosen,accepted,rewards,active,timers=0,false,true,false,nil,0,0,id,{}
  QuestFrameDetailPanel=nil
  emit("PLAYER_ENTERING_WORLD")
  emit("GOSSIP_SHOW")
  assert(rewards==1 and not chosen)
  if mode=="closed" then trainer=false elseif mode=="shift" then shift=true
  elseif mode=="detail" then QuestFrameDetailPanel={IsVisible=function()return true end}
  elseif mode=="greeting" then
   GetNumAvailableQuests=function()return 2 end
   GetAvailableQuestInfo=function(i)return false,0,true,false,i==1 and 4970 or id end
   SelectAvailableQuest=function(i)assert(i==2) emit("QUEST_DETAIL")end
   emit("QUEST_GREETING")
  end
  for _,v in ipairs(timers)do now=v[1] available=mode~="delay" or now>.3 v[2]()end
  assert(accepted==((mode=="closed" or mode=="shift") and 0 or 1),mode)
  assert(not chosen or chosen==id)
 end
end
print("Rivern OK")
end

local now,shift,trainer,available,chosen,accepted,rewards,active,timers
local f={}
RASPUIShared={enabled=function()return true end,tigerGang={}}
function CreateFrame()return f end
function f:RegisterEvent()end
function f:SetScript(_,cb) self.event=cb end
local function emit(e,id)f:event(e,id)end
function GetTime()return now end
function IsShiftKeyDown()return shift end
function UnitGUID(u) if trainer or u=="target" then return "Creature-0-1-2-3-10618-ABC" end end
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


SlashCmdList={} UISpecialFrames={}
local copied
local function obj()
 local o=setmetatable({},{__index=function()return function()end end})
 function o:SetText(s)copied=s end
 function o:CreateFontString()return obj()end
 return o
end
local old=CreateFrame
local count=0
CreateFrame=function() count=count+1 if count==1 then return obj() end return old() end
dofile("RASPUI_Wintersaber/Main.lua")
now,shift,trainer,available,chosen,accepted,rewards,active,timers=0,false,true,false,nil,0,0,5201,{}
emit("GOSSIP_SHOW")
trainer=false
RASPUIShared.tigerGang.rivernTrace("GOSSIP_CLOSED")
table.sort(timers,function(a,b)return a[1]<b[1]end)
for _,timer in ipairs(timers) do now=timer[1] timer[2]()end
trainer=true available=true now=8
C_GossipInfo.GetActiveQuests=function()return {}end
C_GossipInfo.GetAvailableQuests=function()return {{questID=5201}}end
emit("GOSSIP_SHOW")
CreateFrame=obj
SlashCmdList.RASPUITIGERTRACE()
assert(copied:find("NO_NPC 5201 %-%-T") and copied:find("GOSSIP_CLOSED") and copied:find("QUEST_ACCEPTED"))
print("diagnostic OK",#copied)

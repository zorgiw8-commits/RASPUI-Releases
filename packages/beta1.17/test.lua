for file in io.lines("RASPUI_Wintersaber.toc") do if file:match("lua$") then assert(loadfile(file)) end end
local here,t,afk,rep=true,0,false,2900
RASPUIShared={tigerGang={cfg={},inWinter=function() return here end}}
function GetTime() return t end
function UnitIsAFK() return afk end
function GetFactionInfoByID() return "","",4,0,3000,rep end
local labels={}
local obj=setmetatable({},{__index=function() return function() end end})
function CreateFrame() return obj end
function obj:CreateTexture() return obj end
function obj:CreateFontString() local i=#labels+1;labels[i]="";return setmetatable({SetText=function(_,s) labels[i]=s end},getmetatable(obj)) end
function obj:SetScript(k,v) if k=="OnEvent" then run=v end end
function obj:Hide() visible=false end
function obj:Show() visible=true end
dofile("Reputation.lua")
run(nil,"PLAYER_ENTERING_WORLD")
assert(labels[2]=="")
t=60;afk=true;run(nil,"PLAYER_FLAGS_CHANGED")
t=120;afk=false;run(nil,"PLAYER_FLAGS_CHANGED")
rep=2950;run(nil,"UPDATE_FACTION");run(nil,"QUEST_TURNED_IN",4970)
print(table.concat(labels," | "))
assert(labels[2]:find("13 h 01") and labels[3]:find("~1 "))
t=180;run(nil,"QUEST_TURNED_IN",5201)
C_Reputation={GetFactionDataByID=function() return {reaction=5,currentReactionThreshold=3000,nextReactionThreshold=9000,currentStanding=3100} end}
run(nil,"UPDATE_FACTION");print(table.concat(labels," | "))
assert(labels[3]:find("~59 "))
C_Reputation.GetFactionDataByID=function() return {reaction=8} end
run(nil,"UPDATE_FACTION");assert(labels[2]=="" and labels[3]=="")
here=false;run(nil,"ZONE_CHANGED_NEW_AREA");assert(not visible)
print("OK")
GetServerTime=GetTime
local log={}
RASPUIShared.tigerGang.say=function(s) table.insert(log,s) end
here=true
run(nil,"QUEST_ACCEPTED",1,4970)
t=199;run(nil,"QUEST_ACCEPTED",5201)
t=245;run(nil,"QUEST_TURNED_IN",4970)
assert(labels[4]=="Frostsaber Provisions  ·  01:05")
t=250;run(nil,"QUEST_ACCEPTED",4970)
t=289;run(nil,"QUEST_TURNED_IN",5201)
assert(labels[4]=="Winterfall Intrusion  ·  01:30")
t=3911;run(nil,"QUEST_TURNED_IN",4970)
assert(labels[4]:find("1:01:01") and #log==3)
print(table.concat(log," / "))
local T=RASPUIShared.tigerGang
function obj:SetPoint(...) if select(3,...)=="TOP" then point={...} end end
T.cfg.repEnabled=false;T.refreshRep();assert(not visible)
T.cfg.repEnabled=true;T.resetRep();assert(visible and point[1]=="TOP")

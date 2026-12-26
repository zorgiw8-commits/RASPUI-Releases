local now,rep,win,honor,zone=1000,3000,nil,500,true
local handlers,labels={},{}
local o=setmetatable({},{__index=function() return function()end end})
function o:SetScript(k,v)handlers[k]=v end
function o:CreateTexture()return o end
function o:SetText(s)labels[s]=true end
function CreateFrame()return o end
RASPUIShared={enabled=function()return true end,widgets={text=function()return o end,rect=function()end}}
function GetInstanceInfo()return "Alterac Valley",zone and "pvp" or "none",nil,nil,nil,nil,nil,30 end
function UnitFactionGroup()return "Alliance" end
function UnitGUID()return "player" end
function GetTime()return now end
time=GetTime
function GetBattlefieldWinner()return win end
function GetHonorCurrency()return honor end
C_PvP={GetScoreInfoByPlayerGuid=function()return {damageDone=65000,killingBlows=4}end}
C_Reputation={GetFactionDataByID=function(id)assert(id==730)return {reaction=5,currentReactionThreshold=3000,currentStanding=rep}end}
local file="RASPUI_Alterac/Alterac.lua"
RASPUIShared.enabled=function()return false end
dofile(file)
assert(not handlers.OnEvent)
RASPUIShared.enabled=function()return true end
RASPUIAlteracDB={games={},x=42}
dofile(file)
local function ev(k,v)handlers.OnEvent(nil,k,v)end
ev("PLAYER_LOGIN");ev("PLAYER_ENTERING_WORLD")
now=1600;rep=3300;honor=700
ev("PLAYER_ENTERING_WORLD")
win=1;ev("UPDATE_BATTLEFIELD_SCORE");ev("PVP_MATCH_COMPLETE",1)
assert(RASPUIAlteracHistory.x==42 and not RASPUIAlteracDB)
local games=RASPUIAlteracHistory.games
assert(#games==1 and games[1].duration==600 and games[1].rep==300 and games[1].honor==200 and games[1].result==1 and games[1].k==4 and games[1].d==65000)
assert(labels["1200"])
zone=false;ev("PLAYER_ENTERING_WORLD");win=nil;zone=true;ev("PLAYER_ENTERING_WORLD")
now=1900;ev("PVP_MATCH_COMPLETE",0)
assert(#games==2 and games[1].result==0)
zone=false;ev("PLAYER_ENTERING_WORLD");zone=true;ev("PLAYER_ENTERING_WORLD")
zone=false;ev("PLAYER_ENTERING_WORLD")
assert(#games==2)
print("PASS")

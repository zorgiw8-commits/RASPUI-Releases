RASPUIShared={enabled=function() return true end}
local on,complete,group,raid,n=true,true,true,false,0
C_QuestLog={IsOnQuest=function(i) assert(i==5201) return on end,IsComplete=function(i) assert(i==5201) return complete end}
function IsInGroup() return group end
function IsInRaid() return raid end
C_ChatInfo={SendChatMessage=function(s,c) assert(s=="Ready" and c=="PARTY") n=n+1 end}
local fire
RASPUIShared.bold="Oswald_700Bold.ttf"
local calls,shows,t,update=0,0,0
local view={}; UIParent={}
function GetTime() return t end
function PlaySound(id,chan) assert(id==8960 and chan=="Master") calls=calls+1 end
function view:SetScript(k,f) if k=="OnUpdate" then update=f else fire=function(...) f(nil,...) end end end
function view:Show() self.visible=true;shows=shows+1 end
function view:Hide() self.visible=false end
function view:SetAlpha(a) self.a=a end
function view:CreateFontString() return self end
function view:SetFont(f,h) assert(f==RASPUIShared.bold and h==48) end
function view:SetTextColor(r,g,b) assert(b==1 and b>g and g>r) end
function view:SetText(s) assert(s=="Ready") end
function view:SetPoint(p) assert(p=="CENTER") end
function CreateFrame() return setmetatable(view,{__index=function() return function()end end}) end
dofile("RASPUI_Wintersaber/Ready.lua")
fire("PLAYER_ENTERING_WORLD") assert(n==0)
for k=1,4 do
 fire("QUEST_TURNED_IN",5201)
 fire("QUEST_REMOVED",5201)
 complete=false
 group=k~=3 raid=k==4
 fire("QUEST_ACCEPTED",5201)
 fire("QUEST_WATCH_UPDATE",4970)
 assert(n==math.min(k-1,2))
 complete=true
 fire("QUEST_WATCH_UPDATE",5201)
 assert(n==math.min(k,2))
 fire("QUEST_LOG_UPDATE") fire("PLAYER_ENTERING_WORLD")
 assert(calls==k and shows==k and view.visible and view.a==1);t=t+2;update(view);assert(view.a==1);t=t+0.1;update(view);assert(math.abs(view.a-0.5)<0.001);t=t+0.11;update(view);assert(not view.visible)
 assert(n==math.min(k,2))
end
print("PASS")

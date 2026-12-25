local noop=function() end
local m={SetScript=function(s,k,f)s[k]=f end, Hide=function(s)s.visible=false end, Show=function(s)s.visible=true end,SetShown=function(s,v)s.visible=v end,IsShown=function(s)return s.visible end,GetWidth=function()return 800 end,GetEffectiveScale=function()return 1 end,GetStringWidth=function()return 150 end,RegisterForClicks=function(s,key)assert(key=="LeftButtonUp")end}
function CreateFrame(kind,name)
 local f=setmetatable({kind=kind},{__index=function(_,k)return m[k] or noop end})
 if name then _G[name]=f end
 return f
end
m.CreateTexture=CreateFrame;m.CreateFontString=CreateFrame
UIParent=CreateFrame()
local t,group,raid=100,true,false
function GetServerTime()return t end
GetTime=GetServerTime
function IsInGroup()return group end
function IsInRaid()return raid end
InCombatLockdown=noop;PlaySound=noop
local T,cb={},nil
RASPUIShared={enabled=function()return true end,cfg={layout={}},tigerGang=T,editTigerChief=function(f)cb=f return true end}
local log={}
function SendChatMessage(msg,ch)assert(ch=="PARTY");table.insert(log,msg)end
C_ChatInfo={SendChatMessage=SendChatMessage}
for f in io.popen("ls *.lua"):lines() do assert(loadfile(f)) end
dofile("Chief.lua")
local b=RASPUIChiefAlert
assert(b.kind=="Button")
local function click(key)b:OnClick(key or "LeftButton")end
RASPUITigerChiefEnd=255;T.chiefRefresh();click()
assert(log[1]=="High Chief Winterfall — Respawn in 2m 35s")
click("RightButton");group=false;click();group=true;raid=true;click();raid=false
T.moveChief(UIParent);click();cb();assert(#log==1)
C_ChatInfo=nil;t=254;click();assert(log[2]=="High Chief Winterfall — Respawn in 0m 01s")
T.testChief();click();assert(#log==2);T.resetChief()
t=255;click();t=256;click();RASPUITigerChiefEnd=nil;click();assert(#log==2)
print("PASS")

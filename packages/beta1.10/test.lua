for _,f in ipairs({"Chief","Main","Echo","Ready","Options","Config","Group"}) do assert(loadfile(f..".lua")) end
local now,sent,plays=1000,0,0
GetServerTime=function() return now end
GetTime=GetServerTime
function PlaySound() plays=plays+1 end
function IsInGroup() return true end
function IsInRaid() return false end
function RegisterAddonMessagePrefix() end
function SendAddonMessage() sent=sent+1 end
local events,buttons={},{}
local function noop() end
local m={SetScript=function(s,k,f)s[k]=f end,RegisterEvent=function(s,k)events[k]=s end,
SetText=function(s,t)s.txt=t;if s.kind=="Button" then buttons[t]=s end end,
GetWidth=function()return 500 end,GetStringWidth=function()return 100 end,
GetCenter=function(s) if s==UIParent then return 500,400 end return 570,300 end,
Hide=function(s)s.visible=false end, Show=function(s)s.visible=true end,
SetShown=function(s,v)s.visible=v end}
local frames={}
function CreateFrame(k)
local s=setmetatable({kind=k},{__index=function(_,k)return m[k] or noop end})
table.insert(frames,s)
return s
end
m.CreateTexture=CreateFrame;m.CreateFontString=CreateFrame
UIParent=CreateFrame()
RASPUIShared={enabled=function()return true end,widgets={text=noop}}
function UnitGUID()return "Creature-0-1-2-3-10738-ABC" end
local dead=true
function UnitIsDead()return dead end
function CombatLogGetCurrentEventInfo()return now,"UNIT_DIED",false,0,0,0,0,UnitGUID() end
dofile("Chief.lua")
RASPUIShared.chiefSettings(CreateFrame())
local function fire(k,...) events[k]:OnEvent(k,...) end
fire("PLAYER_ENTERING_WORLD")
assert(not RASPUITigerChiefEnd)
buttons["Mover barra"]:OnClick()
for _,s in ipairs(frames) do if rawget(s,"OnDragStop") then s:OnDragStop() end end
assert(RASPUITigerChiefOptions.x==70 and RASPUITigerChiefOptions.y==-100)
local function sync(t)fire("CHAT_MSG_ADDON","RaspuChief1",t,"PARTY")end
sync("1000");assert(not RASPUITigerChiefEnd)
buttons["Sincronizar con grupo y banda: No"]:OnClick()
sync("940"); assert(not RASPUITigerChiefEnd)
sync("997");assert(RASPUITigerChiefEnd==1330 and sent==0)
fire("COMBAT_LOG_EVENT_UNFILTERED");assert(RASPUITigerChiefEnd==1330)
now=1315;events.UNIT_HEALTH:OnUpdate(1)
now=1316;events.UNIT_HEALTH:OnUpdate(1);assert(plays==1)
now=1340;events.UNIT_HEALTH:OnUpdate(1);assert(not RASPUITigerChiefEnd)
dead=false;fire("UNIT_HEALTH","target");dead=true;fire("UNIT_HEALTH","target")
assert(sent==1 and RASPUITigerChiefEnd==1673)
buttons.Probar:OnClick();assert(plays==2 and RASPUITigerChiefEnd==1673)
now=1700;fire("COMBAT_LOG_EVENT_UNFILTERED");assert(sent==2 and RASPUITigerChiefEnd==2033)
print("passed")

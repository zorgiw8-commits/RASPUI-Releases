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
function CreateFrame(k,name)
local s=setmetatable({kind=k},{__index=function(_,k)return m[k] or noop end})
if type(name)=='string' then _G[name]=s end;table.insert(frames,s)
return s
end
m.CreateTexture=CreateFrame;m.CreateFontString=CreateFrame
UIParent=CreateFrame()
function InCombatLockdown() return false end
function IsShiftKeyDown() return false end
function GetCursorPosition() return 0,0 end
function m:GetWidth() return 1200 end
function m:GetHeight() return 800 end
function m:GetRight() return 700 end
function m:GetScale() return rawget(self,"scale") or 1 end
m.GetEffectiveScale=m.GetScale
function m:SetScale(z) self.scale=z end
function m:IsShown() return self.visible==true end
function m:HasFocus() return false end
function m:SetPoint(a,b,c,x,y) if a=="CENTER" and b==UIParent then self.x=x self.y=y end end
function m:GetCenter() return 600+(rawget(self,"x") or 0),400+(rawget(self,"y") or 0) end
function m:GetText() return self.txt end
local function obj() return CreateFrame("Frame") end
local function button(p,x,y,w,label,fn)
    local f=obj()
    f.caption=obj()
    f.OnClick=fn
    buttons[label]=f
    return f
end
local S={enabled=function()return true end,widgets={text=obj,rect=obj,button=button},cfg={layout={}},db={},windows={},field=obj}
RASPUIShared=S
function S.window(id) _G[id]=obj();return _G[id] end
assert(loadfile("../RASPUI/Edit.lua"))("RASPUI",S)
dofile("Config.lua")
dofile("Options.lua")
function UnitGUID()return "Creature-0-1-2-3-10738-ABC" end
local dead=true
function UnitIsDead()return dead end
function CombatLogGetCurrentEventInfo()return now,"UNIT_DIED",false,0,0,0,0,UnitGUID() end
dofile("Chief.lua")
S.tigerGang.open(false)
local function fire(k,...) events[k]:OnEvent(k,...) end
fire("PLAYER_ENTERING_WORLD")
assert(not RASPUITigerChiefEnd)
local panel=RASPUIWintersaberPanel
local function move()
    buttons.Mover:OnClick()
    assert(not panel:IsShown())
    for _,v in ipairs(frames) do
        if rawget(v,"OnKeyDown") then v:OnKeyDown("RIGHT"); return end
    end
    error("no grid")
end
move()
buttons.Cancelar:OnClick()
assert(panel:IsShown() and not S.cfg.layout.RASPUIChiefAlert)
move()
buttons["|cff57dbcbGuardar|r"]:OnClick()
assert(panel:IsShown() and S.cfg.layout.RASPUIChiefAlert.x==1)
move()
buttons.Cancelar:OnClick()
assert(S.cfg.layout.RASPUIChiefAlert.x==1)
local function sync(t)fire("CHAT_MSG_ADDON","RaspuChief1",t,"PARTY")end
sync("1000");assert(not RASPUITigerChiefEnd)
RASPUITigerChiefOptions.sync=true
sync("940"); assert(not RASPUITigerChiefEnd)
sync("997");assert(RASPUITigerChiefEnd==1330 and sent==0)
fire("COMBAT_LOG_EVENT_UNFILTERED");assert(RASPUITigerChiefEnd==1330)
now=1315;events.UNIT_HEALTH:OnUpdate(1)
now=1316;events.UNIT_HEALTH:OnUpdate(1);assert(plays==1)
now=1340;events.UNIT_HEALTH:OnUpdate(1);assert(not RASPUITigerChiefEnd)
dead=false;fire("UNIT_HEALTH","target");dead=true;fire("UNIT_HEALTH","target")
assert(sent==1 and RASPUITigerChiefEnd==1673)
buttons["Probar élite"]:OnClick();assert(plays==2 and RASPUITigerChiefEnd==1673)
now=1700;fire("COMBAT_LOG_EVENT_UNFILTERED");assert(sent==2 and RASPUITigerChiefEnd==2033)
print("passed")

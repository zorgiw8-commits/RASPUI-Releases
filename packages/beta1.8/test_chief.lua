for _,v in ipairs({"Config","Group","Options","Main","Ready","Echo","Chief"}) do assert(loadfile("RASPUI_Wintersaber/"..v..".lua")) end
RASPUIShared={enabled=function() return true end}
local frames,t,sounds={},100,0
local obj={}
function obj:SetScript(k,f) self[k]=f end
function obj:Show() self.visible=true end
function obj:Hide() self.visible=false end
function obj:IsShown() return self.visible end
function obj:CreateTexture() return self end
obj.CreateFontString=obj.CreateTexture
function obj:SetText(v) self.caption=v end
function CreateFrame()
 local f=setmetatable({},{__index=function(_,k) return obj[k] or function() end end})
 table.insert(frames,f);return f
end
local id,dead="Creature-0-1-2-3-10738-000"
function UnitGUID() return id end
function UnitIsDead() return dead end
function GetServerTime() return t end
function PlaySound() sounds=sounds+1 end
function CombatLogGetCurrentEventInfo() return t,"UNIT_DIED",false,"x","x",0,0,id end
dofile("RASPUI_Wintersaber/Chief.lua")
local function event(v) frames[1]:OnEvent(v,"target") end
local b=frames[2]
dead=true;event("PLAYER_ENTERING_WORLD");event("PLAYER_TARGET_CHANGED");assert(not b:IsShown())
dead=false; event("PLAYER_TARGET_CHANGED");dead=true;event("UNIT_HEALTH");assert(b.caption:find("5:33"))
t=102;event("COMBAT_LOG_EVENT_UNFILTERED");assert(RASPUITigerChiefEnd==433)
b:Hide();event("PLAYER_ENTERING_WORLD");assert(b.caption:find("5:31"))
for i=103,441 do t=i;b:OnUpdate(1); assert(sounds==(i>=418 and 1 or 0)) end
assert(not b:IsShown())
local old=id;id=old:gsub("10738","10739");event("COMBAT_LOG_EVENT_UNFILTERED");assert(not b:IsShown())
id=old;event("COMBAT_LOG_EVENT_UNFILTERED");assert(RASPUITigerChiefEnd==774)
print("passed")

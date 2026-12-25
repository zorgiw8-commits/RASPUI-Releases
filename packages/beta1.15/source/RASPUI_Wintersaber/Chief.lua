local LL=RASPUIShared.L or function(key) return key end
local S = RASPUIShared
if not S or not S.enabled("Wintersaber") then return end
local duration = 333
local defaults = {x=0,y=170,size=16,warning=15,sound=1,visible=true,sync=false,
    title="High Chief Winterfall",message="High Chief Winterfall · Ya podría salir"}
local function settings()
    if type(RASPUITigerChiefOptions)~="table" then RASPUITigerChiefOptions={} end
    local o=RASPUITigerChiefOptions
    for k,v in pairs(defaults) do
        if type(o[k])~=type(v) then o[k]=v end
    end
    return o
end
local sounds={LL("Banda"),LL("Comprobación"),LL("Clic"),LL("Silencio")}
local kits=SOUNDKIT or {}
local function play(o)
    local id=({kits.RAID_WARNING or 8959,kits.READY_CHECK or 8960,
        kits.IG_MAINMENU_OPTION_CHECKBOX_ON or 856})[o.sound]
    if id then PlaySound(id,"Master") end
end
local function secret(v) return issecretvalue and issecretvalue(v) end
local events=CreateFrame("Frame")
local function makeBar(name)
    local f=CreateFrame(name and "Button" or "Frame",name,UIParent)
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    local bg=f:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.035,0.045,0.06,0.87)
    f.line=f:CreateTexture(nil,"ARTWORK")
    f.line:SetPoint("BOTTOMLEFT")
    f.line:SetHeight(2)
    f.label=f:CreateFontString(nil,"OVERLAY","GameFontNormal")
    f.label:SetPoint("CENTER")
    f.label:SetWordWrap(false)
    f:Hide()
    return f
end
local bar,preview=makeBar("RASPUIChiefAlert"),makeBar()
local function position(f,o)
    f:ClearAllPoints()
    local v=S.cfg.layout.RASPUIChiefAlert
    f:SetScale(v and v.z or 1)
    local z=f:GetEffectiveScale()
    f:SetPoint("CENTER",UIParent,"CENTER",v and v.x/z or o.x,v and v.y/z or o.y)
    f.label:SetFont(S.bold or "Interface\\AddOns\\RASPUI\\Fonts\\Oswald_400Regular.ttf",o.size,"OUTLINE")
    f.label:SetWidth(0)
    f.label:SetText(o.title.."   ~0:00")
    local w=f.label:GetStringWidth()
    f.label:SetText((o.message=="High Chief Winterfall · Ya podría salir" and LL(o.message) or o.message))
    w=math.min(UIParent:GetWidth()-8,math.max(250,w+24,f.label:GetStringWidth()+24))
    f:SetSize(w,o.size+16)
    f.label:SetWidth(w-12)
end
local function draw(f,o,left)
    local r,g,b=0.34,0.86,0.8
    if left>0 and left<=o.warning then r,g,b=1,0.69,0.2 end
    f.line:SetColorTexture(r,g,b,1)
    f.line:SetWidth(f:GetWidth()*(left>0 and math.max(0.005,left/duration) or 1))
    f.label:SetTextColor(r,g,b)
    f.label:SetText(left>0 and o.title..("   ~%d:%02d"):format(math.floor(left/60),left%60) or (o.message=="High Chief Winterfall · Ya podría salir" and LL(o.message) or o.message))
end
local previous,warned
local function render()
    if not RASPUITigerChiefEnd then bar:Hide(); return end
    local left=RASPUITigerChiefEnd-GetServerTime()
    if previous==left then return end
    previous=left
    if left<=-8 then bar:Hide(); RASPUITigerChiefEnd=nil; return end
    local o=settings()
    draw(bar,o,left)
    bar:SetShown(o.visible and not preview:IsShown())
    if left>0 and left<=o.warning and not warned then warned=true; play(o) end
end
local elapsed=0
events:SetScript("OnUpdate",function(_,dt)
    if not RASPUITigerChiefEnd then return end
    elapsed=elapsed+dt
    if elapsed>=0.15 then elapsed=0; render() end
end)
local function refresh()
    position(bar,settings())
    previous=nil
    render()
end
local function start(deadline)
    RASPUITigerChiefEnd=deadline
    warned=deadline-GetServerTime()<settings().warning
    refresh()
end
local prefix="RaspuChief1"
local register=C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or RegisterAddonMessagePrefix
local send=C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage
local function channel()
    if IsInRaid() then return "RAID" end
    if IsInGroup() then return "PARTY" end
end
local editingChief=false
bar:RegisterForClicks("LeftButtonUp")
bar:SetScript("OnClick",function(self,button)
    if button~="LeftButton" or editingChief or preview:IsShown() or not self:IsShown() then return end
    local deadline=RASPUITigerChiefEnd
    if not deadline or channel()~="PARTY" then return end
    local left=deadline-GetServerTime()
    if left<=0 or left>duration then return end
    local chat=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
    if chat then
        chat(("High Chief Winterfall — Respawn in %dm %02ds"):format(math.floor(left/60),left%60),"PARTY")
    end
end)
local function death(remoteTime)
    local now=GetServerTime()
    if RASPUITigerChiefEnd and RASPUITigerChiefEnd>now then return end
    start((remoteTime or now)+duration)
    if not remoteTime and settings().sync and send and channel() then
        pcall(send,prefix,tostring(now),channel())
    end
end
local receiver=CreateFrame("Frame")
if register then
    pcall(register,prefix)
    receiver:RegisterEvent("CHAT_MSG_ADDON")
    receiver:SetScript("OnEvent",function(_,_,tag,msg,route)
        if secret(tag) or secret(msg) or secret(route) or tag~=prefix then return end
        if not settings().sync or not route or route~=channel() then return end
        local stamp=type(msg)=="string" and tonumber(msg:match("^%d+$"))
        local age=stamp and GetServerTime()-stamp
        if age and age>=0 and age<=15 then death(stamp) end
    end)
end
local function chief(guid)
    return not secret(guid) and type(guid) == "string" and
        guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-10738%-")
end

-- Only a living-to-dead transition counts. Selecting an old corpse is ignored.
local alive = {}
local function inspect(unit)
    if secret(unit) or not unit then return end
    if unit ~= "target" and unit ~= "focus" and unit ~= "mouseover"
        and not unit:match("^nameplate%d+$") then return end
    local guid = UnitGUID(unit)
    if not chief(guid) then return end
    local dead = UnitIsDead(unit)
    if secret(dead) then return end
    if dead then
        if alive[guid] then alive[guid] = nil; death() end
    else
        alive[guid] = true
    end
end
local units = {PLAYER_TARGET_CHANGED="target", PLAYER_FOCUS_CHANGED="focus",
    UPDATE_MOUSEOVER_UNIT="mouseover"}
events:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_ENTERING_WORLD" then
        local now, deadline = GetServerTime(), RASPUITigerChiefEnd
        if type(deadline) == "number" and deadline > now and deadline <= now + duration then
            if previous==nil then start(deadline) else refresh() end
        else
            bar:Hide()
            RASPUITigerChiefEnd = nil
        end
        alive = {}
        inspect("target")
        inspect("focus")
    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        local ok, _, kind, _, _, _, _, _, dest = pcall(CombatLogGetCurrentEventInfo)
        if ok and not secret(kind) and kind == "UNIT_DIED" and chief(dest) then
            alive[dest] = nil
            death()
        end
    else
        inspect(units[event] or unit)
    end
end)
for _, name in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_TARGET_CHANGED","PLAYER_FOCUS_CHANGED",
    "UPDATE_MOUSEOVER_UNIT","NAME_PLATE_UNIT_ADDED","UNIT_HEALTH","UNIT_FLAGS"}) do
    pcall(events.RegisterEvent, events, name)
end
if CombatLogGetCurrentEventInfo then
    pcall(events.RegisterEvent, events, "COMBAT_LOG_EVENT_UNFILTERED")
end

local T=S.tigerGang
T.chiefOptions=settings
T.chiefSounds=sounds
T.chiefPlay=play
T.chiefRefresh=refresh
function T.resetChief()
    local o=settings()
    for k,v in pairs(defaults) do o[k]=v end
    S.cfg.layout.RASPUIChiefAlert=nil
    preview:Hide()
    refresh()
end
local expires
preview:SetFrameStrata("FULLSCREEN_DIALOG")
preview:SetScript("OnUpdate",function()
    local left=expires-GetTime()
    if left<=0 then preview:Hide(); refresh(); return end
    local o=settings()
    draw(preview,o,left>2 and o.warning or 0)
end)
function T.testChief()
    local o=settings()
    play(o)
    position(preview,o)
    expires=GetTime()+4
    draw(preview,o,o.warning)
    bar:Hide()
    preview:Show()
end
function T.moveChief(panel)
    if InCombatLockdown() then T.say(LL("No se puede mover en combate.")); return end
    if not S.editTigerChief then T.say(LL("Actualiza también RASPUI a la beta 1.11 y recarga la interfaz.")); return end
    preview:Hide()
    refresh()
    local key="RASPUIChiefAlert"
    S.cfg.defaults=S.cfg.defaults or {}
    S.cfg.defaults[key]={x=0,y=math.floor(170*UIParent:GetEffectiveScale()+.5),z=1}
    panel:Hide()
    editingChief=true
    local function done()
        editingChief=false
        refresh()
        if not InCombatLockdown() then panel:Show() end
    end
    if not S.editTigerChief(done) then done() end
end

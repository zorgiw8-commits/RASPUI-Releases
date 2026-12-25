local S = RASPUIShared
if not S or not S.enabled("Wintersaber") then return end

local duration, warning = 333, 15
local events = CreateFrame("Frame")
local bar = CreateFrame("Frame", nil, UIParent)
bar:SetSize(250, 32)
bar:SetPoint("CENTER", UIParent, "CENTER", 0, 170)
bar:SetFrameStrata("HIGH")
local bg = bar:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(0.035, 0.045, 0.06, 0.87)
local line = bar:CreateTexture(nil, "ARTWORK")
line:SetPoint("BOTTOMLEFT")
line:SetHeight(2)
local label = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
label:SetPoint("CENTER")
if S.bold then label:SetFont(S.bold, 16, "OUTLINE") end
bar:Hide()

local previous, warned
local function render()
    local left = RASPUITigerChiefEnd - GetServerTime()
    if left == previous then return end
    previous = left
    if left <= -8 then
        bar:Hide()
        RASPUITigerChiefEnd = nil
        return
    end
    local urgent = left > 0 and left <= warning
    local r,g,b = 0.34,0.86,0.8
    if urgent then r,g,b = 1,0.69,0.2 end
    line:SetColorTexture(r,g,b,1)
    line:SetWidth(left > 0 and math.max(1,250*left/duration) or 250)
    label:SetTextColor(r,g,b)
    if left > 0 then
        label:SetText(("High Chief Winterfall   ~%d:%02d"):format(math.floor(left/60), left%60))
    else
        label:SetText("High Chief Winterfall · Ya podría salir")
    end
    if urgent and not warned then
        warned = true
        PlaySound(SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959, "Master")
    end
end
local elapsed = 0
bar:SetScript("OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed >= 0.15 then elapsed = 0; render() end
end)
local function start(deadline)
    RASPUITigerChiefEnd = deadline
    previous, warned = nil, deadline - GetServerTime() < warning
    bar:Show()
    render()
end
local function death()
    local now = GetServerTime()
    if RASPUITigerChiefEnd and RASPUITigerChiefEnd > now then return end
    start(now + duration)
end
local function secret(v) return issecretvalue and issecretvalue(v) end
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
            if not bar:IsShown() then start(deadline) end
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

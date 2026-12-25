local S = RASPUIShared
if not S or not S.enabled("Wintersaber") then return end
local T = S.tigerGang
if not T then return end
local cfg = T.cfg
local id, log = 5201, C_QuestLog
if not log or not log.IsComplete then return end
local function secret(v) return issecretvalue and issecretvalue(v) end
local function active()
    if log.IsOnQuest then return log.IsOnQuest(id) end
    if log.GetLogIndexForQuestID then return log.GetLogIndexForQuestID(id) end
end
local armed, done = false, false
local notice = CreateFrame("Frame", nil, UIParent)
notice:SetSize(360, 92)
T.place(notice,0)
notice:SetFrameStrata("FULLSCREEN_DIALOG")
notice:SetClampedToScreen(true)
notice:EnableMouse(false)
notice:Hide()
local label = notice:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
label:SetPoint("CENTER")
label:SetFont(S.bold, 48, "OUTLINE")
label:SetTextColor(0.20, 0.62, 1)
label:SetText("Ready")
local started, duration
notice:SetScript("OnUpdate", function(self)
    local elapsed = GetTime() - started
    if elapsed >= duration + 0.2 then
        self:Hide()
    elseif elapsed > duration then
        self:SetAlpha(1 - (elapsed - duration) / 0.2)
    end
end)
local function showReady(preview)
    if cfg.readyScreen or preview then
        T.place(notice,0)
        duration = cfg.readyDuration
        started = GetTime()
        notice:SetAlpha(1)
        notice:Show()
    end
    if cfg.readySound and PlaySound then
        pcall(PlaySound, (SOUNDKIT and SOUNDKIT.READY_CHECK) or 8960, "Master")
    end
end
T.testReady=function() showReady(true) end
local function check()
    local on = active()
    if secret(on) or not on or on == 0 then return end
    local complete = log.IsComplete(id)
    if secret(complete) then return end
    if not complete then
        if not done then armed = true end
        return
    end
    local announce = armed and not done
    armed, done = false, true
    if announce then showReady() end
    if announce and cfg.readyChat and IsInGroup() and not IsInRaid() then
        local send = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
        if send then send("Ready", "PARTY") end
    end
end
local f = CreateFrame("Frame")
for _,event in ipairs({"PLAYER_ENTERING_WORLD","QUEST_LOG_UPDATE","QUEST_WATCH_UPDATE","QUEST_ACCEPTED","QUEST_REMOVED","QUEST_TURNED_IN"}) do
    f:RegisterEvent(event)
end
f:SetScript("OnEvent",function(_,event,questID)
    if secret(questID) then return end
    if event == "QUEST_REMOVED" or event == "QUEST_TURNED_IN" then
        if questID == id then armed, done = false, false end
        return
    end
    if event == "QUEST_WATCH_UPDATE" and questID ~= id then return end
    check()
end)

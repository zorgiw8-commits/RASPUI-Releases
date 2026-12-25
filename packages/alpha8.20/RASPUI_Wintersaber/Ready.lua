local S = RASPUIShared
if not S or not S.enabled("Wintersaber") then return end
local id, log = 5201, C_QuestLog
if not log or not log.IsComplete then return end
local function secret(v) return issecretvalue and issecretvalue(v) end
local function active()
    if log.IsOnQuest then return log.IsOnQuest(id) end
    if log.GetLogIndexForQuestID then return log.GetLogIndexForQuestID(id) end
end
local armed, done = false, false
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
    if announce and IsInGroup() and not IsInRaid() then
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

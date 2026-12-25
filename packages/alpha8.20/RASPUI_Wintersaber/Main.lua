local S = RASPUIShared
if not S or not S.enabled("Wintersaber") then return end

local function standaloneLoaded()
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    return loaded and loaded("RaspuWintersaber")
end

local panel, status
function S.openWintersaber()
    if not panel then
        panel = S.window("RASPUIWintersaberPanel", "Wintersaber Trainers", 600, 300)
        local W = S.widgets
        status = W.text(panel, 16, 63, 568, "", 15, true)
        W.text(panel, 16, 91, 568, "Habla con Rivern Frostwind en Winterspring.", 14)
        W.text(panel, 16, 118, 568, "Entrega misiones completadas y acepta las nuevas.", 14)
        W.text(panel, 16, 145, 568, "Frostsaber Provisions · Winterfall Intrusion · Rampaging Giants", 13)
        W.text(panel, 16, 172, 568, "Mantén Mayús al interactuar para hacerlo manualmente.", 13)
        W.text(panel, 16, 198, 568, "Winterfall Intrusion · Ready en grupo al completar los objetivos.", 13)
        W.text(panel, 16, 222, 568, "Winterfall E'ko · Avisos de grupo. Prueba con /raspuecho.", 13)
        W.text(panel, 16, 248, 568, "Para desactivarlo, usa el interruptor de módulos de RASPUI.", 13)
    end
    status:SetText(standaloneLoaded() and "Desactiva RaspuWintersaber independiente para evitar duplicados." or "|cff57dbcbAutomatización activa|r")
    panel:Show()
end

-- If the standalone version is installed, let it handle events until removed.
if standaloneLoaded() then return end

local quests = {
    [4970] = true, -- Frostsaber Provisions
    [5201] = true, -- Winterfall Intrusion
    [5981] = true, -- Rampaging Giants
}
local rivern = 10618
local function isTrainer()
    for _, unit in ipairs({"npc", "questnpc"}) do
        local guid = UnitGUID(unit)
        if guid and (not issecretvalue or not issecretvalue(guid)) then
            local id = guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
            if tonumber(id) == rivern then return true end
        end
    end
    return false
end

local selectedID, selectedAt
local lastEvent, lastID, lastAt
local function selectQuest(id, fn)
    selectedID, selectedAt = id, GetTime()
    fn(id)
end
local function eligible(id)
    return quests[id] and (isTrainer() or
        (selectedID == id and selectedAt and GetTime() - selectedAt < 10))
end
local function once(event, id)
    local now = GetTime()
    if event == lastEvent and id == lastID and lastAt and now - lastAt < 0.5 then
        return false
    end
    lastEvent, lastID, lastAt = event, id, now
    return true
end

local frame = CreateFrame("Frame")
for _, event in ipairs({
    "GOSSIP_SHOW", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE",
    "QUEST_ACCEPTED", "QUEST_TURNED_IN", "PLAYER_ENTERING_WORLD",
}) do
    frame:RegisterEvent(event)
end

frame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" or event == "QUEST_ACCEPTED" or event == "QUEST_TURNED_IN" then
        selectedID, selectedAt = nil, nil
        lastEvent, lastID, lastAt = nil, nil, nil
        return
    end
    if IsShiftKeyDown() then
        selectedID, selectedAt = nil, nil
        return
    end

    if event == "GOSSIP_SHOW" then
        selectedID, selectedAt = nil, nil
        if not isTrainer() or not C_GossipInfo then return end
        -- Turn in completed quests before accepting fresh ones.
        if C_GossipInfo.GetActiveQuests and C_GossipInfo.SelectActiveQuest then
            for _, quest in ipairs(C_GossipInfo.GetActiveQuests() or {}) do
                if quests[quest.questID] and quest.isComplete then
                    if once(event, quest.questID) then
                        selectQuest(quest.questID, C_GossipInfo.SelectActiveQuest)
                    end
                    return
                end
            end
        end
        if C_GossipInfo.GetAvailableQuests and C_GossipInfo.SelectAvailableQuest then
            for _, quest in ipairs(C_GossipInfo.GetAvailableQuests() or {}) do
                if quests[quest.questID] then
                    if once(event, quest.questID) then
                        selectQuest(quest.questID, C_GossipInfo.SelectAvailableQuest)
                    end
                    return
                end
            end
        end
        return
    end

    local id = GetQuestID and GetQuestID()
    if not id or not eligible(id) then return end

    if event == "QUEST_DETAIL" and AcceptQuest then
        if once(event, id) then AcceptQuest() end
    elseif event == "QUEST_PROGRESS" and IsQuestCompletable and CompleteQuest then
        if IsQuestCompletable() and once(event, id) then CompleteQuest() end
    elseif event == "QUEST_COMPLETE" and GetNumQuestChoices and GetQuestReward then
        -- Never choose equipment or a reward on the player's behalf.
        local choices = GetNumQuestChoices()
        if choices == 0 and once(event, id) then GetQuestReward(1) end
    end
end)

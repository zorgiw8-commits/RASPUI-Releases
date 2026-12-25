local S = RASPUIShared
if not S or not S.enabled("Wintersaber") then return end

local function standaloneLoaded()
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    return loaded and loaded("RaspuWintersaber")
end

-- The module's own configuration is opened from the RASPUI hub.
local T=S.tigerGang
function S.openWintersaber()
    if T and T.open then T.open(standaloneLoaded()) end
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

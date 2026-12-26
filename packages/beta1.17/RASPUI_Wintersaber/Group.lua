local LL=RASPUIShared.L or function(key) return key end
local S=RASPUIShared
local T=S and S.tigerGang
if not T then return end
local cfg=T.cfg
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and (not issecretvalue or not issecretvalue(v)) then return v end
end
local function winter()
    local map=call(C_Map and C_Map.GetBestMapForUnit,"player")
    if map==83 then return true end
    local z=call(GetRealZoneText)
    return z=="Winterspring" or z=="Cuna del Invierno"
        or z=="Berceau-de-l’Hiver" or z=="Berceau-de-l'Hiver"
        or z=="Fontefredda" or z=="Hibérnia" or z=="Winterquell" or z=="Зимние Ключи" or z=="冬泉谷" or z=="여명의 설원"
end
T.inWinter=winter
local function eligible()
    return cfg.autoFFA and call(IsInGroup)==true and call(IsInRaid)==false
        and call(UnitIsGroupLeader,"player")==true
        and call(IsInInstance)==false
        and (not cfg.onlyWinter or winter())
end
local FFA=Enum and Enum.LootMethod and Enum.LootMethod.Freeforall or 0
local function method()
    if C_PartyInfo and C_PartyInfo.GetLootMethod then return call(C_PartyInfo.GetLootMethod) end
    return call(GetLootMethod)
end
local function isFFA(m) return m==FFA or m=="freeforall" end
local attempted,queued,pending=false,false,false
local generation=0
local function clear()
    attempted,pending=false,false
    generation=generation+1
end
local function verify(token)
    if token~=generation or not pending then return end
    pending=false
    if not eligible() then return end
    if isFFA(method()) then
        if cfg.ffaNotice then T.say(LL("Botín cambiado a Free for All.")) end
    elseif cfg.ffaNotice then
        T.say(LL("El cliente no permitió cambiar el botín. Puedes hacerlo manualmente."))
    end
end
local function evaluate()
    if not eligible() then clear() return end
    if attempted or call(InCombatLockdown) then return end
    local m=method()
    if m==nil then return end
    attempted=true
    if isFFA(m) then return end
    local accepted
    if C_PartyInfo and C_PartyInfo.SetLootMethod then
        accepted=call(C_PartyInfo.SetLootMethod,FFA)
    elseif SetLootMethod then
        local ok=pcall(SetLootMethod,"freeforall")
        accepted=ok
    end
    if accepted==false then
        if cfg.ffaNotice then T.say(LL("El cliente no permitió cambiar el botín. Puedes hacerlo manualmente.")) end
        return
    end
    pending=true
    local token=generation
    C_Timer.After(1,function() verify(token) end)
end
local function queue()
    if not eligible() then clear() return end
    if queued then return end
    queued=true
    C_Timer.After(.35,function() queued=false evaluate() end)
end
function T.reevaluate()
    clear()
    queue()
end
local f=CreateFrame("Frame")
for _,e in ipairs({"PLAYER_ENTERING_WORLD","GROUP_ROSTER_UPDATE","GROUP_JOINED","GROUP_LEFT","PARTY_LEADER_CHANGED",
    "ZONE_CHANGED","ZONE_CHANGED_NEW_AREA","ZONE_CHANGED_INDOORS","PLAYER_REGEN_ENABLED"}) do
    pcall(f.RegisterEvent,f,e)
end
f:SetScript("OnEvent",function(_,event)
    if event=="GROUP_LEFT" or event=="GROUP_JOINED" then clear() end
    queue()
end)

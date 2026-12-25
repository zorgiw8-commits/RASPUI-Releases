local LL=RASPUIShared.L or function(key) return key end
local S = RASPUIShared
if not S or not S.enabled("Wintersaber") then return end
local T=S.tigerGang
if not T then return end
local cfg=T.cfg
local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
if loaded and loaded("RASPUI_Echo") then return end
local id = 12431
local f = CreateFrame("Frame", nil, UIParent)
f:SetSize(490,125)
T.place(f,70)
f:EnableMouse(false)
f:SetFrameStrata("FULLSCREEN_DIALOG")
f:SetClampedToScreen(true)
local icon=f:CreateTexture(nil,"ARTWORK")
icon:SetSize(72,72)
icon:SetPoint("TOP")
local backing=f:CreateTexture(nil,"BACKGROUND")
backing:SetAllPoints(icon)
backing:SetColorTexture(0.04,0.045,0.055,1)
local title=f:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
title:SetPoint("TOP",icon,"BOTTOM",0,-6)
title:SetFont(S.bold,20,"OUTLINE")
f:Hide()
local function readable(v) return not issecretvalue or not issecretvalue(v) end
local function show(who,count)
    f:SetSize(490,cfg.iconSize+53)
    icon:SetSize(cfg.iconSize,cfg.iconSize)
    T.place(f,70)
    local getIcon = C_Item and C_Item.GetItemIconByID or GetItemIcon
    icon:SetTexture(getIcon and getIcon(id) or 134400)
    icon:SetTexCoord(0.08,0.92,0.08,0.92)
    title:SetText("EKO  ·  "..who.."  ×"..(count or 1))
    f:SetAlpha(1)
    f:Show()
    local start,duration=GetTime(),cfg.ekoDuration
    f:SetScript("OnUpdate",function()
        local t=GetTime()-start
        if t>=duration+0.5 then f:Hide() f:SetScript("OnUpdate",nil)
        elseif t>duration then f:SetAlpha((duration+0.5-t)*2) end
    end)
end
local function sound()
    if not cfg.ekoSound or not PlaySound then return end
    PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856,"Master")
end
T.testEko=function() show(LL("Prueba")) sound() end
local function same(a,b)
    return readable(a) and readable(b) and a and a~="" and a==b
end
local function recipient(msg,name,guid)
    if same(guid,UnitGUID("player")) then return "player" end
    if readable(guid) and guid and guid~="" then
        for i=1,4 do
            local u="party"..i
            if same(guid,UnitGUID(u)) then return u end
        end
        return
    end
    for _,key in ipairs({"LOOT_ITEM_SELF","LOOT_ITEM_SELF_MULTIPLE","LOOT_ITEM_PUSHED_SELF","LOOT_ITEM_PUSHED_SELF_MULTIPLE"}) do
        local fmt=_G[key]
        local prefix=fmt and fmt:match("^([^%%]+)%%")
        if prefix and msg:sub(1,#prefix)==prefix then return "player" end
    end
    if not readable(name) or not name or name=="" then return end
    for i=0,4 do
        local u=i==0 and "player" or "party"..i
        if same(name,GetUnitName(u,true)) or same(name,UnitName(u)) then return u end
    end
end
local last
f:RegisterEvent("CHAT_MSG_LOOT")
f:SetScript("OnEvent",function(_,event,msg,name,_,_,_,_,_,_,_,_,line,guid)
    if not readable(msg) or not msg or not msg:find("|Hitem:12431:",1,true) then return end
    if readable(line) and line and line~=0 and line==last then return end
    local u=recipient(msg,name,guid)
    if not u then return end
    if readable(line) then last=line end
    local count=msg:match("|h|r%s*[x×](%d+)") or msg:match("|h%s*x(%d+)") or "1"
    if u~="player" then
        local who=UnitName(u)
        if cfg.ekoScreen then show(readable(who) and who or LL("Grupo"),count) end
        sound()
        return
    end
    if cfg.ekoScreen then show(LL("Tú"),count) end
    sound()
    if cfg.ekoChat and IsInGroup() and not IsInRaid() then
        local send=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
        if send then send("EKO","PARTY") end
    end
end)

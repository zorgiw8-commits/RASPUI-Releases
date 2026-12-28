-- Load the standalone copy first when present to avoid duplicate alerts.
if SlashCmdList.RASPUCRUSADER then return end
-- Western Plaguelands, NPC 4494. Positions from
-- https://www.wowbuddyguides.com/classic/database/npcs/4494
-- https://foreverbase.org/en/db/npc/4494/
local points={{54.93,23.54},{54.82,23.45},{54.94,23.25},{55.06,23.61},
 {55.21,23.40},{55.31,22.78},{54.91,23.14},{55.40,34.34},{54.31,35.51}}
local f=CreateFrame("Frame")
local alert=CreateFrame("Frame",nil,UIParent)
alert:SetFrameStrata("DIALOG")
alert:SetSize(360,58)
alert:SetPoint("CENTER",UIParent,"CENTER",0,175)
local bg=alert:CreateTexture(nil,"BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(.08,.015,.012,.91)
local edge=alert:CreateTexture(nil,"ARTWORK")
edge:SetPoint("TOPLEFT");edge:SetPoint("TOPRIGHT");edge:SetHeight(2)
edge:SetColorTexture(1,.32,.13,1)
local title=alert:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
title:SetPoint("TOP",0,-9)
title:SetText("Scarlet Spellbinder")
local sub=alert:CreateFontString(nil,"OVERLAY","GameFontHighlight")
sub:SetPoint("BOTTOM",0,9)
alert:Hide()
local untilTime,lastSound=0,-10
local function warn(test)
 local now=GetTime()
 sub:SetText(test and "PRUEBA  ·  RaspuCrusader" or "Vivo y detectado  ·  Crusader")
 untilTime=now+4
 alert:Show()
 if test or now-lastSound>=3 then
  if not test then lastSound=now end
  PlaySound((SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959,"Master")
 end
end
local pins={}
local function draw()
 local map=WorldMapFrame
 local show=map and map:IsShown() and (map:GetMapID()==1422 or map:GetMapID()==22)
 if not show then for _,p in ipairs(pins) do p:Hide() end;return end
 local c=map.GetCanvas and map:GetCanvas() or (map.ScrollContainer and map.ScrollContainer.Child)
 if not c then return end
 local w,h=c:GetWidth(),c:GetHeight()
 local r=map:GetEffectiveScale()/c:GetEffectiveScale()
 for i,xy in ipairs(points) do
  local p=pins[i]
  if not p then
   p=CreateFrame("Frame",nil,c)
   p:SetFrameLevel(c:GetFrameLevel()+15)
   local ring=p:CreateTexture(nil,"BACKGROUND")
   ring:SetAllPoints();ring:SetColorTexture(.14,.02,.01,1)
   local dot=p:CreateTexture(nil,"ARTWORK")
   dot:SetPoint("TOPLEFT",1,-1);dot:SetPoint("BOTTOMRIGHT",-1,1)
   dot:SetColorTexture(1,.4,.12,1)
   p:EnableMouse(true)
   p:SetScript("OnEnter",function(self)
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    GameTooltip:SetText("Scarlet Spellbinder · 4494")
    GameTooltip:AddLine(i<=7 and "Torre · 7 puntos posibles" or "Camino sur · punto posible",1,.7,.3)
    for j,v in ipairs(points) do
     if (i<=7 and j<=7) or j==i then GameTooltip:AddLine(("%.2f, %.2f"):format(v[1],v[2]),1,1,1) end
    end
    GameTooltip:Show()
   end)
   p:SetScript("OnLeave",function() GameTooltip:Hide() end)
   pins[i]=p
  end
  local size=(i<=7 and 6 or 9)*r
  p:SetSize(size,size);p:ClearAllPoints()
  p:SetPoint("CENTER",c,"TOPLEFT",w*xy[1]/100,-h*xy[2]/100);p:Show()
 end
end
local plates,seen={},{}
local function readable(v) return not issecretvalue or not issecretvalue(v) end
local function inspect(u)
 if not UnitExists(u) or UnitIsPlayer(u) then return end
 if UnitIsVisible and not UnitIsVisible(u) then return end
 local dead=UnitIsDeadOrGhost(u)
 if not readable(dead) or dead==nil or dead then return end
 local guid=UnitGUID(u)
 local id
 if readable(guid) and type(guid)=="string" then
  id=tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
 end
 if id~=4494 then
  local name=UnitName(u)
  if not readable(name) or name~="Scarlet Spellbinder" then return end
 end
 local key=(id==4494 and guid) or "Spellbinder"
 local now=GetTime()
 local prev=seen[key]
 seen[key]=now
 if not prev or now-prev>12 then warn(false) end
end
local function scan()
 for u in pairs(plates) do pcall(inspect,u) end
 pcall(inspect,"target");pcall(inspect,"mouseover")
 for key,t in pairs(seen) do if GetTime()-t>15 then seen[key]=nil end end
end
local function existing()
 if not C_NamePlate or not C_NamePlate.GetNamePlates then return end
 for _,p in ipairs(C_NamePlate.GetNamePlates()) do
  local u=p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit)
  if u then plates[u]=true end
 end
end
for _,e in ipairs({"PLAYER_ENTERING_WORLD","NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","PLAYER_TARGET_CHANGED","UPDATE_MOUSEOVER_UNIT"}) do f:RegisterEvent(e) end
f:SetScript("OnEvent",function(_,e,u)
 if e=="NAME_PLATE_UNIT_REMOVED" then plates[u]=nil
 elseif e=="NAME_PLATE_UNIT_ADDED" then plates[u]=true;pcall(inspect,u)
 elseif e=="PLAYER_ENTERING_WORLD" then plates={};pcall(existing);scan()
 elseif e=="PLAYER_TARGET_CHANGED" then pcall(inspect,"target")
 else pcall(inspect,"mouseover") end
end)
C_Timer.NewTicker(.5,function()
 if alert:IsShown() and GetTime()>=untilTime then alert:Hide() end
 scan();pcall(draw)
end)
SLASH_RASPUCRUSADER1="/rcrusader"
SlashCmdList.RASPUCRUSADER=function(arg)
 if arg=="puntos" then
  for i,v in ipairs(points) do print(("%s %d · %.2f, %.2f"):format(i<=7 and "Torre" or "Sur",i,v[1],v[2])) end
 else warn(true) end
end

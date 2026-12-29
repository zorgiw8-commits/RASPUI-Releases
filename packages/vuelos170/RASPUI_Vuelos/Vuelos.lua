local _, data = ...
local bar = CreateFrame("StatusBar", nil, UIParent)
bar:SetSize(360,25)
bar:SetPoint("TOP",0,-115)
bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
bar:SetStatusBarColor(.04,.40,.48,.96)
bar:SetMinMaxValues(0,1)
local bg = bar:CreateTexture(nil,"BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(.025,.045,.065,.95)
local function label(side,x,width)
 local s=bar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
 s:SetPoint(side,x,0)
 s:SetWidth(width)
 s:SetWordWrap(false)
 s:SetJustifyH(side)
 return s
end
local origin,clock,dest=label("LEFT",7,131),label("CENTER",0,76),label("RIGHT",-7,131)
local button=CreateFrame("Button",nil,bar)
button:SetSize(25,25)
button:SetPoint("LEFT",bar,"RIGHT",3,0)
button:SetNormalTexture("Interface\\Icons\\Ability_Hunter_Pet_Bat")
button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
local arrow=button:CreateTexture(nil,"OVERLAY")
arrow:SetAllPoints()
arrow:SetTexture("Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up")
button:SetScript("OnEnter",function(self)
 GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
 GameTooltip:SetText("Bajar en la siguiente parada disponible")
 GameTooltip:Show()
end)
button:SetScript("OnLeave",function() GameTooltip:Hide() end)
bar:Hide()
local function speed()
 local tree=Constants and Constants.LegacyConsts and Constants.LegacyConsts.LEGACY_TREE_ADVENTURE_ID
 if not tree or not C_Traits then return 1 end
 local id=C_Traits.GetConfigIDByTreeID(tree)
 local perk=id and C_Traits.GetNodeInfo(id,110300)
 return perk and (perk.activeRank or 0)>0 and 1.2 or 1
end
local function duration(ids)
 local times=data[UnitFactionGroup("player")] or {}
 local elapsed={[1]=0}
 for j=2,#ids do
  for i=1,j-1 do
   local seconds=times[ids[i]] and times[ids[i]][ids[j]]
   if seconds and elapsed[i] then
    elapsed[j]=elapsed[i]+seconds
    break
   end
  end
 end
 local ok,factor=pcall(speed)
 return elapsed[#ids] and elapsed[#ids]/(ok and factor or 1)
end
local choices,pending,flight={}
local function snapshot()
 choices={}
 local nodes,src={}
 for _,n in ipairs(C_TaxiMap.GetAllTaxiNodes(GetTaxiMapID()) or {}) do
  nodes[n.slotIndex]=n
  if TaxiNodeGetType(n.slotIndex)=="CURRENT" or (Enum and Enum.FlightPathState and n.state==Enum.FlightPathState.Current) then src=n end
 end
 if not src then return end
 for slot,n in pairs(nodes) do
  if n~=src and TaxiNodeGetType(slot)=="REACHABLE" then
   local ids={src.nodeID}
   local hops=GetNumRoutes(slot) or 0
   for i=1,hops-1 do
    local mid=nodes[TaxiGetNodeSlot(slot,i,true)]
    ids[#ids+1]=mid and mid.nodeID or -1
   end
   ids[#ids+1]=n.nodeID
   choices[slot]={from=src.name or TaxiNodeName(src.slotIndex),to=n.name or TaxiNodeName(slot),total=duration(ids),multi=hops>1}
  end
 end
end
local function short(name) return (name or "?"):match("^[^,]+") or "?" end
local function render()
 local t=GetTime()-flight.start
 local total=flight.total
 local seconds=math.ceil(total and math.max(0,total-t) or t)
 bar:SetValue(total and math.min(1,t/total) or 0)
 clock:SetText(flight.stop and "Parada" or string.format("%s%d:%02d",total and "" or "+",math.floor(seconds/60),seconds%60))
end
button:SetScript("OnClick",function(self)
 if not flight or flight.stop or not flight.multi or not UnitOnTaxi("player") then return end
 local ok,result=pcall(TaxiRequestEarlyLanding)
 if ok and result~=false then
  flight.stop=true
  self:Disable()
  GameTooltip:Hide()
  render()
 end
end)
local events=CreateFrame("Frame")
events:RegisterEvent("TAXIMAP_OPENED")
events:SetScript("OnEvent",function()
 snapshot()
 C_Timer.After(0,function() if not pending and not flight and NumTaxiNodes()>0 then snapshot() end end)
end)
hooksecurefunc("TakeTaxiNode",function(slot)
 pending=choices[slot]
 if pending then pending.untilTime=GetTime()+12 end
end)
local tick=0
events:SetScript("OnUpdate",function(_,dt)
 if not pending and not flight then return end
 tick=tick+dt
 if tick<.1 then return end
 tick=0
 if flight then
  if not UnitOnTaxi("player") then flight=nil bar:Hide() else render() end
 elseif GetTime()>pending.untilTime then pending=nil
 elseif UnitOnTaxi("player") then
  flight,pending=pending,nil
  flight.start=GetTime()
  origin:SetText(short(flight.from))
  dest:SetText(short(flight.to))
  button:Enable()
  button:SetShown(flight.multi and type(TaxiRequestEarlyLanding)=="function")
  render()
  bar:Show()
 end
end)
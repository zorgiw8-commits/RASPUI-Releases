local S=RASPUIShared
if not S.enabled("Trinkets") then return end
local T=S.tools
local carrot,slot=11122,14
local frame=CreateFrame("Frame")
local queued,attempts,deadline,override=false,0,0,false
local function bagItem(id)
 local found
 T.walk(0,5,function(v)
  if v.itemID==id and not v.isLocked then found=v end
 end)
 return found
end
local sync
local function schedule(delay)
 if queued then return end
 queued=true
 C_Timer.After(delay,function() queued=false sync() end)
end
local function retry()
 if attempts<5 then attempts=attempts+1 schedule(.45) end
end
sync=function()
 if not T.me or InCombatLockdown() or UnitAffectingCombat("player") then return end
 local mounted=IsMounted() and not UnitOnTaxi("player")
 if not mounted then override=false end
 if override then return end
 local current=GetInventoryItemID("player",slot)
 local prev=T.me.mountPrevious
 if current~=carrot and prev then
  if GetTime()<deadline then retry() return end
  T.me.mountPrevious=nil
  if mounted and current~=(prev~=0 and prev or nil) then override=true end
  if mounted and not override then T.say("No se pudo equipar la zanahoria.") end
  return
 end
 if mounted and current==carrot then deadline=0 return end
 if not mounted and (not prev or current~=carrot) then return end
 if GetCursorInfo() or IsInventoryItemLocked and IsInventoryItemLocked(slot) then retry() return end
 if mounted and GetInventoryItemID("player",13)==carrot then return end
 if not mounted and prev==0 then
  for bag=0,4 do
   local free,kind=C_Container.GetContainerNumFreeSlots(bag)
   if free>0 and kind==0 then
    for i=1,C_Container.GetContainerNumSlots(bag) do
     if not C_Container.GetContainerItemInfo(bag,i) then
      PickupInventoryItem(slot)
      if CursorHasItem() then C_Container.PickupContainerItem(bag,i) end
      if CursorHasItem() then ClearCursor() end
      retry() return
     end
    end
   end
  end
  return
 end
 local wanted=mounted and carrot or prev
 local item=bagItem(wanted)
 if not item then return end
 local equip=C_Item and C_Item.EquipItemByName or EquipItemByName
 if not equip then return end
 if mounted then T.me.mountPrevious=current or 0 deadline=GetTime()+1 else deadline=0 end
 local ok=pcall(equip,item.hyperlink or wanted,slot)
 if not ok then
  if mounted then T.me.mountPrevious=nil end
  T.say("No se pudo cambiar el abalorio automáticamente.")
  return
 end
 retry()
end
for _,event in ipairs({"PLAYER_MOUNT_DISPLAY_CHANGED","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD","BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED","CURSOR_CHANGED"}) do frame:RegisterEvent(event) end
frame:SetScript("OnEvent",function(_,event,index)
 if event=="PLAYER_EQUIPMENT_CHANGED" and index~=slot then return end
 if event=="PLAYER_MOUNT_DISPLAY_CHANGED" or event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_ENTERING_WORLD" then attempts=0 end
 if not IsMounted() then override=false end
 if T.me and (T.me.mountPrevious or IsMounted()) then schedule(.12) end
end)

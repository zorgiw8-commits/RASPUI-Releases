local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Mail") or RASPUIShared.legacy.Mail then return end
local M=RASPUIShared.Mail

-- Only explicit modified left clicks in the native outgoing mail context.
-- Never use a container item or call SendMail: move it via the item cursor.
local function safe(v)
 return not issecretvalue or not issecretvalue(v)
end
local function call(fn,...)
 if type(fn)~="function" then return end
 local ok,a,b,c,d,e,f,g=pcall(fn,...)
 if ok then return a,b,c,d,e,f,g end
end
local C=C_Container
local slots=C and C.GetContainerNumSlots or GetContainerNumSlots
local pickup=C and C.PickupContainerItem or PickupContainerItem
local function bagItem(b,s)
 if C and C.GetContainerItemInfo then
  local info=call(C.GetContainerItemInfo,b,s)
  if not safe(info) or type(info)~="table" then return end
  if safe(info.itemID) and type(info.itemID)=="number"
   and safe(info.isLocked) and safe(info.isBound) then
   return info.itemID,info.isLocked,info.isBound,info.hyperlink
  end
 else
  local ok,_,_,locked,_,_,_,link,_,_,id,bound=pcall(GetContainerItemInfo,b,s)
  if not ok or not safe(id) or not safe(link) or not safe(locked) or not safe(bound) then return end
  if not id and type(link)=="string" then id=tonumber(link:match("item:(%d+)")) end
  return id,locked,bound,link
 end
end

-- Some Classic trade goods have a generic subclass; explicit IDs cover
-- common gathering and crafting reagents, without grouping arbitrary items.
local groups={}
local function group(name,list)
 for _,id in ipairs(list) do groups[id]=name end
end
group("minería",{2770,2771,2772,2775,2776,3858,10620,11370,2840,2841,2842,3575,3576,6037,3860,12359,12360,11371,2835,2836,2838,7912,12365,12655})
group("herboristería",{2447,2449,765,785,2450,2452,2453,3355,3356,3357,3358,3369,3818,3819,3820,3821,4625,8831,8836,8838,8839,8845,8846,13463,13464,13465,13466,13467,13468,19726})
group("cuero / desuello",{2318,2319,4232,4234,4235,4304,8170,8171,8169,8165,15407,15408,15409,15410,15412,15414,15415,15416,15417,17012})
group("telas / sastrería",{2589,2592,4306,4338,14047,14256,2996,2997,4305,4339,14048,14342})
group("encantamiento",{10938,10939,10940,10978,10998,11082,11083,11084,11134,11135,11137,11138,11139,11174,11175,11176,11177,11178,14343,14344,16202,16203,16204,20725})
local subclasses={[1]="ingeniería",[2]="ingeniería",[3]="ingeniería",[4]="joyería",[5]="telas / sastrería",[6]="cuero / desuello",[7]="minería",[8]="cocina",[9]="herboristería",[12]="encantamiento",[16]="inscripción"}
local function materialGroup(id)
 if groups[id] then return groups[id] end
 local fn=GetItemInfoInstant or (C_Item and C_Item.GetItemInfoInstant)
 local _,_,_,_,_,class,sub=call(fn,id)
 if safe(class) and safe(sub) and class==7 then return subclasses[sub] end
end
local function ready()
 return M.open and not M.busy and not M.sending()
  and MailFrame and MailFrame:IsVisible() and SendMailFrame and SendMailFrame:IsVisible()
  and not (InCombatLockdown and InCombatLockdown())
  and type(pickup)=="function" and type(ClickSendMailItemButton)=="function"
  and type(GetSendMailItem)=="function" and type(GetCursorInfo)=="function"
end
local function freeSlot(reserved)
 for i=1,math.min(12,ATTACHMENTS_MAX_SEND or 12) do
  if not reserved[i] then
   local ok,name,id=pcall(GetSendMailItem,i)
   if ok and safe(name) and safe(id) and not name and not id then return i end
  end
 end
end
local function lastBag()
 return NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
end
local function bulk(b,s,profession)
 if not ready() then return false end
 local cursor=GetCursorInfo()
 if not safe(cursor) or cursor then
  M.say(LL("Vacía el cursor antes de adjuntar objetos."))
  return true
 end
 local id=bagItem(b,s)
 if not id then return true end
 local family=profession and materialGroup(id)
 if profession and not family then
  M.say(LL("No se reconoce una profesión para este objeto. Usa Ctrl + clic para los iguales."))
  return true
 end
 local candidates={{b,s}}
 local maxBag=lastBag()
 for bag=0,maxBag do
  local n=call(slots,bag)
  if safe(n) and type(n)=="number" then
   for slot=1,n do
    if bag~=b or slot~=s then
     local other=bagItem(bag,slot)
     if other and (other==id or (family and materialGroup(other)==family)) then
      candidates[#candidates+1]={bag,slot}
     end
    end
   end
  end
 end
 local reserved,added,skipped,full,failed={},0,0,false,false
 for _,pos in ipairs(candidates) do
  if not ready() then break end
  local bag,slot=pos[1],pos[2]
  local current,locked,bound=bagItem(bag,slot)
  if current and not locked and not bound and (current==id or (family and materialGroup(current)==family)) then
   local target=freeSlot(reserved)
   if not target then full=true break end
   local cur=GetCursorInfo()
   if not safe(cur) or cur then failed=true break end
   local ok=pcall(pickup,bag,slot)
   local kind,cursorID=GetCursorInfo()
   if not safe(kind) or not safe(cursorID) then failed=true break end
   if kind=="item" and cursorID==current then
    -- Recheck the target after pickup; never swap an existing attachment.
    local targetNow=freeSlot(reserved)
    if targetNow then
     local attached=pcall(ClickSendMailItemButton,targetNow)
     local after=GetCursorInfo()
     if attached and safe(after) and not after then
      reserved[targetNow]=true added=added+1
     else
      if safe(after) and after=="item" then pcall(pickup,bag,slot) end
      failed=true break
     end
    else
     pcall(pickup,bag,slot) full=true break
    end
   elseif kind then
    -- Only restore the item picked up by this explicit user action.
    if kind=="item" then pcall(pickup,bag,slot) end
    failed=true break
   elseif not ok then failed=true break
   else skipped=skipped+1 end
  else skipped=skipped+1 end
 end
 local msg=added.." "..LL("pila(s) adjuntada(s)")
 if family then msg=msg.." • "..LL(family) end
 if full then msg=msg.." • "..LL("Correo lleno; los demás objetos siguen en las bolsas.") end
 if skipped>0 then msg=msg.." • "..skipped.." "..LL("omitida(s) (bloqueadas, ligadas o no disponibles).") end
 if failed then msg=msg.." • "..LL("WoW no aceptó una acción; revisa el correo y el cursor.") end
 M.say(msg)
 if M.draw then M.draw() end
 return true
end
local installed=setmetatable({},{__mode="k"})
local function bagSlot(button)
 local bag=call(button.GetBagID,button)
 local slot=call(button.GetSlotID,button) or call(button.GetID,button)
 local name=call(button.GetName,button) or ""
 local eb,es=name:match("^ElvUI_ContainerFrameBag(%d+)Slot(%d+)$")
 if eb then bag,slot=tonumber(eb),tonumber(es) end
 if bag==nil then
  local parent=call(button.GetParent,button)
  if parent then bag=call(parent.GetBagID,parent) or call(parent.GetID,parent) end
 end
 if safe(bag) and safe(slot) and type(bag)=="number" and type(slot)=="number" and bag>=0 and bag<=lastBag() and slot>0 then
  return bag,slot
 end
end
local function install(button)
 if not button or not button.GetScript or not button.SetScript then return end
 local original=button:GetScript("OnClick")
 if not original or (installed[button] and installed[button].wrapper==original) then return end
 local handledDown
 local function onClick(self,key,down,...)
  if key=="LeftButton" and not down and handledDown then handledDown=nil return end
  if down then handledDown=nil end
  if key=="LeftButton" and IsControlKeyDown() and not IsAltKeyDown() and ready() then
   local bag,slot=bagSlot(self)
   if bag and bulk(bag,slot,IsShiftKeyDown()) then
    handledDown=down and true or nil
    return
   end
  end
  return original(self,key,down,...)
 end
 local ok=pcall(button.SetScript,button,"OnClick",onClick)
 if ok then installed[button]={wrapper=onClick,original=original} end
end
local function scan()
 if not M.open or (InCombatLockdown and InCombatLockdown()) then return end
 if not EnumerateFrames then return end
 local f=EnumerateFrames()
 while f do
  local name=call(f.GetName,f)
  if (name and (name:match("^ContainerFrame%d+Item%d+$") or name:match("^ContainerFrameCombinedBagsItem%d+$") or name:match("^ElvUI_ContainerFrameBag%d+Slot%d+$")))
     or (f.GetBagID and f.GetSlotID and f.IsObjectType and f:IsObjectType("Button")) then
   install(f)
  end
  f=EnumerateFrames(f)
 end
end
local queued
local function queue()
 if queued or not M.open then return end
 queued=true
 C_Timer.After(0,function() queued=nil scan() end)
end
local events=CreateFrame("Frame")
local function restore()
 if InCombatLockdown and InCombatLockdown() then return end
 for button,entry in pairs(installed) do
  if button:GetScript("OnClick")==entry.wrapper then pcall(button.SetScript,button,"OnClick",entry.original) end
  installed[button]=nil
 end
end
for _,event in ipairs({"MAIL_SHOW","MAIL_CLOSED","BAG_UPDATE_DELAYED","PLAYER_REGEN_ENABLED"}) do events:RegisterEvent(event) end
events:SetScript("OnEvent",function(_,event)
 if event=="MAIL_CLOSED" or (event=="PLAYER_REGEN_ENABLED" and not M.open) then restore()
 else queue() end
end)
for _,name in ipairs({"OpenAllBags","OpenBag","ToggleBag","ToggleAllBags","ContainerFrame_GenerateFrame"}) do
 if type(_G[name])=="function" and hooksecurefunc then pcall(hooksecurefunc,name,queue) end
end

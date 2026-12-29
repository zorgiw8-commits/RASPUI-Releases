local LL=RASPUIShared.L or function(key) return key end
local addon,S="RASPUI",RASPUIShared
if not S.enabled("Trinkets") then return end
local T,W=S.tools,S.widgets
local rect,text,button=W.rect,W.text,W.button
local function plate(id,w,h,y)
 local p=CreateFrame("Frame",id,UIParent,"BackdropTemplate")
 p:SetSize(w,h) p:SetPoint("CENTER",0,y) p:SetFrameStrata("HIGH") p:SetClampedToScreen(true)
 p:SetBackdrop({bgFile=S.white,edgeFile=S.white,edgeSize=1})
 p:SetBackdropColor(.056,.061,.071,.96) p:SetBackdropBorderColor(.49,.37,.24,1)
 p:Hide()
 return p
end
-- Floating alerts have no backdrop or border.
local slots,choices={},{}
local bar=CreateFrame("Frame","RASPUITrinkets",UIParent)
bar:SetSize(53,25) bar:SetClampedToScreen(true) bar:SetMovable(true)
bar:SetPoint("CENTER",0,-155)
local menu=plate("RASPUITrinketsList",230,70,0)
menu:SetFrameStrata("DIALOG") menu:EnableMouse(true)
table.insert(UISpecialFrames,"RASPUITrinketsList")
local function blocked()
 if InCombatLockdown() then T.say(LL("Espera a salir de combate.")) return true end
end
function T.trinkets()
 local a={}
 T.walk(0,5,function(v,bag,i)
  local _,_,_,equip=T.call(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,v.itemID)
  if equip=="INVTYPE_TRINKET" and not v.isLocked and T.call(C_Item and C_Item.IsEquippableItem or IsEquippableItem,v.itemID)~=false then
   local fn=C_Item and C_Item.GetItemInfo or GetItemInfo
   local level=fn and select(5,fn(v.itemID))
   if T.safe(level) and (not level or level<=UnitLevel("player")) then
    a[#a+1]={id=v.itemID,tex=v.iconFileID,bag=bag,slot=i,link=v.hyperlink}
   end
  end
 end)
 return a
end
local function equip(self)
 if blocked() then return end
 local v=self.data
 local now=C_Container.GetContainerItemInfo(v.bag,v.slot)
 if not now or now.itemID~=v.id or now.isLocked or (v.link and now.hyperlink~=v.link) then
  menu:Hide() T.say(LL("Las bolsas han cambiado. Abre otra vez la lista.")) return
 end
 if GetCursorInfo() then T.say(LL("Libera el cursor antes de equipar.")) return end
 if not EquipCursorItem and C_Item and C_Item.EquipItemByName then
  C_Item.EquipItemByName(v.link or v.id,menu.target)
  menu:Hide() GameTooltip:Hide()
  return
 end
 if not EquipCursorItem then T.say(LL("Esta versión no permite equipar desde el menú.")) return end
 C_Container.PickupContainerItem(v.bag,v.slot)
 local kind,id=GetCursorInfo()
 if kind=="item" and id==v.id then
  EquipCursorItem(menu.target)
 end
 if GetCursorInfo() then ClearCursor() end
 menu:Hide() GameTooltip:Hide()
end
local function selectSlot(target)
 if blocked() then return end
 if menu:IsShown() and menu.target==target then menu:Hide() return end
 local list=T.trinkets()
 menu.target=target
 menu:ClearAllPoints() menu:SetPoint("BOTTOM",bar,"TOP",0,6)
 if #list==0 then menu:Hide() return end
 menu:SetSize(9+math.min(#list,7)*30,9+math.ceil(#list/7)*31)
 for _,b in ipairs(choices) do b:Hide() end
 for i,v in ipairs(list) do
  local b=choices[i]
  if not b then
   b=CreateFrame("Button",nil,menu) b:SetSize(27,27)
   b:SetPoint("TOPLEFT",6+30*((i-1)%7),-6-math.floor((i-1)/7)*31)
   b.pic=b:CreateTexture(nil,"ARTWORK") b.pic:SetAllPoints()
   b:SetHighlightTexture("Interface/Buttons/ButtonHilight-Square")
   b:SetScript("OnClick",equip)
   b:SetScript("OnEnter",function(self) GameTooltip:SetOwner(self,"ANCHOR_TOP") GameTooltip:SetBagItem(self.data.bag,self.data.slot) end)
   b:SetScript("OnLeave",function() GameTooltip:Hide() end)
   choices[i]=b
  end
  b.pic:SetTexture(v.tex or 134400) b.data=v b:Show()
 end
 menu:Show()
end
local function inset(b)
 local scale=b:GetEffectiveScale()
 if scale==b.lastScale or scale<=0 then return end
 b.lastScale=scale
 local px=PixelUtil and PixelUtil.GetNearestPixelSize and PixelUtil.GetNearestPixelSize(0,scale,1) or 768/select(2,GetPhysicalScreenSize())/scale
 b.pic:ClearAllPoints()
 b.pic:SetPoint("TOPLEFT",b,"TOPLEFT",px,-px)
 b.pic:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-px,px)
end
local function update()
 if not GetInventoryItemTexture then return end
 for i=13,14 do
  local b=slots[i]
  inset(b)
  local q=T.call(GetInventoryItemQuality,"player",i)
  local c=T.safe(q) and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
  if c then b.edge:SetColorTexture(c.r,c.g,c.b,1) else b.edge:SetColorTexture(.3,.3,.3,1) end
  local tex=T.call(GetInventoryItemTexture,"player",i)
  b.pic:SetTexture(tex or 134400)
  b.pic:SetAlpha(tex and 1 or .35)
  local start,dur,en=T.call(GetInventoryItemCooldown,"player",i)
  if T.safe(start) and T.safe(dur) and T.safe(en) then
   if start and dur and dur>0 and en~=0 then b.cd:SetCooldown(start,dur) else b.cd:Clear() end
  end
 end
end
for i=13,14 do
 local b=CreateFrame("Button","RASPUIUse"..i,bar,"SecureActionButtonTemplate")
 slots[i]=b b:SetSize(25,25) b:SetPoint("LEFT",(i-13)*28,0)
 b.edge=b:CreateTexture(nil,"BACKGROUND") b.edge:SetAllPoints()
 b.pic=b:CreateTexture(nil,"ARTWORK") inset(b) b.pic:SetTexCoord(.07,.93,.07,.93)
 b.cd=CreateFrame("Cooldown",nil,b,"CooldownFrameTemplate") b.cd:SetAllPoints(b.pic) b.cd:EnableMouse(false)
 if b.cd.SetHideCountdownNumbers then b.cd:SetHideCountdownNumbers(true) end
 local layer=CreateFrame("Frame",nil,b.cd) layer:SetAllPoints() b.label=layer:CreateFontString(nil,"OVERLAY") b.label:SetFont(S.bold,13,"OUTLINE") b.label:SetPoint("CENTER")
 b:RegisterForClicks("AnyDown","AnyUp")
 b:SetAttribute("*type1","item") b:SetAttribute("*item1",tostring(i))
 b:SetHighlightTexture("Interface/Buttons/ButtonHilight-Square")
 b:HookScript("PostClick",function(_,key,down) if key=="RightButton" and not down then selectSlot(i) end end)
 b:SetScript("OnEnter",function(self)
  GameTooltip:SetOwner(self,"ANCHOR_TOP") GameTooltip:SetInventoryItem("player",i)
  GameTooltip:AddLine(LL("Izquierdo para usar  •  Derecho para cambiar"),.34,.86,.8)
  GameTooltip:AddLine(LL("Atajo")..": "..(T.me and T.me.keys[i] or LL("Sin asignar"))) GameTooltip:Show()
 end)
 b:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
function T.placeBar()
 if InCombatLockdown() then return end
 bar:ClearAllPoints() bar:SetPoint("CENTER",UIParent,"CENTER",T.me.tx or 0,T.me.ty or -155)
 bar:SetShown(T.me.bar~=false)
end
local grip=CreateFrame("Button",nil,UIParent)
grip:SetSize(104,24) grip:SetPoint("TOP",bar,"BOTTOM",0,-3)
grip:SetFrameStrata("DIALOG") rect(grip,0,0,104,24,.08,.36,.33)
text(grip,8,3,92,LL("Mover abalorios"),12)
grip:RegisterForDrag("LeftButton")
grip:SetScript("OnDragStart",function() if not InCombatLockdown() then bar:StartMoving() end end)
grip:SetScript("OnDragStop",function()
 if InCombatLockdown() then return end
 bar:StopMovingOrSizing()
 local x,y=bar:GetCenter()
 T.me.tx=x-UIParent:GetWidth()/2 T.me.ty=y-UIParent:GetHeight()/2
 T.placeBar()
end)
grip:Hide()
local bindings
function T.moveBar()
 if blocked() then return end
 if grip:IsShown() then grip:Hide() return end
 T.me.bar=true T.placeBar() bindings() grip:Show()
 RASPUITools:Hide()
 T.say(LL("Arrastra la pestaña verde. Haz clic en ella para terminar."))
end
grip:SetScript("OnClick",function() grip:Hide() end)
local owner=CreateFrame("Frame")
bindings=function()
 if InCombatLockdown() or not ClearOverrideBindings then return end
 ClearOverrideBindings(owner)
 if T.me.bar==false then return end
 for i=13,14 do
  local key=T.me.keys[i]
  if key then
   local prior=GetBindingAction(key,true)
   if not prior or prior=="" then SetOverrideBindingClick(owner,false,key,"RASPUIUse"..i,"LeftButton")
   else T.say(LL("Atajo omitido por conflicto")..": "..key) end
  end
 end
end
function T.toggleBar()
 if blocked() then return end
 T.me.bar=T.me.bar==false grip:Hide() menu:Hide() T.placeBar() bindings()
end
local capture=plate("RASPUIBind",340,72,0)
capture:SetFrameStrata("FULLSCREEN_DIALOG")
text(capture,14,9,315,LL("Pulsa una tecla o combinación"),16,true)
text(capture,14,39,315,LL("Esc para cancelar   •   Supr para quitar el atajo"),13)
capture:EnableKeyboard(true)
capture:SetPropagateKeyboardInput(false)
capture:SetScript("OnKeyDown",function(self,key)
 if key:match("SHIFT$") or key:match("CTRL$") or key:match("ALT$") then return end
 self:Hide()
 if key=="ESCAPE" or blocked() then return end
 local slot=self.slot
 if key=="DELETE" then T.me.keys[slot]=nil else
  local k=(IsAltKeyDown() and "ALT-" or "")..(IsControlKeyDown() and "CTRL-" or "")..(IsShiftKeyDown() and "SHIFT-" or "")..key
  if T.me.keys[27-slot]==k then T.say(LL("El otro abalorio ya usa esa tecla.")) return end
  local prev=GetBindingAction(k,true)
  if prev and prev~="" and T.me.keys[slot]~=k then T.say(k.." "..LL("ya está asignada a").." "..prev..LL(". Elige otra tecla.")) return end
  T.me.keys[slot]=k
 end
 bindings() T.dirty=true
end)
function T.bind(i)
 if blocked() then return end
 if T.me.bar==false then T.say(LL("Muestra primero la barra de abalorios.")) return end
 capture.slot=i capture:Show()
end
T.on("PLAYER_LOGIN",function()
 T.db.cities=T.db.cities or {}
 T.placeBar() bindings() update()
end)
T.on("PLAYER_REGEN_DISABLED",function() menu:Hide() capture:Hide() end)
T.on("PLAYER_REGEN_ENABLED",function() bar:StopMovingOrSizing() grip:Hide() T.placeBar() bindings() update() end)
for _,e in ipairs({"PLAYER_EQUIPMENT_CHANGED","BAG_UPDATE_COOLDOWN","SPELL_UPDATE_COOLDOWN","PLAYER_ENTERING_WORLD"}) do T.on(e,update) end
local flash=CreateFrame("Frame","RASPUIFlash",UIParent)
flash:SetSize(112,112) flash:SetPoint("CENTER") flash:Hide()
local pic=flash:CreateTexture(nil,"ARTWORK") pic:SetAllPoints()
local function ready(tex)
 if not T.me.noFlash then pic:SetTexture(tex) flash:SetAlpha(1) flash:Show() flash.untilTime=GetTime()+.8 end
 if not T.me.noPing then PlaySoundFile("Interface\\AddOns\\RASPUI\\Audio\\Ready.ogg","Master") end
end
flash:SetScript("OnUpdate",function() local left=flash.untilTime-GetTime() if left<=0 then flash:Hide() else flash:SetAlpha(math.min(1,left*2)) end end)
T.on("GLOBAL_MOUSE_DOWN",function() if menu:IsShown() and not menu:IsMouseOver() and not bar:IsMouseOver() then menu:Hide() end end)
local ends={}
T.on("PLAYER_LOGIN",function()
 C_Timer.NewTicker(.15,function()
  for i=13,14 do
   inset(slots[i])
   local start,dur,en=T.call(GetInventoryItemCooldown,"player",i)
   local tex=T.call(GetInventoryItemTexture,"player",i)
   if start and dur and en~=0 then
    local left=math.ceil(start+dur-GetTime())
    if left>0 and dur>1.6 then
     slots[i].label:SetText(left>59 and ("%d:%02d"):format(math.floor(left/60),left%60) or left)
     ends[i]={at=start+dur,tex=tex}
    else
     slots[i].label:SetText("")
     if ends[i] and tex and tex==ends[i].tex and ends[i].at<=GetTime()+.25 then ready(tex) end
     ends[i]=nil
    end
   end
  end
 end)
end)
S.options("Trinkets",LL("Abalorios"),{
 {LL("Ranura superior"),function() return T.me.keys[13] or LL("Asignar tecla") end,function() T.bind(13) end},
 {LL("Ranura inferior"),function() return T.me.keys[14] or LL("Asignar tecla") end,function() T.bind(14) end},
 {LL("Tamaño de iconos"),function() return math.floor(bar:GetScale()*25+.5) end,function(n) if not InCombatLockdown() then bar:SetScale(n/25) S.capture("RASPUITrinkets") end end,15,70},
 {LL("Tamaño del aviso"),function() return flash:GetScale()*112 end,function(n) flash:SetScale(n/112) S.capture("RASPUIFlash") end,32,280},
 S.toggle("noFlash",LL("Destello al recuperarse"),true),S.toggle("noPing",LL("Sonido suave"),true),
 {LL("Vista previa"),LL("Probar"),function() ready(GetInventoryItemTexture("player",13) or 134400) end}
},function() return LL("Izquierdo para usar   ·   Derecho para equipar   ·   Supr para quitar la tecla") end)

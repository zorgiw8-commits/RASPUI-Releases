local LL=RASPUIShared.L or function(key) return key end
local addon,S="RASPUI",RASPUIShared
if not S.enabled("Repair") then return end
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
local function floating(id,y,size)
 local p=CreateFrame("Frame",id,UIParent)
 p:SetSize(380,size*2) p:SetPoint("CENTER",0,y) p:SetFrameStrata("HIGH")
 p:EnableMouse(false) p:Hide()
 local t=text(p,0,0,380,"",size,true)
 t:ClearAllPoints() t:SetPoint("CENTER") t:SetJustifyH("CENTER")
 t:SetShadowColor(0,0,0,1) t:SetShadowOffset(1,-2)
 return p,t
end
local repair,warning=floating("RASPUIRepair",216,22)
local capitals={[1453]=true,[1454]=true,[1455]=true,[1456]=true,[1457]=true,[1458]=true,[84]=true,[85]=true,[87]=true,[88]=true,[89]=true,[90]=true}
local cityNames={"stormwind","ventormenta","ironforge","forjaz","darnassus","darnaso","orgrimmar","thunder bluff","cima del trueno","undercity","entrañas","dalaran","shattrath","silvermoon","lunargenta","exodar","gadgetzan","trinquete","ratchet","booty bay","bahía del botín","everlook","vista eterna"}
local function namedCity(zone)
 if type(zone)~="string" then return false end
 local z=strlower(zone)
 for _,v in ipairs(cityNames) do
  if z:find(v,1,true) then return true end
 end
 return false
end
local function city()
 -- Dungeons or battlegrounds beneath city maps must use the outside limit.
 if T.call(IsInInstance) then return false end
 local id=T.call(C_Map and C_Map.GetBestMapForUnit,"player")
 local custom=T.db and T.db.cities or {}
 for i=1,4 do
  if not id then break end
  if capitals[id] or custom[id] then return true end
  local m=T.call(C_Map and C_Map.GetMapInfo,id)
  if not m then break end
  if T.safe(m.mapType) and T.safe(m.mapID) and m.mapType==3 and capitals[m.mapID] then return true end
  id=T.safe(m.parentMapID) and m.parentMapID or nil
 end
 return namedCity(T.call(GetRealZoneText)) or namedCity(T.call(GetSubZoneText))
end
function T.durability()
 local details,low,loss={},100,0
 if GetInventoryItemDurability then
  for i=1,18 do
   local cur,max=GetInventoryItemDurability(i)
   if T.safe(cur) and T.safe(max) and cur and max and max>0 then
    local pct=math.floor(cur*100/max)
    low=math.min(low,pct) loss=loss+max-cur
    details[#details+1]={GetInventoryItemLink("player",i) or (LL("Casilla").." "..i),cur.." / "..max,pct.."%",pct}
   end
  end
 end
 table.sort(details,function(a,b) return a[4]<b[4] end)
 return details,low,loss
end
local function threshold(value,default)
 local n=tonumber(value)
 if not n or n~=n then return default end
 return math.max(0,math.min(100,math.floor(n)))
end
local function limits()
 local outside=threshold(T.me.limit,35)
 -- Previously, cities warned about any damage unless noCity was set.
 -- Preserve that preference when migrating, then make both limits independent.
 if T.me.cityLimit==nil then
  T.me.cityLimit=T.me.noCity and outside or 100
 end
 return threshold(T.me.cityLimit,100),outside
end
local fighting=false
local function check()
 if not T.me then return end
 if fighting or InCombatLockdown() or T.call(UnitAffectingCombat,"player") then
  repair:Hide() T.dirty=true return
 end
 local _,low,loss=T.durability()
 local cityLimit,outsideLimit=limits()
 local limit=city() and cityLimit or outsideLimit
 if loss>0 and low<limit then
  warning:SetFont(S.bold,T.me.fontSize or 22,"OUTLINE") warning:SetTextColor(unpack(T.me.rgb or {.91,.73,.54})) warning:SetText((T.me.message or LL("REPARA TU EQUIPO")).."  "..low.."%")
  repair:Show()
 else repair:Hide() end
 T.dirty=true
end
T.check=check
T.on("PLAYER_REGEN_DISABLED",function() fighting=true repair:Hide() end)
T.on("PLAYER_REGEN_ENABLED",function() fighting=false check() end)
T.on("PLAYER_ENTERING_WORLD",function() fighting=not not T.call(UnitAffectingCombat,"player") end)
for _,e in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_UPDATE_RESTING","ZONE_CHANGED","ZONE_CHANGED_NEW_AREA","ZONE_CHANGED_INDOORS","UPDATE_INVENTORY_DURABILITY","PLAYER_EQUIPMENT_CHANGED","MERCHANT_SHOW","MERCHANT_CLOSED"}) do T.on(e,check) end

local pending
T.on("PLAYER_LOGIN",function() T.me.repairs=T.me.repairs or {} limits() end)
T.on("MERCHANT_SHOW",function()
 if not T.me.autoRepair or not T.call(CanMerchantRepair) or pending or InCombatLockdown() then return end
 local cost,ok=T.call(GetRepairAllCost)
 if not ok or not cost or cost<=0 then return end
 local guild=T.me.guildRepair==true
 if guild then
  if not T.call(CanGuildBankRepair) then T.say(LL("Reparación cancelada. Sin permiso de hermandad.")) return end
 elseif cost>GetMoney() then return end
 local before=GetMoney() pending=true
 local success=pcall(RepairAllItems,guild)
 C_Timer.After(.85,function()
  pending=nil local _,_,loss=T.durability()
  if success and loss==0 and (guild or before-GetMoney()==cost) then
   table.insert(T.me.repairs,1,{at=time(),cost=cost,guild=guild}) T.say(LL("Reparado").."   "..S.money(cost))
  end
  check()
 end)
end)
local history
local function show()
 if not history then
  history=S.browser("Gastos",LL("Gastos de reparación"),function()
   local data={} local totals={{0,0},{0,0},{0,0},{0,0}}
   local today=date("*t") today.hour=0 today.min=0 today.sec=0 local midnight=time(today)
   local days={midnight,midnight-((today.wday+5)%7)*86400,midnight-(today.day-1)*86400,0}
   for _,r in ipairs(T.me.repairs) do
    local k=r.guild and 2 or 1
    for i,start in ipairs(days) do if r.at>=start then totals[i][k]=totals[i][k]+r.cost end end
    data[#data+1]={date("%d/%m/%Y · %H:%M",r.at),r.guild and LL("Hermandad") or LL("Personal"),S.money(r.cost),icon=132281}
   end
   for i=4,1,-1 do table.insert(data,1,{({LL("Hoy"),LL("Semana"),LL("Mes"),LL("Total")})[i],LL("Personal").."  "..S.money(totals[i][1]),LL("Hermandad").."  "..S.money(totals[i][2]),icon=132281}) end
   return data,LL("Reparaciones automáticas confirmadas")
  end)
 end
 history:Show()
end
S.options("Repair",LL("Durabilidad"),{
 {LL("Mensaje"),function() return T.me.message or LL("REPARA TU EQUIPO") end,function(v) T.me.message=v check() end,"text"},
 {LL("Ciudad · umbral (%)"),function() local n=limits() return n end,function(n) T.me.cityLimit=threshold(n,100) check() end,0,100},
 {LL("Fuera de ciudad · umbral (%)"),function() local _,n=limits() return n end,function(n) T.me.limit=threshold(n,35) check() end,0,100},
 {LL("Tamaño"),function() return T.me.fontSize or 22 end,function(n) T.me.fontSize=n check() end,10,60},
 {LL("Color del aviso"),LL("Cambiar"),function() S.color(T.me,"rgb") check() end},
 S.toggle("autoRepair",LL("Reparar al visitar al vendedor")), S.toggle("guildRepair",LL("Usar solo fondos de hermandad")),
 {"Gastos",LL("Ver historial"),show}
},function()
 local _,low=T.durability()
 return (city() and LL("Ciudad") or LL("Fuera de ciudad")).." · "..low..LL("%  |  0 = desactivar aviso  |  Oculto en combate")
end)

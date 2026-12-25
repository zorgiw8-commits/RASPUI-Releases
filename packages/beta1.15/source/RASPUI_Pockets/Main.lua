local LL=RASPUIShared.L or function(key) return key end
local addon,S="RASPUI",RASPUIShared
if not S.enabled("Pockets") then return end
local T,W=S.tools,S.widgets
local rect,text,button=W.rect,W.text,W.button
local P={marks={},plates={},debug=false}
T.pockets=P
local cfg,window,preview
local attempts={}
local history,serial={},0
local function log(s)
 if #history>=12 then table.remove(history,1) end
 history[#history+1]=("%.2f  %s"):format(GetTime(),s)
end
function P.report()
 T.say(LL("Robar 1.2.8 • últimos eventos"))
 if #history==0 then T.say(LL("Sin intentos registrados en esta sesión.")) end
 for _,s in ipairs(history) do T.say(s) end
end
local visible,temporary={},{}
local function trace(s)
 log(s)
 P.last=s
 if P.debug then T.say(LL("Robar").." • "..s) end
end
local function active() return P.rogue and cfg and cfg.enabled end
local function creature(g)
 return T.safe(g) and type(g)=="string" and g:match("^Creature%-") and g or nil
end
local function guid(unit) return creature(T.call(UnitGUID,unit)) end
local function frame(unit)
 return T.call(C_NamePlate and C_NamePlate.GetNamePlateForUnit,unit)
end
local function hide(u)
 local b=P.plates[u]
 if b then b:Hide() b:ClearAllPoints() end
end
local function draw(u,plate)
 if not plate or T.call(plate.IsVisible,plate)==false then hide(u) return false end
 local b=P.plates[u]
 if not b then
  b=CreateFrame("Frame",nil,UIParent)
  P.plates[u]=b
  b:EnableMouse(false) b:SetFrameStrata("HIGH") b:SetFrameLevel(80)
  local function dot(layer,r,v,blue)
   local t=b:CreateTexture(nil,layer)
   t:SetPoint("CENTER") t:SetTexture("Interface\\AddOns\\"..addon.."\\Circle.tga")
   t:SetVertexColor(r,v,blue,1)
   return t
  end
  b.edge=dot("BACKGROUND",.018,.034,.025)
  b.core=dot("ARTWORK",.12,1,.22)
 end
 b:SetSize(cfg.size+2,cfg.size+2)
 b.edge:SetSize(cfg.size+2,cfg.size+2) b.core:SetSize(cfg.size,cfg.size) b.core:SetVertexColor(unpack(cfg.rgb or {.12,1,.22}))
 b:ClearAllPoints()
 local side=cfg.side==1
 b:SetPoint(side and "RIGHT" or "LEFT",plate,side and "LEFT" or "RIGHT",side and -3 or 3,cfg.y)
 b:Show()
 return true
end
local function paint(u)
 local g=guid(u)
 local stamp=g and P.marks[g]
 local short=temporary[u]
 if short and (short.plate~=frame(u) or (short.g and g and short.g~=g)) then
  temporary[u]=nil short=nil
 end
 if short and g then P.marks[g]=short.at stamp=short.at temporary[u]=nil end
 stamp=stamp or (short and short.at)
 if g and T.call(UnitIsDeadOrGhost,u) then P.marks[g]=nil temporary[u]=nil end
 if not active() or not stamp or T.call(UnitIsDeadOrGhost,u) then hide(u) return false end
 return draw(u,frame(u))
end
local function discover()
 for i=1,40 do
  local u="nameplate"..i
  if T.call(UnitExists,u) or guid(u) then visible[u]=true end
 end
end
function P.refresh()
 local count=0
 for u in pairs(visible) do if paint(u) then count=count+1 end end
 T.dirty=true
 return count
end
function P.count()
 local n=0
 for _ in pairs(P.marks) do n=n+1 end
 for _,v in pairs(temporary) do if not v.g or not P.marks[v.g] then n=n+1 end end
 return n
end
function P.clear()
 P.marks={} temporary={} attempts={} window=nil preview=nil
 for u in pairs(P.plates) do hide(u) end
 T.dirty=true
end
function P.change(key,value)
 cfg[key]=value
 if not cfg.enabled then P.clear() end
 P.refresh()
end
local function added(_,u)
 if not T.safe(u) or type(u)~="string" or not u:match("^nameplate%d+$") then return end
 visible[u]=true
 hide(u)
 if active() and (next(P.marks) or temporary[u]) then paint(u) end
end
local function removed(_,u)
 if not T.safe(u) or not u then return end
 for _,a in ipairs(attempts) do
  if a.target and a.target.slot==u then a.target.plate=nil end
 end
 visible[u]=nil temporary[u]=nil hide(u)
 if preview and (preview.slot==u or preview.plate==frame(u)) then preview=nil hide("test") end
end
-- Snapshot the macro's two possible destinations before the cursor moves.
local function capture(u,name)
 local g,plate=guid(u),frame(u)
 if not g and not T.call(UnitExists,u) then return end
 if T.call(UnitIsDeadOrGhost,u) or T.call(UnitIsPlayer,u) or T.call(UnitCanAttack,"player",u)==false then return end
 local actual=T.call(UnitName,u)
 if name and name~="" and actual and name~=actual then return end
 local c={unit=u,g=g,plate=plate}
 for slot in pairs(visible) do
  local id=guid(slot)
  if (g and id and id==g) or ((not g or not id) and T.call(UnitIsUnit,slot,u)) then
   c.slot=slot
   c.g=g or id
   c.plate=frame(slot) or plate
   break
  end
 end
 if c.g or c.plate then return c end
end
local function candidate(name)
 local mouse=capture("mouseover",name)
 local target=capture("target",name)
 if not mouse then return target end
 return mouse
end
local function isPick(unit,id)
 if not active() or not T.safe(unit) or unit~="player" or not T.safe(id) then return false end
 if id==921 then return true end
 local get=C_Spell and C_Spell.GetSpellName or GetSpellInfo
 local name=T.call(get,921)
 return name and id and T.call(get,id)==name
end
-- Separate short-lived records keep delayed loot and spell callbacks tied to their casts.
local function prune()
 local now=GetTime()
 if window and now-window.t>2.5 then window=nil end
 for i=#attempts,1,-1 do
  if now-attempts[i].t>2.5 then
   local a=attempts[i]
   if a.success and not a.done then
    local money=T.call(GetMoney)
    local change=money and a.cash and T.money(money-a.cash) or "?"
    trace("#"..a.id.." • "..LL("sin marca. Cambio de saldo al caducar")..": "..change..".")
   end
   table.remove(attempts,i)
  end
 end
end
local function valid(a)
 if not active() or not a or a.done or GetTime()-a.t>2.5 then return false end
 for _,v in ipairs(attempts) do if v==a then return true end end
 return false
end
-- Store actual stack totals at SENT, before any loot callback or bag cache update.
local function contents()
 local list={}
 local n=T.walk(0,4,function(item)
  local id=item.itemID
  list[id]=(list[id] or 0)+(item.stackCount or 1)
 end)
 if n>0 then return list end
end
local function begin(token,target)
 prune()
 local moving=(T.call(GetUnitSpeed,"player") or 0)>0
 local a={t=GetTime(),cash=T.call(GetMoney),moving=moving,token=T.safe(token) and token or nil,target=target}
 serial=serial+1
 a.id=serial
 a.before=contents()
 a.start=a.t
 log("#"..serial.." "..(target and target.unit or LL("sin unidad")).." • "..(moving and LL("movimiento") or LL("quieto")).." • "..LL("saldo").." "..(a.cash and "OK" or "?").." • "..LL("bolsas").." "..(a.before and "OK" or "?"))
 attempts[#attempts+1]=a
 return a
end
local function lookup(token)
 prune()
 local first,exact
 for _,a in ipairs(attempts) do
  if T.safe(token) and token and a.token==token then exact=a end
  if not first and not a.done and not a.success and (not a.token or not T.safe(token) or not token) then first=a end
 end
 if exact or first then return exact or first end
 -- Keep the original snapshot if the client returns a different cast token.
 local only
 for _,a in ipairs(attempts) do
  if not a.done and not a.success and GetTime()-a.start<.8 then
   if only then return end
   only=a
  end
 end
 if only then log("#"..only.id.." • "..LL("emparejado por tiempo")) end
 return only
end
local function mark(a,kind)
 if not valid(a) or not a.success or not a.receipt then return end
 local c=a.target
 local g=c and c.g
 if not g and not (c and c.plate) then trace(LL("Sin objetivo inequívoco. Espero el origen del botín.")) return end
 discover()
 if g then P.marks[g]=time() end
 -- A plate can be identifiable by UnitIsUnit even when its GUID is unavailable.
 if c and c.plate and frame(c.slot or c.unit)==c.plate then
  for u in pairs(visible) do
   if frame(u)==c.plate and (u==c.slot or (not c.slot and T.call(UnitIsUnit,u,c.unit))) then
    local current=guid(u)
    if not current then
     temporary[u]={at=time(),plate=c.plate,g=g}
    elseif not g then g=current P.marks[g]=time() end
    break
   end
  end
 end
 a.done=true
 P.refresh()
 local shown=false
 for u,b in pairs(P.plates) do
  if u~="test" and b:IsShown() and ((g and guid(u)==g) or (temporary[u] and temporary[u].g==g)) then shown=true break end
 end
 trace(LL("Robo detectado por").." "..kind..". "..(shown and LL("Punto colocado.") or LL("Sin placa visible para ese enemigo.")))
end
-- A loot window identifies a source, never a successful transfer.
local checkChanges
local function itemCount(id)
 return T.call(C_Item and C_Item.GetItemCount or GetItemCount,id)
end
local function lootReady(event)
 if not active() then return end
 prune()
 local n=T.call(GetNumLootItems) or 0
 if #attempts==0 then return end
 log(event.." • "..n.." "..LL("huecos"))
 if n==0 and window then checkChanges() return end
 local w={t=GetTime(),items={}}
 for i=1,n do
  local link=T.call(GetLootSlotLink,i)
  local id=link and tonumber(link:match("item:(%d+)") or "")
  if id then w.items[id]=itemCount(id) end
  if GetLootSourceInfo then
   local ok,g,_,other=pcall(GetLootSourceInfo,i)
   if ok and T.safe(g) and T.safe(other) then
    if other or (g and not creature(g)) or (g and w.g and g~=w.g) then w.blocked=true end
    if creature(g) then w.g=g end
   end
  end
 end
 if window and window.g==w.g and not window.blocked then
  for id,count in pairs(window.items) do w.items[id]=count end
  w.used=window.used
  if window.indirect then
   w.indirect=true
   w.owner=window.owner
   w.t=window.t
  end
 end
 window=w
 if w.blocked then trace(LL("Botín con varios orígenes o sin criatura válida.")) return end
 if w.indirect then checkChanges() return end
 for i=#attempts,1,-1 do
  local a=attempts[i]
  if w.g and not a.done and a.target and a.target.g==w.g then
   w.owner=a
   if P.debug then trace(event.." • "..LL("origen confirmado")) end
   checkChanges()
   return
  end
 end
 if w.g then
  local a=attempts[#attempts]
  -- Some pocket loot reports a different creature. Keep the captured unit
  -- and require an independent balance or inventory change for this cast.
  if n>0 and valid(a) and a.target and not a.receipt and w.t-a.t<=.30 and
   (#attempts<2 or attempts[#attempts-1].done or w.t-attempts[#attempts-1].t>.30) then
   w.indirect=true
   w.owner=a
   log((LL("#%d • origen distinto a %.0f ms. Verifico saldo y bolsas.")):format(a.id,1000*(w.t-a.t)))
  else
   w.blocked=true
   trace(LL("El origen del botín no coincide con el enemigo."))
   return
  end
 end
 if P.debug then trace(event.." • "..n.." "..LL("huecos de botín")) end
 checkChanges()
end
local function starts(msg,fmt)
 if not fmt then return false end
 local prefix=fmt:match("^([^%%]+)")
 return prefix and msg:sub(1,#prefix)==prefix
end
local function pending()
 prune()
 if #attempts==0 then return end
 local a
 if window then
  if window.blocked or window.used then return end
  a=window.owner
 end
 -- FastLoot may leave no readable slots. Require a single plausible cast.
 if not a then
  for i=#attempts,1,-1 do
   local rec=attempts[i]
   if not rec.done and (i==#attempts or GetTime()-rec.t<=1.25) and rec.target and (not window or not window.g or rec.target.g==window.g) then
    if a and (not rec.target.g or rec.target.g~=a.target.g) then
     if not a.warned then a.warned=true trace(LL("Varios enemigos posibles. Espero el origen del botín.")) end
     return
    end
    a=a or rec
   end
  end
  if a~=attempts[#attempts] then return end
 end
 if valid(a) and not a.receipt then return a end
end
local function confirm(a,kind)
 if window then window.used=true end
 a.receipt=kind
 if a.success then mark(a,kind) end
end
-- Short independent observation after success, even if the loot UI and chat are silent.
local function sample(a)
 if not valid(a) or not a.success or a.receipt or GetTime()-a.t>1.25 then return end
 if window and (window.blocked or window.used or (window.owner and window.owner~=a)) then return end
 if a.moving and (not window or window.indirect) and (T.call(GetUnitSpeed,"player") or 0)>0 then return end
 if T.call(UnitIsDeadOrGhost,"player") or T.call(MailFrame and MailFrame.IsShown,MailFrame) or T.call(MerchantFrame and MerchantFrame.IsShown,MerchantFrame)
   or T.call(TradeFrame and TradeFrame.IsShown,TradeFrame) then return end
 local c=a.target
 if not c then return end
 if c.slot and (not c.g or guid(c.slot)==c.g) and T.call(UnitIsDeadOrGhost,c.slot) then return end
 local now=T.call(GetMoney)
 local delta=now and a.cash and now-a.cash
 local item
 if a.before and not (delta and delta>0) then
  local after=contents()
  if after then
   for id,n in pairs(after) do
    if n>(a.before[id] or 0) and (not window or not next(window.items) or window.items[id]~=nil) then item=id break end
   end
  end
 end
 local kind=delta and delta>0 and ("+"..T.money(delta)) or item and (LL("objeto").." "..item)
 if kind then
  confirm(a,"#"..a.id.." • "..kind)
 elseif not a.sampled then
  log("#"..a.id.." • "..LL("sin aumento en la primera lectura"))
  a.sampled=true
 end
end
checkChanges=function(event)
 if not active() or #attempts==0 then return end
 local a=pending()
 if not a then return end
 if event then log("#"..a.id.." "..event) end
 if window and window.indirect then
  sample(a)
  return
 end
 local cash=T.call(GetMoney)
 if a.cash and cash and cash>a.cash and (window or a.moneyEvent) then
  confirm(a,LL("aumento de dinero al recoger botín"))
  return
 end
 if window then
  for id,old in pairs(window.items) do
   local now=itemCount(id)
   if now and now>old then confirm(a,LL("objeto del botín en bolsas")) return end
  end
 end
 if not event then sample(a) end
end
local function received(event,msg)
 if not active() or #attempts==0 then return end
 local a=pending()
 if not a then return end
 if window and window.indirect then sample(a) return end
 log("#"..a.id.." "..event)
 local readable=T.safe(msg) and type(msg)=="string"
 if event=="CHAT_MSG_MONEY" then
  a.moneyEvent=true
  checkChanges()
  if a.receipt then return end
 end
 if not readable then
  if P.debug then trace(event.." • "..LL("texto no disponible. Compruebo saldo y bolsas.")) end
  return
 end
 local kind
 if event=="CHAT_MSG_LOOT" then
  if (starts(msg,LOOT_ITEM_SELF) or starts(msg,LOOT_ITEM_SELF_MULTIPLE)
   or starts(msg,"You receive loot: ")) and msg:find("|Hitem:",1,true) then kind=LL("objeto recibido") end
 elseif (starts(msg,YOU_LOOT_MONEY) or starts(msg,"You loot ")) and msg:find("[1-9]") then
  kind=LL("monedas recogidas")
 end
 if not kind then
  if P.debug then trace(event.." • "..LL("formato no reconocido")) end
  return
 end
 if a.moving and not window and (T.call(GetUnitSpeed,"player") or 0)>0 then
  if P.debug then trace(LL("En movimiento. Espero el cambio de saldo o el botín.")) end
  return
 end
 confirm(a,kind)
end
local function tick()
 if #attempts>0 then checkChanges() end
 if preview and (GetTime()>=preview.ends or frame(preview.slot)~=preview.plate) then preview=nil hide("test") end
 if not active() or not (next(P.marks) or next(temporary)) then return end
 for u in pairs(visible) do paint(u) end
end
function P.test()
 if not P.rogue then T.say(LL("Disponible con un pícaro.")) return end
 local c=candidate()
 local plate=c and c.plate
 if not plate or not draw("test",plate) then T.say(LL("Pasa el ratón sobre un enemigo o selecciónalo. Comprueba las placas enemigas con V.")) return end
 preview={slot=c.slot or c.unit,ends=GetTime()+6,plate=plate}
 if RASPUITools then RASPUITools:Hide() end
 T.say(LL("Prueba visual durante 6 segundos. No cuenta como robo."))
end
function P.diagnose()
 P.debug=not P.debug
 T.say(LL("Robar • Diagnóstico").." "..(P.debug and LL("activado") or LL("desactivado"))..LL(". Marca").." "..(active() and LL("activa") or LL("inactiva"))..LL(". Placa del objetivo")..": "..(frame("target") and LL("sí") or LL("no"))..".")
 if P.debug and P.last then T.say(LL("Último dato")..": "..P.last) end
 T.dirty=true
end
T.on("PLAYER_LOGIN",function()
 local _,class=UnitClass("player")
 P.rogue=class=="ROGUE"
 T.me.pockets=T.me.pockets or {enabled=true,size=8,side=1,y=0,minutes=10}
 cfg=T.me.pockets P.cfg=cfg
 if not P.rogue then return end
 T.on("NAME_PLATE_UNIT_ADDED",added)
 T.on("NAME_PLATE_UNIT_REMOVED",removed)
 T.on("CHAT_MSG_SYSTEM",function(_,msg) if T.safe(msg) and INSTANCE_RESET_SUCCESS and msg:match("^"..INSTANCE_RESET_SUCCESS:gsub("%%s",".+").."$") then P.clear() end end)
 T.on("PLAYER_ENTERING_WORLD",function() visible={} discover() end)
 T.on("UNIT_SPELLCAST_SENT",function(_,unit,name,token,id)
  if not isPick(unit,id) then return end
  local target=candidate(T.safe(name) and name or nil)
  -- Finish observing the previous cast before a new attempt changes attribution.
  if #attempts>0 then checkChanges() end
  local a=begin(token,target)
  window=nil
  trace(LL("Robar lanzado").." • "..(a.target and a.target.unit or LL("sin identificar")))
 end)
 T.on("UNIT_SPELLCAST_SUCCEEDED",function(_,unit,token,id)
  if not isPick(unit,id) then return end
  local a=lookup(token)
  if a and (a.done or a.success) then return end
  if not a then a=begin(token,candidate()) end
  a.success=true a.t=GetTime()
  if window and window.indirect and window.owner==a then sample(a) end
  if a.done then return end
  if a.receipt then mark(a,a.receipt)
  else
   trace("#"..a.id.." • "..LL("Robar confirmado. Compruebo saldo y bolsas."))
   for _,delay in ipairs({.08,.32,.78,1.18}) do
    C_Timer.After(delay,function()
     if valid(a) and pending()==a then sample(a) end
    end)
   end
  end
 end)
 local function failed(_,unit,token,id)
  if not isPick(unit,id) then return end
  local a=lookup(token)
  if a then a.done=true end
  trace(LL("Lanzamiento fallido."))
 end
 T.on("UNIT_SPELLCAST_FAILED",failed)
 T.on("UNIT_SPELLCAST_INTERRUPTED",failed)
 T.on("LOOT_READY",lootReady)
 T.on("LOOT_OPENED",lootReady)
 T.on("PLAYER_MONEY",checkChanges)
 T.on("BAG_UPDATE_DELAYED",checkChanges)
 T.on("LOOT_CLOSED",checkChanges)
 T.on("CHAT_MSG_MONEY",received)
 T.on("CHAT_MSG_LOOT",received)
 C_Timer.NewTicker(.5,tick)
end)
S.options("Pockets",LL("Robar"),{
 {LL("Tamaño"),function() return cfg.size end,function(n) P.change("size",n) end,3,30},
 {LL("Altura"),function() return cfg.y end,function(n) P.change("y",n) end,-90,90},
 {LL("Posición"),function() return cfg.side==1 and LL("Izquierda") or LL("Derecha") end,function() P.change("side",3-cfg.side) end},
 {LL("Color"),LL("Cambiar"),function() S.color(cfg,"rgb") P.refresh() end},
 {LL("Comprobación visual"),LL("Probar"),P.test},{LL("Diagnóstico"),LL("Alternar"),P.diagnose}
},function() return P.rogue and (LL("Objetivos marcados").."   ·   "..P.count()) or LL("Solo para pícaros") end,function(m)
 if m=="prueba" then P.test() return true elseif m=="debug" then P.diagnose() return true end
end)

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
local history,watch,waiting,known={},{},{},{}
local function initDB()
 RaspuCrusaderTimes=RaspuCrusaderTimes or {events={},samples={}}
 history=RaspuCrusaderTimes
end
local function append(t,row,limit)
 t[#t+1]=row
 if #t>limit then table.remove(t,1) end
end
local function fmt(t)
 t=math.floor(t+.5)
 return ("%d:%02d"):format(math.floor(t/60),t%60)
end
local function median(i)
 if not history.samples then return end
 local values={}
 for _,s in ipairs(history.samples) do if s.point==i then values[#values+1]=s.seconds end end
 table.sort(values)
 local n=#values
 if n>0 then return (values[math.ceil(n/2)]+values[math.floor(n/2)+1])/2,n end
end
local function locate(u)
 local m=C_Map.GetBestMapForUnit("player")
 if m~=1422 and m~=22 then return end
 local p=C_Map.GetPlayerMapPosition(m,u)
 if not p then return end
 local x,y=p:GetXY()
 if x<=0 or y<=0 then return end
 local first,second,slot=1e6,1e6
 for i,v in ipairs(points) do
  local d=math.sqrt(((x*100-v[1])*43)^2+((y*100-v[2])*29)^2)
  if d<first then second=first;first=d;slot=i elseif d<second then second=d end
 end
 if first<=5 and second-first>=2 then return slot end
end
local function log(kind,point,delta)
 if not history.events then initDB() end
 append(history.events,{time=GetServerTime(),kind=kind,point=point,seconds=delta},500)
end
local function recordDeath(w,now)
 local point=w.point
 local i=point or 0
 if waiting[i] and now-waiting[i].at<1800 then waiting[i]={at=now,key=w.key,ambiguous=true}
 else waiting[i]={at=now,key=w.key} end
 log("muerte",point)
 print("|cffff9944Crusader|r · Muerte observada"..(point and " · P"..point or "").." · Cronómetro iniciado")
end
local function sight(w,now)
 local i=w.point or 0
 local pending=waiting[i] or waiting[0]
 if not pending or (pending.key and pending.key==w.key) then return end
 if pending==waiting[0] then i=0 end
 waiting[i]=nil
 local dt=math.floor(now-pending.at+.5)
 if dt<1 or dt>1800 or pending.ambiguous then return end
 local same=i>0 and pending.key and w.key
 log(same and "candidato" or "avistamiento",w.point,dt)
 if same then
  append(history.samples,{time=GetServerTime(),point=i,seconds=dt},200)
  print("|cffff9944Crusader|r · P"..i.." · Posible reaparición en "..fmt(dt))
 else
  print("|cffff9944Crusader|r · Otro avistamiento tras "..fmt(dt).." · Punto sin confirmar")
 end
end
local function observe(u,key,dead,now)
 local old=watch[u]
 local tracked=old
 if key then tracked=known[key] end
 if not key and not u:match("^nameplate") then return end
 if dead then
  if tracked and not tracked.dead and now-tracked.last<=2 and (not key or tracked.key==key) then
   tracked.dead=true
   recordDeath(tracked,now)
  end
  return
 end
 if tracked and tracked.dead then return end
 if not tracked then
  local ok,p=pcall(locate,u)
  tracked={key=key,point=ok and p or nil,last=now}
  if key then known[key]=tracked end
  if key or u:match("^nameplate") then
   log("vivo",tracked.point)
   sight(tracked,now)
  end
 end
 tracked.last=now;watch[u]=tracked
end
local function resetWatch()
 watch,waiting,known={},{},{}
end
local clock=UIParent and UIParent:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
if clock then clock:SetPoint("CENTER",UIParent,"CENTER",0,128);clock:Hide() end
local function updateClock()
 local now=GetTime()
 for k,w in pairs(known) do if now-w.last>1800 then known[k]=nil end end
 local lines={}
 for i=0,9 do
  local v=waiting[i]
  if v and now-v.at>1800 then waiting[i]=nil
  elseif v then
   local m,n=median(i)
   local suffix=v.ambiguous and " · varias muertes" or (m and n>=3 and (" · estimado "..fmt(m)) or "")
   lines[#lines+1]=(i==0 and "Desde muerte" or "P"..i).." · "..fmt(now-v.at)..suffix
  end
 end
 if clock then clock:SetText(table.concat(lines,"\n"));clock:SetShown(#lines>0) end
end
local function stats()
 if not history.events then initDB() end
 print("Crusader · "..#history.samples.." intervalos candidatos · tiempos observados")
 for i=1,9 do
  local m,n=median(i)
  if m then print("P"..i.." · Mediana "..fmt(m).." · "..n.." muestras") end
 end
 for j=math.max(1,#history.events-7),#history.events do
  local e=history.events[j]
  print(date("%H:%M:%S",e.time).." · "..e.kind.." · P"..(e.point or "?")..(e.seconds and " · "..fmt(e.seconds) or ""))
 end
end

local pins,canvas={},nil
local mapStatus="Mapa cerrado"
local function hidePins(reason)
 mapStatus=reason
 for _,p in ipairs(pins) do p:Hide() end
end
local function attempt(fn,...)
 if type(fn)~="function" then return end
 local ok,a,b=pcall(fn,...)
 if ok then return a,b end
end
local function project(om,id,x,y)
 if om then
  local vec=CreateVector2D and CreateVector2D(x,y) or {x=x,y=y}
  local continent,pos=attempt(C_Map and C_Map.GetWorldPosFromMapPos,1422,vec)
  if continent and pos then
   local wx,wy=pos.x,pos.y
   if pos.GetXY then wx,wy=pos:GetXY() end
   local a,b=attempt(om.CanvasFromWorldPos,continent,wx,wy)
   if type(a)=="number" and type(b)=="number" then return a,b end
  end
  local u,v=attempt(om.WorldFromMap,1422,x,y)
  if u and v then
   local a,b=attempt(om.MapFromWorld,id,u,v)
   if type(a)=="number" and type(b)=="number" then return a,b end
  end
 end
 if id==1422 or id==22 then return x,y end
end
local function drawPins()
 local map=WorldMapFrame
 if history.enabled==false then return hidePins("En pausa") end
 if not map or not map:IsShown() then return hidePins("Mapa cerrado") end
 local id=map:GetMapID()
 local om=OpenMapAPI
 if not om or not attempt(om.IsStitched) then om=nil end
 if not id or (id~=1422 and id~=22 and not om) then return hidePins("Mapa "..tostring(id).." · abre Western Plaguelands") end
 local sc=map.ScrollContainer
 local c=attempt(map.GetCanvas,map) or (sc and (sc.Child or attempt(sc.GetScrollChild,sc)))
 if not c then return hidePins("Sin lienzo") end
 local w,h=c:GetWidth(),c:GetHeight()
 local r=map:GetEffectiveScale()/c:GetEffectiveScale()
 if w<=0 or h<=0 or r<=0 or r>10 then return hidePins("Esperando dimensiones") end
 local level=math.max(c:GetFrameLevel()+35,(tonumber(om and attempt(om.ArtTopLevel) or 4000) or 4000)+45)
 local count=0
 for i,xy in ipairs(points) do
  local p=pins[i]
  if not p then
   p=CreateFrame("Frame",nil,c)
   local halo=p:CreateTexture(nil,"BACKGROUND",nil,-2)
   halo:SetPoint("TOPLEFT",-1,1);halo:SetPoint("BOTTOMRIGHT",1,-1)
   halo:SetColorTexture(.06,.015,.01,1)
   local ring=p:CreateTexture(nil,"BACKGROUND")
   ring:SetAllPoints();ring:SetColorTexture(1,.93,.45,1)
   local dot=p:CreateTexture(nil,"ARTWORK")
   dot:SetPoint("TOPLEFT",2,-2);dot:SetPoint("BOTTOMRIGHT",-2,2)
   dot:SetColorTexture(.95,.09,.03,1)
   p:EnableMouse(true)
   p:SetScript("OnEnter",function(self)
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    GameTooltip:SetText("Scarlet Spellbinder · 4494")
    GameTooltip:AddLine(i<=7 and "Torre · 7 puntos posibles" or "Camino sur · punto posible",1,.7,.3)
    for j,v in ipairs(points) do
     if (i<=7 and j<=7) or j==i then local m,n=median(j)
      GameTooltip:AddLine(("P%d   %.2f, %.2f"):format(j,v[1],v[2])..(m and ("   ~"..fmt(m).." ("..n..")") or ""),1,1,1) end
    end
    GameTooltip:Show()
   end)
   p:SetScript("OnLeave",function() GameTooltip:Hide() end)
   pins[i]=p
  end
  if canvas~=c then p:SetParent(c) end
  p:SetFrameLevel(level+i)
  local x,y=project(om,id,xy[1]/100,xy[2]/100)
  if x and y then
   local size=(i<=7 and 11 or 14)*r
   p:SetSize(size,size);p:ClearAllPoints()
   p:SetPoint("CENTER",c,"TOPLEFT",w*x,-h*y);p:Show();count=count+1
  else p:Hide() end
 end
 canvas=c
 mapStatus=("Mapa %s · %d/9 puntos · %s"):format(tostring(id),count,om and "OpenMap" or "normal")
end
local function draw()
 local ok,err=pcall(drawPins)
 if not ok then mapStatus="Error de mapa · "..tostring(err) end
end
local plates,seen={},{}
local function readable(v) return not issecretvalue or not issecretvalue(v) end
local recentKills,identified={},{}
local counter=UIParent:CreateFontString(nil,"OVERLAY","GameFontHighlight")
counter:SetPoint("CENTER",UIParent,"CENTER",0,216)
counter:Hide()
local refreshPanel
local function updateCounter()
 local ok,m=pcall(function() return C_Map.GetBestMapForUnit("player") end)
 local visible=history.enabled~=false and ok and readable(m) and (m==1422 or m==22)
 if visible then counter:SetText("Spellbinder  ·  Bajas de sesión: "..(history.kills or 0)) end
 counter:SetShown(not not visible)
end
local function resetKills()
 history.kills=0
 updateCounter()
end
local function countKill(attacker,victim)
 if history.enabled==false or not readable(attacker) or not readable(victim) then return end
 if type(attacker)~="string" or type(victim)~="string" or attacker=="" then return end
 local now=GetTime()
 local id=tonumber(victim:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
 if id~=4494 and not ((not id or id==0) and identified[victim] and now-identified[victim]<5) then return end
 local player=UnitGUID("player")
 if not readable(player) or attacker~=player then
  local pet=UnitGUID("pet")
  if not readable(pet) or attacker~=pet then return end
 end
 if recentKills[victim] and now-recentKills[victim]<15 then return end
 recentKills[victim]=now
 history.kills=(history.kills or 0)+1
 updateCounter()
 if refreshPanel then refreshPanel() end
end
local function inspect(u)
 if history.enabled==false or not UnitExists(u) or UnitIsPlayer(u) then return end
 
 local dead=UnitIsDeadOrGhost(u)
 if not readable(dead) or dead==nil then return end
 if not dead and UnitIsVisible and not UnitIsVisible(u) then return end
 local ok,guid=pcall(UnitGUID,u)
 if not ok then guid=nil end
 local id
 if readable(guid) and type(guid)=="string" then
  id=tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
 end
 if id~=4494 then
  local name=UnitName(u)
  if not readable(name) or name~="Scarlet Spellbinder" then return end
 end
 if readable(guid) and type(guid)=="string" and guid:match("^Creature%-") then identified[guid]=GetTime() end
 local key=(id==4494 and guid) or "Spellbinder"
 local now=GetTime()
 if history.timer~=false then pcall(observe,u,id==4494 and guid or nil,dead,now) end
 if dead then return end
 local prev=seen[key]
 seen[key]=now
 if not prev or now-prev>12 then warn(false) end
end
local function scan()
 for _,cache in ipairs({recentKills,identified}) do
  for k,t in pairs(cache) do if GetTime()-t>20 then cache[k]=nil end end
 end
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
local function toggle(timerOnly)
 if not history.events then initDB() end
 resetWatch()
 if timerOnly then history.timer=history.timer==false
 else history.enabled=history.enabled==false;alert:Hide();seen={} end
 updateClock();updateCounter();pcall(draw)
 print("Crusader · "..(history.enabled==false and "Desactivado" or (history.timer==false and "Solo avisos y mapa" or "Avisos, mapa y cronómetro")))
end
local panel=CreateFrame("Frame",nil,UIParent)
panel.name="RaspuCrusader"
panel:Hide()
local header=panel:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
header:SetPoint("TOPLEFT",18,-18);header:SetText("RaspuCrusader")
local state=panel:CreateFontString(nil,"OVERLAY","GameFontHighlight")
state:SetPoint("TOPLEFT",18,-52)
local function control(x,width)
 local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
 b:SetPoint("TOPLEFT",x,-84);b:SetSize(width,25)
 return b
end
local power,measure,report=control(18,115),control(141,190),control(339,120)
local restart=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
restart:SetPoint("TOPLEFT",18,-125);restart:SetSize(170,25)
restart:SetText("Reiniciar contador")
restart:SetScript("OnClick",function()resetKills();refreshPanel()end)
refreshPanel=function()
 if not history.events then initDB() end
 local on=history.enabled~=false
 state:SetText((on and "Activo" or "En pausa").."  ·  Bajas: "..(history.kills or 0).."  ·  "..#history.samples.." intervalos candidatos")
 power:SetText(on and "Pausar" or "Reanudar")
 measure:SetText(history.timer==false and "Activar cronómetro" or "Parar cronómetro")
 measure:SetEnabled(on)
 report:SetText("Ver historial")
end
power:SetScript("OnClick",function() toggle(false);refreshPanel();if history.enabled then scan() end end)
measure:SetScript("OnClick",function() toggle(true);refreshPanel() end)
report:SetScript("OnClick",stats)
panel:SetScript("OnShow",refreshPanel)
if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
 local category=Settings.RegisterCanvasLayoutCategory(panel,panel.name)
 Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then InterfaceOptions_AddCategory(panel) end
for _,e in ipairs({"PLAYER_LOGIN","UNIT_HEALTH","UNIT_FLAGS","ZONE_CHANGED_NEW_AREA","PLAYER_ENTERING_WORLD","NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","PLAYER_TARGET_CHANGED","UPDATE_MOUSEOVER_UNIT"}) do f:RegisterEvent(e) end
local registered=pcall(f.RegisterEvent,f,"PARTY_KILL")
f:SetScript("OnEvent",function(_,e,u,v)
 if e=="PLAYER_LOGIN" then
  initDB()
  if not registered then print("Crusader · Contador de bajas no disponible en este cliente.") end
 elseif e=="PARTY_KILL" then pcall(countKill,u,v)
 elseif e=="ZONE_CHANGED_NEW_AREA" then resetWatch()
 elseif e=="UNIT_HEALTH" or e=="UNIT_FLAGS" then
  if u and (plates[u] or u=="target" or u=="mouseover") then pcall(inspect,u) end
 elseif e=="NAME_PLATE_UNIT_REMOVED" then if watch[u] then pcall(inspect,u) end;plates[u]=nil;watch[u]=nil
 elseif e=="NAME_PLATE_UNIT_ADDED" then plates[u]=true;pcall(inspect,u)
 elseif e=="PLAYER_ENTERING_WORLD" then if u==true and not v then resetKills() end;resetWatch();plates={};pcall(existing);scan()
 elseif e=="PLAYER_TARGET_CHANGED" then pcall(inspect,"target")
 else pcall(inspect,"mouseover") end
end)
C_Timer.NewTicker(.5,function()
 if alert:IsShown() and GetTime()>=untilTime then alert:Hide() end
 draw()
 if history.enabled~=false then scan();updateClock();updateCounter() end
end)
SLASH_RASPUCRUSADER1="/rcrusader"
SlashCmdList.RASPUCRUSADER=function(arg)
 if arg=="mapa" then draw();print("Crusader · "..mapStatus)
 elseif arg=="tiempos" then stats()
 elseif arg=="alternar" then toggle(false)
 elseif arg=="reloj" then toggle(true)
 elseif arg=="puntos" then
  for i,v in ipairs(points) do print(("%s %d · %.2f, %.2f"):format(i<=7 and "Torre" or "Sur",i,v[1],v[2])) end
 else warn(true) end
end


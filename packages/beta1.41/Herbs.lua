local ADDON,NS=...
local S=RASPUIShared
if not (S and S.modules and S.window and S.widgets and S.cfg and S.live) then return end
local W=S.widgets
local Skin=NS and NS.Skin
if not Skin then return end
if not S.enabled("Rutas") then return end
local legacy=S.openHerbs~=nil
local DATA=NS.HerbData
if not DATA then return end
local herbs,items,nodes={},{},{}
for i,p in ipairs(DATA.plants) do herbs[i]=p.name;items[i]=p.item;nodes[p.object]=i end
local maps=DATA.maps
local mapIndex,kind=1,1
local db,run,idx,angle,pending,last,zone
local mode,layer,count,value,unknown,elapsed,scan=3,0,0,0,0,0,0
local function drag(f)
 f:SetMovable(true);f:EnableMouse(true);f:RegisterForDrag("LeftButton");f:SetClampedToScreen(true)
 f:SetScript("OnDragStart",f.StartMoving);f:SetScript("OnDragStop",f.StopMovingOrSizing)
end
-- Both professions use the mining skin: same typography, palette, chrome,
-- button states, resize grip, and arrow asset. Observation tools remain separate.
local panelID=legacy and "RUIRoutesHerbs" or "RUIHerbs"
local panel=CreateFrame("Frame",panelID,UIParent,"BackdropTemplate")
panel:SetSize(326,584);panel:SetPoint("RIGHT",UIParent,"RIGHT",-109,-161)
panel:SetFrameStrata("DIALOG");drag(panel)
Skin.Panel(panel,true);Skin.Chrome(panel)
local function text(x,y,w,value,size,bold,wrap)
 local t=Skin.Label(panel,nil,"OVERLAY",bold and "GameFontNormal" or "GameFontHighlight")
 W.font(t,size or 13,bold)
 t:SetPoint("TOPLEFT",x,-y);t:SetWidth(w);t:SetJustifyH("LEFT");t:SetWordWrap(not not wrap);t:SetText(value)
 return t
end
local title=text(12,9,92,"Rutas",16,true)
title:SetTextColor(unpack(Skin.Accent))
local zoneTitle=text(111,11,127,"HERBORISTERÍA",12)
zoneTitle:SetTextColor(.864,.828,.744)
local close=Skin.Close(panel,true)
close:ClearAllPoints();close:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-6,-9)
close:SetScript("OnClick",function() panel:Hide() end)
local function button(x,y,w,s,fn,style,h)
 local b=Skin.Button(panel,nil,style)
 b:SetPoint("TOPLEFT",x,-y);b:SetSize(w,h or 22);b:SetText(s)
 b.caption=b:GetFontString();b:SetScript("OnClick",fn)
 return b
end
button(242,6,56,"Inicio",function() panel:Hide();S.home() end)
local stopButton=button(12,551,302,"Detener farmeo",function()
 if S.stopRoutes then S.stopRoutes() end
end,nil,25)
stopButton:SetBackdropColor(.28,.11,.12,1)
stopButton:SetBackdropBorderColor(.65,.27,.27,1)
stopButton.caption:SetTextColor(1,.78,.78)
S.windows[panelID]="Rutas · Herboristería"
table.insert(UISpecialFrames,panelID)
panel:Hide()
S.openHerbs=function() panel:Show() end
local function section(y,title)
 local t=text(12,y,302,title,15,true)
 t:SetTextColor(unpack(Skin.Accent))
end
section(41,"Mapa y planta")
Skin.Block(panel,9,-182,308,54,.126,.133,.148,.78)
local stats=text(15,186,296,"",14,true,true)
local status=text(15,209,296,"",13,false,true)
Skin.Block(panel,12,-244,302,1,.31,.26,.21,1)
section(252,"Observación manual")
local instructions=text(12,363,302,"Marca la planta en tu posición. El botín se registra automáticamente.",12,false,true)
local reminder=text(12,391,302,"Inicio y × mantienen la sesión. Usa Detener farmeo para terminar.",12,false,true)
local info=text(12,419,302,"Sin precios disponibles",12,false,true)
info:SetTextColor(unpack(Skin.Muted))
Skin.Block(panel,12,-451,302,1,.31,.26,.21,1)
local report=text(12,459,302,"Elige capa para comparar observaciones.",13,false,true)
local summary=text(12,492,302,"Sin parejas repetidas",13,false,true)
local hud=CreateFrame("Frame",nil,UIParent);hud:SetPoint("CENTER",0,175);hud:SetSize(210,108);drag(hud);hud:Hide()
local arrow=hud:CreateTexture(nil,"ARTWORK");arrow:SetSize(52,52);arrow:SetPoint("TOP",0,-7);arrow:SetTexture("Interface\\AddOns\\"..ADDON.."\\tmb_arrow")
local function navLabel(y,font,size,color)
 local t=Skin.Label(hud,nil,"OVERLAY",font)
 t:SetPoint("TOP",0,y);t:SetWidth(210);t:SetJustifyH("CENTER")
 W.font(t,size);t:SetTextColor(unpack(color));t:SetShadowColor(0,0,0,1);t:SetShadowOffset(1,-1)
 return t
end
local yards=navLabel(-63,"GameFontHighlight",13,{1,1,1})
local target=navLabel(-80,"GameFontHighlightSmall",13,{.84,.80,.71})
local blanks,picks,chosen={},{},nil
local epoch=0
local route,base,study
local lastManual,lastAuto
local selector,mapButton,plantButton,start,choiceMenu,layerButton
local dropdown,optionButtons=nil,{}
local function resetTrial()
 epoch=epoch+1;blanks={};picks={};pending=nil;lastManual=nil;lastAuto=nil;last=nil
end
local function valid(v)
 return (not issecretvalue or not issecretvalue(v)) and type(v)=="number" and v==v
end
local aliases={[36]=1428,[83]=1452,[76]=1447,[78]=1449}
local fallback={[1428]={29.29163,19.5208},[1448]={57.5,38.33},[1423]={40.3125,26.875},[1452]={69.5,46.3},[1447]={50.7084,33.8125},[1449]={37,24.6666}}
local sx,sy,approx=29.29163,19.5208,true
local function map()return maps[mapIndex] end
local function scale()
 local ok,w,h=pcall(function() return C_Map.GetMapWorldSize(map().id) end)
 if ok and valid(w) and valid(h) and w>0 and h>0 then sx,sy,approx=w/100,h/100,false
 else sx,sy,approx=fallback[map().id][1],fallback[map().id][2],true end
end
local function pos()
 local ok,m=pcall(C_Map.GetBestMapForUnit,"player")
 if not ok or not valid(m) or (aliases[m] or m)~=map().id then return end
 local ok,p=pcall(C_Map.GetPlayerMapPosition,m,"player")
 if ok and p then local good,x,y=pcall(p.GetXY,p);if good and valid(x) and valid(y) and x+y>0 and x>=0 and x<=1 and y>=0 and y<=1 then return x*100,y*100 end end
end
local function dist(x,y,q)
 local a,b=(q[1]-x)*sx,(y-q[2])*sy
 return math.sqrt(a*a+b*b),a,b
end
local function bucket(root,m,k)
 root[m]=root[m] or {};root[m][k]=root[m][k] or {};return root[m][k]
end
local function studyFor(m,k)
 if m==1428 and k==1 then return db.trial136 end
 local s=bucket(db.trials141,m,k)
 s.events=s.events or {};s.links=s.links or {};return s
end
local function rank()
 chosen=nil
 local best=1
 for key,v in pairs(study.links) do
  if type(v.n)=="number" and (v.n>best or (v.n==best and chosen and key<chosen)) then best=v.n;chosen=key end
 end
 summary:SetText(chosen and ("Hipótesis "..chosen.." · "..best.." repeticiones") or "Sin parejas repetidas")
end
local function refreshRoute()
 selector.caption:SetText((mode==3 and "Test" or mode==4 and "Pareja" or "Circuito").." · "..#route)
end
local function insertPoint(q)
 if #base==0 then base[1]=q;return end
 local best,slot=math.huge,1
 for i,a in ipairs(base) do
  local b=base[i%#base+1]
  local extra=dist(q[1],q[2],a)+dist(q[1],q[2],b)-dist(a[1],a[2],b)
  if extra<best then best=extra;slot=i+1 end
 end
 table.insert(base,slot,q)
 if route==base and idx and idx>=slot then idx=idx+1 end
end
local function learn(x,y)
 if not x or not y or x<=0 or x>=100 or y<=0 or y>=100 then return end
 for _,p in ipairs(base) do if dist(x,y,p)<=14 then return end end
 local learned=bucket(db.learned141,map().id,kind)
 local q={x,y,("L%03d"):format(#learned+1)}
 learned[#learned+1]=q;insertPoint(q);refreshRoute()
end
local function build()
 scale();base={}
 for _,p in ipairs(map().plants[kind].stops) do base[#base+1]=p end
 route=base;idx=nil;angle=nil;mode=3
 for _,p in ipairs(bucket(db.learned141,map().id,kind)) do insertPoint(p) end
 study=studyFor(map().id,kind)
 mapButton.caption:SetText(map().name)
 plantButton.caption:SetText(herbs[kind])
 refreshRoute();rank()
 report:SetText("Elige capa para comparar observaciones.")
end
local function setRunning(active)
 resetTrial();run=not not active;S.burningHerbRun=run
 start.caption:SetText(run and "Pausar" or "Continuar")
 if not run then hud:Hide();zone=false end
 status:SetText(run and "Registro activo · "..map().name or "Registro en pausa")
end
S.stopHerbs=function()
 setRunning(false);panel:Hide()
end
local function firstPlant(m)
 for i=1,#herbs do if m.plants[i] then return i end end
end
local function selectProfile(mi,k)
 if not db then return end
 setRunning(false)
 mapIndex=mi;kind=k;layer=0;layerButton.caption:SetText("Capa · ?");count,value,unknown,elapsed=0,0,0,0
 db.selected141={map=map().id,plant=kind}
 build()
 status:SetText("Seleccionado · Pulsa Iniciar")
end
-- Explicit dropdowns, anchored inside the same panel and above all controls.
local function showChoices(anchor,choices,onSelect)
 if choiceMenu then choiceMenu:Hide();choiceMenu=nil end
 if not dropdown then
  dropdown=CreateFrame("Frame",nil,panel,"BackdropTemplate")
  dropdown:SetFrameLevel(panel:GetFrameLevel()+30);dropdown:SetFrameStrata("DIALOG")
  dropdown:SetBackdrop({bgFile=S.white,edgeFile=S.white,edgeSize=1})
  dropdown:SetBackdropColor(.056,.061,.071,1);dropdown:SetBackdropBorderColor(.49,.37,.24,1)
  dropdown:EnableMouse(true)
 end
 local m=dropdown
 m:ClearAllPoints();m:SetPoint("TOPLEFT",anchor,"BOTTOMLEFT",0,-2);m:SetSize(302,#choices*25+8)
 for i,c in ipairs(choices) do
  local b=optionButtons[i]
  if not b then b=Skin.Button(m);optionButtons[i]=b end
  b:SetSize(292,23);b:ClearAllPoints();b:SetPoint("TOPLEFT",5,-4-(i-1)*25);b:SetText(c.name)
  b:SetScript("OnClick",function()m:Hide();choiceMenu=nil;onSelect(c.value)end)
  b:Show()
 end
 for i=#choices+1,#optionButtons do optionButtons[i]:Hide() end
 choiceMenu=m;m:Show()
end
panel:HookScript("OnHide",function()if choiceMenu then choiceMenu:Hide();choiceMenu=nil end end)
mapButton=button(12,65,302,"Mapa",function(self)
 local options={}
 for i,m in ipairs(maps) do options[#options+1]={name=m.name,value=i} end
 showChoices(self,options,function(i)selectProfile(i,maps[i].plants[kind] and kind or firstPlant(maps[i]))end)
end)
plantButton=button(12,93,302,"Planta",function(self)
 local options={}
 for i,h in ipairs(herbs) do if map().plants[i] then options[#options+1]={name=h,value=i} end end
 showChoices(self,options,function(i)selectProfile(mapIndex,i)end)
end)
local function nextStop() if route and #route>0 then idx=(idx or 0)%#route+1 end end
start=button(12,127,145,"Iniciar",function()
 if not db then return end
 if not run and NS.Interface and NS.Interface.StopFarm then NS.Interface.StopFarm() end
 setRunning(not run)
end,"primary")
selector=button(169,127,145,"Test",function()
 if not db then return end
 resetTrial();mode=mode==3 and 1 or 3;route=base;idx=nil;refreshRoute()
end)
button(12,155,145,"Siguiente",nextStop)
button(169,155,145,"Nueva sesión",function()
 resetTrial();count,value,unknown,elapsed=0,0,0,0;idx=nil;status:SetText("Historial conservado")
end)
layerButton=button(12,277,302,"Capa · ?",function(self)
 resetTrial();layer=(layer+1)%31;self.caption:SetText("Capa · "..(layer==0 and "?" or layer))
end)
-- No inference across map, plant, layer or session. Candidate links are not confirmed groups.
local function inspect(event,k,x,y,t,l,source)
 if k~=kind or (event~="VACIO" and event~="VISTA" and event~="RECOGIDA") then return end
 local near,r=nil,14.01
 for _,q in ipairs(base) do local m=dist(x,y,q);if m<r then near=q;r=m end end
 if not near then report:SetText("Fuera de parada. Se guardó la posición.");return end
 local id=near[3]
 local log={id=id,x=x,y=y,t=t,layer=l,event=event,serial=db.serial,manual=source=="manual",map=map().id,plant=k}
 table.insert(study.events,log)
 if l==0 or l~=layer then
  report:SetText(id.." · Sin capa válida");if idx and route[idx] and route[idx][3]==id and event~="VACIO" then nextStop() end;return
 end
 local note=id.." · "..event
 if event=="VACIO" then
  blanks[id]=t
  if picks[id] then picks[id].lastEmpty=t end
 else
  local pick=picks[id]
  if pick and t>pick.t and t-pick.t<=900 then
   local key=pick.id.." > "..id
   local v=study.links[key] or {n=0};study.links[key]=v;v.n=v.n+1
   log.source=pick.serial;log.before=pick.before;log.lastEmpty=pick.lastEmpty;log.delay=t-pick.t
   note=key.." · +"..log.delay.." s · "..v.n.." indicios";rank()
  end
  blanks[id]=nil;picks[id]=nil
  if event=="RECOGIDA" then
   picks={}
   for target,when in pairs(blanks) do
    if when<t and t-when<=900 then picks[target]={id=id,t=t,before=when,serial=db.serial} end
   end
   blanks={}
  end
 end
 report:SetText(note)
 if idx and route[idx] and route[idx][3]==id and event~="VACIO" then nextStop() end
end
local function record(event,k,x,y,loot,stamp,l)
 if not x then status:SetText("Sin posición en "..map().name);return end
 db.serial=db.serial+1
 -- RH1 records are untouched; RH2 adds canonical map ID and selected plant.
 local row=table.concat({"RH2",db.id,db.serial,stamp or GetServerTime(),map().id,l or layer,event,k,math.floor(x*100+.5),math.floor(y*100+.5),loot or "",kind},",")
 db.rows[#db.rows+1]=row
 inspect(event,k,x,y,stamp or GetServerTime(),l or layer,loot)
 status:SetText(event.." · "..(herbs[k] or "Origen incierto").." · #"..db.serial)
end
local function mark(event)
 if not run then status:SetText("Pulsa Iniciar para registrar");return end
 local x,y=pos();if not x then return end
 record(event,kind,x,y,"manual")
 if event=="VACIO" and mode>=3 and idx and dist(x,y,route[idx])<=14 then nextStop() end
end
button(12,304,145,"Vacío",function()mark("VACIO")end)
button(169,304,145,"Vista",function()mark("VISTA")end)
button(12,331,145,"Recogida manual",function()
 if not run then return end
 local x,y=pos();if not x then return end
 local t=GetServerTime()
 for _,r in ipairs({lastManual or false,lastAuto or false}) do
  if r and r.k==kind and math.abs(t-r.t)<15 and dist(x,y,{r.x,r.y})<20 then report:SetText("Recogida ya registrada.");return end
 end
 learn(x,y)
 lastManual={x=x,y=y,t=t,k=kind};count=count+1
 record("RECOGIDA",kind,x,y,"manual")
end)
button(169,331,145,"Revisar vacío",function()
 if not run then return end
 local x,y=pos();if not x then return end
 local best,slot=math.huge,nil
 for i,q in ipairs(route) do
  local p=picks[q[3]]
  if p and GetServerTime()-p.t<=900 and dist(x,y,q)<best then best=dist(x,y,q);slot=i end
 end
 if slot then idx=slot else report:SetText("Sin vacío previo a una recogida reciente.")end
end)
button(12,521,302,"Probar pareja",function()
 if not chosen then report:SetText("Faltan dos secuencias de la misma pareja.");return end
 local a,b=chosen:match("^(%w+) > (%w+)$");local pair={}
 for _,v in ipairs(base) do if v[3]==a then pair[1]=v elseif v[3]==b then pair[2]=v end end
 if pair[1] and pair[2] then resetTrial();route=pair;mode=4;idx=1;refreshRoute() end
end)
local function navigate(dt)
 local x,y=pos()
 if not x then if zone then resetTrial() end;hud:Hide();zone=false;return end
 zone=true
 if not idx then
  local best=math.huge
  for i,q in ipairs(route) do local d=dist(x,y,q);if d<best then best=d;idx=i end end
 end
 if not idx then hud:Hide();return end
 local d,a,b=dist(x,y,route[idx])
 if mode==1 and d<14 then nextStop();d,a,b=dist(x,y,route[idx]) end
 local facing=GetPlayerFacing();if not valid(facing) then facing=nil end
 local goal=math.atan2(-a,b)-(facing or 0);angle=angle or goal
 angle=angle+((goal-angle+math.pi)%(2*math.pi)-math.pi)*(1-math.exp(-dt*17))
 hud:Show();arrow:SetRotation(angle);arrow:SetVertexColor(.93,.67,.39)
 if scan<=0 then
  yards:SetText((approx and "~" or "")..math.floor(d+.5).." yd")
  target:SetText((facing and "" or "N arriba · ")..route[idx][3].."  "..idx.."/"..#route)
 end
end
local function inventory(i)
 return (C_Item and C_Item.GetItemCount or GetItemCount)(items[i],false) or 0
end
local function capture()
 if pending or not run then return end
 local x,y=pos();if not x then return end
 local p={epoch=epoch,m=map().id,x=x,y=y,t=GetServerTime(),layer=layer,before={},allowed={},k=0}
 for slot=1,GetNumLootItems() do
  local id=tonumber((GetLootSlotLink(slot) or ""):match("item:(%d+)"))
  for i,item in ipairs(items) do if id==item then
   local _,_,qty=GetLootSlotInfo(slot)
   p.allowed[i]=(p.allowed[i] or 0)+(qty or 1);p.before[i]=inventory(i)
   local sources={pcall(GetLootSourceInfo,slot)}
   if sources[1] then for j=2,#sources do
    local guid=sources[j]
    if type(guid)=="string" then
     if guid:find("^Creature") then return end
     local obj=tonumber(guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
     if nodes[obj] then
      if p.guid and p.guid~=guid then p.k=0;p.ambiguous=true
      elseif not p.ambiguous then p.k=nodes[obj];p.guid=guid end
     end
    end
   end end
  end end
 end
 if next(p.allowed) then pending=p end
end
local function settle(p)
 if not run or p.epoch~=epoch or p.m~=map().id or not pos() then return end
 local found=false;local loot={}
 for i=1,#items do loot[i]=0 end
 for i,n in pairs(p.allowed) do
  local q=math.min(n,inventory(i)-p.before[i])
  if q>0 then
   found=true;loot[i]=q
   local api=Auctionator and Auctionator.API and Auctionator.API.v1
   local ok,price=pcall(api and api.GetAuctionPriceByItemID,"Rutas",items[i])
   if ok and valid(price) and price>0 then value=value+price*q else unknown=unknown+q end
  end
 end
 if not found then return end
 local event="DUDOSO"
 if p.k>0 then
  if last and last.guid==p.guid and p.t-last.t<15 then event="EXTRA"
  elseif lastManual and lastManual.k==p.k and math.abs(p.t-lastManual.t)<15 and dist(p.x,p.y,{lastManual.x,lastManual.y})<20 then event="BOTIN"
  else event="RECOGIDA";count=count+1 end
  last=p;lastAuto=p
  if event=="RECOGIDA" and p.k==kind then learn(p.x,p.y) end
 end
 record(event,p.k,p.x,p.y,table.concat(loot,":"),p.t,p.layer)
end
local driver=CreateFrame("Frame")
for _,e in ipairs({"PLAYER_LOGIN","LOOT_READY","LOOT_OPENED","LOOT_CLOSED"}) do driver:RegisterEvent(e) end
driver:SetScript("OnEvent",function(_,e)
 if e=="PLAYER_LOGIN" then
  RaspuRutasHerbsDB=RaspuRutasHerbsDB or RaspuHerbsDB or {id=GetServerTime().."-"..math.random(100000,999999),serial=0,rows={}}
  db=RaspuRutasHerbsDB
  db.trial136=db.trial136 or {events={},links={}}
  db.trials141=db.trials141 or {};db.learned141=db.learned141 or {}
  db.rows=db.rows or {};db.serial=db.serial or 0
  local saved=db.selected141
  if saved then for i,m in ipairs(maps) do if m.id==saved.map and m.plants[saved.plant] then mapIndex=i;kind=saved.plant;break end end end
  build()
  -- Preserve known legacy locations and D01-D23 identifiers, without mutating RH1 or trial136.
  if not db.imported141 then
   local oldMap,oldKind=mapIndex,kind
   mapIndex,kind=1,1;build()
   for _,sample in ipairs(db.rows) do
    local x,y=sample:match("^RH1,[^,]+,%d+,%d+,%d+,RECOGIDA,1,(%d+),(%d+),")
    if x then learn(tonumber(x)/100,tonumber(y)/100) end
   end
   db.imported141=true;mapIndex,kind=oldMap,oldKind;build()
  end
  status:SetText("Historial local · "..#db.rows.." observaciones");panel:Hide()
 elseif e=="LOOT_CLOSED" then
  local p=pending;pending=nil
  if p then C_Timer.After(.35,function()local ok=pcall(settle,p);if not ok then status:SetText("Botín no verificable")end end) end
 else pcall(capture) end
end)
driver:SetScript("OnUpdate",function(_,dt)
 if not db then return end
 scan=scan-dt
 if run and (zone or scan<=0) then
  local ok=pcall(navigate,dt)
  if not ok then hud:Hide();zone=false end
  if zone then elapsed=elapsed+dt end
 end
 if scan<=0 then
  scan=.2
  info:SetText(unknown>0 and ("* Sin precio para "..unknown.." unidades. Estimación parcial.") or "Valor estimado con Auctionator · Paradas de búsqueda.")
  local rate=value>0 and string.format("%.1f g/h",value*.36/math.max(1,elapsed)) or "Sin precio"
  stats:SetText(run and not zone and ("Ve a "..map().name) or string.format("%02d:%02d · %d nodos · %s",math.floor(elapsed/60),math.floor(elapsed%60),count,rate))
 end
end)

local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Farm") then return end
local packageName = ...
local Suite = _G.RASPUIShared
if Suite.legacy.Farm then return end
local addon=packageName
local white="Interface/Buttons/WHITE8X8"
local function rect(p,x,y,w,h,r,g,b)
 local t=p:CreateTexture(nil,"BACKGROUND")
 t:SetPoint("TOPLEFT",x,-y) t:SetSize(w,h) t:SetColorTexture(r,g,b,1)
 return t
end
local function font(t,n,b)
 t:SetFont(b and RASPUIShared.bold or RASPUIShared.font,n,"")
end
local function text(p,x,y,w,s,n,b)
 local t=p:CreateFontString(nil,"OVERLAY","GameFontHighlight")
 font(t,n or 13,b) t:SetPoint("TOPLEFT",x,-y) t:SetWidth(w) t:SetJustifyH("LEFT") t:SetWordWrap(false) t:SetText(s)
 return t
end
local function control(p,x,y,w,s,fn)
 local b=CreateFrame("Button",nil,p)
 b:SetPoint("TOPLEFT",x,-y) b:SetSize(w,25)
 rect(b,0,0,w,25,.25,.23,.21)
 b.fill=rect(b,1,1,w-2,23,.135,.142,.159)
 b:SetHighlightTexture(white) b:GetHighlightTexture():SetVertexColor(.93,.67,.39,.2)
 b.caption=text(b,2,4,w-4,s,13) b.caption:SetJustifyH("CENTER")
 b:SetScript("OnClick",fn)
 return b
end
local f=CreateFrame('Frame','RaspuFarmFrame',UIParent)
f:SetSize(260,87); f:SetPoint('CENTER',-340,150); f:SetClampedToScreen(true)
f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag('LeftButton')

local baseFill=f:CreateTexture(nil,"BACKGROUND",nil,-1)
baseFill:SetAllPoints(f) baseFill:SetColorTexture(.056,.061,.071,1)
local band=rect(f,1,1,258,26,.091,.099,.111)
local edges={}
for _,y in ipairs({0,86}) do edges[#edges+1]=rect(f,0,y,260,1,.49,.37,.24) end
rect(f,0,1,1,85,.49,.37,.24)
local right=rect(f,0,1,1,85,.49,.37,.24)
right:ClearAllPoints() right:SetPoint('TOPRIGHT',0,-1)
edges[3]=rect(f,0,27,260,1,.42,.33,.23)
local stripe=f:CreateTexture(nil,'BORDER')
stripe:SetSize(64,2) stripe:SetPoint('TOPLEFT',1,-27)
local function label(y,size,x,anchor)
 local t=f:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall')
 font(t,size,size==15) t:SetPoint(anchor,x,y) return t
end
local icon=f:CreateTexture(nil,'ARTWORK')
icon:SetTexture('Interface\\Icons\\INV_Misc_Bag_10')
icon:SetSize(17,17); icon:SetPoint('TOPLEFT',9,-6)
local title=label(-8,13,32,'TOPLEFT')
title:SetWidth(134); title:SetWordWrap(false); title:SetJustifyH('LEFT')
title:SetTextColor(.91,.73,.54)
local function field(x,name)
 local h=label(-31,12,x,'TOPLEFT')
 h:SetText(name); h:SetTextColor(.78,.79,.82)
 return label(-46,15,x,'TOPLEFT'),h
end
local clock=field(10,LL("Tiempo"))
local rep=field(88,'Rep')
local coins,valueLabel=field(153,LL("Valor del botín"))
local hourly=label(-65,12,153,'TOPLEFT')
hourly:SetWordWrap(false)
local db,started,toggle
local function reputation(msg)
 for _,key in ipairs({'FACTION_STANDING_INCREASED','FACTION_STANDING_INCREASED_BONUS','FACTION_STANDING_INCREASED_ACH_BONUS','FACTION_STANDING_INCREASED_ACCOUNT_WIDE'}) do
  local fmt=_G[key]
  if type(fmt)=='string' then
   local p=fmt:gsub('%%%d+%$','%%'):gsub('([%(%)%.%+%-%*%?%[%]%^%$])','%%%1'):gsub('%%s','.-'):gsub('%%d','(%%d+)')
   local n=msg:match('^'..p..'$')
   if tonumber(n) then return tonumber(n) end
  end
 end
 return 0
end
local function price(link)
 local info=C_Item and C_Item.GetItemInfo or GetItemInfo
 if info then return select(11,info(link)) end
end
local function resolve(id)
 for link,n in pairs(db.pending) do
  if not id or tonumber(link:match('item:(%d+)'))==id then
   local unit=price(link)
   if type(unit)=='number' then
    db.prices[link]=unit; db.vendor=db.vendor+unit*n
    db.pending[link]=nil
   end
  end
 end
end
local function amount(msg,fmt)
 if not fmt then return 0 end
 local pattern=fmt:gsub('%%%d+%$','%%'):gsub('([%(%)%.%+%-%*%?%[%]%^%$])','%%%1'):gsub('%%d','(%%d+)')
 return tonumber(msg:match(pattern)) or 0
end
local function lootMoney(msg)
 return amount(msg,GOLD_AMOUNT)*10000+amount(msg,SILVER_AMOUNT)*100+amount(msg,COPPER_AMOUNT)
end
local function elapsed() return db.elapsed+(started and GetTime()-started or 0) end
local function money(n,size)
 return '|cffffffff'..Suite.money(n,size or 11)..'|r'
end

local panel=CreateFrame('Frame','RaspuFarmLedger',UIParent,'BackdropTemplate')
panel:SetSize(930,606)
panel:SetFrameStrata('DIALOG')
panel:SetClampedToScreen(true)
panel:EnableMouse(true) panel:EnableMouseWheel(true)
panel:SetMovable(true) panel:RegisterForDrag('LeftButton')
panel:SetScript('OnDragStart',panel.StartMoving)
panel:SetScript('OnDragStop',function(self)
 self:StopMovingOrSizing()
 local x,y=self:GetCenter()
 local z=self:GetEffectiveScale()/UIParent:GetEffectiveScale()
 db.windowX=x*z-UIParent:GetWidth()/2
 db.windowY=y*z-UIParent:GetHeight()/2
end)
panel:Hide()
table.insert(UISpecialFrames,'RaspuFarmLedger')
panel:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1})
panel:SetBackdropColor(.056,.061,.071,1) panel:SetBackdropBorderColor(.49,.37,.24,1)
local function bar(...) rect(panel,...) end
bar(1,1,197,604,.082,.086,.096) bar(198,1,1,604,.31,.26,.21)
bar(199,1,730,92,.091,.099,.111) bar(199,93,730,1,.42,.33,.23)
bar(199,93,121,2,.29,.76,.71) bar(1,93,197,1,.31,.26,.21)
bar(1,561,928,1,.31,.26,.21) bar(58,25,1,43,.48,.37,.25)
text(panel,18,19,39,'|cffe9bb8aR|r',36,true)
text(panel,74,22,112,'RASPU',21,true) text(panel,74,53,112,'FARM',12)
text(panel,18,112,164,"|cffe9bb8a"..LL("SESIÓN").."|r",12)
local session=text(panel,18,139,168,'',15)
local reputationText=text(panel,18,166,168,'')
local cash=text(panel,18,193,169,'')
local vendor=text(panel,18,220,169,'')
bar(16,309,164,1,.25,.24,.23)
text(panel,18,327,165,'|cffe9bb8aSUBASTAS|r',12)
text(panel,18,429,165,"|cffe9bb8a"..LL("ESCALA DEL REGISTRO").."|r",12)
local percent=text(panel,79,461,55,'')

text(panel,18,578,165,'|cffe9bb8aRASPU|r    2.0.0 Beta 1.15',12)
text(panel,226,17,410,LL("Registro de botín"),23,true)
local subtitle=text(panel,227,56,652,'')
local footer=text(panel,221,576,564,'',12)
for _,v in ipairs({{224,LL("Hora"),52},{281,LL("Origen"),92},{376,LL("Botín"),175},{563,LL("Cant."),50},{611,LL("Vendedor"),134},{751,LL("AH neta"),148}}) do
 local t=text(panel,v[1],108,v[3],'|cffe9bb8a'..v[2]..'|r',12)
 if v[1]>=611 then t:SetJustifyH('RIGHT') end
end
bar(211,451,706,1,.31,.26,.21)
local grossText=text(panel,223,463,325,'')
local netText=text(panel,562,463,347,'')
local totalText=text(panel,223,492,325,'')
local mixedText=text(panel,562,492,347,'')
local status=text(panel,223,530,688,'',12)
local function place()
 local z=math.min((db.windowScale or 100)/100,UIParent:GetWidth()/948,UIParent:GetHeight()/624)
 panel:SetScale(z) panel:ClearAllPoints()
 panel:SetPoint('CENTER',UIParent,'CENTER',(db.windowX or 0)/z,(db.windowY or 0)/z)
 percent:SetText((db.windowScale or 100)..'%')
end
local showAH,ahCache=false,nil
local refresh
local function api()
 return Auctionator and Auctionator.API and Auctionator.API.v1
end
local function quote(link)
 local info=C_Item and C_Item.GetItemInfo or GetItemInfo
 if not info then return nil,LL("Pendiente") end
 local name,_,_,_,_,_,_,_,_,_,_,class,_,bind=info(link)
 if bind==1 or bind==4 or bind==7 or bind==8 or bind==9 or class==12 then return nil,LL("Ligado/misión") end
 if not name then return nil,LL("Pendiente") end
 local a=api()
 local failed=false
 local function ask(fn,arg)
  if type(fn)=='function' and arg then
   local ok,v=pcall(fn,'RASPUI',arg)
   if not ok then failed=true end
   if ok and type(v)=='number' and v>0 then return v end
  end
 end
 local v=a and ask(a.GetAuctionPriceByItemLink,link)
 if not v and a and not link:match('item:%d+:%d*:%d*:%d*:%d*:%d*:%-?[1-9]') then
  v=ask(a.GetAuctionPriceByItemID,tonumber(link:match('item:(%d+)')))
 end
 if not v and type(Atr_GetAuctionBuyout)=='function' then
  local ok,p=pcall(Atr_GetAuctionBuyout,link)
  if ok and type(p)=='number' and p>0 then v=p end
 end
 if v then return v end
 if failed then return nil,LL("Error API") end
 if not (a and (a.GetAuctionPriceByItemLink or a.GetAuctionPriceByItemID) or Atr_GetAuctionBuyout) then return nil,LL("Sin Auctionator") end
 return nil,LL("Sin precio")
end
local function estimate()
 local counts,quotes={},{}
 local gross,other,missing,bound,known=0,0,0,0,0
 for _,entry in ipairs(db.log) do
  if entry.link then counts[entry.link]=(counts[entry.link] or 0)+entry.count end
 end
 for link,count in pairs(counts) do
  local ok,p,why=pcall(quote,link)
  if not ok then p=nil; why=LL("Sin datos") end
  quotes[link]={unit=p,reason=why}
  if p then
   gross=gross+p*count
   known=known+count
  else
   if why==LL("Ligado/misión") then bound=bound+count else missing=missing+count end
   other=other+(db.prices[link] or 0)*count
  end
 end
 local net=math.floor(gross*(100-db.cut)/100)
 return quotes,gross,net,other,missing,bound,known
end
local function untracked()
 local old=db.vendor
 for _,entry in ipairs(db.log) do
  if entry.link then old=old-(db.prices[entry.link] or 0)*entry.count end
 end
 return math.max(0,old)
end
local function updateAH()
 local q,g,n,other,missing,bound,known=estimate()
 local a=api()
 local available=(a and (a.GetAuctionPriceByItemLink or a.GetAuctionPriceByItemID)) or Atr_GetAuctionBuyout
 local function show(value) return known>0 and money(value) or '—' end
 grossText:SetText(LL("AH bruta").."   "..show(g))
 netText:SetText(LL("AH neta (-")..db.cut..'%)   '..show(n))
 totalText:SetText(LL("AH neta + monedas").."   "..show(n+db.gold))
 mixedText:SetText(LL("Con resto al vendedor").."   "..money(n+db.gold+other+untracked()))
 status:SetText((available and 'Auctionator' or "|cffff8866"..LL("Auctionator no disponible").."|r").."   ·   "..LL("Con precio")..": "..known.."   ·   "..LL("Sin datos")..": "..missing.."   ·   "..LL("Ligados/misión")..": "..bound..(next(db.pending) and "   ·   "..LL("Pendiente") or ''))
 return q
end


local notice=text(panel,222,247,678,'',16,true)
local help=text(panel,222,277,678,'')
notice:SetJustifyH('CENTER') help:SetJustifyH('CENTER')
local rows,offset={},0
for i=1,10 do
 local row=CreateFrame('Button',nil,panel)
 row:SetSize(705,30) row:SetPoint('TOPLEFT',211,-131-31*(i-1))
 if i%2==0 then rect(row,0,0,705,30,.098,.103,.116) else rect(row,0,0,705,30,.073,.079,.089) end
 row:SetHighlightTexture(white) row:GetHighlightTexture():SetVertexColor(.93,.67,.39,.2)
 row.time=text(row,13,6,52,'')
 row.source=text(row,70,6,92,'')
 row.pic=row:CreateTexture(nil,'ARTWORK')
 row.pic:SetSize(20,20) row.pic:SetPoint('TOPLEFT',165,-5) row.pic:SetTexCoord(.07,.93,.07,.93)
 row.name=text(row,192,6,156,'')
 row.qty=text(row,352,6,43,'')
 row.ah=text(row,540,6,148,'') row.ah:SetJustifyH('RIGHT')
 row.value=text(row,400,6,134,'') row.value:SetJustifyH('RIGHT')
 row:SetScript('OnEnter',function(self)
  if self.entry then
   GameTooltip:SetOwner(self,'ANCHOR_RIGHT')
   if self.entry.link then GameTooltip:SetHyperlink(self.entry.link) else GameTooltip:SetText(LL("Monedas")) end
   GameTooltip:AddLine(self.entry.zone or '')
   GameTooltip:Show()
  end
 end)
 row:SetScript('OnLeave',function() GameTooltip:Hide() end)
 rows[i]=row
end
local function draw()
 if not db or not panel:IsShown() then return end
 local quotes=updateAH()
 local n=#db.log
 offset=math.max(0,math.min(offset,n-10))
 local old=untracked()

 subtitle:SetText((started and "|cff57dbcb"..LL("En marcha").."|r" or "|cffe9bb8a"..LL("En pausa").."|r")..'   •   '..(GetRealZoneText() or '')..'   •   '..n.." "..LL("entradas"))
 notice:SetText(n==0 and (started and LL("Esperando el primer botín") or LL("Pulsa > en el panel para iniciar el registro")) or '')
 help:SetText(n==0 and (old>0 and LL("El botín anterior solo conserva su valor de vendedor.") or LL("Los precios se consultan al recoger objetos.")) or '')
 for i,r in ipairs(rows) do
  local a=db.log[n-offset-i+1]
  r.entry=a
  if a then
   local info=C_Item and C_Item.GetItemInfo or GetItemInfo
   local tex
   if a.link and info then tex=select(10,info(a.link)) end
   r.pic:SetTexture(a.cash and 133784 or tex or 134400)
   r.time:SetText(a.time)
   r.source:SetText(LL(a.source))
   r.name:SetText(a.link or "|cffffce55"..LL("Monedas").."|r")
   r.qty:SetText(a.count or '')
   local v=a.cash or db.prices[a.link]
   r.value:SetText(v and money(v*(a.count or 1),10) or '...')
   local q=quotes[a.link]
   r.ah:SetText(q and (q.unit and money(math.floor(q.unit*a.count*(100-db.cut)/100),10) or q.reason) or '—')
   r:Show()
  else r:Hide() end
 end
 footer:SetText(old>0 and (LL("Sin detalle para AH")..": "..money(old).." "..LL("(valor de vendedor)")) or n==0 and LL("Sin entradas") or ((offset+1)..' – '..math.min(n,offset+10)..' de '..n.."   ·   "..LL("Rueda para desplazarte")))
end
local function move(delta)
 offset=math.max(0,math.min(offset+delta,math.max(0,#db.log-10)))
 draw()
end
panel:SetScript('OnMouseWheel',function(_,d) move(-d*3) end)

control(panel,17,491,164,LL("Centrar ventanas"),function()
 if not db then return end
 db.windowX=nil; db.windowY=nil; place()
 f:ClearAllPoints(); f:SetPoint('CENTER'); db.pos=nil; f:Show()
end)
control(panel,17,522,164,"<  "..LL("Panel principal"),function() Suite.home() end)
control(panel,888,12,28,'X',function() panel:Hide() end)
for _,v in ipairs({-1,1}) do
 control(panel,v<0 and 808 or 865,572,50,v<0 and '<' or '>',function() move(v*10) end)
 control(panel,v<0 and 17 or 138,457,43,v<0 and '−' or '+',function()
  db.windowScale=math.max(70,math.min(125,(db.windowScale or 100)+v*5)) place()
 end)
end
local cut=control(panel,17,384,164,'',function(self)
 db.cut=db.cut==5 and 15 or 5
 self.caption:SetText(LL("Comisión").."   "..db.cut..'%') draw()
end)
control(panel,17,351,164,LL("Actualizar AH"),function() ahCache=nil refresh() draw() end)
local function openPanel()
 offset=0 place() panel:Show() cut.caption:SetText(LL("Comisión").."   "..db.cut..'%')
 refresh() draw()
end
local bag=CreateFrame('Button',nil,f)
bag:SetSize(23,23)
bag:SetPoint('CENTER',icon,'CENTER')
bag:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square','ADD')
bag:SetScript('OnEnter',function(self)
 GameTooltip:SetOwner(self,'ANCHOR_TOP'); GameTooltip:SetText(LL("Registro de botín")); GameTooltip:Show()
end)
bag:SetScript('OnLeave',function() GameTooltip:Hide() end)
bag:SetScript('OnClick',function()
 GameTooltip:Hide()
 if panel:IsShown() then panel:Hide(); return end
 if not db then return end
 openPanel()
end)
f:SetScript('OnHide',function() panel:Hide() end)
local hint,expiry,slots,open=nil,0,{},false
local function clearSource()
 hint,expiry,slots,open=nil,0,{},false
end
local function spellSource(id)
 local name=C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id) or (GetSpellInfo and GetSpellInfo(id))
 local kinds={['Mining']='Minería',['Minería']='Minería',['Herbalism']='Plantas',['Herb Gathering']='Plantas',['Herboristería']='Plantas',['Recolectar hierbas']='Plantas',['Opening']='Apertura',['Abrir']='Apertura',['Abriendo']='Apertura'}
 local kind=kinds[name] or ({[2575]='Minería',[2366]='Plantas',[3365]='Apertura'})[id]
 if kind then hint=kind; expiry=GetTime()+2 end
end
local function readSlots()
 if GetTime()>expiry then hint=nil end
 slots={}; open=true
 for i=1,GetNumLootItems() do
  local link=GetLootSlotLink(i)
  local guid=GetLootSourceInfo and GetLootSourceInfo(i)
  local kind=type(guid)=='string' and guid:match('^(%a+)')
  local source
  if kind=='Item' or kind=='Container' then source='Caja'
  elseif kind=='Creature' or kind=='Vehicle' then source='Criatura'
  elseif kind=='GameObject' then source=hint or 'Objeto' end
  local key=link and link:match('item:(%d+)') or 'cash'
  if key then slots[key]=source or hint end
 end
end
local function record(a)
 local key=a.link and a.link:match('item:(%d+)') or 'cash'
 a.source=((open or GetTime()<=expiry) and (slots[key] or hint)) or 'Botín'
 a.time=date('%H:%M')
 a.zone=GetRealZoneText()
 db.log[#db.log+1]=a
 if offset>0 then offset=offset+1 end
 draw()
end

refresh=function()
 if not db then return end
 local s=math.floor(elapsed())
 local zone=GetRealZoneText() or ''
 title:SetText(zone~='' and zone or 'RaspuFarm')
 clock:SetText(s<3600 and string.format('%02d:%02d',math.floor(s/60),s%60) or string.format('%d:%02d:%02d',math.floor(s/3600),math.floor(s/60)%60,s%60))
 rep:SetText('+'..db.rep)
 toggle:SetText(started and 'II' or '>')
 local total=db.gold+db.vendor
 local caption=LL("Valor del botín")
 if showAH then
  if not ahCache or ahCache.log~=db.log or ahCache.size~=#db.log or GetTime()>=ahCache.untilTime then
   local _,gross,_,_,missing,_,known=estimate()
   ahCache={log=db.log,size=#db.log,untilTime=GetTime()+10,value=known>0 and gross or nil,missing=missing}
  end
  total=ahCache.value
  caption=total and ahCache.missing>0 and LL("AH (parcial)") or LL("Precio en AH")
 end
 valueLabel:SetText(caption)
 if started then stripe:SetColorTexture(.29,.76,.71,1) else stripe:SetColorTexture(.74,.48,.26,1) end
 if panel:IsShown() then
  session:SetText(clock:GetText()..'   '..(started and "|cff57dbcb"..LL("Activo").."|r" or "|cffe9bb8a"..LL("Pausa").."|r"))
  reputationText:SetText(LL("Reputación   +")..db.rep)
  cash:SetText(LL("Monedas").."   "..money(db.gold,10))
  vendor:SetText(LL("Vendedor").."   "..money(db.vendor,10))
 end
 local w=260
 coins:SetText(total and money(total,14) or LL("Sin datos"))
 if coins.GetStringWidth then w=math.max(w,math.ceil(coins:GetStringWidth())+164) end
 hourly:SetText(total and (money(s>0 and total*3600/s or 0,11)..' |cffbfbaa9/h|r') or '—')
 w=math.max(w,math.ceil(hourly:GetStringWidth())+164)
 f:SetWidth(w) band:SetWidth(w-2)
 for _,edge in ipairs(edges) do edge:SetWidth(w) end
end
local function pause() db.running=false; clearSource(); if started then db.elapsed=elapsed(); started=nil end; refresh(); draw() end
local function start() db.running=true; if not started then started=GetTime() end; refresh(); draw() end
local function reset() clearSource(); db.log={}; db.prices={}; offset=0; db.gold=0; db.rep=0; db.vendor=0; db.pending={}; db.elapsed=0; db.items={}; draw(); if started then started=GetTime() end; refresh() end

control(panel,17,261,79,LL("Iniciar"),start)
control(panel,102,261,79,LL("Pausar"),pause)
local currentDungeon
local function dungeon()
 local name,kind,_,_,_,_,_,id=GetInstanceInfo()
 if kind=='party' then return id or name,name end
end
local prompt=CreateFrame("Frame","RASPUIFarmResetPrompt",UIParent,"BackdropTemplate")
prompt:Hide()
prompt:SetSize(388,151)
prompt:SetPoint("CENTER",UIParent,"CENTER",0,108)
prompt:SetFrameStrata("DIALOG")
prompt:SetClampedToScreen(true)
prompt:EnableMouse(true)
prompt:SetMovable(true)
prompt:RegisterForDrag("LeftButton")
prompt:SetScript("OnDragStart",prompt.StartMoving)
prompt:SetScript("OnDragStop",prompt.StopMovingOrSizing)
prompt:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1})
prompt:SetBackdropColor(.056,.061,.071,1)
prompt:SetBackdropBorderColor(.49,.37,.24,1)
table.insert(UISpecialFrames,"RASPUIFarmResetPrompt")
rect(prompt,1,1,386,44,.091,.099,.111)
rect(prompt,1,45,386,1,.42,.33,.23)
rect(prompt,1,45,91,2,.29,.76,.71)
text(prompt,15,10,78,"RASPU|cff57dbcbI|r",17,true)
local placeName=text(prompt,97,11,273,"",16,true)
placeName:SetTextColor(.91,.73,.54)
placeName:SetJustifyH("RIGHT")
text(prompt,16,56,356,LL("¿Reiniciar el contador de farmeo?"),16,true)
text(prompt,16,80,356,LL("Si reinicias, se borrará el registro de la sesión actual."),13):SetTextColor(.76,.78,.81)
control(prompt,16,111,173,"|cffffa388"..LL("Reiniciar").."|r",function()
 if not prompt:IsShown() then return end
 prompt:Hide()
 if db and currentDungeon and currentDungeon==dungeon() then reset() end
end)
local keep=control(prompt,199,111,173,"|cff57dbcb"..LL("Continuar").."|r",function() prompt:Hide() end)
keep.fill:SetColorTexture(.08,.22,.21,1)
local function checkEntry(login,reload)
 local key,name=dungeon()
 if currentDungeon==key then return end
 currentDungeon=key
 if key and not reload and not started then start() end
 prompt:Hide()
 if key and not login and not reload then
  placeName:SetText(name or LL("Mazmorra"))
  prompt:SetScale(math.min(((Suite.db and Suite.db.scale) or 100)/100,UIParent:GetWidth()/400,UIParent:GetHeight()/165))
  prompt:Show()
 end
end
local function button(text,x,fn,tip)
 local b=CreateFrame('Button',nil,f); b:SetSize(20,20); b:SetPoint('TOPRIGHT',x,-4)
 rect(b,0,0,20,20,.25,.23,.21)
 local fill=b:CreateTexture(nil,'ARTWORK'); fill:SetSize(18,18); fill:SetPoint('CENTER')
 fill:SetColorTexture(.135,.142,.159,1)
 local t=b:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); font(t,12,true); t:SetPoint('CENTER'); t:SetText(text); t:SetTextColor(.91,.73,.54)
 b:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight','ADD'); b:SetScript('OnClick',function() if db then fn() end end)
 b:SetScript('OnEnter',function(self) GameTooltip:SetOwner(self,'ANCHOR_TOP'); GameTooltip:SetText(tip); GameTooltip:Show() end); b:SetScript('OnLeave',function() GameTooltip:Hide() end); return t
end
toggle=button('>',-55,function() if started then pause() else start() end end,LL("Iniciar / Pausar"))
button('R',-30,reset,LL("Reiniciar sesión"))
button('X',-5,function() f:Hide() end,LL("Ocultar"))
f:SetScript('OnEnter',function()
 if not db then return end
 GameTooltip:SetOwner(f,'ANCHOR_RIGHT')
 GameTooltip:SetText(GetRealZoneText() or 'RaspuFarm')
 GameTooltip:AddDoubleLine(LL("Monedas"),money(db.gold))
 GameTooltip:AddDoubleLine(LL("Venta al vendedor"),money(db.vendor))
 local _,_,net,_,missing,_,known=estimate()
 GameTooltip:AddDoubleLine(LL("AH neta (-")..db.cut..'%)',known>0 and money(net) or '—')
 if missing>0 then GameTooltip:AddLine(LL("Sin cotización")..": "..missing) end
 if next(db.pending) then GameTooltip:AddLine(LL("Precios pendientes…")) end
 for _,item in ipairs(db.items) do GameTooltip:AddLine(item.link..' x'..item.count) end
 GameTooltip:Show()
end)
f:SetScript('OnLeave',function() GameTooltip:Hide() end)
f:SetScript('OnDragStart',function(self) self:StartMoving() end)
f:SetScript('OnDragStop',function(self) self:StopMovingOrSizing(); local p,_,rp,x,y=self:GetPoint(); db.pos={p,rp,x,y} end)
local switch=CreateFrame('Button',nil,f)
switch:SetPoint('TOPLEFT',f,'TOPLEFT',149,-27)
switch:SetPoint('BOTTOMRIGHT',f,'TOPRIGHT',-1,-64)
switch:RegisterForClicks('LeftButtonUp')
switch:RegisterForDrag('LeftButton')
for _,event in ipairs({'OnDragStart','OnDragStop'}) do
 switch:SetScript(event,function() f:GetScript(event)(f) end)
end
local function explainValue()
 f:GetScript('OnEnter')(f)
 if showAH then
  GameTooltip:AddLine(LL("AH bruta de objetos con precio, sin monedas."))
 end
 GameTooltip:AddLine(showAH and LL("Clic para volver al valor del botín") or LL("Clic para ver el precio en AH"))
 GameTooltip:Show()
end
switch:SetScript('OnEnter',function() if db then explainValue() end end)
switch:SetScript('OnLeave',function() GameTooltip:Hide() end)
switch:SetScript('OnClick',function()
 if not db then return end
 showAH=not showAH
 ahCache=nil
 refresh()
 if switch:IsMouseOver() then explainValue() end
end)
local function matches(msg,fmt)
 if type(fmt)~='string' then return false end
 local p=fmt:gsub('%%%d+%$','%%'):gsub('([%(%)%.%+%-%*%?%[%]%^%$])','%%%1'):gsub('%%s','.+'):gsub('%%d','%%d+')
 return msg:match('^'..p..'$')~=nil
end
local e=CreateFrame('Frame'); e:RegisterEvent('PLAYER_LOGIN'); e:RegisterEvent('CHAT_MSG_MONEY'); e:RegisterEvent('CHAT_MSG_LOOT'); e:RegisterEvent('PLAYER_LOGOUT'); e:RegisterEvent('GET_ITEM_INFO_RECEIVED')
e:RegisterEvent('CHAT_MSG_COMBAT_FACTION_CHANGE')
e:RegisterEvent('ZONE_CHANGED_NEW_AREA'); e:RegisterEvent('PLAYER_ENTERING_WORLD')
for _,ev in ipairs({'LOOT_READY','LOOT_OPENED','LOOT_CLOSED','UNIT_SPELLCAST_SUCCEEDED'}) do
 pcall(e.RegisterEvent,e,ev)
end
e:SetScript('OnEvent',function(_,event,msg,cast,id)
 if event=='PLAYER_LOGIN' then
  db=RASPUIFarmDB or {}
  if db.vendor==nil then
   db={pos=db.pos,cut=db.cut,gold=0,vendor=0,elapsed=0,items={},pending={},previous=db.gold and db or nil}
  end
  db.cut=db.cut==15 and 15 or 5; db.log=db.log or {}; db.prices=db.prices or {}; db.rep=db.rep or 0; RASPUIFarmDB=db

  if db.running then started=GetTime() end
  resolve()
  if db.pos then f:ClearAllPoints(); f:SetPoint(db.pos[1],UIParent,db.pos[2],db.pos[3],db.pos[4]) end; refresh()
 elseif not db then return
 elseif event=='PLAYER_ENTERING_WORLD' then checkEntry(msg,cast); refresh()
 elseif event=='ZONE_CHANGED_NEW_AREA' then clearSource(); refresh()
 elseif event=='UNIT_SPELLCAST_SUCCEEDED' and started and msg=='player' and type(id)=='number' then pcall(spellSource,id)
 elseif (event=='LOOT_READY' or event=='LOOT_OPENED') and started then pcall(readSlots)
 elseif event=='LOOT_CLOSED' then open=false; expiry=GetTime()+0.6
 elseif event=='CHAT_MSG_COMBAT_FACTION_CHANGE' and started and type(msg)=='string' then
  db.rep=db.rep+reputation(msg); refresh()
 elseif event=='PLAYER_LOGOUT' then
  db.running=started~=nil
  if started then db.elapsed=elapsed(); started=nil end
 elseif event=='CHAT_MSG_MONEY' and started and type(msg)=='string' then
  local gain=lootMoney(msg); if gain>0 then db.gold=db.gold+gain; record({cash=gain}) end
  refresh()
 elseif event=='CHAT_MSG_LOOT' and started and type(msg)=='string' then
  if matches(msg,LOOT_ITEM_SELF) or matches(msg,LOOT_ITEM_SELF_MULTIPLE) or matches(msg,LOOT_ITEM_PUSHED_SELF) or matches(msg,LOOT_ITEM_PUSHED_SELF_MULTIPLE) or msg:match('^You receive loot:') or msg:match('^You receive item:') then
   local link=msg:match('(|c%x+|Hitem:.-|h.-|h|r)') or msg:match('(|Hitem:.-|h.-|h)'); if link then
    local suffix=msg:sub(msg:find(link,1,true)+#link)
    local count=tonumber(suffix:match('^%s*[xX×]+%s*(%d+)')) or 1
    db.pending[link]=(db.pending[link] or 0)+count
    resolve(tonumber(link:match('item:(%d+)')))
    record({link=link,count=count})
    table.insert(db.items,1,{link=link,count=count}); while #db.items>4 do table.remove(db.items) end; refresh() end
  end
 elseif event=='GET_ITEM_INFO_RECEIVED' then ahCache=nil; resolve(msg); if panel:IsShown() then panel.dirty=true end; refresh() end
end)
local retry=0
local tick=0; e:SetScript('OnUpdate',function(_,dt) if db and next(db.pending) then
 retry=retry+dt
 if retry>=3 then retry=0; resolve(); draw(); refresh() end
end
tick=tick+dt; if tick>=.25 then tick=0; if panel.dirty then panel.dirty=nil; draw() end; if started and f:IsShown() then refresh() end end end)
-- Access through the RASPUI hub or the loot widget, without slash commands.
Suite.openFarm=function() if not db then return end f:Show() openPanel() end

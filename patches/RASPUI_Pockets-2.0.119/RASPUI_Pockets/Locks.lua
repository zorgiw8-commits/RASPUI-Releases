-- RASPUI Pockets. Rogue bag workflow inspired by EasyLockpick 1.4.3 (Stumper_Gaming).
local S=RASPUIShared
local T=S.tools
local P=T.pockets
if not P or not S.registerPanel then return end
local schema=S.optionsPages.Pockets
if not schema then return end
local function tr(es,en) return S.locale=="enUS" and en or es end
local boxes={}
for _,id in ipairs({4632,4633,4634,4636,4637,4638,5758,5759,5760,6354,6355,13875,13918,16882,16883,16884,16885}) do boxes[id]=true end
local cfg,b,queued,tip
local summary=""
local function inspect(bag,slot)
 local locked,blocked,loaded=false,false,false
 local function line(i,v,c)
  if not T.safe(v) or not v or v=="" then return end
  if i==1 then return end
  loaded=true
  v=v:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):match("^%s*(.-)%s*$"):lower()
  if v==(LOCKED or "Locked"):lower() or v=="locked" or v=="cerrado" or v=="cerrada" or v=="bloqueado" or v=="bloqueada" or v:match("^locked %(") then locked=true end
  if v:find("%d") and c and c.r and c.r>.8 and c.g<.35 and c.b<.35 then blocked=true end
 end
 if bag==nil and C_TooltipInfo and C_TooltipInfo.GetTradeTargetItem then
  local info=C_TooltipInfo.GetTradeTargetItem(slot)
  for i,l in ipairs(info and info.lines or {}) do line(i,l.leftText,l.leftColor) end
 elseif bag~=nil and C_TooltipInfo and C_TooltipInfo.GetBagItem then
  local info=C_TooltipInfo.GetBagItem(bag,slot)
  if info and info.lines then
   for i,l in ipairs(info.lines) do line(i,l.leftText,l.leftColor) end
  end
 else
  if not tip then tip=CreateFrame("GameTooltip","RASPUIBoxScan",UIParent,"GameTooltipTemplate") end
  tip:SetOwner(UIParent,"ANCHOR_NONE") tip:ClearLines() if bag==nil then tip:SetTradeTargetItem(slot) else tip:SetBagItem(bag,slot) end
  for i=1,tip:NumLines() do
   local l=_G["RASPUIBoxScanTextLeft"..i]
   if l then local r,g,blue=l:GetTextColor() line(i,l:GetText(),{r=r,g=g,b=blue}) end
  end
  tip:Hide()
 end
 return loaded,locked,blocked
end
local function scan()
 local pick,open,n,m,h=nil,nil,0,0,0
 for bag=0,NUM_BAG_SLOTS or 4 do
  for slot=1,C_Container.GetContainerNumSlots(bag) do
   local id=C_Container.GetContainerItemID(bag,slot)
   if T.safe(id) and boxes[id] then
    local item=C_Container.GetContainerItemInfo(bag,slot)
    if item and T.safe(item.isLocked) and not item.isLocked and T.safe(item.hyperlink) and item.hyperlink then
     local ok,loaded,locked,blocked=pcall(inspect,bag,slot)
     local ref={bag=bag,slot=slot,id=id,link=item.hyperlink,icon=item.iconFileID}
     if ok and loaded then
      if blocked then h=h+1
      elseif locked then n=n+1 pick=pick or ref
      else m=m+1 open=open or ref end
     end
    end
   end
  end
 end
 summary=tr("Cerradas","Locked").."  "..n.."     ·     "..tr("Listas","Ready").."  "..m.."     ·     "..tr("Falta habilidad","Skill too low").."  "..h
 return pick or (cfg.open and open),pick~=nil,n,m
end
local function validSize(v)
 local n=tonumber(v)
 if n and n>=16 and n<=96 and n%1==0 then return n end
end
local function position()
 if S.restoreMover and S.restoreMover("RASPUIRogueBox") then return end
 b:ClearAllPoints()
 b:SetPoint("CENTER",UIParent,"CENTER",cfg.x or 185,cfg.y or -135)
end
local trade,active
local function updateTrade()
 if not trade or InCombatLockdown() then return end
 trade:Hide()
 trade:SetAttribute("type2",nil)
 if not active or not cfg.enabled or not TradeFrame or not TradeFrame:IsVisible() then return end
 local icon=TradeRecipientItem7ItemButton or (TradeRecipientItem7 and TradeRecipientItem7.ItemButton) or TradeRecipientItem7IconTexture
 if not icon or not icon:IsVisible() or not GetTradeTargetItemLink or not ClickTargetTradeButton then return end
 local link=GetTradeTargetItemLink(7)
 if not T.safe(link) or not link or not boxes[tonumber(link:match("item:(%d+)"))] then return end
 local ok,loaded,locked,blocked=pcall(inspect,nil,7)
 if not ok or not loaded or not locked or blocked then return end
 local spell=C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(1804) or (GetSpellInfo and GetSpellInfo(1804))
 if not spell or (IsPlayerSpell and not IsPlayerSpell(1804) and not (IsSpellKnown and IsSpellKnown(1804))) then return end
 trade:ClearAllPoints()
 trade:SetAllPoints(icon)
 trade:SetAttribute("macrotext2","/cast "..spell.."\n/run ClickTargetTradeButton(7)")
 trade:SetAttribute("type2","macro")
 trade:Show()
end
local function setupTrade(parent)
 trade=CreateFrame("Button","RASPUITradePick",parent,"SecureActionButtonTemplate")
 trade:Hide()
 trade:SetFrameStrata("DIALOG")
 trade:SetFrameLevel(150)
 trade:RegisterForClicks("RightButtonDown","RightButtonUp")
 if trade.SetPassThroughButtons then trade:SetPassThroughButtons("LeftButton") end
 trade:SetScript("OnEnter",function(self)
  if GameTooltip and GameTooltip.SetTradeTargetItem then
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
   GameTooltip:SetTradeTargetItem(7)
   GameTooltip:AddLine(tr("Clic derecho para forzar","Right-click to pick lock"),0.3,1,0.9)
   GameTooltip:Show()
  end
 end)
 trade:SetScript("OnLeave",function() if GameTooltip and GameTooltip:IsOwned(trade) then GameTooltip:Hide() end end)
 local function changed()
  updateTrade()
  if active then C_Timer.After(.2,updateTrade) end
 end
 T.on("TRADE_SHOW",function() active=true changed() end)
 T.on("TRADE_TARGET_ITEM_CHANGED",changed)
 T.on("TRADE_CLOSED",function() active=false updateTrade() end)
 T.on("PLAYER_REGEN_ENABLED",updateTrade)
 trade:SetScript("PostClick",changed)
end
local function refresh()
 if not b or InCombatLockdown() then return end
 b:Hide()
 for _,k in ipairs({"type","spell","target-bag","target-slot","item","bag","slot"}) do b:SetAttribute(k,nil) end
 if not cfg.enabled then summary=tr("Ganzúas desactivadas","Lockpicking disabled") return end
 local a,pick=scan()
 if not a then return end
 if pick then
  local spell=C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(1804) or (GetSpellInfo and GetSpellInfo(1804))
  if not spell or (IsPlayerSpell and not IsPlayerSpell(1804) and not (IsSpellKnown and IsSpellKnown(1804))) then
   summary=tr("Aprende Forzar cerradura","Learn Pick Lock") return
  end
  b:SetAttribute("spell",spell)
  b:SetAttribute("target-bag",a.bag) b:SetAttribute("target-slot",a.slot)
  b:SetAttribute("type","spell")
 else
  b:SetAttribute("bag",a.bag) b:SetAttribute("slot",a.slot)
  b:SetAttribute("item",a.bag.." "..a.slot)
  b:SetAttribute("type","item")
 end
 b.icon:SetTexture(a.icon or 136224)
 local px=1/b:GetEffectiveScale()
 b.icon:ClearAllPoints()
 b.icon:SetPoint("TOPLEFT",b,"TOPLEFT",px,-px)
 b.icon:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-px,px)
 b.edge:SetColorTexture(pick and 1 or 0,pick and 0 or 1,0,1)
 b:Show()
end
local function schedule()
 if not b or queued or InCombatLockdown() then return end
 queued=true
 C_Timer.After(.14,function() queued=false refresh() end)
end
T.on("PLAYER_LOGIN",function()
 if not P.rogue then return end
 P.cfg.locks=P.cfg.locks or {enabled=true,open=true}
 cfg=P.cfg.locks
 cfg.iconSize=validSize(cfg.iconSize) or 38
 local parent=CreateFrame("Frame",nil,UIParent,"SecureHandlerStateTemplate")
 parent:SetAllPoints(UIParent)
 RegisterStateDriver(parent,"visibility","[combat] hide; show")
 b=CreateFrame("Button","RASPUIRogueBox",parent,"SecureActionButtonTemplate")
 b:Hide() b:SetSize(cfg.iconSize,cfg.iconSize) b:SetClampedToScreen(true) b:SetMovable(true)
 position()
 b:RegisterForClicks("LeftButtonDown","LeftButtonUp")
 setupTrade(parent)
 if S.registerMover then S.registerMover("RASPUIRogueBox",b,tr("Robar · Ganzúas","Pick Pocket · Lockpicking")) end
 b.edge=b:CreateTexture(nil,"BACKGROUND")
 b.edge:SetAllPoints(b)
 b.icon=b:CreateTexture(nil,"ARTWORK")
 b.icon:SetTexCoord(.07,.93,.07,.93)
 b:SetScript("PostClick",schedule)
 T.on("BAG_UPDATE",function()
  if not InCombatLockdown() then b:Hide() schedule() end
 end)
 for _,event in ipairs({"PLAYER_ENTERING_WORLD","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED","BAG_UPDATE_DELAYED","ITEM_LOCK_CHANGED","PLAYER_REGEN_ENABLED","SKILL_LINES_CHANGED","SPELLS_CHANGED","GET_ITEM_INFO_RECEIVED","LOOT_CLOSED"}) do T.on(event,schedule) end
 schedule()
end)
local sides={tr("Izquierda","Left"),tr("Derecha","Right"),tr("Arriba","Top"),tr("Abajo","Bottom")}
local anchors={{"RIGHT","LEFT",-3,0},{"LEFT","RIGHT",3,0},{"BOTTOM","TOP",0,3},{"TOP","BOTTOM",0,-3}}
local function skinMark(b,plate)
 local c=P.cfg
 if not c or not b.core or not b.edge then return end
 local icon=T.call(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,921)
 b.core:SetTexture(icon or "Interface\\Icons\\INV_Misc_Bag_11")
 b.core:SetTexCoord(.085,.915,.085,.915)
 b.core:SetVertexColor(1,1,1,1)
 local rgb=c.rgb or {.12,1,.22}
 b.edge:SetColorTexture(rgb[1],rgb[2],rgb[3],1)
 b.edge:SetVertexColor(1,1,1,1)
 -- Colour refreshes only repaint the existing mark.
 if not plate then return end
 local a=anchors[c.side] or anchors[1]
 b:ClearAllPoints()
 b:SetPoint(a[1],plate,a[2],a[3]+(c.x or 0),a[4]+(c.y or 0))
end
P.skinMark=skinMark
for _,field in ipairs(schema.fields) do
 if field[1]=="Altura" or field[1]=="Height" then field[1]=tr("Desplazamiento Y","Y offset") end
 if field[1]=="Posición" or field[1]=="Position" then
  field[2]=function() return sides[P.cfg.side] or sides[1] end
  field[3]=function() P.change("side",(P.cfg.side or 1)%4+1) end
 elseif field[1]=="Color" then field.rgb=true field[1]=tr("Color del borde","Border color") end
end
table.insert(schema.fields,math.min(2,#schema.fields+1),{tr("Desplazamiento X","X offset"),function() return P.cfg.x or 0 end,function(n) P.change("x",n) end,-90,90})
local function readSkill()
 local spell=C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(1804)
 if GetNumSkillLines and GetSkillLineInfo then
  for i=1,GetNumSkillLines() or 0 do
   local n,h,_,v,_,_,cap=GetSkillLineInfo(i)
   if T.safe(n) and n and not h and T.safe(v) and type(v)=="number" then
    local low=n:lower()
    if n==spell or low:find("lockpick") or low:find("ganz") or low:find("cerradur") or low:find("crochetage") or low:find("schlossknacken") then return v,cap end
   end
  end
 end
 if IsPlayerSpell and not IsPlayerSpell(1804) and not (IsSpellKnown and IsSpellKnown(1804)) then return 0 end
end
local function plan()
 local v,cap=readSkill()
 local level=UnitLevel("player")
 local faction=UnitFactionGroup("player")
 local h=faction=="Horde"
 local function step(title,hint,map,x,y)
  return {rank=v,title=title,hint=hint,map=map,x=x,y=y}
 end
 if v and v>=300 then return step("300 / 300",tr("Ganzúas completadas.","Lockpicking complete.")) end
 if cfg.guide==false then return step(tr("Guía desactivada","Guide disabled"),tr("Actívala para reanudar las recomendaciones.","Enable to resume recommendations.")) end
 if not level or level<1 or (not h and faction~="Alliance") then return step("…",tr("Esperando datos del personaje.","Waiting for character data.")) end
 if level<16 then return step(tr("Nivel 16","Level 16"),tr("Alcanza el nivel 16 y aprende Pick Lock con tu instructor de pícaros.","Reach level 16 and learn Pick Lock from a rogue trainer.")) end
 if not v then return step("Pick Lock",tr("Abre Habilidades y despliega la categoría de Ganzúas para leer el rango.","Open Skills and expand Lockpicking to read your rank.")) end
 if v>0 and ((cap and cap>0 and v>=cap) or v>=level*5) then return step(tr("Límite actual","Current cap"),tr("Sube de nivel para seguir practicando.","Level up to continue training.")) end
 local q=h and 2382 or 2281
 local Q=C_QuestLog or {}
 local done=Q.IsQuestFlaggedCompleted or IsQuestFlaggedCompleted
 local on=Q.IsOnQuest
 local count=C_Item and C_Item.GetItemCount or GetItemCount
 local missing=count and count(5060)==0
 if v==0 or (v<=1 and missing) then
  if (on and on(q)) or (done and done(q)) then
   if h then return step("Ratchet · Wrenix",tr("Acepta Plundering the Plunderers y usa el aparato de Wrenix para obtener las herramientas.","Accept Plundering the Plunderers and use Wrenix's apparatus for tools."),1413,63.1,36.3) end
   return step("Lakeshire · Lucius",tr("Acepta Alther's Mill en el muelle y recoge las Thieves' Tools.","Accept Alther's Mill at the dock and collect Thieves' Tools."),1433,23.1,52.2)
  end
  if h then return step("Orgrimmar · Zando'zan",tr("Aprende Pick Lock y acepta Wrenix of Ratchet. Después ve a Ratchet.","Train Pick Lock and take Wrenix of Ratchet. Head to Ratchet."),1454,42.8,53) end
  return step("Stormwind · Renzik",tr("Aprende Pick Lock en SI:7 y acepta Redridge Rendezvous. Después busca a Lucius.","Train Pick Lock at SI:7 and take Redridge Rendezvous. Find Lucius."),1453,78.4,71)
 end
 if missing then return step("Thieves' Tools",tr("Compra herramientas a un vendedor de suministros de pícaro.","Buy tools from a rogue supplies vendor.")) end
 if v<100 then
  if h then return step("1–100 · The Merchant Coast",tr("En el barco al sur de Ratchet, practica con las Buccaneer's Strongboxes pequeñas.","Train on small Buccaneer's Strongboxes on the ship south of Ratchet."),1413,65,45.4) end
  return step("1–100 · Alther's Mill",tr("Busca las Practice Lockboxes junto al aserradero de Redridge Mountains.","Use the Practice Lockboxes at the mill in Redridge Mountains."),1433,52,45)
 elseif v<150 then return step("100–150 · Durnholde Keep",tr("Hillsbrad Foothills · Busca Battered Footlockers. Algunas requieren 110.","Hillsbrad Foothills · Pick Battered Footlockers. Some require 110."),1424,75.5,40.8)
 elseif v<175 then return step("150–175 · Angor Fortress",tr("Badlands · Recorre la planta superior en busca de Battered Footlockers.","Badlands · Look for Battered Footlockers upstairs."),1418,41.5,28.5)
 elseif v<225 then return step("175–225 · Angor Fortress",tr("Badlands · Baja a la planta inferior y busca Dented Footlockers.","Badlands · Go downstairs for Dented Footlockers."),1418,41.5,28.5)
 else return step("225–300 · The Slag Pit",tr("Searing Gorge · Busca Dented Footlockers en la parte alta de la mina.","Searing Gorge · Pick Dented Footlockers in the upper mine."),1427,42,38) end
end
local function activePoint()
 return RASPUI_GPSDB and RASPUI_GPSDB.active
end
local function key(p)
 return p and table.concat({p.id,p.cx,p.cy,p.desc or ""},"/")
end
local function gps()
 return SlashCmdList and SlashCmdList.RASPUI_GPS
end
local function navigate(p)
 if not gps() or InCombatLockdown() then return end
 if not p.map then
  if cfg.route and cfg.route==key(activePoint()) then gps()("clear") end
  cfg.route=nil
 elseif gps()("#"..p.map.." "..p.x.." "..p.y.." "..p.title) then
  cfg.route=key(activePoint())
  return true
 end
end
local toast,serial=nil,0
local function dismiss()
 serial=serial+1
 if toast then toast:Hide() end
end
local function buildToast()
 local f=CreateFrame("Frame","RASPUIStageNotice",UIParent)
 f:SetSize(392,103)
 f:SetPoint("TOP",UIParent,"TOP",0,-115)
 f:SetFrameStrata("DIALOG")
 f:EnableMouse(false)
 local border=f:CreateTexture(nil,"BACKGROUND")
 border:SetAllPoints() border:SetColorTexture(.33,.89,.83,1)
 local bg=f:CreateTexture(nil,"BORDER")
 bg:SetPoint("TOPLEFT",1,-1) bg:SetPoint("BOTTOMRIGHT",-1,1)
 bg:SetColorTexture(.09,.11,.13,.97)
 local function label(parent,y,size)
  local t=parent:CreateFontString(nil,"OVERLAY","GameFontNormal")
  if S.font then t:SetFont(S.font,size,"") end
  t:SetPoint("TOP",parent,"TOP",0,y)
  t:SetTextColor(1,1,1)
  return t
 end
 f.rank=label(f,-7,16) f.rank:SetTextColor(.94,.77,.4)
 f.place=label(f,-32,18)
 f.route=CreateFrame("Button",nil,f)
 f.route:SetSize(180,26) f.route:SetPoint("BOTTOM",f,"BOTTOM",0,9)
 local fill=f.route:CreateTexture(nil,"BACKGROUND")
 fill:SetAllPoints() fill:SetColorTexture(.08,.27,.26,1)
 f.caption=label(f.route,-2,15)
 f.caption:SetTextColor(.45,1,.91)
 f.route:SetScript("OnClick",function()
  if InCombatLockdown() or cfg.guide==false then return end
  local p=plan()
  if p.title~=f.stage or not p.map then dismiss() return end
  if navigate(p) then dismiss()
  else f.caption:SetText(tr("Mapa no disponible","Map unavailable")) end
 end)
 return f
end
if S.prepareMover then
 S.prepareMover("Pockets",function()
  if not P.rogue then return end
  if not toast then
   toast=buildToast()
   toast:Hide()
  end
  S.registerMover("RASPUIStageNotice",toast,tr("Robar · Cambio de tramo","Pick Pocket · Stage notice"))
 end)
end
local zones={[1433]="Redridge Mountains",[1413]="The Barrens",[1424]="Hillsbrad Foothills",[1418]="Badlands",[1427]="Searing Gorge"}
local function notifyStage(p)
 dismiss()
 toast=toast or buildToast()
 toast.stage=p.title
 toast.rank:SetText(tr("Ganzúas  ·  ","Lockpicking  ·  ")..p.rank.." / 300")
 local name=p.title:gsub("^%d+–%d+ · ","")
 if p.rank==175 then name=name..tr(" · Planta inferior"," · Lower floor")
 elseif zones[p.map] then name=name.." · "..zones[p.map] end
 toast.place:SetText(name)
 local routed=cfg.route and cfg.route==key(activePoint())
 if gps() and not routed then
  toast.route:Enable()
  toast.caption:SetText(tr("Iniciar ruta GPS","Start GPS route"))
 else
  toast.route:Disable()
  toast.caption:SetText(routed and tr("Ruta activa","Route active") or (p.x.." , "..p.y))
 end
 toast:Show()
 local token=serial
 C_Timer.After(5,function() if serial==token then dismiss() end end)
 if cfg.stageSound~=false and PlaySound then
  PlaySound((SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) or 856,"SFX")
 end
end
local function checkStage(p)
 if cfg.guide==false then dismiss() cfg.stage=nil return end
 if not p.rank then return end
 if toast and toast.stage~=p.title then dismiss() end
 local prev=cfg.stage
 if not p.map then
  if p.rank==0 then cfg.stage=0 end
  return
 end
 local stage=tonumber(p.title:match("^(%d+)–")) or 0
 cfg.stage=stage
 if prev and stage>prev then notifyStage(p) end
end
local lastTitle,lastRank,pending
local function syncGuide()
 if not cfg or InCombatLockdown() then return end
 local p=plan()
 if p.rank and p.rank>=300 then cfg.guide=false end
 if cfg.route and gps() and RASPUI_GPSDB then
  if cfg.route~=key(activePoint()) then cfg.route=nil
  elseif not p.map and (p.rank or cfg.guide==false) then navigate({})
  elseif p.map and activePoint().desc~=p.title then navigate(p) end
 end
 checkStage(p)
 if lastTitle~=p.title or lastRank~=p.rank then
  if lastTitle and lastTitle~=p.title and cfg.guide~=false and p.map and T.say then T.say("Lockpicking Guide · "..p.title) end
  lastTitle,lastRank=p.title,p.rank
  if S.dashboard and S.dashboard:IsShown() and S.refreshDashboard then S.refreshDashboard() end
 end
end
local function later()
 if pending or not cfg or not UnitLevel then return end
 pending=true
 C_Timer.After(.35,function() pending=false syncGuide() end)
end
for _,e in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LEVEL_UP","SKILL_LINES_CHANGED","CHAT_MSG_SKILL","QUEST_LOG_UPDATE","BAG_UPDATE_DELAYED","PLAYER_REGEN_ENABLED","SPELLS_CHANGED"}) do T.on(e,later) end
local function guidePanel(ui,toggle)
 local p=plan()
 local full=p.rank and p.rank>=300
 if full then cfg.guide=false end
 toggle(0,"Lockpicking Guide",not full and cfg.guide~=false,function()
  cfg.guide=not full and cfg.guide==false
  syncGuide()
 end)
 toggle(8,tr("Sonido al cambiar de tramo","Stage notification sound"),cfg.stageSound~=false,function() cfg.stageSound=cfg.stageSound==false end)
 ui.label(244,194,780,30,"Pick Lock   ·   "..(p.rank or "—").." / 300",18,"54e4d3")

 ui.label(245,245,785,28,p.title,18,"efc567")
 ui.line(281,p.hint)
 if p.map then
  ui.line(315,"GPS   ·   "..p.x.." , "..p.y)
  if gps() then
   ui.btn(240,370,200,tr("Iniciar ruta","Start route"),function()
    if not InCombatLockdown() then
     ui.status(navigate(plan()) and "GPS" or tr("Mapa no disponible","Map unavailable")) ui.refresh()
    end
   end)
   if cfg.route and cfg.route==key(activePoint()) then
    ui.btn(455,370,180,tr("Detener ruta","Stop route"),function() navigate({}) ui.refresh() end)
   end
  else ui.line(370,tr("Activa RASPUI GPS para seguir esta ruta.","Enable RASPUI GPS to follow this route.")) end
 end
 ui.btn(240,428,200,tr("Actualizar","Refresh"),function() syncGuide() ui.refresh() end)
end
local function liveField(e,read,write)
 e.raspRead=read e.raspWrite=write
 if e.raspLive then return end
 e.raspLive=true
 e:HookScript("OnTextChanged",function(self,user)
  if not user then return end
  local s=self:GetText()
  local ok=s~="" and s~="-" and not InCombatLockdown() and self.raspWrite(s)
  if ok then self:SetTextColor(1,1,1) else self:SetTextColor(1,.7,.32) end
 end)
 e:HookScript("OnEditFocusLost",function(self)
  if self.raspFinishKey and not InCombatLockdown() then self.raspFinishKey(self:GetText()) end
  self:SetText(tostring(self.raspRead() or ""))
  self:SetTextColor(1,1,1)
 end)
end
local function markerSample(ui)
 if not ui.mount then return function() end end
 local layer=ui.mount("pocketMark")

 ui.label(640,153,392,26,tr("Vista previa","Preview"),15,"54e4d3","CENTER")
 if not layer.plate then
  local plate=CreateFrame("Frame",nil,layer)
  layer.plate=plate
  plate:SetSize(128,12) plate:SetPoint("CENTER",layer,"TOPLEFT",836,-315)
  local bar=plate:CreateTexture(nil,"BACKGROUND") bar:SetAllPoints() bar:SetColorTexture(.74,.26,.23,1)
  local mark=CreateFrame("Frame",nil,plate)
  layer.mark=mark mark:SetPoint("RIGHT",plate,"LEFT")
  mark.edge=mark:CreateTexture(nil,"BACKGROUND") mark.edge:SetAllPoints()
  mark.core=mark:CreateTexture(nil,"ARTWORK") mark.core:SetPoint("CENTER")
 end
 local function update()
  local mark=layer.mark local n=P.cfg.size or 8
  mark:SetSize(n+2,n+2) mark.core:SetSize(n,n)
  skinMark(mark,layer.plate) mark:SetShown(P.cfg.enabled~=false)
 end
 update()
 return update
end
local poisonOptions
S.optionsPages.Pockets=nil
S.registerPanel("Pockets",S.L("Robar"),{tr("Marcas","Markers"),tr("Ganzúas","Lockpicking"),"Lockpicking Guide",tr("Venenos","Poisons")},function(ui,tab)
 if not cfg then return ui.line(145,S.L("Solo para pícaros")) end
 local function row(i,title)
  local x,y=245,142+i*44
  if tab==3 and i==8 then x,y=656,142 end
  local w=tab==1 and 226 or 282
  ui.label(x,y,w,26,title,15)
  return y,x+w
 end
 local function toggle(i,title,state,fn)
  local y,x=row(i,title)
  ui.btn(x,y,42,state and "On" or "Off",function()
   if InCombatLockdown() then return end
   fn() ui.refresh()
  end)
 end
 if tab==4 then return poisonOptions(ui) end
 if tab==3 then return guidePanel(ui,toggle) end
 if tab==1 then
  toggle(0,tr("Marcar objetivos robados","Mark pickpocketed targets"),P.cfg.enabled,function() P.change("enabled",not P.cfg.enabled) end)
  local sample=markerSample(ui)
  for i,spec in ipairs(schema.fields) do
   local f=spec local y,x=row(i,S.L(f[1]))
   local value=type(f[2])=="function" and f[2]() or f[2]
   if f.rgb and S.colorControl then
    local rgb=P.cfg.rgb or {.12,1,.22}
    S.colorControl(ui,x,y,S.rgbHex(rgb[1],rgb[2],rgb[3]),function(r,g,b)
     P.cfg.rgb={r,g,b}
     sample()
     if not InCombatLockdown() then for _,mark in pairs(P.plates or {}) do skinMark(mark) end end
     if S.activePanel=="Pockets" then ui.refresh() end
    end)
   elseif f[4] then
    local edit=ui.field(i,x-190,y-119,42,tostring(value))
    S.numberStep(ui.btn,edit,x,y,f[2],function(n) f[3](n) sample() end,f[4],f[5])
   else ui.btn(x,y,180,S.L(tostring(value)),function() f[3]() ui.refresh() end) end
  end
  ui.line(536,schema.refresh())
 else
  toggle(0,tr("Mostrar botón de ganzúas","Show lockpicking button"),cfg.enabled,function() cfg.enabled=not cfg.enabled refresh() updateTrade() end)
  toggle(1,tr("Ofrecer abrir las cajas desbloqueadas","Offer to open unlocked boxes"),cfg.open,function() cfg.open=not cfg.open refresh() end)
  local y,x=row(2,tr("Tamaño del icono de la caja (16–96)","Box icon size (16–96)"))
  local edit=ui.field("boxSize",x-190,y-119,42,tostring(cfg.iconSize))
  local function resize(raw)
   local n=validSize(raw)
   if not n then return false end
   cfg.iconSize=n b:SetSize(n,n) return true
  end
  S.numberStep(ui.btn,edit,x,y,function() return cfg.iconSize end,resize,16,96)
  ui.btn(x+116,y,124,tr("Restaurar 38","Reset to 38"),function()
   if not InCombatLockdown() then resize(38) edit:SetText("38") edit:ClearFocus() end
  end)
  ui.label(675,142,382,60,summary,16,"54e4d3")
  ui.line(344,tr("Pulsa el icono para forzar o abrir una caja. Un clic por acción.","Click the box icon to unlock or open it. One click per action."))
  ui.line(413,tr("Comercio · Clic derecho en la caja de la casilla de servicio.","Trade · Right-click the lockbox in the service slot."))
  ui.line(382,tr("Usa Mover en RASPUI para colocar el icono.","Use Move in RASPUI to place the icon."))
  ui.btn(675,230,205,tr("Revisar bolsas","Scan bags"),function() refresh() ui.refresh() end)

 end
end)

-- One reminder, two independent weapon indicators.
do
local families={
 {"Instant Poison",6947,6949,6950,8926,8927,8928},
 {"Deadly Poison",2892,2893,8984,8985,20844},
 {"Crippling Poison",3775,3776},
 {"Mind-numbing Poison",5237,6951,9186},
 {"Wound Poison",10918,10920,10921,10922},
 {"Elemental Sharpening Stone",18262,stone=true},
 {"Dense Sharpening Stone",12404,stone=true},
 {"Consecrated Sharpening Stone",23122,stone=true},
 {"Solid Sharpening Stone",7964,stone=true},
 {"Heavy Sharpening Stone",2871,stone=true},
 {"Coarse Sharpening Stone",2863,stone=true},
 {"Rough Sharpening Stone",2862,stone=true},
 {"Dense Weightstone",12643,stone=true,weight=true},
 {"Solid Weightstone",7965,stone=true,weight=true},
 {"Heavy Weightstone",3241,stone=true,weight=true},
 {"Coarse Weightstone",3240,stone=true,weight=true},
 {"Rough Weightstone",3239,stone=true,weight=true},
}
local poisons={}
for _,id in ipairs({7,8,22,23,35,323,324,325,603,623,624,625,626,627,643,703,704,705,706,2630}) do poisons[id]=true end
local main,panel,choices,root=nil,nil,{}
local function stock(row)
 local count=C_Item and C_Item.GetItemCount or GetItemCount
 for i=#row,2,-1 do
  local n=T.call(count,row[i],false)
  if n and n>0 then return row[i],n end
 end
 return row[#row],0
end
local function weapon(slot)
 local id=T.call(GetInventoryItemID,"player",slot)
 if not id then return false end
 local _,_,_,where=T.call(function()
  local get=C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
  return get(id)
 end)
 return where=="INVTYPE_WEAPON" or where=="INVTYPE_WEAPONMAINHAND" or where=="INVTYPE_WEAPONOFFHAND" or where=="INVTYPE_2HWEAPON" or (not where and slot==16)
end
local function stoneType(slot)
 local id=T.call(GetInventoryItemID,"player",slot)
 local get=C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
 if not id or not get or not T.safe(id) then return end
 local _,_,_,_,_,class,sub=get(id)
 if not T.safe(class) or not T.safe(sub) or class~=2 then return end
 if sub==4 or sub==5 or sub==10 or sub==13 then return "weight" end
 if sub==0 or sub==1 or sub==7 or sub==8 or sub==15 then return "edge" end
end
local function fits(row,slot,kind)
 if not row.stone then return true end
 kind=kind or stoneType(slot)
 if not kind then return false end
 if row[2]==18262 or row[2]==23122 then return true end
 return kind==(row.weight and "weight" or "edge")
end
local function tips(r)
 if weapon(16) and fits(r,16) then GameTooltip:AddLine(tr("Izquierdo · Principal","Left · Main hand"),1,1,1) end
 if weapon(17) and fits(r,17) then GameTooltip:AddLine(tr("Derecho · Secundaria","Right · Off hand"),1,1,1) end
end
local function poisoned(has,id,slot)
 if not T.safe(has) or not T.safe(id) then return nil end
 if not has then return false end
 if poisons[id] then return true end
 local data=T.call(C_TooltipInfo and C_TooltipInfo.GetInventoryItem,"player",slot)
 for i,line in ipairs(data and data.lines or {}) do
  local s=line.leftText
  if i>1 and T.safe(s) and type(s)=="string" then
   s=s:lower():gsub("|c%x%x%x%x%x%x%x%x","")
   if s:match("^instant poison") or s:match("^deadly poison") or s:match("^crippling poison") or s:match("^wound poison") or s:match("^mind%-numbing poison") or s:match("^veneno ") then return true end
  end
 end
 return false
end
local stones={[19]=true,[20]=true,[21]=true,[484]=true,[1703]=true,[40]=true,[13]=true,[14]=true,[483]=true,[1643]=true,[2506]=true,[2684]=true}
local function effects(slot)
 local ws=Enum and Enum.WeaponSlot
 local hand=ws and (slot==16 and ws.MainHand or ws.OffHand)
 local list=hand and T.call(C_Item and C_Item.GetWeaponEnchantInfo,hand)
 local poison,stone=0,0
 if type(list)=="table" then
  for _,e in ipairs(list) do
   if not T.safe(e.hasEnchant) then return end
   if e.hasEnchant then
    if not T.safe(e.enchantID) or not T.safe(e.timeLeft) then return end
    local ms=e.timeLeft
    if type(ms)=="number" and ms>0 then
     if poisons[e.enchantID] then poison=ms
     elseif stones[e.enchantID] then stone=ms end
    end
   end
  end
  return poison,stone
 end
 if not GetWeaponEnchantInfo then return end
 local a,x,_,i,b,y,_,j=GetWeaponEnchantInfo()
 if slot==17 then a,x,i=b,y,j end
 if not T.safe(a) or not T.safe(i) or not T.safe(x) then return end
 local ms=type(x)=="number" and x>0 and x or math.huge
 if a and stones[i] then stone=ms end
 if poisoned(a,i,slot) then poison=ms end
 return poison,stone
end
local function timeText(ms)
 if not ms or ms<=0 or ms==math.huge then return "" end
 local seconds=math.ceil(ms/1000)
 return string.format("%d:%02d",math.floor(seconds/60),seconds%60)
end
local function handStatus(slot,equipped,raid)
 if not equipped then return {absent=true} end
 local p,s=effects(slot)
 if p==nil then return {unknown=true} end
 local useStone=raid and p>300000 and s<p
 local ms=useStone and s or p
 return {stone=useStone,ms=ms,alert=ms<=300000}
end
local view
local fonts={{"Oswald",S.font},{"Oswald Bold",S.bold or S.font},{"WoW",STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"},{"Arial", "Fonts\\ARIALN.TTF"}}
local outlines={"","OUTLINE","THICKOUTLINE"}
local function style()
 local v=cfg and cfg.poisonTime or {}
 return fonts[v.face] or fonts[1],math.max(8,math.min(22,tonumber(v.size) or 12)),outlines[v.edge] or "OUTLINE",v.point or 8,v.outside
end
local function dress(t)
 local face,size,edge=style()
 if t:SetFont(face[2],size,edge)==false then t:SetFont(S.font,size,edge) end
 t:SetShadowColor(0,0,0,1) t:SetShadowOffset(1,-1)
end
local function arrange(f)
 local _,size,_,point,out=style()
 local x=(point-1)%3-1
 local y=1-math.floor((point-1)/3)
 local l,r=f.lt,f.rt
 local w=math.max(l:GetStringWidth(),r:GetStringWidth(),1)
 local sep=math.ceil(w+4)
 local cx,cy=0,0
 if out then
  if y==0 and x==0 then sep=44+w
  elseif y==0 then cx=x*(22+sep)
  else
   cy=(y==0 and -1 or y)*(22+size/2)
   cx=x*17
  end
 else
  cy=y*math.max(0,16-size/2)
  cx=x*math.max(4,17-sep)
  sep=math.max(17,sep)
 end
 l:ClearAllPoints() r:ClearAllPoints()
 l:SetPoint("CENTER",f,"CENTER",cx-sep/2,cy)
 r:SetPoint("CENTER",f,"CENTER",cx+sep/2,cy)
end
local function menuGap()
 local _,size,_,point,out=style()
 return out and (point>=7) and size+9 or 3
end
local function paint(t,label,state,raid,stoneArt,showTime)
 t:SetTexture(state.stone and stoneArt or view.poisonArt)
 local gray
 if raid then gray=not state.alert else gray=state.ms==0 end
 t:SetDesaturated(gray or state.unknown or state.absent or false)
 t:SetAlpha((state.absent or state.unknown) and .18 or (raid and not state.alert) and .48 or 1)
 local text=showTime and timeText(state.ms) or ""
 label:SetText(text)
 if text~="" then
  if state.alert then label:SetTextColor(1,.82,.39) else label:SetTextColor(1,1,1) end
 end
end
local function recipeFor(row)
 local api=C_TradeSkillUI
 if not api or not ProfessionsFrame or not ProfessionsFrame:IsShown() then return end
 if T.call(api.IsTradeSkillLinked) or T.call(api.IsTradeSkillGuild) or T.call(api.IsNPCCrafting) then return end
 local best,rank=nil,1
 for _,id in ipairs(T.call(api.GetAllRecipeIDs) or {}) do
  local info=T.call(api.GetRecipeInfo,id)
  if info and info.learned then
   local spec=T.call(api.GetRecipeSchematic,id,false)
   local item=spec and spec.outputItemID
   if not item then
    local link=T.call(api.GetRecipeItemLink,id)
    item=link and tonumber(link:match("item:(%d+)"))
   end
   for j=#row,rank+1,-1 do
    if row[j]==item then best,rank=id,j break end
   end
  end
 end
 return best
end
local pending,lockUntil=nil,0
local function prepareOnly(self,row)
 if pending~=self or InCombatLockdown() or not panel:IsShown() then return end
 local recipe=recipeFor(row)
 if not recipe then return end
 pending=nil
 self.ready:Show()
 if C_TradeSkillUI.OpenRecipe then pcall(C_TradeSkillUI.OpenRecipe,recipe) end
end
local function afterChoice(self,row)
 if InCombatLockdown() then return end
 pending=nil
 if row.stone or self.quantity~=0 or not C_TradeSkillUI then panel:Hide() return end
 local _,n=stock(row)
 if n>0 or GetTime()<lockUntil or T.call(UnitCastingInfo,"player") then return end
 local recipe=recipeFor(row)
 if recipe then
  lockUntil=GetTime()+1
  local ok,result=pcall(C_TradeSkillUI.CraftRecipe,recipe,1)
  if ok and result~=false then panel:Hide() return end
 end
 pending=self
 for _,delay in ipairs({.1,.35,.8,1.5,3}) do
  C_Timer.After(delay,function() prepareOnly(self,row) end)
 end
end
local combatMenu,inspectButtons,pick=nil,{},nil
local function choiceUpdate(b,row,mh,oh)
 local id,n=stock(row)
 local icon=T.call(C_Item and C_Item.GetItemIconByID or GetItemIcon,id)
 if not icon then icon=T.call(C_Item and C_Item.GetItemIconByID or GetItemIcon,row[2]) end
 b.icon:SetTexture(icon or 134400)
 b.icon:SetDesaturated(n==0)
 b.poisonID=id b.quantity=n
 if n>0 then b.ready:Hide() end
 if pick and choices[pick.k]==b then b.ready:Show() end
 for k=1,2 do
  local index=tostring(k)
  local equipped=(k==1 and mh) or (k==2 and oh)
  b:SetAttribute("type"..index,nil)
  b:SetAttribute("macrotext"..index,nil)
  b:SetAttribute("spell"..index,nil)
  if n==0 and not row.stone then
   if not b.prepared then
   b:SetAttribute("spell"..index,2842)
   b:SetAttribute("type"..index,"spell")
   end
  elseif equipped and n>0 and fits(row,15+k) then
   b:SetAttribute("macrotext"..index,"/use item:"..id.."\n/use "..(15+k))
   b:SetAttribute("type"..index,"macro")
  end
 end
end
local function resetPick()
 pick=nil
 for _,b in ipairs(inspectButtons) do b.mark:Hide() end
end
local function inspectMenu(available)
 local w=math.max(5,#available)*27+5
 combatMenu:SetSize(w,#available>0 and 59 or 32)
 local function place(k,x,y)
  local b=inspectButtons[k]
  local row=families[k]
  local id,n=stock(row)
  b.id,b.n=id,n
  b.icon:SetTexture(T.call(C_Item and C_Item.GetItemIconByID or GetItemIcon,id) or 134400)
  b.icon:SetDesaturated(n==0)
  b:ClearAllPoints()
  b:SetPoint("TOPLEFT",combatMenu,"TOPLEFT",x,y)
  b:Show()
 end
 local active={}
 for i=1,5 do place(i,(w-132)/2+(i-1)*27,-4) end
 for i,k in ipairs(available) do active[k]=true place(k,(w-#available*27+3)/2+(i-1)*27,-31) end
 for i=6,#families do if not active[i] then inspectButtons[i]:Hide() end end
 if pick and pick.k>5 and not active[pick.k] then resetPick() end
end
local function buildCombatMenu()
 combatMenu=CreateFrame("Frame","RASPUIRogueCombatMenu",view)
 combatMenu:SetPoint("TOP",view,"BOTTOM",0,-menuGap()) combatMenu:Hide()
 local bg=combatMenu:CreateTexture(nil,"BACKGROUND")
 bg:SetAllPoints() bg:SetColorTexture(.08,.095,.11,1)
 for i,row in ipairs(families) do
  local k,r=i,row
  local b=CreateFrame("Button","RASPUIRogueInspect"..k,combatMenu)
  inspectButtons[k]=b
  b:SetSize(24,24) b:RegisterForClicks("LeftButtonUp","RightButtonUp")
  b.icon=b:CreateTexture(nil,"ARTWORK") b.icon:SetAllPoints() b.icon:SetTexCoord(.07,.93,.07,.93)
  local hi=b:CreateTexture(nil,"HIGHLIGHT") hi:SetAllPoints() hi:SetColorTexture(1,.82,.39,.25)
  b.mark=b:CreateTexture(nil,"OVERLAY") b.mark:SetAllPoints() b.mark:SetColorTexture(.15,.92,.79,.38) b.mark:Hide()
  local function leave(self) if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end end
  local function tip(self)
   if not GameTooltip then return end
   GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
   GameTooltip:SetText((T.call(C_Item and C_Item.GetItemNameByID or GetItemInfo,self.id) or r[1]).."  ×"..self.n)
   tips(r)
   GameTooltip:AddLine(tr("Confirma al salir de combate","Confirm after combat"),.33,.89,.83)
   if pick and pick.k==k then GameTooltip:AddLine(pick.right and tr("Secundaria","Off hand") or tr("Principal","Main hand"),1,.82,.39) end
   GameTooltip:Show()
  end
  b:SetScript("OnEnter",tip) b:SetScript("OnLeave",leave) b:SetScript("OnHide",leave)
  b:SetScript("OnClick",function(self,button)
   if not InCombatLockdown() then return end
   local right=button=="RightButton"
   if r.stone and not fits(r,right and 17 or 16) then return end
   local cancel=pick and pick.k==k and pick.right==right
   resetPick()
   if not cancel then pick={k=k,right=right} self.mark:Show() end
   tip(self)
  end)
 end
end
local function dismiss()
 panel:Hide() main:Hide()
end
local manual,held=false,false
local function refreshPoison()
 if not main then return end
 local combat=InCombatLockdown()
 local function clearView()
  combatMenu:Hide() resetPick() view:Hide()
  if not combat then dismiss() end
 end
 if combat and cfg.poisonOutside then clearView() return end
 if UnitIsDeadOrGhost("player") or UnitOnTaxi("player") or (IsPlayerSpell and not IsPlayerSpell(2842) and not (IsSpellKnown and IsSpellKnown(2842))) then clearView() return end
 local mh,oh=weapon(16),weapon(17)
 if not mh and not oh then clearView() return end
 local raid=IsInRaid and IsInRaid() or false
 local l=handStatus(16,mh,raid)
 local r=handStatus(17,oh,raid)
 if not manual and not l.alert and not r.alert then clearView() return end
 local available={}
 local leftArt,rightArt
 if raid then
  local a,b=stoneType(16),stoneType(17)
  local function art(id) return T.call(C_Item and C_Item.GetItemIconByID or GetItemIcon,id) end
  for k=6,#families do
   local row=families[k]
   local id,n=stock(row)
   local left=mh and a and fits(row,16,a)
   local right=oh and b and fits(row,17,b)
   if n>0 and (left or right) then
    available[#available+1]=k
    if left then leftArt=leftArt or art(id) end
    if right then rightArt=rightArt or art(id) end
   end
  end
  leftArt=leftArt or art(a=="weight" and 12643 or 12404) or 134400
  rightArt=rightArt or art(b=="weight" and 12643 or 12404) or 134400
  if pick and families[pick.k].stone and not fits(families[pick.k],pick.right and 17 or 16) then resetPick() end
 end
 local timed=manual or (l.alert and l.ms>0) or (r.alert and r.ms>0)
 paint(view.left,view.lt,l,raid,leftArt,timed)
 paint(view.right,view.rt,r,raid,rightArt,timed)
 arrange(view)
 if not view:IsShown() then view:Show() end
 if combat then
  if combatMenu:IsShown() then inspectMenu(available) end
  return
 end
 if not main:IsShown() then main:Show() end
 if panel:IsShown() then
  local w=math.max(5,#available)*27+5
  panel:SetSize(w,#available>0 and 59 or 32)
  for k,btn in ipairs(choices) do
   if k<=5 then
    btn:ClearAllPoints()
    btn:SetPoint("TOPLEFT",panel,"TOPLEFT",(w-132)/2+(k-1)*27,-4)
    choiceUpdate(btn,families[k],mh,oh)
   else btn:Hide() end
  end
  for n,k in ipairs(available) do
   local btn=choices[k]
   btn:ClearAllPoints()
   btn:SetPoint("TOPLEFT",panel,"TOPLEFT",(w-#available*27+3)/2+(n-1)*27,-31)
   choiceUpdate(btn,families[k],mh,oh)
   btn:Show()
  end
 end
end
local hot,activeKey,binding
local syncKey
local function resetManual()
 held,manual=false,false
 refreshPoison()
end
local function freeKey(key)
 local function busy(action)
  return action and action~="" and action~="CLICK RASPUIRoguePoisonKey:LeftButton"
 end
 return not (busy(GetBindingAction(key)) or busy(GetBindingAction(key,true)))
end
local function bindKey(key)
 if not hot or InCombatLockdown() then return false end
 if key~="" and not freeKey(key) then return false end
 binding=true
 ClearOverrideBindings(hot)
 activeKey=nil
 if key~="" then
  SetOverrideBindingClick(hot,false,key,"RASPUIRoguePoisonKey","LeftButton")
  activeKey=key
 end
 binding=false
 resetManual()
 return true
end
local function setupKey()
 if not cfg or not SetOverrideBindingClick or not GetBindingAction or not ClearOverrideBindings then return end
 hot=CreateFrame("Button","RASPUIRoguePoisonKey",UIParent)
 hot:SetSize(1,1) hot:EnableMouse(false)
 hot:RegisterForClicks("AnyDown","AnyUp")
 hot:SetScript("OnClick",function(_,_,down)
  if not activeKey or (cfg.poisonOutside and InCombatLockdown()) then return end
  if down then
   if held or (GetCurrentKeyboardFocus and GetCurrentKeyboardFocus()) then return end
   held=true
   if cfg.poisonToggle then manual=not manual else manual=true end
  else
   held=false
   if not cfg.poisonToggle then manual=false end
  end
  refreshPoison()
 end)
 syncKey=function()
  if binding then return end
  if InCombatLockdown() then return end
  local key=cfg.poisonKey or "F8"
  if key~="" and not freeKey(key) then key="" end
  if (activeKey or "")~=key then bindKey(key) end
 end
 T.on("UPDATE_BINDINGS",syncKey)
 T.on("PLAYER_LEAVING_WORLD",resetManual)
 syncKey()
end
local function timePanel(ui)
 if not ui.mount then return end
 cfg.poisonTime=cfg.poisonTime or {}
 local v=cfg.poisonTime
 local face,size,edge,point,out=style()
 local layer=ui.mount("PocketsTime")
 local f=layer.sample
 if not f then
  f=CreateFrame("Frame",nil,layer) layer.sample=f
  f:SetSize(36,36) f:SetPoint("CENTER",layer,"TOPLEFT",855,-466)
  local bg=f:CreateTexture(nil,"BACKGROUND") bg:SetAllPoints() bg:SetColorTexture(.06,.06,.06,1)
  local art=f:CreateTexture(nil,"ARTWORK")
  art:SetSize(34,34) art:SetPoint("CENTER") art:SetTexture(view and view.poisonArt or 134400) art:SetTexCoord(.07,.93,.07,.93)
  f.lt=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
  f.rt=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
 end
 dress(f.lt) dress(f.rt)
 f.lt:SetText("4:59") f.rt:SetText("12:30")
 f.lt:SetTextColor(1,.82,.39) f.rt:SetTextColor(1,1,1)
 arrange(f)
 local function set(k,n)
  if InCombatLockdown() then ui.status(tr("Espera a salir de combate.","Wait until combat ends.")) ui.refresh() return end
  if k then v[k]=n else cfg.poisonTime={} end
  if view then
   dress(view.lt) dress(view.rt)
   panel:ClearAllPoints() panel:SetPoint("TOP",main,"BOTTOM",0,-menuGap())
   combatMenu:ClearAllPoints() combatMenu:SetPoint("TOP",view,"BOTTOM",0,-menuGap())
   refreshPoison()
  end
  ui.status("") ui.refresh()
 end
 ui.label(244,346,340,26,tr("Tiempo restante","Remaining time"),17,"54e4d3")
 ui.label(758,346,200,26,tr("Vista previa","Preview"),16,"54e4d3","CENTER")

 ui.label(244,383,100,26,tr("Fuente","Font"),15)
 if S.fontControl then
  S.fontControl(ui,"Poison",348,383,fonts,v.face or 1,function(i) set("face",i) end)
 else ui.btn(348,383,130,face[1],function() set("face",(v.face or 1)%#fonts+1) end) end
 ui.label(244,420,100,26,tr("Tamaño","Size"),15)
 local input=ui.field("poisonDurationFontSize",158,301,42,tostring(size))
 S.numberStep(ui.btn,input,348,420,function() local _,n=style() return n end,function(n)
  v.size=n
  dress(f.lt) dress(f.rt) arrange(f)
  if view then
   dress(view.lt) dress(view.rt)
   panel:ClearAllPoints() panel:SetPoint("TOP",main,"BOTTOM",0,-menuGap())
   combatMenu:ClearAllPoints() combatMenu:SetPoint("TOP",view,"BOTTOM",0,-menuGap())
   refreshPoison()
  end
 end,8,22)
 ui.label(244,457,100,26,tr("Contorno","Outline"),15)
 local names={tr("Ninguno","None"),tr("Fino","Thin"),tr("Grueso","Thick")}
 ui.btn(348,457,112,names[v.edge or 2],function() set("edge",(v.edge or 2)%3+1) end)
 ui.label(244,494,100,26,tr("Por fuera","Outside"),15)
 ui.btn(348,494,42,out and "On" or "Off",function() set("outside",not out) end)
 ui.label(499,383,136,26,tr("Alineación","Alignment"),15)
 for i=1,9 do
  local j=i
  local x,y=501+(j-1)%3*33,416+math.floor((j-1)/3)*33
 
  ui.btn(x,y,26,j==point and "|cff54e4d3●|r" or "·",function() set("point",j) end)
 end
 ui.btn(244,544,189,tr("Restaurar texto","Reset text"),function() set() end)
end
poisonOptions=function(ui)
 timePanel(ui)
 local key=cfg.poisonKey or "F8"
 local shortcut=tr("Atajo","Shortcut")
 local outside=tr("Solo mostrar fuera de combate","Only show out of combat")
 local w=math.max(110,ui.fit(outside,258,0,10,nil,15))
 ui.label(244,138,w,26,shortcut,15)
 local caption=key~="" and key or tr("Sin asignar","Unbound")
 local capture
 local function stop()
  if capture then capture:EnableKeyboard(false) capture:Hide() end
 end
 local function begin()
  if InCombatLockdown() or not capture then return end
  if capture:IsShown() then stop() ui.status("") return end
  capture:Show()
  capture:EnableKeyboard(true)
  capture:SetPropagateKeyboardInput(false)
  ui.status(tr("Pulsa una tecla · Esc para cancelar","Press a key · Esc to cancel"))
 end
 local btn=ui.btn(244+w,138,182,caption,begin)
 if btn then
  capture=btn.poisonCapture or CreateFrame("Frame",nil,btn)
  btn.poisonCapture=capture
  stop()
  capture:RegisterEvent("PLAYER_REGEN_DISABLED")
  capture:SetScript("OnEvent",function(self) if self:IsShown() then stop() ui.status("") end end)
  capture:SetScript("OnHide",function(self) self:EnableKeyboard(false) self:Hide() end)
  capture:SetScript("OnKeyDown",function(_,base)
   if base=="ESCAPE" or InCombatLockdown() then stop() ui.status("") return end
   if base:match("^[LR]?SHIFT$") or base:match("^[LR]?CTRL$") or base:match("^[LR]?ALT$") then return end
   local k=(IsAltKeyDown() and "ALT-" or "")..(IsControlKeyDown() and "CTRL-" or "")..(IsShiftKeyDown() and "SHIFT-" or "")..base
   if not bindKey(k) then ui.status(tr("Tecla ocupada. Prueba otra o pulsa Esc.","Key in use. Try another or press Esc.")) return end
   cfg.poisonKey=k stop() ui.status("") ui.refresh()
  end)
 end
 ui.btn(244+w+ui.fit(caption,182,26,16)+8,138,98,tr("Quitar","Clear"),function()
  stop()
  if bindKey("") then cfg.poisonKey="" ui.status("") ui.refresh() end
 end)
 ui.label(244,229,w,26,outside,15)
 ui.btn(244+w,229,42,cfg.poisonOutside and "On" or "Off",function()
  cfg.poisonOutside=not cfg.poisonOutside
  resetManual() ui.refresh()
 end)
 local title=tr("Mantener pulsado","Hold to show")
 local tw=w
 ui.label(244,193,tw,26,title,15)
 ui.btn(244+tw,193,42,cfg.poisonToggle and "Off" or "On",function()
  if InCombatLockdown() then return end
  cfg.poisonToggle=not cfg.poisonToggle resetManual() ui.refresh()
 end)
 ui.line(263,cfg.poisonToggle and tr("Pulsa una vez para mostrar y otra para ocultar.","Press once to show and again to hide.") or tr("Suelta la tecla para volver a los avisos automáticos.","Release the key to return to automatic alerts."))
 ui.line(289,tr("Los avisos de cinco minutos siguen activos en ambos modos.","Five-minute alerts remain active in both modes."))
 if key~="" and not activeKey then ui.line(315,tr("Atajo inactivo. Elige una tecla libre.","Shortcut inactive. Choose an unused key.")) end
end
local function setup()
 if not P.rogue or (not GetWeaponEnchantInfo and not (C_Item and C_Item.GetWeaponEnchantInfo)) or main then return end
 root=CreateFrame("Frame",nil,UIParent,"SecureHandlerStateTemplate")
 root:SetAllPoints(UIParent)
 RegisterStateDriver(root,"visibility","[combat] hide; show")
 main=CreateFrame("Button","RASPUIRoguePoison",root)
 main:SetSize(36,36) main:SetFrameStrata("HIGH") main:Hide()
 -- Only the transparent click target belongs to the combat visibility driver.
 view=CreateFrame("Button","RASPUIRoguePoisonDisplay",UIParent)
 if S.registerMover then S.registerMover("RASPUIRoguePoisonDisplay",view,tr("Robar · Venenos","Pick Pocket · Poisons")) end
 view:SetSize(36,36) view:SetFrameStrata("HIGH") view:EnableMouse(false) view:Hide()
 local y=math.floor(UIParent:GetHeight()*.25)-42
 view:SetPoint("CENTER",UIParent,"CENTER",0,y)
 main:SetPoint("CENTER",UIParent,"CENTER",0,y)
 if S.restoreMover then S.restoreMover("RASPUIRoguePoisonDisplay") end
 local frame=view:CreateTexture(nil,"BACKGROUND")
 frame:SetAllPoints() frame:SetColorTexture(.06,.06,.06,.96)
 local art=T.call(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,2842) or "Interface\\Icons\\Trade_BrewPoison"
 local function half(side,x1,x2)
  local t=view:CreateTexture(nil,"ARTWORK")
  t:SetSize(17,34) t:SetPoint(side,view,side,side=="LEFT" and 1 or -1,0)
  t:SetTexture(art) t:SetTexCoord(x1,x2,.07,.93)
  return t
 end
 view.left=half("LEFT",.07,.5) view.right=half("RIGHT",.5,.93)
 view.poisonArt=art
 local function clock()
  local t=view:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
  dress(t)
  return t
 end
 view.lt=clock() view.rt=clock()
 buildCombatMenu()
 local outside=CreateFrame("Frame")
 outside:RegisterEvent("GLOBAL_MOUSE_DOWN")
 outside:SetScript("OnEvent",function()
  if combatMenu:IsShown() and not view:IsMouseOver() and not combatMenu:IsMouseOver() then
   combatMenu:Hide()
   resetPick()
  end
  if panel and panel:IsShown() and not InCombatLockdown() and not main:IsMouseOver() and not panel:IsMouseOver() then
   pending=nil
   panel:Hide()
   resetPick()
  end
 end)

 view:RegisterForClicks("LeftButtonUp","RightButtonUp")
 view:SetScript("OnClick",function()
  if not InCombatLockdown() then return end
  if combatMenu:IsShown() then combatMenu:Hide() resetPick() else combatMenu:Show() refreshPoison() end
 end)
 view:SetScript("OnEnter",function(self)
  if not GameTooltip or not InCombatLockdown() then return end
  GameTooltip:SetOwner(self,"ANCHOR_TOP")
  GameTooltip:SetText(IsInRaid and IsInRaid() and tr("Venenos y piedras de afilar","Poisons and sharpening stones") or tr("Venenos","Poisons"))
  GameTooltip:AddLine(tr("Clic para elegir · Confirma al salir de combate","Click to choose · Confirm after combat"),.33,.89,.83)
  GameTooltip:Show()
 end)
 local function leaveView(self) if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end end
 view:SetScript("OnLeave",leaveView) view:SetScript("OnHide",leaveView)
 panel=CreateFrame("Frame","RASPUIRoguePoisonMenu",main)
 panel:SetSize(140,32) panel:SetPoint("TOP",main,"BOTTOM",0,-menuGap()) panel:Hide()
 local bg=panel:CreateTexture(nil,"BACKGROUND")
 bg:SetAllPoints() bg:SetColorTexture(.08,.095,.11,1)
 main:RegisterForClicks("LeftButtonUp","RightButtonUp")
 main:SetScript("OnClick",function()
  if InCombatLockdown() then return end
  pending=nil resetPick()
  for _,button in ipairs(choices) do button.ready:Hide() end
  panel:SetShown(not panel:IsShown()) refreshPoison()
 end)
 local function leave(self) if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end end
 for k,row in ipairs(families) do
  local r=row
  local btn=CreateFrame("Button","RASPUIRoguePoison"..k,panel,"SecureActionButtonTemplate")
  choices[k]=btn
  btn:SetSize(24,24) btn:SetPoint("LEFT",panel,"LEFT",4+(k-1)*27,0)
  btn:RegisterForClicks("LeftButtonUp","RightButtonUp")
  btn:SetAttribute("useOnKeyDown",false)
  btn.icon=btn:CreateTexture(nil,"ARTWORK")
  btn.icon:SetAllPoints() btn.icon:SetTexCoord(.07,.93,.07,.93)
  local hi=btn:CreateTexture(nil,"HIGHLIGHT") hi:SetAllPoints() hi:SetColorTexture(1,.82,.39,.25)
  btn:SetScript("OnEnter",function(self)
   if not GameTooltip then return end
   local name=T.call(C_Item and C_Item.GetItemNameByID or GetItemInfo,self.poisonID)
   GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
   GameTooltip:SetText((name or r[1]).."  ×"..self.quantity)
   if self.quantity==0 and not r.stone then
    GameTooltip:AddLine(tr("Crear 1 · Mayor rango aprendido","Craft 1 · Highest learned rank"),.33,.89,.83)
   else
    tips(r)
   end
   if pick and choices[pick.k]==self and self.quantity>0 then
    GameTooltip:AddLine(pick.right and tr("Elegida · Secundaria (derecho)","Selected · Off hand (right)") or tr("Elegida · Principal (izquierdo)","Selected · Main hand (left)"),.33,.89,.83)
   end
   GameTooltip:Show()
  end)
  btn:SetScript("OnLeave",leave) btn:SetScript("OnHide",leave)
  btn.ready=btn:CreateTexture(nil,"OVERLAY")
  btn.ready:SetAllPoints() btn.ready:SetColorTexture(.15,.92,.79,.38) btn.ready:Hide()
  btn:SetScript("PreClick",function(self)
   if InCombatLockdown() or r.stone or self.quantity~=0 then return end
   self.prepared=recipeFor(r)~=nil
   choiceUpdate(self,r,weapon(16),weapon(17))
   self.prepared=nil
  end)
  btn:SetScript("PostClick",function(self) resetPick() afterChoice(self,r) end)
 end
 for _,ev in ipairs({"GROUP_ROSTER_UPDATE","ZONE_CHANGED_NEW_AREA","PLAYER_ENTERING_WORLD","BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED","SPELLS_CHANGED","PLAYER_UNGHOST","PLAYER_ALIVE"}) do T.on(ev,refreshPoison) end
 T.on("UNIT_INVENTORY_CHANGED",function(_,unit) if unit=="player" then refreshPoison() end end)
 T.on("PLAYER_REGEN_DISABLED",function()
  if cfg.poisonOutside then manual,held=false,false end
  pending=nil resetPick() combatMenu:Hide() view:EnableMouse(true) refreshPoison()
 end)
 T.on("PLAYER_REGEN_ENABLED",function()
  if syncKey then syncKey() end
  leaveView(view) view:EnableMouse(false) combatMenu:Hide()
  pending=nil panel:Hide() refreshPoison()
  if pick and view:IsShown() then
   for _,button in ipairs(choices) do button.ready:Hide() end
   panel:Show() refreshPoison()
   local b=choices[pick.k]
   if b:IsShown() then b.ready:Show() else panel:Hide() resetPick() end
  end
 end)
 view:EnableMouse(InCombatLockdown() and true or false)
 setupKey()
 C_Timer.NewTicker(1,refreshPoison)
 refreshPoison()
end
T.on("PLAYER_LOGIN",setup)
end

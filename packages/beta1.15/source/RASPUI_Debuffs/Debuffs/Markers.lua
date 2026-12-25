local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Debuffs") then return end
local packageName = ...
local Suite = _G.RASPUIShared
local L=Suite.L or function(key) return key end
if Suite.legacy.Debuffs then return end
local R=Suite.Debuffs
local world={5,6,3,2,7,1,4,8}
local labels={LL("Estrella"),LL("Círculo"),LL("Diamante"),LL("Triángulo"),LL("Luna"),L("Cuadrado"),LL("Cruz"),LL("Calavera"),LL("Quitar marcas")}
local sheet="Interface\\TargetingFrame\\UI-RaidTargetingIcons"
local clear="Interface\\Buttons\\UI-GroupLoot-Pass-Up"
local cfg,bar,events,refreshUI
local buttons={}
local function hidden(x) return issecretvalue and issecretvalue(x) end
local function unitMarks()
 -- Every available ID appears in a full circular search over the eight starting positions.
 local free={}
 if GetNextAvailableRaidTargetMarkerIndex then
  for i=1,8 do
   local ok,id=pcall(GetNextAvailableRaidTargetMarkerIndex,i,false,true,false)
   if not ok or hidden(id) then free=nil break end
   if id and id>=1 and id<=8 then free[id]=true end
  end
  if free then
   local used={}
   for i=1,8 do used[i]=not free[i] end
   return used
  end
 end
 local seen={}
 local function inspect(u)
  local ok,id=pcall(GetRaidTargetIndex,u)
  if ok and not hidden(id) and id then seen[id]=true end
 end
 for _,u in ipairs({"player","target","focus","mouseover","pet"}) do inspect(u) end
 for i=1,40 do
  inspect("nameplate"..i)
  local u=IsInRaid() and "raid"..i or i<=4 and "party"..i
  if u then inspect(u) inspect(u.."target") end
 end
 for i=1,8 do inspect("boss"..i) end
 return seen
end
local function paint()
 if not bar or not bar:IsShown() then return end
 local used=unitMarks()
 for i=1,8 do
  local b=buttons[i]
  b.bottom:SetAlpha(used[i] and 1 or 0)
  local placed=IsRaidMarkerActive(world[i])
  b.top:SetAlphaFromBoolean(placed,1,0)
 end
end
local function line(parent,upper)
 local f=CreateFrame("Frame",nil,parent)
 f:SetHeight(2)
 local side=upper and "BOTTOM" or "TOP"
 local edge=upper and "TOP" or "BOTTOM"
 local delta=upper and 1 or -1
 f:SetPoint(side.."LEFT",parent,edge.."LEFT",1,delta)
 f:SetPoint(side.."RIGHT",parent,edge.."RIGHT",-1,delta)
 local t=f:CreateTexture(nil,"OVERLAY")
 t:SetAllPoints()
 if upper then t:SetColorTexture(.28,.92,.87,1) else t:SetColorTexture(1,.76,.22,1) end
 f:SetAlpha(0)
 return f
end
local function tip(b,title,one,two)
 b:SetScript("OnEnter",function(self)
  GameTooltip:SetOwner(self,"ANCHOR_TOP")
  GameTooltip:SetText(title)
  GameTooltip:AddLine(one,1,1,1)
  if two then GameTooltip:AddLine(two,.4,.92,.88) end
  GameTooltip:Show()
 end)
 b:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
local function symbol(i)
 local b=CreateFrame("Button",nil,bar,"SecureActionButtonTemplate")
 b:RegisterForClicks("AnyDown")
 b:SetAttribute("useOnKeyDown",true)
 b:SetAttribute("type1","raidtarget")
 b:SetAttribute("type2","worldmarker")
 local icon=b:CreateTexture(nil,"ARTWORK")
 icon:SetAllPoints()
 if i<9 then
  icon:SetTexture(sheet)
  SetRaidTargetIconTexture(icon,i)
  b:SetAttribute("marker1",i)
  b:SetAttribute("action1","toggle")
  b:SetAttribute("marker2",world[i])
  b:SetAttribute("action2","set")
  b.top=line(b,true)
  b.bottom=line(b,false)
  tip(b,labels[i],LL("Izquierdo · Marcar o desmarcar el objetivo"),LL("Derecho · Elegir un punto del suelo"))
 else
  icon:SetTexture(clear)
  b:SetAttribute("action1","clear-all")
  b:SetAttribute("action2","clear")
  tip(b,labels[i],LL("Izquierdo · Quitar todas las marcas de unidades"),LL("Derecho · Quitar todas las flotantes"))
 end
 b:SetScript("PostClick",function() C_Timer.After(.15,paint) end)
 return b
end
local function utility(title,help,click,rightHelp)
 local b=CreateFrame("Button",nil,bar)
 if rightHelp then b:RegisterForClicks("LeftButtonUp","RightButtonUp")
 else b:RegisterForClicks("LeftButtonUp") end
 b.text=b:CreateFontString(nil,"OVERLAY","GameFontHighlight")
 b.text:SetPoint("CENTER")
 b.text:SetShadowColor(0,0,0,1)
 b.text:SetShadowOffset(1,-1)
 b:SetScript("OnClick",click)
 tip(b,title,help,rightHelp)
 return b
end
local function checkGroup(_,mouse)
 if mouse=="LeftButton" then
  DoReadyCheck()
 elseif mouse=="RightButton" then
  local role=InitiateRolePoll or (C_PartyInfo and C_PartyInfo.InitiateRolePoll)
  if type(role)=="function" then role()
  else print("|cff57dbcbRASPUI|r  "..LL("Role Check no disponible en este cliente.")) end
 end
end
local function pull(_,mouse)
 if mouse~="LeftButton" and mouse~="RightButton" then return end
 local seconds=mouse=="RightButton" and 0 or cfg.seconds
 if Suite.tools and Suite.tools.pull then return Suite.tools.pull(seconds) end
 -- Use the registered /pull handler once, falling back to the built-in countdown.
 local registered=hash_SlashCmdList and (hash_SlashCmdList["/PULL"] or hash_SlashCmdList["/pull"])
 if type(registered)=="function" then
  registered(tostring(seconds),DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox)
  return
 end
 for key,handler in pairs(SlashCmdList) do
  if type(key)=="string" and type(handler)=="function" then
   for i=1,20 do
    local alias=_G["SLASH_"..key..i]
    if not alias then break end
    if type(alias)=="string" and strlower(alias)=="/pull" then
     handler(tostring(seconds),DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox)
     return
    end
   end
  end
 end
 C_PartyInfo.DoCountdown(seconds)
end
local function build()
 bar=CreateFrame("Frame","RaspuRaidDebuffsMarkers",UIParent)
 bar:SetClampedToScreen(true)
 bar.div=bar:CreateTexture(nil,"ARTWORK")
 bar.div:SetColorTexture(.63,.67,.7,.5)
 for i=1,9 do buttons[i]=symbol(i) end
 buttons[10]=utility(LL("R · Comprobaciones"),LL("Izquierdo · Ready Check"),checkGroup,LL("Derecho · Role Check"))
 buttons[11]=utility("Pull",LL("Izquierdo · Iniciar la cuenta atrás"),pull,LL("Derecho · Cancelar la cuenta atrás"))
 for _,b in ipairs(buttons) do
  local hi=b:CreateTexture(nil,"HIGHLIGHT")
  hi:SetAllPoints()
  hi:SetColorTexture(.35,.91,.85,.23)
 end
end
function R.layoutMarkers()
 if InCombatLockdown() then return end
 if not bar then build() end
 local s,g=cfg.size,cfg.gap
 local x=0
 local divider=cfg.order[10]==10 and cfg.order[11]==11
 for pos,i in ipairs(cfg.order) do
  local b=buttons[i]
  if divider and pos==10 then
   bar.div:ClearAllPoints() bar.div:SetSize(1,s-4) bar.div:SetPoint("LEFT",bar,"LEFT",x+5,0) x=x+11
  end
  local width=i>=10 and math.floor(s*1.5) or s
  b:SetSize(width,s)
  b:ClearAllPoints()
  b:SetPoint("LEFT",bar,"LEFT",x,0)
  if i>=10 then
   R.setGlobalFont(b.text,math.max(10,math.floor(s*.56)),2)
   b.text:SetText(i==10 and "R" or tostring(cfg.seconds))
  end
  x=x+width+g
 end
 bar:SetSize(x-g,s)
 R.placeBar("RaspuRaidDebuffsMarkers",bar,cfg,"CENTER")
 bar.div:SetShown(divider)
 bar:SetShown(cfg.enabled)
 paint()
end
function R.initMarkers()
 if events then return end
 local db=R.db
 db.markers=db.markers or {}
 cfg=db.markers
 if not cfg.fiveSecondDefault then
  cfg.seconds=5 cfg.fiveSecondDefault=true
 end
 for k,v in pairs({enabled=true,size=22,gap=5,seconds=5,x=0,y=265}) do
  if cfg[k]==nil then cfg[k]=v end
 end
 local order,seen={},{}
 for _,i in ipairs(type(cfg.order)=="table" and cfg.order or {}) do if type(i)=="number" and i%1==0 and i>=1 and i<=11 and not seen[i] then order[#order+1]=i seen[i]=true end end
 for i=1,11 do if not seen[i] then order[#order+1]=i end end
 cfg.order=order
 events=CreateFrame("Frame")
 for _,ev in ipairs({"PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","PLAYER_ENTERING_WORLD","RAID_TARGET_UPDATE","GROUP_ROSTER_UPDATE"}) do events:RegisterEvent(ev) end
 events:SetScript("OnEvent",function(_,ev)
  if ev=="PLAYER_REGEN_ENABLED" or ev=="PLAYER_ENTERING_WORLD" then R.layoutMarkers()
  else paint() end
  if refreshUI then refreshUI() end
 end)
 local elapsed=0
 events:SetScript("OnUpdate",function(_,dt)
  elapsed=elapsed+dt
  if elapsed>=.4 then elapsed=0 paint() end
 end)
 R.layoutMarkers()
end
function R.markerPanel(p,make,rect,label)
 local f=CreateFrame("Frame",nil,p)
 f:Hide()
 f:SetAllPoints()
 f:SetFrameLevel(p:GetFrameLevel()+20)
 f:EnableMouse(true)
 rect(f,0,0,710,520,.056,.061,.071)
 rect(f,0,44,710,421,.073,.079,.089)
 rect(f,0,44,710,1,.24,.21,.18)
 local function button(x,y,w,s,fn) return make(x,y,w,s,fn,f) end
 label(f,22,70,"|cff57dbcb"..LL("BARRA DE MARCAS").."|r")
 label(f,370,70,"|cff57dbcbCONTROLES|r")
 rect(f,348,64,1,345,.16,.22,.26)
 local function apply() R.layoutMarkers() refreshUI() end
 label(f,22,109,LL("Barra activada"))
 local toggle=R.switch(f,291,105,function() return cfg.enabled end,function()
  cfg.enabled=not cfg.enabled
  apply()
 end)
 local values={}
 local function number(y,key,name,min,max)
  label(f,22,y+6,name)
  local v=label(f,246,y+6,"")
  R.uiText(v,13,true)
  values[key]=v
  local function delta(x) cfg[key]=math.min(max,math.max(min,cfg[key]+x)) apply() end
  button(198,y,35,"−",function() delta(-1) end)
  button(286,y,35,"+",function() delta(1) end)
 end
 number(154,"size",LL("Tamaño (px)"),14,48)
 number(200,"gap",LL("Separación (px)"),0,24)
 number(246,"seconds",LL("Pull (segundos)"),3,60)
 button(22,310,145,L("Mover"),function() R.moveWithGrid("RaspuRaidDebuffsMarkers",3) end)
 button(176,310,145,L("Recentrar"),function() Suite.cfg.layout.RaspuRaidDebuffsMarkers={x=0,y=265*UIParent:GetEffectiveScale(),z=bar:GetScale()} apply() end)
 label(f,22,350,LL("Arrastra las marcas para ordenar"),"GameFontHighlightSmall")
 local orderButtons={}
 for i=1,11 do
  local b=CreateFrame("Button",nil,f) b:SetSize(25,25) b:SetPoint("TOPLEFT",22+(i-1)*27,-379)
  rect(b,0,0,25,25,.135,.142,.159)
  b.icon=b:CreateTexture(nil,"ARTWORK") b.icon:SetAllPoints()
  b.text=label(b,6,6,"","GameFontHighlightSmall")
  b:SetHighlightTexture("Interface/Buttons/WHITE8X8") b:GetHighlightTexture():SetVertexColor(.35,.91,.85,.23)
  orderButtons[i]=b
 end
 R.dragRows(orderButtons,function(b) return b.id end,function(a,b) if R.moveOrder(cfg.order,a,b) then apply() end end)
 button(22,418,157,L("Restaurar orden"),function() cfg.order={1,2,3,4,5,6,7,8,9,10,11} apply() end)
 local function info(y,title,txt)
  label(f,370,y,title)
  label(f,370,y+21,txt,"GameFontHighlightSmall")
 end
 info(107,LL("Símbolos · Clic izquierdo"),LL("Marca o desmarca a tu objetivo."))
 info(162,LL("Símbolos · Clic derecho"),LL("Elige dónde colocar la marca flotante."))
 info(217,LL("Prohibido · Clic izquierdo"),LL("Borra todas las marcas de unidades."))
 info(272,LL("Prohibido · Clic derecho"),LL("Borra todas las marcas flotantes."))
 info(327,LL("R   /   Número"),LL("R: izq. listos · der. roles."))
 label(f,370,365,LL("Pull: izq. iniciar · der. cancelar."),"GameFontHighlightSmall")
 rect(f,370,387,24,2,.28,.92,.87)
 label(f,405,380,LL("Arriba · Flotante"),"GameFontHighlightSmall")
 rect(f,370,410,24,2,1,.76,.22)
 label(f,405,403,LL("Abajo · Unidad"),"GameFontHighlightSmall")
 local note=label(f,22,466,"","GameFontHighlightSmall")
 note:SetWidth(660) note:SetWordWrap(true)
 refreshUI=function()
  toggle:draw()
  for n,b in ipairs(orderButtons) do
   local id=cfg.order[n] b.id=id b.icon:SetShown(id<=9) b.text:SetShown(id>=10)
   if id<9 then b.icon:SetTexture(sheet) SetRaidTargetIconTexture(b.icon,id)
   elseif id==9 then b.icon:SetTexture(clear) b.icon:SetTexCoord(0,1,0,1)
   else b.text:SetText(id==10 and "R" or tostring(cfg.seconds)) end
  end
  for k,v in pairs(values) do v:SetText(cfg[k]) end
  note:SetText(InCombatLockdown() and LL("Los cambios se aplicarán al salir de combate.") or LL("Las acciones dependen de tus permisos de grupo o banda. Pulsa Guardar en la rejilla para conservar la posición."))
 end
 f:Hide()
 return function() refreshUI() f:Show() end,f
end

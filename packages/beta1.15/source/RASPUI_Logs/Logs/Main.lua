local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Logs") then return end
local packageName = ...
local Suite = _G.RASPUIShared
if Suite.legacy.Logs then return end
local name = ...
local events = CreateFrame("Frame")
local msg=CreateFrame("Frame","RUILogNotice",UIParent) msg:SetSize(250,44) msg:SetPoint("CENTER")
local db, panel, badge, pending
local defaults = {raid=true,party=false,arena=false,stop=true,center=true,messages=true,advanced=true,indicator=true}
local function label(f,font,x,y,text)
 local l=f:CreateFontString(nil,"OVERLAY",font)
 l:SetPoint("TOPLEFT",x,y)
 l:SetText(text)
 return l
end
local function refresh()
 local live=LoggingCombat()
 local status=live==nil and LL("Estado desconocido") or live and "|cff65e6ab"..LL("Registro local activo").."|r" or "|cffbfc6da"..LL("Registro local detenido").."|r"
 if panel and panel:IsShown() then
  panel.status:SetText(status)
  for key,box in pairs(panel.boxes) do box:SetChecked(db[key]) end
 end
 badge:SetShown(db.indicator and live==true)
 return status
end
local function advanced()
 if db.advanced and not C_CVar.GetCVarBool("advancedCombatLogging") then
  C_CVar.SetCVar("advancedCombatLogging",1)
 end
end
local notice, timeout
local function announce(active)
 local color=active and "|cff39ff14" or "|cffff2424"
 local word=active and LL("ACTIVADO") or LL("DETENIDO")
 if db.messages then print("RASPUI | "..LL("Registro").." "..color..word.."|r") end
 if timeout then timeout:Cancel() timeout=nil end
 if not db.center then if notice then notice:Hide() end return end
 if not notice then
  local layer=RUILogNotice
  
  layer:SetFrameStrata("HIGH")
  layer:EnableMouse(false)
  notice=layer:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
  notice:SetPoint("CENTER",layer,"CENTER",0,0)
  notice:SetFont(Suite.bold,32,"OUTLINE")
  notice:SetTextColor(1,1,1)
 end
 notice:SetText(color.."LOG "..word.."|r")
 notice:Show()
 timeout=C_Timer.NewTimer(3,function() notice:Hide() timeout=nil end)
end
local function apply(tries)
 pending=nil
 local _,zone=GetInstanceInfo()
 local enabled=zone=="raid" or zone=="party" or zone=="arena"
 local target
 if enabled then target=db[zone] elseif zone and db.stop then target=false end
 local before=LoggingCombat()
 if target~=nil and before~=target then
  local result=LoggingCombat(target)
  if result~=target then
   if tries<3 then pending=C_Timer.NewTimer(2,function() apply(tries+1) end)
   else print("RASPUI | "..LL("No se pudo cambiar el registro. Comprueba Registro de combate en RASPUI.")) end
  else
   announce(target)
  end
 end
 refresh()
end
local function schedule()
 if pending then pending:Cancel() end
 pending=C_Timer.NewTimer(1,function() apply(0) end)
end
local function menu()
 local r,g,b=.34,.86,.8
 local white="Interface/Buttons/WHITE8X8"
 local function box(kind,parent,x,y,w,h,shade,id)
  local a=CreateFrame(kind,id,parent,"BackdropTemplate")
  a:SetSize(w,h)
  a:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
  a:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1})
  a:SetBackdropColor(shade*.7,shade*.76,shade*.85,1)
  a:SetBackdropBorderColor(.38,.30,.21,1)
  if kind~="Frame" then
   a:SetScript("OnEnter",function(self) self:SetBackdropBorderColor(r,g,b,1) end)
   a:SetScript("OnLeave",function(self) self:SetBackdropBorderColor(.38,.30,.21,1) end)
  end
  return a
 end
 local function txt(a,x,y,text,size,accent)
  local l=label(a,"GameFontHighlight",x,-y,text)
  l:SetFont(Suite.font,size,"")
  if accent then l:SetTextColor(r,g,b) end
  return l
 end
 local f=box("Frame",UIParent,0,0,550,308,.085,"RaspuRaidLogPanel")
 panel=f
 f:ClearAllPoints()
 f:SetPoint("CENTER")
 f:SetFrameStrata("DIALOG")
 f:SetMovable(true)
 f:SetClampedToScreen(true)
 f:EnableMouse(true)
 f:RegisterForDrag("LeftButton")
 f:SetScript("OnDragStart",f.StartMoving)
 f:SetScript("OnDragStop",f.StopMovingOrSizing)
 table.insert(UISpecialFrames,"RaspuRaidLogPanel")
 local top=box("Frame",f,4,4,542,32,.16)
 txt(top,10,7,"RASPUI    /    "..LL("Registro de combate").."",16,true)
 
 local home=box("Button",top,366,4,137,24,.1)
 txt(home,18,3,"<  "..LL("Panel principal"),12,true)
 home:SetScript("OnClick",function() Suite.home() end)
 local close=box("Button",top,514,4,24,24,.1)
 txt(close,7,5,"X",13,true)
 close:SetScript("OnClick",function() f:Hide() end)
 local left=box("Frame",f,4,40,198,218,.12)
 local right=box("Frame",f,206,40,340,218,.12)
 txt(left,12,12,LL("Registrar al entrar"),14,true)
 txt(right,12,12,LL("Opciones"),14,true)
 f.boxes={}
 local function option(parent,key,y,title)
  local a=box("CheckButton",parent,9,y,16,16,.045)
  local mark=a:CreateTexture(nil,"ARTWORK")
  mark:SetPoint("TOPLEFT",3,-3)
  mark:SetPoint("BOTTOMRIGHT",-3,3)
  mark:SetColorTexture(r,g,b,1)
  a:SetCheckedTexture(mark)
  txt(a,24,1,title,12)
  a:SetHitRectInsets(0,parent==left and -160 or -300,-6,-6)
  f.boxes[key]=a
  a:SetScript("OnClick",function(self)
   db[key]=not not self:GetChecked()
   if key=="advanced" then advanced() end
   if key=="raid" or key=="party" or key=="arena" or key=="stop" then schedule() end
   refresh()
  end)
 end
 option(left,"raid",46,LL("Raids"))
 option(left,"party",83,LL("Mazmorras"))
 option(left,"arena",120,LL("Arenas"))
 option(right,"stop",40,LL("Detener al salir a otras zonas"))
 option(right,"advanced",74,LL("Activar el registro avanzado al iniciar"))
 option(right,"messages",108,LL("Avisos de inicio y fin en el chat"))
 option(right,"center",142,LL("Avisos en el centro de la pantalla"))
 option(right,"indicator",176,LL("Mostrar punto rojo al grabar"))
 txt(left,10,185,"|cffaaaaaa"..LL("Autoguardado").."|r",11)
 local foot=box("Frame",f,4,262,542,42,.14)
 f.status=txt(foot,12,14,"",13)
 local test=box("Button",foot,362,7,172,28,.2)
 local t=txt(test,0,0,LL("Comprobar estado"),12)
 t:ClearAllPoints()
 t:SetPoint("CENTER")
 test:SetScript("OnClick",function() print("RASPUI | "..refresh()) end)
 f:SetScript("OnShow",refresh)
 refresh()
end
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(self,event,id)
 if event=="ADDON_LOADED" then
  if id~=name then return end
  self:UnregisterEvent(event)
  RASPUILogsDB=RASPUILogsDB or {}
  db=RASPUILogsDB
  for k,v in pairs(defaults) do if type(db[k])~="boolean" then db[k]=v end end
  local slot=CreateFrame("Frame","RUILogBadge",UIParent) slot:SetSize(14,14) slot:SetPoint("TOP",0,-36) badge=slot:CreateTexture(nil,"OVERLAY")
  badge:SetSize(14,14)
  badge:SetPoint("CENTER")
  badge:SetTexture("Interface/AddOns/RASPUI/Record.tga")
  badge:Hide()
  Suite.openLogs=function()
   if not panel then menu() else panel:SetShown(not panel:IsShown()) end
  end
  for _,ev in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","LOADING_SCREEN_DISABLED","PLAYER_DIFFICULTY_CHANGED"}) do
   if C_EventUtils.IsEventValid(ev) then self:RegisterEvent(ev) end
  end
  C_Timer.NewTicker(3,function()
   if db.indicator or (panel and panel:IsShown()) then refresh() end
  end)
  return
 end
 if event=="PLAYER_LOGIN" then advanced() end
 schedule()
end)

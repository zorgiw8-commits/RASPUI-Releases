local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Debuffs") then return end
local packageName = ...
local Suite = _G.RASPUIShared
local L=Suite.L or function(key) return key end
if Suite.legacy.Debuffs then return end
local R=Suite.Debuffs
local classKeys={["Pícaro"]="ROGUE",Guerrero="WARRIOR",["Paladín"]="PALADIN",Druida="DRUID",Cazador="HUNTER",Mago="MAGE",Brujo="WARLOCK",Sacerdote="PRIEST",["Chamán"]="SHAMAN"}
local function displayGroup(key)
 local class=classKeys[key]
 return (class and LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or LL(key)
end
local panel,update,previewButton
local moving=false
local function placePanel()
 local d=R.db
 panel:ClearAllPoints()
 panel:SetPoint("CENTER",UIParent,"CENTER",d.panelX or 0,d.panelY or 65)
end
local function beginMove()
 if moving then return end
 panel:StartMoving()
 moving=true
end
local function finishMove()
 if not moving then return end
 moving=false
 panel:StopMovingOrSizing()
 local x,y=panel:GetCenter()
 if x and y then
  local scale=panel:GetEffectiveScale()/UIParent:GetEffectiveScale()
  R.db.panelX=x*scale-UIParent:GetWidth()/2
  R.db.panelY=y*scale-UIParent:GetHeight()/2
  placePanel()
 end
end
local function draggable(frame)
 frame:EnableMouse(true)
 frame:RegisterForDrag("LeftButton")
 frame:SetScript("OnDragStart",beginMove)
 frame:SetScript("OnDragStop",finishMove)
 frame:SetScript("OnMouseUp",finishMove)
end
function R.preview(on)
 if on and R.locked() then print("Raspu • "..LL("Espera a salir de combate para mover la barra.")) return end
 R.edit=on
 if previewButton then previewButton:SetText(on and L("Finalizar") or L("Probar")) end
 R.change()
end
function R.moveWithGrid(key,page)
 if InCombatLockdown() or (page~=3 and R.locked()) then
  print("Raspu • "..LL("Espera a salir de combate para mover la barra."))
  return
 end
 if not Suite.editDebuffBar then
  print("Raspu • "..LL("Actualiza RASPUI a la beta 1.14 y recarga la interfaz."))
  return
 end
 if page==3 then R.layoutMarkers() else R.apply() end
 local frame=_G[key]
 if not frame or not frame:GetCenter() then return end
 panel:Hide()
 local function done()
  if not InCombatLockdown() then R.openOptions(page) end
 end
 if not Suite.editDebuffBar(key,done) then done() end
end
local function build()
 local d=R.db
 local shell=CreateFrame("Frame","RaspuRaidDebuffsOptions",UIParent,"BackdropTemplate")
 panel=shell
 shell:Hide()
 shell:SetSize(930,606)
 shell:SetFrameStrata("DIALOG")
 shell:SetClampedToScreen(true)
 shell:SetMovable(true)
 draggable(shell)
 table.insert(UISpecialFrames,shell:GetName())
 local white="Interface/Buttons/WHITE8X8"
 shell:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1})
 shell:SetBackdropColor(.056,.061,.071,1)
 shell:SetBackdropBorderColor(.49,.37,.24,1)
 local p=CreateFrame("Frame",nil,shell)
 p:SetSize(710,520)
 p:SetPoint("TOPLEFT",shell,"TOPLEFT",209,-53)
 local function scale()
  d.windowScale=math.max(70,math.min(125,d.windowScale or 100))
  shell:SetScale(math.min(d.windowScale/100,UIParent:GetHeight()/624,UIParent:GetWidth()/948))
  placePanel()
 end
 scale()
 local function rect(parent,x,y,w,h,r,g,b)
  local t=parent:CreateTexture(nil,"BACKGROUND")
  t:SetPoint("TOPLEFT",x,-y)
  t:SetSize(w,h)
  t:SetColorTexture(r,g,b,1)
  return t
 end
 local function label(parent,x,y,s,font)
  local t=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
  t:SetPoint("TOPLEFT",x,-y)
  local small=font and font:find("Small")
  R.uiText(t,small and 12 or 13,false,font and font:find("Disable"))
  t:SetText(s)
  return t
 end
 local function button(x,y,w,s,fn,parent)
  local b=CreateFrame("Button",nil,parent or p)
  b:SetSize(w,25)
  b:SetPoint("TOPLEFT",x,-y)
  rect(b,0,0,w,25,.25,.23,.21)
  b.fill=rect(b,1,1,w-2,23,.135,.142,.159)
  b:SetHighlightTexture(white)
  b:GetHighlightTexture():SetVertexColor(.93,.67,.39,.2)
  b:SetNormalFontObject(GameFontHighlightSmall)
  local caption=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
  caption:SetPoint("CENTER")
  caption:SetWidth(w-3)
  caption:SetWordWrap(false)
  b:SetFontString(caption)
  b:SetText(s)
  R.uiText(caption,12)
  b:SetScript("OnClick",fn)
  return b
 end
 local function input(x,y,w,parent)
  local e=CreateFrame("EditBox",nil,parent or p,"InputBoxTemplate")
  e:SetSize(w,24)
  e:SetPoint("TOPLEFT",x,-y)
  e:SetAutoFocus(false)
  R.uiText(e,13)
  e:SetScript("OnEscapePressed",e.ClearFocus)
  return e
 end
 rect(p,0,44,710,421,.073,.079,.089)
 rect(p,0,44,710,1,.24,.21,.18)
 rect(p,0,465,710,1,.24,.21,.18)
 rect(p,318,57,1,398,.20,.20,.21)
 label(p,18,54,"|cff57dbcb"..L("APARIENCIA Y DISTRIBUCIÓN").."|r")
 local search,only
 button(567,46,125,L("Leer objetivo"),function() R.discover() only=false search:SetText("") update(true) end)
 label(p,339,54,"|cff57dbcb"..L("DEBUFFS DEL OBJETIVO").."|r")

 local controls={}
 local function bind(fn) controls[#controls+1]=fn end
 local function number(y,key,name,lo,hi)
  rect(p,10,y,297,25,.098,.103,.116)
  local l=label(p,18,y+6,"")
  local v=label(p,234,y+6,"")
  R.uiText(v,13,true)
  local function delta(x) d[key]=math.min(hi,math.max(lo,d[key]+x)) update() end
  button(195,y,26,"−",function() delta(-1) end)
  button(272,y,26,"+",function() delta(1) end)
  bind(function() l:SetText(type(name)=="function" and name() or name) v:SetText(d[key]) end)
 end
 local function check(x,y,key,s)
  label(p,x+35,y+6,s,"GameFontHighlightSmall")
  local sw=R.switch(p,x,y+4,function() return d[key] end,function() d[key]=not d[key] update() end)
  bind(function() sw:draw() end)
 end
 local shape=button(18,81,138,"",function() d.shape=d.shape%3+1 update() end)
 local dir=button(161,81,137,"",function() d.vertical=not d.vertical update() end)
 bind(function()
  shape:SetText(({L("Cuadrado"),L("Rectangular"),L("Circular")})[d.shape])
  dir:SetText(d.vertical and L("Por columnas") or L("Por filas"))
 end)
 number(116,"size",L("Tamaño del icono"),16,80)
 number(147,"wrap",function() return d.vertical and L("Filas por columna") or L("Columnas por fila") end,1,40)
 number(178,"gx",L("Espacio horizontal"),0,40)
 number(209,"gy",L("Espacio vertical"),0,40)
 number(240,"dim",L("Brillo ausentes (%)"),0,100)
 number(271,"font",L("Tamaño del tiempo"),8,32)
 number(302,"warn",L("Aviso rojo (seg.)"),0,30)
 check(15,338,"timer",L("Tiempo restante"))
 check(164,338,"stacks",L("Cargas"))
 check(15,367,"border",L("Borde negro"))
 check(164,367,"gray",L("Sin color"))
 check(15,396,"missing",L("Ver ausentes"))
 check(164,396,"all",L("Todos los activos"))
 previewButton=button(18,436,78,L("Probar"),function() R.preview(not R.edit) end)
 button(101,436,78,L("Mover"),function() R.moveWithGrid("RUITarget",1) end)
 button(184,436,114,L("Recentrar barra"),function()
  local f=_G.RUITarget or R.bar
  R.setBarOrigin("RUITarget",f,-f:GetWidth()*f:GetScale()/2,-225)
  R.position() R.apply()
 end)
 search=input(345,81,242)
 only=false
 local filter=button(597,81,95,L("Todos"),function() only=not only update(true) end)
 local hint=label(p,340,111,L("Nombre, clase o ID"),"GameFontDisableSmall")
 local rows,items={},{}
 local offset=0
 local list=CreateFrame("Frame",nil,p)
 list:SetSize(353,270)
 list:SetPoint("TOPLEFT",339,-131)
 local function render()
  offset=math.max(0,math.min(offset,#items-10))
  for i,b in ipairs(rows) do
   local a=items[offset+i]
   b.item=a
   b:SetShown(a~=nil)
   if a then
    b.icon:SetTexture(a.icon)
    b.name:SetText(a.name)
    b.group:SetText(displayGroup(a.group))
    b.mark:draw()
    b.icon:SetDesaturated(not d.selected[a.id])
   end
  end
  hint:SetText((L("Arrastra para ordenar  •  %d–%d de %d")):format(#items>0 and offset+1 or 0,math.min(offset+10,#items),#items))
 end
 for i=1,10 do
  local b=CreateFrame("Button",nil,list)
  rows[i]=b
  b:SetSize(353,26)
  b:SetPoint("TOPLEFT",0,-(i-1)*27)
  local tone=i%2==0 and .095 or .118
  rect(b,0,0,353,26,tone,tone+.006,tone+.015)
  b.icon=b:CreateTexture(nil,"ARTWORK")
  b.icon:SetSize(22,22)
  b.icon:SetPoint("LEFT",2,0)
  b.name=label(b,30,7,"","GameFontHighlightSmall")
  b.name:SetWidth(182)
  b.name:SetWordWrap(false)
  b.name:SetJustifyH("LEFT")
  b.group=label(b,215,7,"","GameFontDisableSmall")
  b.group:SetWidth(97) b.group:SetWordWrap(false)
  b.mark=R.switch(b,316,5,function() return b.item and d.selected[b.item.id] end)
  b:SetHighlightTexture(white)
  b:GetHighlightTexture():SetVertexColor(.2,.8,.7,.15)
  b:SetScript("OnClick",function()
   if not b.item then return end
   local id=b.item.id
   d.selected[id]=not d.selected[id] or nil
   d.all=false update()
  end)
  b:SetScript("OnEnter",function(self)
   if not self.item then return end
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
   GameTooltip:SetText(self.item.name)
   GameTooltip:AddLine("ID "..self.item.id)
   GameTooltip:Show()
  end)
  b:SetScript("OnLeave",function() GameTooltip:Hide() end)
 end
 R.dragRows(rows,function(b) return b.item and b.item.id end,function(a,b)
  if R.reorderAura(1,a,b) then update() end
 end)
 local function scroll(n) offset=offset+n render() end
 list:EnableMouseWheel(true)
 list:SetScript("OnMouseWheel",function(_,n) scroll(-3*n) end)
 for _,b in ipairs(rows) do b:EnableMouseWheel(true) b:SetScript("OnMouseWheel",function(_,n) scroll(-3*n) end) end
 button(339,406,34,"<",function() scroll(-10) end)
 button(377,406,34,">",function() scroll(10) end)
 button(417,406,88,L("Marcar lista"),function() for _,a in ipairs(items) do d.selected[a.id]=true end d.all=false update() end)
 button(511,406,80,L("Ninguno"),function() d.selected={} d.all=false update() end)
 button(597,406,95,L("Raid inicial"),function()
  d.selected={} d.all=false
  for _,id in ipairs(R.defaults) do d.selected[id]=true end
  only=false search:SetText("") update(true)
 end)
 local idbox=input(345,438,100)
 idbox:SetNumeric(true)
 idbox:SetMaxLetters(8)
 local function add()
  local id=tonumber(idbox:GetText())
  local exists=R.index[id]
  if not id or not R.add(id,"Personalizado") then print("Raspu • "..LL("ID de hechizo no encontrado.")) return end
  if not exists then table.insert(d.extra,id) end
  d.selected[id]=true d.all=false only=false
  search:SetText(tostring(id)) idbox:SetText("") idbox:ClearFocus() update(true)
 end
 idbox:SetScript("OnEnterPressed",add)
 button(455,437,120,L("Añadir por ID"),add)
 local total=label(p,585,444,"","GameFontHighlightSmall")
 button(554,477,138,L("Restaurar orden"),function() R.restoreOrder(1) update() end)
 local note=label(p,18,482,"","GameFontHighlightSmall")
 note:SetWidth(520) note:SetWordWrap(true)
 update=function(reset)
  if reset then offset=0 end
  local q=strlower(search:GetText())
  items={}
  local n=0
  for _,a in ipairs(R.catalog) do
   if d.selected[a.id] then n=n+1 end
   local s=strlower(a.name.." "..displayGroup(a.group).." "..a.id.." "..a.alias)
   if (not only or d.selected[a.id]) and s:find(q,1,true) then items[#items+1]=a end
  end
  filter:SetText(only and L("Elegidos") or L("Todos"))
  total:SetText(L("Elegidos").." ("..n..")")
  note:SetText(R.locked() and LL("Ajustes pendientes hasta que WoW permita cambiar las auras.") or d.all and LL("Todos los activos ignora la selección. Marca un hechizo para volver al filtro.") or LL("Arrastra los debuffs para ordenar. El arrastre activa posiciones fijas."))
  for _,fn in ipairs(controls) do fn() end
  render()
  R.change()
 end
 local openMarks,marksPage=R.markerPanel(p,button,rect,label)
 local openFonts,fontsPage=R.fontPanel(p,button,input,rect,label,update)
 local function heading(x,y,text,size)
  local t=label(shell,x,y,text,"GameFontHighlightLarge")
  R.uiText(t,size,true)
  return t
 end
 rect(shell,1,1,197,604,.082,.086,.096)
 rect(shell,198,1,1,604,.31,.26,.21)
 rect(shell,199,1,730,92,.091,.099,.111)
 rect(shell,199,93,730,1,.42,.33,.23)
 rect(shell,199,93,121,2,.29,.76,.71)
 rect(shell,1,93,197,1,.31,.26,.21)
 rect(shell,1,561,928,1,.31,.26,.21)
 local badge=heading(18,19,"R",36)
 badge:SetTextColor(.91,.73,.47)
 rect(shell,58,25,1,43,.48,.37,.25)
 heading(74,22,"RASPU",21):SetTextColor(.96,.75,.53)
 label(shell,74,53,LL("RAID DEBUFFS"),"GameFontHighlightSmall")
 label(shell,18,121,"|cffe9bb8a"..L("CONFIGURACIÓN").."|r","GameFontHighlightSmall")
 local title=heading(226,17,"",23)
 local sub=label(shell,229,57,"","GameFontDisable")
 local openMine,mine=R.personalPanel(p,button,rect,label,input)
 local tabs={L("Debuffs"),L("Personales"),L("Marcas"),L("Tipografía")}
 local titles={L("Debuffs del objetivo"),L("Debuffs personales"),L("Barra de marcas"),L("Tipografía")}
 local descriptions={L("Elige, ordena y configura los efectos del objetivo."),L("Ordena y configura los efectos de tu clase."),L("Organiza las marcas de unidad, las flotantes y el pull."),L("Fuente global y estilo del tiempo restante y las cargas.")}
 local nav={}
 local function selectPage(i)
  search:ClearFocus()
  idbox:ClearFocus()
  mine:Hide()
  if i==2 then openMine() end
  fontsPage:Hide()
  marksPage:Hide()
  if i==3 then openMarks() elseif i==4 then openFonts() end
  title:SetText(titles[i])
  sub:SetText(descriptions[i])
  for j,row in ipairs(nav) do
   row.fill:SetColorTexture(i==j and .31 or .135,i==j and .23 or .142,i==j and .16 or .159,1)
  end
 end
 for i,name in ipairs(tabs) do
  local b=button(17,137+(i-1)*32,164,name,function() selectPage(i) end,shell)
  nav[i]=b
 end
 R.openOptions=function(i)
  shell:Show() update() selectPage(i or 1)
 end
 R.refreshOptions=function() if shell:IsShown() then update() if mine:IsShown() and R.refreshPersonalOptions then R.refreshPersonalOptions() end end end
 rect(shell,16,309,164,1,.25,.24,.23)
 label(shell,18,331,"|cffe9bb8a"..L("VENTANA").."|r","GameFontHighlightSmall")
 label(shell,18,360,L("Escala"))
 local percent=label(shell,134,361,"","GameFontHighlightSmall")
 R.uiText(percent,12,true)
 local function adjust(delta)
  d.windowScale=d.windowScale+delta
  scale()
  percent:SetText(d.windowScale.."%")
 end
 percent:SetText(d.windowScale.."%")
 button(18,385,75,"−",function() adjust(-5) end,shell)
 button(102,385,75,"+",function() adjust(5) end,shell)
 button(18,418,159,L("Centrar ventana"),function() R.toggle("centrar") end,shell)
 button(18,462,159,"<  "..L("Panel principal"),function() Suite.home() end,shell)
 label(shell,18,579,"|cffe9bb8aRASPU|r    "..((C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata)(packageName,"Version") or ""),"GameFontHighlightSmall")
 label(shell,225,578,L("Los cambios se guardan automáticamente."),"GameFontDisableSmall")
 button(787,571,121,L("Cerrar"),function() shell:Hide() end,shell)
 button(877,18,32,"X",function() shell:Hide() end,shell)
 local grip=CreateFrame("Frame","RaspuRaidDebuffsWindowGrip",shell)
 grip:SetFrameLevel(shell:GetFrameLevel()+35)
 grip:SetPoint("TOPLEFT",shell,"TOPLEFT",2,-2)
 grip:SetSize(850,89)
 draggable(grip)
 local hint=label(grip,746,32,LL("MOVER"),"GameFontHighlightSmall")
 hint:SetTextColor(.66,.65,.63)
 for i=0,2 do rect(grip,802,32+i*4,17,2,.73,.56,.39) end
 local glow=rect(grip,0,0,860,89,.87,.69,.48)
 glow:SetAlpha(0)
 grip:SetScript("OnEnter",function() glow:SetAlpha(.06) end)
 grip:SetScript("OnLeave",function() glow:SetAlpha(0) end)
 shell:SetScript("OnHide",function()
  finishMove()
  selectPage(1)
  R.preview(false)
 end)
 search:SetScript("OnTextChanged",function() update(true) end)
 search:SetScript("OnEnterPressed",search.ClearFocus)
 update(true)
 selectPage(1)
 shell:Show()
end
function R.openOptions(i)
 if not panel then build() end
 R.openOptions(i)
end
function R.toggle(msg)
 if type(msg)=="string" and msg:lower():match("^%s*centrar%s*$") then
  finishMove()
  R.db.panelX,R.db.panelY=0,0
  if not panel then build() else placePanel() panel:Show() end
  return
 end
 if not panel then build() elseif panel:IsShown() then panel:Hide() else panel:Show() update() end
end
Suite.openDebuffs=function() R.toggle() end

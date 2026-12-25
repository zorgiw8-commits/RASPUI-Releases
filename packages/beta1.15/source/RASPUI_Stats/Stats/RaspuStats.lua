local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Stats") then return end
local packageName = ...
local Suite = _G.RASPUIShared
if Suite.legacy.Stats then return end
local function norm(s)
 return tostring(s or ""):lower():gsub("[ÁáÉéÍíÓóÚúÜüÑñ]+",function(x)
  for a,b in pairs({["á"]="a",["é"]="e",["í"]="i",["ó"]="o",["ú"]="u",["ü"]="u",["ñ"]="n",["Á"]="a",["É"]="e",["Í"]="i",["Ó"]="o",["Ú"]="u",["Ü"]="u",["Ñ"]="n"}) do x=x:gsub(a,b) end
  return x
 end)
end
local all,hits,rows,offset,hideZero={},{},{},0,false
local f=CreateFrame("Frame","RaspuStatsWindow",UIParent)
f:SetSize(610,490)
f:SetPoint("CENTER")
f:SetFrameStrata("DIALOG")
f:SetClampedToScreen(true)
f:EnableMouse(true)
f:EnableMouseWheel(true)
f:SetMovable(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart",f.StartMoving)
f:SetScript("OnDragStop",f.StopMovingOrSizing)
f:Hide()
table.insert(UISpecialFrames,"RaspuStatsWindow")
local function bg(p,r,g,b,a)
 local t=p:CreateTexture(nil,"BACKGROUND")
 t:SetAllPoints()
 t:SetColorTexture(r,g,b,a)
end
bg(f,.056,.061,.071,1)
local rim=f:CreateTexture(nil,"BORDER")
rim:SetPoint("TOPLEFT") rim:SetSize(610,2) rim:SetColorTexture(.49,.37,.24,1)
local function label(p,x,y,w,font)
 local t=p:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
 t:SetPoint("TOPLEFT",x,y)
 t:SetFont(Suite.font,font=="GameFontNormalLarge" and 18 or font=="GameFontDisableSmall" and 11 or 13,"")
 t:SetWidth(w)
 t:SetJustifyH("LEFT")
 t:SetWordWrap(false)
 return t
end
label(f,18,-15,400,"GameFontNormalLarge"):SetText("|cff55dccaRASPUI|r    ·    "..LL("Estadísticas"))
local function button(p,x,y,w,s)
 local b=CreateFrame("Button",nil,p,"BackdropTemplate")
 b:SetBackdrop({bgFile=Suite.white,edgeFile=Suite.white,edgeSize=1})
 b:SetBackdropColor(.135,.142,.159,1) b:SetBackdropBorderColor(.36,.29,.21,1)
 b:SetHighlightTexture(Suite.white) b:GetHighlightTexture():SetVertexColor(.93,.67,.39,.2)
 b:SetNormalFontObject(GameFontHighlightSmall)
 local t=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
 t:SetFont(Suite.font,12,"") t:SetPoint("CENTER") b:SetFontString(t)
 b:SetSize(w,24)
 b:SetPoint("TOPLEFT",x,y)
 b:SetText(s)
 return b
end
button(f,424,-10,132,"<  "..LL("Panel principal")):SetScript("OnClick",function() Suite.home() end)
button(f,566,-10,32,"X"):SetScript("OnClick",function() f:Hide() end)
label(f,17,-54,55,"GameFontNormal"):SetText(LL("Buscar"))
local box=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
box:SetSize(216,26)
box:SetPoint("TOPLEFT",77,-47)
box:SetAutoFocus(false)
box:SetMaxLetters(90)
box:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
box:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
local clear=button(f,302,-48,68,LL("Borrar"))
local zero=button(f,374,-48,113,LL("Ocultar ceros"))
local refresh=button(f,491,-48,105,LL("Actualizar"))
local status=label(f,18,-82,580,"GameFontNormalSmall")
local page=label(f,18,-461,422,"GameFontHighlightSmall")
local prev=button(f,447,-454,70,LL("Anterior"))
local nextBtn=button(f,520,-454,77,LL("Siguiente"))
for i=1,10 do
 local r=CreateFrame("Frame",nil,f)
 rows[i]=r
 r:SetPoint("TOPLEFT",12,-103-(i-1)*34)
 r:SetSize(586,33)
 bg(r,.21,.23,.26,i%2==1 and .32 or .16)
 r.name=label(r,7,-3,385)
 r.cat=label(r,7,-18,385,"GameFontDisableSmall")
 r.val=label(r,395,-10,182,"GameFontNormal")
 r.val:SetJustifyH("RIGHT")
 r:EnableMouse(true)
 r:SetScript("OnEnter",function(self)
  GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
  GameTooltip:SetText(self.data.name)
  GameTooltip:AddLine(self.data.cat, .6,.8,.9,true)
  GameTooltip:AddLine(self.data.value,1,1,1,true)
  GameTooltip:Show()
 end)
 r:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
local function draw(delta)
 offset=math.max(0,math.min(offset+delta,math.max(0,#hits-10)))
 for i,r in ipairs(rows) do
  local d=hits[i+offset]
  r.data=d
  if d then
   r.name:SetText(d.name)
   r.cat:SetText(d.cat)
   r.val:SetText(d.value)
   r:Show()
  else r:Hide() end
 end
 prev:SetEnabled(offset>0)
 nextBtn:SetEnabled(offset+10<#hits)
 status:SetText(#all==0 and LL("Abre Statistics con C y pulsa Actualizar. Clic derecho en Actualizar para diagnosticar.") or
 (#hits==0 and LL("Sin coincidencias. Prueba otro término o revisa el filtro.") or
 string.format(LL("%d–%d de %d resultados   ·   %d estadísticas"),offset+1,math.min(offset+10,#hits),#hits,#all)))
 page:SetText(LL("Busca por nombre o categoría   ·   Desplázate con la rueda"))
end
local function filter()
 hits={}
 local q=norm(box:GetText())
 for _,d in ipairs(all) do
  local ok=not hideZero or not (d.value=="0" or d.value=="--" or d.value=="-" or d.value=="")
  for word in q:gmatch("%S+") do
   if not d.key:find(word,1,true) then ok=false break end
  end
  if ok then hits[#hits+1]=d end
 end
 offset=0
 draw(0)
end
local err
local function scan()
 local seen={}
 local cats=GetStatisticsCategoryList()
 for _,cat in ipairs(cats) do
  local title,parent=GetCategoryInfo(cat)
  title=title or tostring(cat)
  if parent and parent>0 then title=(GetCategoryInfo(parent) or "").." / "..title end
  local count=GetCategoryNumAchievements(cat)
  for i=1,count or 0 do
   local id,name=GetAchievementInfo(cat,i)
   if id and name and not seen[id] then
    local v=GetStatistic(id)
    all[#all+1]={name=name,cat=title,value=tostring(v or "--"),key=norm(title.." "..name)}
    seen[id]=true
   end
  end
 end
end
local function reload()
 all={}
 local ok,msg=pcall(scan)
 err=msg
 filter()
 if not ok and #all>0 then status:SetText(LL("Lectura parcial").." · "..#hits.." "..LL("resultados · Clic derecho en Actualizar: diagnóstico")) end
end
box:SetScript("OnTextChanged",filter)
clear:SetScript("OnClick",function() box:SetText("") box:SetFocus() end)
zero:SetScript("OnClick",function(self)
 hideZero=not hideZero
 self:SetText(hideZero and LL("Mostrar ceros") or LL("Ocultar ceros"))
 filter()
end)
prev:SetScript("OnClick",function() draw(-10) end)
nextBtn:SetScript("OnClick",function() draw(10) end)
f:SetScript("OnMouseWheel",function(_,d) draw(-3*d) end)
local function open(q)
 if q=="diag" then
  reload()
  print("RaspuStats",select(4,GetBuildInfo()),#all,err or "OK")
  for k,v in pairs(_G) do
   if type(k)=="string" and k:lower():find("statistic") and (type(v)=="function" or type(v)=="table") then print(k,type(v)) end
  end
  return
 end
 hideZero=false
 zero:SetText(LL("Ocultar ceros"))
 f:Show()
 box:SetText(q or "")
 reload()
 box:SetFocus()
 box:HighlightText()
end
-- Keep the existing diagnostic without requiring a chat command.
refresh:RegisterForClicks("LeftButtonUp","RightButtonUp")
refresh:SetScript("OnClick",function(_,key) if key=="RightButton" then open("diag") else reload() end end)
Suite.openStats=open
local function attach()
 if not CharacterFrame then return end
 local b=button(CharacterFrame,0,0,110,"RaspuStats")
 b:ClearAllPoints()
 b:SetPoint("BOTTOMLEFT",CharacterFrame,"TOPLEFT",30,2)
 b:SetScript("OnClick",function() open("") end)
 return true
end
if not attach() then
 local listener=CreateFrame("Frame")
 listener:RegisterEvent("ADDON_LOADED")
 listener:SetScript("OnEvent",function(self) if attach() then self:UnregisterAllEvents() end end)
end

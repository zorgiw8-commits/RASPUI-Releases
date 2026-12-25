local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Debuffs") then return end
local packageName = ...
local Suite = _G.RASPUIShared
if Suite.legacy.Debuffs then return end
local addon,R=packageName,Suite.Debuffs
local base="Interface\\AddOns\\".."RASPUI".."\\Fonts\\"
local names,paths={},{}
local flags={"","OUTLINE","THICKOUTLINE"}
local colors={{1,1,1},{1,.83,.3},{.35,.92,.84},{.45,.8,1},{1,.5,.18},{.7,1,.45}}
local positions={"CENTER","BOTTOMRIGHT","TOPRIGHT","BOTTOMLEFT","TOPLEFT","BOTTOM","TOP"}
local labels={LL("Centro"),LL("Abajo derecha"),LL("Arriba derecha"),LL("Abajo izquierda"),LL("Arriba izquierda"),LL("Abajo"),LL("Arriba")}
function R.fontList()
 names,paths={},{}
 local function add(name,path)
  if type(path)=="string" and path~="" and not paths[name] then
   paths[name]=path
   names[#names+1]=name
  end
 end
 add("Oswald",base.."Oswald_400Regular.ttf")
 add("Oswald Bold",base.."Oswald_700Bold.ttf")
 add("WoW",STANDARD_TEXT_FONT)
 add("Friz Quadrata","Fonts\\FRIZQT__.TTF")
 add("Arial Narrow","Fonts\\ARIALN.TTF")
 add("Morpheus","Fonts\\MORPHEUS.TTF")
 add("Skurri","Fonts\\SKURRI.TTF")
 local lib=LibStub and LibStub("LibSharedMedia-3.0",true)
 if lib then
  for _,name in ipairs(lib:List("font")) do
   local path=lib:Fetch("font",name,true)
   if paths[name] and paths[name]~=path then name=name.." (SharedMedia)" end
   add(name,path)
  end
 end
 return names
end
local function tryFont(t,path,size,edge)
 if not path or path=="" then return false end
 local ok,result=pcall(t.SetFont,t,path,size,edge)
 if not ok or result==false then return false end
 local face=t:GetFont()
 return face~=nil and face~=""
end
local function font(t,name,size,outline)
 local edge=flags[outline] or "OUTLINE"
 if Suite.nativeFont and (name=="Oswald" or name=="Oswald Bold") and tryFont(t,Suite.nativeFont,size,edge) then return end
 if tryFont(t,paths[name] or paths.Oswald,size,edge) then return end
 if tryFont(t,STANDARD_TEXT_FONT,size,edge) then return end
 t:SetFontObject(GameFontHighlight)
end
-- Keep UI styles local to our widgets. Never change shared Blizzard font objects.
local widgets={}
function R.setGlobalFont(t,size,outline)
 font(t,R.db.uiFace or "Oswald",size,outline)
end
local function applyUI(t,style)
 local face=R.db.uiFace or "Oswald"
 if not paths[face] then face="Oswald" end
 if style.bold and face=="Oswald" then face="Oswald Bold" end
 font(t,face,style.size,1)
 if style.muted then t:SetTextColor(.71,.74,.77) end
end
function R.uiText(t,size,bold,muted)
 if not t then return end
 widgets[t]={size=size,bold=bold,muted=muted}
 applyUI(t,widgets[t])
end
function R.refreshUIFonts()
 for t,style in pairs(widgets) do applyUI(t,style) end
end
function R.ink(k)
 local c=colors[R.db[k..LL("Color")]]
 return c[1],c[2],c[3]
end
function R.letter(t,k,w,h)
 local d=R.db
 local point=positions[d[k.."Pos"]]
 local x=point:find("LEFT") and 2 or point:find("RIGHT") and -2 or 0
 local y=point:find("TOP") and -1 or point:find("BOTTOM") and 1 or 0
 t:ClearAllPoints()
 t:SetPoint(point,x,y)
 local size=k=="time" and d.font or d.stackSize
 R.setGlobalFont(t,math.min(size,math.floor(h*.8)),d[k.."Edge"])
 t:SetTextColor(R.ink(k))
 t:SetShadowColor(0,0,0,1)
 local a=d[k.."Shadow"] and 1 or 0
 t:SetShadowOffset(a,-a)
 t:SetJustifyH(x==2 and "LEFT" or x==-2 and "RIGHT" or "CENTER")
 t:SetWidth(0)
 t:SetWordWrap(false)
end
function R.fontPanel(p,make,input,rect,label,update)
 local d=R.db
 local f=CreateFrame("Frame",nil,p)
 f:Hide()
 f:SetAllPoints()
 f:SetFrameLevel(p:GetFrameLevel()+20)
 f:EnableMouse(true)
 rect(f,0,0,710,520,.056,.061,.071)
 rect(f,0,44,710,421,.073,.079,.089)
 rect(f,0,44,710,1,.24,.21,.18)
 local function button(x,y,w,s,fn) return make(x,y,w,s,fn,f) end
 local k,offset="time",0
 local draw
 local left=button(18,57,125,"",function() k="time" offset=0 draw() end)
 local right=button(149,57,82,"",function() k="stack" offset=0 draw() end)
 local general=button(237,57,99,"",function() k="ui" offset=0 draw() end)
 label(f,20,100,LL("Buscar fuente"),"GameFontHighlightSmall")
 local q=input(120,94,216,f)
 local rows,items={},{}
 local function pick(name)
  if not name or not paths[name] then return end
  d.uiFace=name
  R.refreshUIFonts()
  update()
  R.layoutMarkers()
  draw()
 end
 for i=1,10 do
  local b=button(18,129+(i-1)*31,318,"",function(self) pick(self.face) end)
  b.title=label(b,8,6,"","GameFontHighlightSmall")
  b.title:SetWidth(217)
  b.title:SetWordWrap(false)
  b.title:SetJustifyH("LEFT")
  b.sample=label(b,232,3,"12s  5","GameFontHighlight")
  widgets[b.sample]=nil
  rows[i]=b
 end
 local count=label(f,110,458,"","GameFontHighlightSmall")
 local function shift(n) offset=offset+n draw() end
 button(18,451,58,"<",function() shift(-10) end)
 button(278,451,58,">",function() shift(10) end)
 f:EnableMouseWheel(true)
 f:SetScript("OnMouseWheel",function(_,n) shift(-3*n) end)
 local face=label(f,365,61,"","GameFontNormal")
 face:SetWidth(321)
 face:SetWordWrap(false)
 face:SetJustifyH("LEFT")
 local sample=CreateFrame("Frame",nil,f)
 sample:SetPoint("TOPLEFT",365,-97)
 sample:SetSize(322,92)
 rect(sample,0,0,322,92,.08,.105,.13)
 local box=CreateFrame("Frame",nil,sample)
 box:SetPoint("CENTER")
 local tile=box:CreateTexture(nil,"BACKGROUND")
 tile:SetAllPoints()
 local time=box:CreateFontString(nil,"OVERLAY","GameFontHighlight")
 local stack=box:CreateFontString(nil,"OVERLAY","GameFontHighlight")

 local controls=CreateFrame("Frame",nil,f)
 controls:SetAllPoints()
 local function controlButton(x,y,w,title,fn) return make(x,y,w,title,fn,controls) end
 local uiExample=label(sample,19,17,LL("Raid Debuffs"))
 R.uiText(uiExample,21,true)
 local uiLine=label(sample,19,55,LL("Configuración    •    1234567890"))
 local uiHelp=label(f,366,220,LL("Fuente global: menús, debuffs y marcas."))
 local uiNote=label(f,366,249,LL("Tiempo y cargas conservan tamaño y estilo propios."),"GameFontDisableSmall")
 local reset=button(366,299,205,LL("Restaurar Oswald"),function() pick("Oswald") end)
 local function change(s,v)
  d[s]=v
  update()
  draw()
 end
 local function step(delta)
  local key=k=="time" and "font" or "stackSize"
  change(key,math.max(8,math.min(32,d[key]+delta)))
 end
 local size=label(controls,366,218,"")
 controlButton(575,211,52,"−",function() step(-1) end)
 controlButton(635,211,52,"+",function() step(1) end)
 local fields={}
 local function option(y,s,txt,choices)
  label(controls,366,y+6,txt)
  fields[s]={choices,controlButton(489,y,198,"",function()
   local id=k..s
   change(id,d[id]%#choices+1)
  end)}
 end
 option(252,"Edge",LL("Contorno"),{LL("Ninguno"),LL("Fino"),LL("Grueso")})
 option(293,"Pos",LL("Posición"),labels)
 option(334,"Color",LL("Color"),{LL("Blanco"),LL("Dorado"),LL("Turquesa"),LL("Azul"),LL("Naranja"),LL("Verde")})
 label(controls,366,381,LL("Sombra"))
 local shadow=R.switch(controls,650,378,function() return d[k.."Shadow"] end,function() change(k.."Shadow",not d[k.."Shadow"]) end)
 label(f,366,428,LL("Los cambios se guardan automáticamente."),"GameFontHighlightSmall")
 local status=label(f,366,452,"","GameFontHighlightSmall")
 draw=function()
  local ui=k=="ui"
  general:SetText(ui and "|cff57dbcb"..LL("Global").."|r" or LL("Global"))
  controls:SetShown(not ui)
  box:SetShown(not ui)
  uiExample:SetShown(ui)
  uiLine:SetShown(ui)
  uiHelp:SetShown(ui)
  uiNote:SetShown(ui)
  reset:SetShown(ui)
  local name=d.uiFace
  left:SetText(k=="time" and "|cff57dbcb"..LL("Tiempo restante").."|r" or LL("Tiempo restante"))
  right:SetText(k=="stack" and "|cff57dbcb"..LL("Cargas").."|r" or LL("Cargas"))
  face:SetText(paths[name] and name or LL("Oswald (fuente elegida no disponible)"))
  status:SetText(R.locked() and LL("Se aplicarán al terminar las restricciones.") or LL("Usa la rueda para recorrer las fuentes."))
  if not ui then
  size:SetText(LL("Tamaño").."    "..(k=="time" and d.font or d.stackSize).." px")
  for key,field in pairs(fields) do field[2]:SetText(field[1][d[k..key]]) end
  shadow:draw()
  local w,h=d.size,d.shape==2 and math.floor(d.size*.74) or d.size
  box:SetSize(w,h)
  tile:SetTexture(R.catalog[1] and R.catalog[1].icon or 134400)
  R.letter(time,"time",w,h)
  R.letter(stack,"stack",w,h)
  time:SetText("18")
  stack:SetText("5")
  end
  items={}
  local query=strlower(q:GetText())
  for _,v in ipairs(names) do if strlower(v):find(query,1,true) then items[#items+1]=v end end
  offset=math.max(0,math.min(#items-10,offset))
  count:SetText((#items>0 and offset+1 or 0).."–"..math.min(offset+10,#items).." de "..#items)
  for i,b in ipairs(rows) do
   local v=items[offset+i]
   b:SetShown(v~=nil)
   if v then
    b.face=v
    b.title:SetText(v==name and "|cff57dbcb"..v.."|r" or v)
    font(b.sample,v,15,2)
   end
  end
 end
 q:SetScript("OnTextChanged",function() offset=0 draw() end)
 q:SetScript("OnEnterPressed",q.ClearFocus)
 f:SetScript("OnHide",function() q:ClearFocus() end)
 f:Hide()
 return function()
  R.fontList()
  R.refreshUIFonts()
  update()
  R.layoutMarkers()
  k="ui"
  q:SetText("")
  offset=0
  draw()
  f:Show()
 end,f
end

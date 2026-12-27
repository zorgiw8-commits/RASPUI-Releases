local _,ns=...
local routes=ns.routes
local db,r,idx,x,y,selected
local f=CreateFrame("Frame","RUIMiningRoutes",UIParent)
f:SetSize(302,150)
f:SetPoint("CENTER",0,160)
f:SetFrameStrata("DIALOG")
f:SetMovable(true)
f:EnableMouse(true)
f:SetClampedToScreen(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart",f.StartMoving)
f:SetScript("OnDragStop",f.StopMovingOrSizing)
f:Hide()
local function bg(frame)
 local t=frame:CreateTexture(nil,"BACKGROUND")
 t:SetAllPoints()
 t:SetColorTexture(.025,.045,.064,.96)
end
bg(f)
local function label(a,b,font)
 local t=f:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
 t:SetPoint("TOPLEFT",a,-b)
 return t
end
local heading=label(12,10,"GameFontNormal")
local status=label(68,39)
local target=label(68,59)
local timer=label(12,89,"GameFontHighlightSmall")
local arrow=f:CreateTexture(nil,"ARTWORK")
arrow:SetSize(42,42)
arrow:SetPoint("TOPLEFT",13,-34)
arrow:SetTexture("Interface\\Minimap\\MinimapArrow")
local function button(parent,title,a,b,w,fn)
 local t=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
 t:SetSize(w,23)
 t:SetPoint("TOPLEFT",a,-b)
 t:SetText(title)
 t:SetScript("OnClick",fn)
 return t
end
local menu=CreateFrame("Frame",nil,f)
menu:SetPoint("TOPLEFT",f,"TOPLEFT",0,-148)
menu:SetSize(302,287)
bg(menu)
local function setIndex(i)
 idx=(i-1)%#r.path+1
 db.step=idx
end
local function choose(i,step)
 db.route=i
 r=routes[i]
 x,y,selected=nil,nil,nil
 setIndex(step or 1)
 heading:SetText(r.name)
 menu:Hide()
 f:SetHeight(150)
end
local function toggle()
 if menu:IsShown() then menu:Hide() else menu:Show() end
 f:SetHeight(menu:IsShown() and 435 or 150)
end
for i,v in ipairs(routes) do
 local n=i
 button(menu,("%02d   %s"):format(n,v.name),8,3+25*(i-1),286,function() choose(n) end)
end
local function distance(p)
 return ((p[1]-x)^2+((p[2]-y)*2/3)^2)^.5
end
local function closest(list)
 local best,d=nil,math.huge
 for i,p in ipairs(list) do
  local h=distance(p)
  if h<d then best,d=i,h end
 end
 return best,d
end
button(f,"X",270,5,24,function() f:Hide();db.hidden=true end)
button(f,"Rutas",8,116,54,toggle)
button(f,"<",64,116,26,function() setIndex(idx-1) end)
button(f,">",92,116,26,function() setIndex(idx+1) end)
button(f,"Cerca",120,116,54,function() if x then setIndex(closest(r.path)) end end)
local mined=button(f,"Minada",176,116,63,function()
 if selected and r.delay>0 then db.ends[selected]=GetServerTime()+r.delay end
end)
local function matches(id)
 for _,m in ipairs(r.maps) do if id==m then return true end end
end
button(f,"Mapa",241,116,53,function()
 local id=C_Map.GetBestMapForUnit("player")
 if not WorldMapFrame:IsShown() then ToggleWorldMap() end
 WorldMapFrame:SetMapID(matches(id) and id or r.maps[1])
end)
local dots,lines={},{}
local oldMap,oldRoute,oldW,oldH,oldStep
local function draw()
 local map=WorldMapFrame
 if not map or not map:IsShown() or not map.ScrollContainer then return end
 local sc=map.ScrollContainer
 local canvas=(sc.GetCanvas and sc:GetCanvas()) or (sc.GetScrollChild and sc:GetScrollChild()) or sc.Child
 if not canvas then return end
 local id=map:GetMapID()
 local w,h=canvas:GetWidth(),canvas:GetHeight()
 if id==oldMap and r==oldRoute and w==oldW and h==oldH and idx==oldStep then return end
 oldMap,oldRoute,oldW,oldH,oldStep=id,r,w,h,idx
 for _,t in ipairs(dots) do t:Hide() end
 for _,t in ipairs(lines) do t:Hide() end
 if not matches(id) then return end
 local function mark(n,p,size,a,b,c)
  local t=dots[n] or canvas:CreateTexture(nil,"OVERLAY")
  dots[n]=t
  t:SetSize(size,size)
  t:ClearAllPoints()
  t:SetPoint("CENTER",canvas,"TOPLEFT",p[1]*w/100,-p[2]*h/100)
  t:SetColorTexture(a,b,c,.92)
  t:Show()
 end
 for i,p in ipairs(r.pins) do mark(i,p,4,1,.72,.24) end
 for i,p in ipairs(r.path) do
  local q=r.path[i%#r.path+1]
  if canvas.CreateLine then
   local l=lines[i] or canvas:CreateLine(nil,"ARTWORK")
   lines[i]=l
   l:SetThickness(1.7)
   l:SetColorTexture(.15,.83,.85,.82)
   l:SetStartPoint("TOPLEFT",canvas,p[1]*w/100,-p[2]*h/100)
   l:SetEndPoint("TOPLEFT",canvas,q[1]*w/100,-q[2]*h/100)
   l:Show()
  end
  mark(#r.pins+i,p,4,.2,.9,.9)
 end
 mark(#r.pins+#r.path+1,r.path[idx],9,1,1,1)
end
f:SetScript("OnHide",function()
 for _,list in ipairs({dots,lines}) do for _,t in ipairs(list) do t:Hide() end end
 oldRoute=nil
end)
local function position()
 local id=C_Map.GetBestMapForUnit("player")
 if not matches(id) then return end
 local v=C_Map.GetPlayerMapPosition(id,"player")
 if not v then return end
 local a,b=v:GetXY()
 if a and b and (a~=0 or b~=0) then return a*100,b*100 end
end
local function update()
 x,y=position()
 selected=nil
 arrow:Hide()
 mined:Disable()
 local p=r.path[idx]
 status:SetText("Fuera de zona o sin posición")
 timer:SetText(("%d ubicaciones posibles"):format(#r.pins))
 if x then
  local scale=r.scale
  if scale==0 and C_Map.GetMapWorldSize then
   local width=C_Map.GetMapWorldSize(C_Map.GetBestMapForUnit("player"))
   if width and width>0 then scale=width/100 end
  end
  if distance(p)<(scale>0 and 10/scale or .18) then
   setIndex(idx+1)
   p=r.path[idx]
  end
  local dx,dy=p[1]-x,(p[2]-y)*2/3
  local facing=GetPlayerFacing()
  if facing then
   arrow:SetRotation(-(math.atan2 or _G.atan2)(dx,-dy)-facing)
   arrow:Show()
  end
  status:SetText(scale>0 and ("Aprox. %.0f yd"):format(distance(p)*scale) or ("Posición %.1f, %.1f"):format(x,y))
  local n,d=closest(r.pins)
  local pin=r.pins[n]
  if r.delay>0 then
   local key=pin[3]
   local left=math.max(0,(db.ends[key] or 0)-GetServerTime())
   if d<=.8 then selected=key;mined:Enable() end
   local msg=left>0 and ("~%d:%02d"):format(math.floor(left/60),left%60) or "sin cuenta activa"
   timer:SetText(("Grupo %s   ·   %s"):format(key,msg))
  else
   timer:SetText(("Veta posible más cercana   %.2f, %.2f"):format(pin[1],pin[2]))
  end
 end
 target:SetText(("%d/%d    %.2f, %.2f"):format(idx,#r.path,p[1],p[2]))
 draw()
end
local elapsed=0
f:SetScript("OnUpdate",function(_,dt)
 elapsed=elapsed+dt
 if elapsed<.2 then return end
 elapsed=0
 local ok,err=pcall(update)
 if not ok then
  x,y,selected=nil,nil,nil
  arrow:Hide()
  mined:Disable()
  status:SetText("Guía en pausa")
  if not ns.error then ns.error=err;print("RaspuMining",err) end
 end
end)
function ns.showRoutes(state)
 state.routes=state.routes or {}
 db=state.routes
 db.ends=db.ends or {}
 choose(routes[db.route] and db.route or 1,db.step)
 f:Show()
 toggle()
end
function ns.hideRoutes()
 f:Hide()
end

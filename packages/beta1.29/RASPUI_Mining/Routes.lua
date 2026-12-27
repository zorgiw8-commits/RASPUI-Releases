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
local status=label(14,39)
local target=label(14,59)
local timer=label(12,89,"GameFontHighlightSmall")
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
local plan,command
local function locationOnly()
 return plan and (plan.id==6 or plan.id==7 or plan.id==11) and not plan.custom
end
local function setIndex(i)
 idx=(i-1)%#r.path+1
 db.step=idx
end
local function choose(i,step)
 db.route=i
 r=routes[i]
 plan=ns.newPlan(i,db.ends)
 if i==2 and ns.syncGorge then ns.syncGorge(db.ends) end
 command=nil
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
local prevButton=button(f,"<",64,116,26,function() command="back" end)
local nextButton=button(f,">",92,116,26,function() command="next" end)
local nearButton=button(f,"Cerca",120,116,54,function()
 if locationOnly() then plan.custom=true;plan.idx=nil;plan.last=nil end
 command="near"
end)
local mined=button(f,"Minada",176,116,63,function()
 if selected and r.delay>0 then ns.mark(plan,selected,GetServerTime(),x,y);if plan.id==2 and ns.trackGorge then ns.trackGorge(x,y,false) end end
end)
local function matches(id)
 for _,m in ipairs(r.maps) do if id==m then return true end end
end
button(f,"Mapa",241,116,53,function()
 local id=C_Map.GetBestMapForUnit("player")
 if not WorldMapFrame:IsShown() then ToggleWorldMap() end
 WorldMapFrame:SetMapID(matches(id) and id or r.maps[1])
end)
function ns.routeLoot()
 if not f:IsShown() or not plan or r.delay<=0 then return end
 local a,b=ns.position(matches)
 if not a then return end
 local candidate,dist=nil,.8
 for _,p in ipairs(r.pins) do
  local h=((p[1]-a)^2+((p[2]-b)*2/3)^2)^.5
  if h<=dist then candidate,dist=p[3],h end
 end
 if not candidate then return end
 if ns.miningLoot(plan.id) then
  ns.mark(plan,candidate,GetServerTime(),a,b)
  if plan.id==2 and ns.trackGorge then ns.trackGorge(a,b,true) end
 end
end
local dots,lines={},{}
local oldMap,oldRoute,oldW,oldH,oldStep,oldMode,oldQueue
local function draw()
 local map=WorldMapFrame
 if not map or not map:IsShown() or not map.ScrollContainer then return end
 local sc=map.ScrollContainer
 local canvas=(sc.GetCanvas and sc:GetCanvas()) or (sc.GetScrollChild and sc:GetScrollChild()) or sc.Child
 if not canvas then return end
 local id=map:GetMapID()
 local w,h=canvas:GetWidth(),canvas:GetHeight()
 if id==oldMap and r==oldRoute and w==oldW and h==oldH and idx==oldStep and oldMode==locationOnly() and oldQueue==plan.queue then return end
 oldMode,oldQueue=locationOnly(),plan.queue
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
 if locationOnly() then return end
 for i,p in ipairs(r.path) do
  local q=r.path[i%#r.path+1]
  if canvas.CreateLine and plan.id>5 then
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
 if plan.id<=5 and canvas.CreateLine and plan.queue then
  for j=2,#plan.queue do
   local a,b=r.path[plan.queue[j-1]],r.path[plan.queue[j]]
   local l=lines[j] or canvas:CreateLine(nil,"ARTWORK")
   lines[j]=l
   l:SetThickness(2)
   l:SetColorTexture(.15,.83,.85,.85)
   l:SetStartPoint("TOPLEFT",canvas,a[1]*w/100,-a[2]*h/100)
   l:SetEndPoint("TOPLEFT",canvas,b[1]*w/100,-b[2]*h/100)
   l:Show()
  end
 end
 mark(#r.pins+#r.path+1,r.path[idx],9,1,1,1)
end
f:SetScript("OnHide",function()
 ns.clearCompass("routes")
 for _,list in ipairs({dots,lines}) do for _,t in ipairs(list) do t:Hide() end end
 oldRoute=nil
end)
local function update()
 local away
 x,y,away=ns.position(matches)
 selected=nil
 if not x then plan.last=nil;ns.clearCompass("routes") end
 mined:Disable()
 local mapOnly=locationOnly()
 prevButton:SetEnabled(not mapOnly)
 nextButton:SetEnabled(not mapOnly)
 nearButton:SetText(mapOnly and "Guiar" or "Cerca")
 if mapOnly then
  command=nil
  ns.clearCompass("routes")
  status:SetText("Ubicaciones · sin recorrido")
  target:SetText("Guiar activa la ruta propia de RASPUI")
  timer:SetText(("%d ubicaciones posibles"):format(#r.pins))
  if x and r.delay>0 then
   local n,d=closest(r.pins)
   if d<=.8 then
    selected=r.pins[n][3]
    mined:Enable()
    local t=math.max(0,(db.ends[selected] or 0)-GetServerTime())
    timer:SetText(("Grupo %s · %d s"):format(selected,t))
   end
  end
  pcall(draw)
  return
 end
 local p=r.path[idx]
 status:SetText(away and "Fuera de zona" or "Sin posición · reintentando")
 timer:SetText(("%d ubicaciones posibles"):format(#r.pins))
 if x then
  local scale=r.scale
  if scale==0 and C_Map.GetMapWorldSize then
   local width=ns.number(function() return C_Map.GetMapWorldSize(C_Map.GetBestMapForUnit("player")) end)
   if width and width>0 then scale=width/100 end
  end
  local nextIndex,note=ns.guide(plan,x,y,GetServerTime(),scale,command)
  command=nil
  setIndex(nextIndex)
  p=r.path[idx]
  local dx,dy=p[1]-x,(p[2]-y)*2/3
  ns.point("routes",dx,dy)
  status:SetText(scale>0 and ("Aprox. %.0f yd"):format(distance(p)*scale) or ("Posición %.1f, %.1f"):format(x,y))
  if note then status:SetText(note);ns.clearCompass("routes") end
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
 target:SetText(("Destino   %.2f, %.2f"):format(p[1],p[2]))
 pcall(draw)
end
local elapsed=0
f:SetScript("OnUpdate",function(_,dt)
 elapsed=elapsed+dt
 if elapsed<.2 then return end
 elapsed=0
 local ok,err=pcall(update)
 if not ok then
  x,y,selected=nil,nil,nil
  ns.clearCompass("routes")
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


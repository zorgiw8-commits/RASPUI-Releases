local addon,M=...
local S=RASPUIShared
local E=CreateFrame("Frame")
local db,win,hud,info,lines
local guide,command
local function winterspring(id) return id==1452 or id==83 end
local function pos() return M.position(winterspring) end
local function clock(t)
 return ("%d:%02d"):format(math.floor(t/60),t%60)
end
local function nextPoint() command="next" end
local seenText
local pools={"north","mid","south"}
function M.syncGorge(ends)
 for i,k in ipairs(pools) do
  local g=db[i]
  if g.last then ends[k]=math.max(ends[k] or 0,GetServerTime()+M.left(g,time())) end
 end
end
function M.trackGorge(x,y,auto)
 local hit=M.record(db,x,y,time())
 if not hit then return end
 local k=pools[hit[3]]
 local stamp=GetServerTime()
 local key=("%.1f/%.1f"):format(hit[1],hit[2])
 local entry=db.observed[key] or {}
 db.observed[key]=entry
 if auto==true then entry.loot=time() else entry.manual=time() end
 entry.x,entry.y=x,y
 if db.run then M.mark(guide,k,stamp,x,y) end
 db.routes.ends[k]=stamp+M.period(db[hit[3]])
 return true
end
local function mined(auto)
 local x,y=pos()
 if x and M.trackGorge(x,y,auto) then info:SetText("Veta registrada")
 else info:SetText("Sin veta conocida cercana") end
end
local function resetPlan()
 M.syncGorge(db.routes.ends)
 guide=M.newPlan(2,db.routes.ends)
 command=nil
end
local function refresh()
 local now=time()
 if win:IsShown() then
  local n,m=0,0
  for _,e in pairs(db.observed) do
   if e.loot then n=n+1 elseif e.manual then m=m+1 end
  end
  seenText:SetText(("Puntos con botín de torio: %d/18     ·     Solo manuales: %d"):format(n,m))
 end
 for i,name in ipairs(M.groups) do
  local g=db[i]
  local left=M.left(g,now)
  lines[i]:SetText(("%s     %s     ·     %d vetas     ·     ciclo ~%s"):format(name,left>0 and clock(left) or "Revisar",g.count or 0,clock(M.period(g))))
 end
 if not db.run then M.clearCompass("adaptive") hud:Hide() info:SetText("Ruta en pausa") return end
 hud:Show()
 local x,y,away=pos()
 if not x then
  M.clearCompass("adaptive")
  arrived=nil
  info:SetText(away and "Ve a Winterspring" or "Sin posición · reintentando")
  return
 end
 local i,note=M.guide(guide,x,y,GetServerTime(),69.5,command)
 command=nil
 local p=guide.path[i]
 local dist,dx,dy=M.distance(p,x,y)
 if not note and dist>10 then M.point("adaptive",dx,dy) else M.clearCompass("adaptive") end
 info:SetText(("%.1f, %.1f   ·   %.0f yd\n%s"):format(p[1],p[2],dist,note or "Darkwhisper Gorge"))
end
local function init()
 db=RASPUIMiningDB or {}
 RASPUIMiningDB=db
 M.initCompass(db)
 db.observed=db.observed or {}
 for i=1,3 do db[i]=db[i] or {samples={}} end
 db.routes=db.routes or {}
 db.routes.ends=db.routes.ends or {}
 resetPlan()
 local W=S.widgets
 win=S.window("RUIMining","RaspuMining",490,362)
 W.text(win,17,60,460,"Darkwhisper Gorge   ·   Torio rico   ·   18 ubicaciones",16,true)
 lines={}
 for i=1,3 do lines[i]=W.text(win,17,63+i*26,460,"",14) end
 W.text(win,17,174,460,"Ciclo inicial estimado de 3 min 10 s. Activa Buscar minerales.",13)
 seenText=W.text(win,17,199,460,"",14,true)
 W.button(win,17,237,140,"Iniciar",function() M.hideRoutes() resetPlan() db.run=true refresh() end)
 W.button(win,171,237,140,"Pausar",function() db.run=false refresh() end)
 W.button(win,325,237,145,"Reiniciar tiempos",function()
  for i=1,3 do db[i].last=nil end
  for _,k in ipairs(pools) do db.routes.ends[k]=nil end
  resetPlan() refresh()
 end)
 local mode
 local function label()
  mode.caption:SetText(db[1].learn and "Ciclo adaptativo" or "Ciclo fijo · 3:10")
 end
 mode=W.button(win,17,276,150,"",function()
  local enabled=not db[1].learn
  for i=1,3 do db[i].learn=enabled end
  label()
  refresh()
 end)
 label()
 W.text(win,178,280,300,"Pulsa para alternar fijo y adaptativo",13)
 W.button(win,17,316,453,"Rutas de minería  ·  11 recorridos",function()
  db.run=false refresh() win:Hide() M.showRoutes(db)
 end)
 hud=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
 hud:SetSize(290,96) hud:SetPoint("CENTER",0,200)
 hud:SetMovable(true) hud:SetClampedToScreen(true) hud:EnableMouse(true)
 hud:RegisterForDrag("LeftButton")
 hud:SetScript("OnDragStart",function() hud:StartMoving() end)
 hud:SetScript("OnDragStop",function() hud:StopMovingOrSizing() end)
 W.rect(hud,0,0,290,96,.06,.07,.08)
 hud:SetScript("OnHide",function() M.clearCompass("adaptive") end)
 info=W.text(hud,12,9,266,"",14,true) info:SetHeight(44) info:SetWordWrap(true)
 W.button(hud,7,63,90,"Minada",mined)
 W.button(hud,100,63,88,"Saltar",nextPoint)
 W.button(hud,191,63,92,"Pausar",function() db.run=false refresh() end)
 function S.openMining() M.hideRoutes() win:Show() refresh() end
 refresh()
end
E:RegisterEvent("PLAYER_LOGIN")
E:SetScript("OnEvent",function(self,ev,unit,guid,spell)
 if ev=="PLAYER_LOGIN" then
  if not S.enabled("Mining") then return end
  init()

  E:RegisterEvent("LOOT_OPENED")
  local elapsed=0
  E:SetScript("OnUpdate",function(_,dt)
   elapsed=elapsed+dt
   if elapsed>=.2 and (db.run or win:IsShown()) then elapsed=0
    local ok=pcall(refresh)
    if not ok then
     M.clearCompass("adaptive")
     info:SetText("Guía en pausa · reintentando")
    end
   end
  end)
 elseif ev=="LOOT_OPENED" then
  if db.run then
   pcall(function() if M.miningLoot(2) then mined(true) end end)
  else pcall(M.routeLoot) end
 end
end)


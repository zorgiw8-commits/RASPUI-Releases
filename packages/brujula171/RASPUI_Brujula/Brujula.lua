local folder=...
local map,track=C_Map,C_SuperTrack
local function panel(w,h)
 local f=CreateFrame("Frame",nil,UIParent)
 f:SetSize(w,h)
 if w==204 then
 local b=f:CreateTexture(nil,"BACKGROUND")
 b:SetAllPoints()
 b:SetColorTexture(.056,.061,.071,.94)
 local edge=f:CreateTexture(nil,"BORDER")
 edge:SetPoint("TOPLEFT")
 edge:SetPoint("TOPRIGHT")
 edge:SetHeight(1)
 edge:SetColorTexture(.93,.67,.39,.95)
 end
 f:Hide()
 return f
end
local function art(f,name,w,h,x,y)
 local t=f:CreateTexture(nil,"ARTWORK")
 t:SetTexture("Interface\\AddOns\\"..folder.."\\"..name..".tga")
 t:SetSize(w,h)
 t:SetPoint("CENTER",f,"CENTER",x,y)
 return t
end
local function label(f,x,y,w,font)
 local t=f:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
 t:SetPoint("TOPLEFT",x,-y)
 t:SetWidth(w)
 t:SetJustifyH("CENTER")
 t:SetWordWrap(false)
 local W=RASPUIShared and RASPUIShared.widgets
 if W and W.font then pcall(W.font,t,font and 15 or 13) end
 t:SetShadowColor(0,0,0,1)
 t:SetShadowOffset(1,-1)
 return t
end
local hud=panel(238,134)
hud:SetMovable(true)
hud:SetClampedToScreen(true)
hud:EnableMouse(true)
hud:RegisterForDrag("LeftButton")
hud:SetScript("OnDragStart",function(self) self:StartMoving() end)
hud:SetScript("OnDragStop",function(self)
 self:StopMovingOrSizing()
 local x,y=self:GetCenter()
 local a,b=UIParent:GetCenter()
 RASPUI_BrujulaDB.x,RASPUI_BrujulaDB.y=x-a,y-b
end)
local arrow=art(hud,"Arrow",52,52,0,39)
arrow:ClearAllPoints()
arrow:SetPoint("TOP",0,-2)
if C_AddOns and C_AddOns.IsAddOnLoaded("RASPUI_Rutas") then
 arrow:SetTexture("Interface\\AddOns\\RASPUI_Rutas\\tmb_arrow")
end
arrow:SetVertexColor(.93,.67,.39)
local title=label(hud,4,77,230)
title:SetTextColor(.84,.80,.71)
local range=label(hud,52,56,76,"GameFontNormalLarge")
range:SetTextColor(1,1,1)
local eta=label(hud,126,58,60)
eta:SetTextColor(.93,.67,.39)
local zone=label(hud,2,95,234)
local player=label(hud,2,112,234)
zone:SetTextColor(.71,.73,.76)
player:SetTextColor(.71,.73,.76)
local anchor=CreateFrame("Frame",nil,UIParent)
anchor:SetSize(1,1)
anchor:Hide()
art(anchor,"Ring",88,26,0,0):SetBlendMode("ADD")
art(anchor,"Ray",32,190,0,93):SetBlendMode("ADD")
local tag=panel(204,40)
tag:SetParent(anchor)
tag:SetPoint("BOTTOM",anchor,"CENTER",0,186)
local name=label(tag,8,7,188)
local yards=label(tag,8,22,188)
yards:SetTextColor(.93,.67,.39)
tag:Show()
local goal,mini,blocked,angle,bearing
local function owns()
 local p=map.GetUserWaypoint()
 if not goal or not p or p.uiMapID~=goal.id then return false end
 local x,y=p.position:GetXY()
 return math.abs(x-goal.x)<.0001 and math.abs(y-goal.y)<.0001
end
local function clear()
 if goal and owns() then map.ClearUserWaypoint() end
 goal=nil
 hud:Hide()
 anchor:Hide()
end
local function button(x,s,fn)
 local b=CreateFrame("Button",nil,hud)
 b:SetSize(20,20)
 b:SetPoint("TOPRIGHT",x,-2)
 b:SetNormalFontObject("GameFontHighlight")
 b:SetText(s)
 b:SetScript("OnClick",fn)
end
button(-2,"X",clear)
button(-22,"-",function(b)
 mini=not mini
 for _,v in ipairs({zone,player}) do v:SetShown(not mini) end
 hud:SetHeight(mini and 94 or 134)
 b:SetText(mini and "+" or "-")
end)
local function project()
 local nav=C_Navigation
 if not track.IsSuperTrackingUserWaypoint() or not nav.HasValidScreenPosition() or nav.WasClampedToScreen() then return false end
 local f=nav.GetFrame()
 if not f then return false end
 local x,y=f:GetCenter()
 if not x or not y then return false end
 local s=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
 anchor:ClearAllPoints()
 anchor:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x*s,y*s)
 return true
end
local function world(id,p)
 local c,v=map.GetWorldPosFromMapPos(id,p)
 if v then return c,v:GetXY() end
end
local function update()
 local id=map.GetBestMapForUnit("player")
 local p=id and map.GetPlayerMapPosition(id,"player")
 if not p then return nil end
 local x,y=p:GetXY()
 player:SetText(string.format("Tú  %.1f, %.1f",100*x,100*y))
 local c,n,w=world(id,p)
 local d,a,b=world(goal.id,goal.point.position)
 if not n or not a or c~=d then return nil end
 local dn,dw=a-n,b-w
 local dist=math.sqrt(dn*dn+dw*dw)
 local facing=GetPlayerFacing()
 arrow:SetShown(facing~=nil and dist>1)
 if facing and dist>1 then bearing=math.atan2(dw,dn)-facing end
 local text=string.format("%d yd",math.floor(dist+.5))
 range:SetText(text)
 yards:SetText(text)
 local speed=GetUnitSpeed("player") or 0
 local sec=speed>0 and math.ceil(dist/speed) or 0
 eta:SetText(sec>0 and string.format("%d:%02d",math.floor(sec/60),sec%60) or "")
 return dist<=100
end
local elapsed,near=0,false
hud:SetScript("OnUpdate",function(_,dt)
 if not goal then return end
 elapsed=elapsed+dt
 if elapsed>=.08 then
  elapsed=0
  local ok,result=pcall(update)
  near=ok and result
  if not ok or result==nil then
   arrow:Hide() range:SetText("--") eta:SetText("") player:SetText("")
  end
 end
 if bearing then
  angle=angle or bearing
  angle=angle+((bearing-angle+math.pi)%(2*math.pi)-math.pi)*(1-math.exp(-dt*17))
  arrow:SetRotation(angle)
 end
 if near and not blocked then
  local ok,show=pcall(project)
  blocked=not ok
  anchor:SetShown(ok and show)
 else anchor:Hide() end
end)
local function set(msg)
 msg=msg:match("^%s*(.-)%s*$")
 if msg=="clear" or msg=="borrar" then clear() return end
 local key=msg:match("^#(%d+)%s+")
 if key then msg=msg:gsub("^#%d+%s+","") end
 local id=tonumber(key) or map.GetBestMapForUnit("player")
 local x,y,t=msg:match("^([%d.,]+)%s+([%d.,]+)%s*(.*)$")
 local function num(s) return s and tonumber((s:gsub(",","."))) end
 x,y=num(x),num(y)
 if not id or not x or not y or x>100 or y>100 then print("Brújula: /way 68.6 45.2 Nombre  ·  /rway clear") return end
 local info=map.GetMapInfo(id)
 if not info or (map.CanSetUserWaypointOnMap and not map.CanSetUserWaypointOnMap(id)) then print("Brújula: mapa no disponible.") return end
 local point=UiMapPoint.CreateFromCoordinates(id,x/100,y/100)
 map.SetUserWaypoint(point)
 goal={id=id,x=x/100,y=y/100,point=point}
 t=t~="" and t:gsub("|","") or info.name
 title:SetText(t)
 name:SetText(t)
 zone:SetText(string.format("%.1f, %.1f  %s",x,y,info.name))
 near,blocked,elapsed,angle,bearing=false,false,1,nil,nil
 anchor:Hide()
 hud:Show()
 if owns() then track.SetSuperTrackedUserWaypoint(true) end
end
hud:RegisterEvent("PLAYER_LOGIN")
hud:RegisterEvent("USER_WAYPOINT_UPDATED")
hud:SetScript("OnEvent",function(_,event)
 if event=="USER_WAYPOINT_UPDATED" then
  C_Timer.After(0,function() if goal and not owns() then goal=nil hud:Hide() anchor:Hide() end end)
  return
 end
 RASPUI_BrujulaDB=RASPUI_BrujulaDB or {}
 local db=RASPUI_BrujulaDB
 if db.x then hud:SetPoint("CENTER",db.x,db.y) else hud:SetPoint("CENTER",0,200) end
end)
SLASH_RASPU_BRUJULA1="/rway"
SLASH_RASPU_BRUJULA2="/way"
SlashCmdList.RASPU_BRUJULA=set



local _,M=...
local frame=CreateFrame("Frame","RUIMiningCompass",UIParent)
frame:SetSize(64,64)
frame:SetFrameStrata("MEDIUM")
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
local icon=frame:CreateTexture(nil,"ARTWORK")
icon:SetSize(52,52)
icon:SetPoint("CENTER",0,5)
icon:SetTexture("Interface\\Minimap\\MinimapArrow")
local hint=frame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
hint:SetPoint("BOTTOM",0,0)
frame:Hide()
local state,owner,dragging
local function anchor(x,y)
 frame:ClearAllPoints()
 frame:SetPoint("CENTER",UIParent,"CENTER",x,y)
end
function M.initCompass(db)
 state=db
 local a=db.compass or {}
 anchor(a.x or 0,a.y or 305)
end
local function stop()
 if not dragging then return end
 dragging=false
 frame:StopMovingOrSizing()
 local x,y=frame:GetCenter()
 local cx,cy=UIParent:GetCenter()
 if x and cx then
  state.compass={x=x-cx,y=y-cy}
  anchor(x-cx,y-cy)
 end
end
frame:SetScript("OnDragStart",function()
 dragging=true
 frame:StartMoving()
end)
frame:SetScript("OnDragStop",stop)
frame:SetScript("OnHide",stop)
function M.clearCompass(source)
 if owner==source then frame:Hide() owner=nil end
end
local function readable(v)
 return not (issecretvalue and issecretvalue(v)) and type(v)=="number" and v==v
end
function M.number(fn,...)
 if not fn then return end
 local ok,v=pcall(fn,...)
 if ok and readable(v) then return v end
end
local function readPosition(matches)
 local id=C_Map.GetBestMapForUnit("player")
 if not readable(id) then return end
 if not matches(id) then return nil,nil,true end
 local p=C_Map.GetPlayerMapPosition(id,"player")
 if (issecretvalue and issecretvalue(p)) or not p then return end
 local a,b=p:GetXY()
 if readable(a) and readable(b) and (a~=0 or b~=0) then return a*100,b*100 end
end
function M.position(matches)
 local ok,x,y,away=pcall(readPosition,matches)
 if ok then return x,y,away end
end
function M.point(source,dx,dy)
 owner=source
 local facing=M.number(GetPlayerFacing)
 local angle=(math.atan2 or _G.atan2)(-dx,-dy)
 icon:SetRotation(angle-(facing or 0))
 hint:SetText(facing and "" or "N arriba")
 frame:Show()
end


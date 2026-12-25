local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Debuffs") then return end
local packageName = ...
local Suite = _G.RASPUIShared
if Suite.legacy.Debuffs then return end
local addon,R=packageName,Suite.Debuffs
local A=C_UnitAuras
local db
-- Match the editor's physical pixel coordinates and per-character storage.
function R.saveBar(key,f)
 local x,y=f:GetCenter()
 if not x or not y then return end
 local z,u=f:GetEffectiveScale(),UIParent:GetEffectiveScale()
 Suite.cfg.layout[key]={x=math.floor(x*z-UIParent:GetWidth()*u/2+.5),
    y=math.floor(y*z-UIParent:GetHeight()*u/2+.5),z=f:GetScale()}
end
function R.placeBar(key,f,d,point)
 local v=Suite.cfg.layout[key]
 f:ClearAllPoints()
 if v and type(v.x)=="number" and type(v.y)=="number" then
  f:SetScale(v.z or 1)
  local z=f:GetEffectiveScale()
  f:SetPoint("CENTER",UIParent,"CENTER",v.x/z,v.y/z)
 else
  f:SetPoint(point,UIParent,"CENTER",d.x,d.y)
 end
end
function R.setBarOrigin(key,f,x,y)
 local z=f:GetScale()
 local u=UIParent:GetEffectiveScale()
 Suite.cfg.layout[key]={x=(x+f:GetWidth()*z/2)*u,y=(y-f:GetHeight()*z/2)*u,z=z}
end
local bar=CreateFrame("Frame",nil,UIParent)
R.bar=bar
bar:SetClampedToScreen(true)
function R.position()
 R.placeBar("RUITarget",bar,db,"TOPLEFT")
end
local function secret(v) return issecretvalue and issecretvalue(v) end
local function text(parent,point,x,y)
 local t=parent:CreateFontString(nil,"OVERLAY","GameFontHighlight")
 t:SetPoint(point,x,y)
 return t
end
local cells={}
local function layout(f,w,h)
 f:SetSize(w,h)
 local b=db.border and 1 or 0
 f.tex:ClearAllPoints()
 f.tex:SetPoint("TOPLEFT",b,-b)
 f.tex:SetPoint("BOTTOMRIGHT",-b,b)
 local z=.07
 local y=.5-(.5-z)*h/w
 f.tex:SetTexCoord(z,1-z,y,1-y)
 if f.round~=(db.shape==3) then
  f.round=db.shape==3
  for _,o in ipairs({f.bg,f.tex}) do
   if f.round then o:AddMaskTexture(f.mask) else o:RemoveMaskTexture(f.mask) end
  end
 end
 f.bg:SetShown(db.border)
 R.letter(f.time,"time",w,h)
 R.letter(f.stack,"stack",w,h)
end
function R.decorate(f)
  f.bg=f:CreateTexture(nil,"BACKGROUND")
  f.bg:SetAllPoints()
  f.bg:SetColorTexture(0,0,0,1)
  f.tex=f:CreateTexture(nil,"ARTWORK")
  f.mask=f:CreateMaskTexture()
  f.mask:SetTexture("Interface\\AddOns\\".."RASPUI".."\\Circle")
  f.mask:SetAllPoints()
  f.round=false
  f.cd=CreateFrame("Cooldown",nil,f,"CooldownFrameTemplate")
  f.cd:SetAllPoints(f.tex)
  f.cd:SetDrawEdge(false)
  f.cd:SetDrawSwipe(false)
  f.cd:SetHideCountdownNumbers(false)
  f.cd:EnableMouse(false)
  local overlay=CreateFrame("Frame",nil,f)
  overlay:SetAllPoints()
  overlay:SetFrameLevel(f.cd:GetFrameLevel()+3)
  f.time=text(overlay,"CENTER",0,1)
  f.stack=text(overlay,"BOTTOMRIGHT",-2,1)
  f.stack:SetTextColor(1,.83,.3)
end
R.layout=layout
local function cell(i)
 local f=cells[i]
 if not f then
  f=CreateFrame("Frame",nil,bar)
  cells[i]=f
  R.decorate(f)
 end
 if f.rev~=R.rev then
  layout(f,db.size,db.shape==2 and math.floor(db.size*.74) or db.size)
  f.longTime=nil
  f.rev=R.rev
 end
 return f
end
function R.coords(i,d)
 local a,b=(i-1)%d.wrap,math.floor((i-1)/d.wrap)
 if d.vertical then return b,a end
 return a,b
end
function R.previewTick(f,now)
 local s=math.ceil(f.ends-now)
 if s<=0 then
  f.ends=nil
  f.time:SetText("") f.stack:SetText("")
  f.tex:SetDesaturated(true)
  local v=db.dim/100 f.tex:SetVertexColor(v,v,v)
  return
 end
 f.time:SetText(db.timer and (s>=60 and math.ceil(s/60).."m" or s) or "")
 if s<=db.warn then f.time:SetTextColor(1,.22,.12) else f.time:SetTextColor(R.ink("time")) end
end
local count=0
local function draw(item,preview)
 count=count+1
 local f=cell(count)
 local x,y=R.coords(count,db)
 f:ClearAllPoints()
 f:SetPoint("TOPLEFT",bar,"TOPLEFT",x*(f:GetWidth()+db.gx),-y*(f:GetHeight()+db.gy))
 f:Show()
 f.ends=nil
 f.cd:Hide()
 f.time:SetText("")
 f.stack:SetText("")
 local active=preview
 f.tex:SetDesaturated(not active or db.gray)
 local v=active and 1 or db.dim/100
 f.tex:SetVertexColor(v,v,v)
 f.tex:SetTexture(item.icon)
 if preview then
  f.ends=GetTime()+((count*7+13)%30)+1
  if db.stacks and count==1 then f.stack:SetText("5") end
 end
 if f.ends then R.previewTick(f,GetTime()) end
end
function R.discover()
 if R.locked() then print("Raspu • "..LL("Lee el objetivo fuera de combate.")) return end
 local n=0
 for i=1,255 do
  local ok,a=pcall(A.GetAuraDataByIndex,"target",i,"HARMFUL")
  if not ok or secret(a) or not a then break end
  local id=a.spellId
  if not secret(id) and id and not R.index[id] and not secret(a.name) then
   local known=false
   for _,it in ipairs(R.catalog) do if it.name==a.name then known=true break end end
   if not known and R.add(id,"Detectado") then
    table.insert(db.extra,id)
    n=n+1
   end
  end
 end
 print("Raspu • "..LL("Nuevos debuffs legibles del objetivo")..": "..n)
end
local elapsed=0
function R.refresh()
 count=0
 if R.edit then
  for _,item in ipairs(R.catalog) do
   if (not db.all and db.selected[item.id]) or (db.all and count<7) then
    draw(item,count%3~=2)
   end
  end
 end
 for i=count+1,#cells do cells[i]:Hide() end
 if count==0 then bar:Hide() return end
 local cols,rows=math.min(db.wrap,count),math.ceil(count/db.wrap)
 if db.vertical then cols,rows=rows,cols end
 bar:SetSize(cols*(cells[1]:GetWidth()+db.gx)-db.gx,rows*(cells[1]:GetHeight()+db.gy)-db.gy)
 R.position()
 bar:Show()
end
function R.change()
 R.rev=(R.rev or 0)+1
 bar:EnableMouse(false)
 R.refresh()
 R.apply()
end
local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")

events:SetScript("OnEvent",function(self,event,unit)
 if event=="PLAYER_LOGIN" then
  RASPUIDebuffsDB=RASPUIDebuffsDB or {}
  db=RASPUIDebuffsDB
  R.db=db
  for k,v in pairs({size=30,shape=1,border=true,wrap=7,vertical=false,gx=3,gy=3,
   x=-114,y=-225,dim=28,timer=true,stacks=true,missing=true,gray=false,all=false,
   uiFace="Oswald",timeFace="Oswald",stackFace="Oswald Bold",timePos=1,stackPos=2,timeEdge=2,stackEdge=2,
   timeColor=1,stackColor=2,timeShadow=false,stackShadow=false,stackSize=11,
   warn=5,font=13,extra={}}) do if db[k]==nil then db[k]=v end end
  if not db.selected then
   db.selected={}
   for _,id in ipairs(R.defaults) do db.selected[id]=true end
  end
  R.fontList()
  R.load()
  R.initPersonal()

  R.initMarkers()
  R.position()
  R.change()
  self:RegisterEvent("PLAYER_TARGET_CHANGED")
  self:RegisterEvent("PLAYER_ENTERING_WORLD")
  self:RegisterEvent("PLAYER_REGEN_ENABLED")
  self:RegisterEvent("PLAYER_REGEN_DISABLED")
  self:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED")
  self:RegisterUnitEvent("UNIT_FLAGS","target")
  self:RegisterUnitEvent("UNIT_FACTION","target")
 elseif event=="PLAYER_TARGET_CHANGED" or event=="UNIT_FLAGS" or event=="UNIT_FACTION" then
  R.target(event=="PLAYER_TARGET_CHANGED")
 else
  if R.locked() and R.edit then R.preview(false) end
  R.apply()
 end
end)
events:SetScript("OnUpdate",function(_,dt)
 if not R.edit then return end
 elapsed=elapsed+dt
 if elapsed<.1 then return end
 elapsed=0
 local now=GetTime()
 for i=1,count do
  local f=cells[i]
  if f.ends then
   R.previewTick(f,now)
  end
 end
end)

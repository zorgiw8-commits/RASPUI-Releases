-- Read only tracking entries available to this character.
local names={["Find Minerals"]=1,["Find Herbs"]=2,["Buscar minerales"]=1,["Buscar hierbas"]=2}
local ids={[2580]=1,[8388]=1,[2383]=2}
local function readTracking()
 local count,info,set=trackingAPIs()
 local result={}
 if not count or not info or not set then return result end
 local spell=C_Spell and C_Spell.GetSpellName or GetSpellInfo
 if spell then
  for id,k in pairs(ids) do
   local ok,name=pcall(spell,id)
   if ok and type(name)=="string" and name~="" then names[name]=k end
  end
 end
 for i=1,count() do
  local a,b,c,d,e,f=info(i)
  local name,icon,active,id=a,b,c,f
  if type(a)=="table" then name,icon,active,id=a.name,a.texture or a.textureID,a.active,a.spellID end
  local k=ids[id] or names[name]
  if k then
   local on=active==true or active==1
   local old=result[k]
   if not old or on or (not old.on and id==8388) then
    result[k]={index=i,on=on,icon=icon,name=name,set=set}
   end
  end
 end
 return result
end
function U.MineralTracking()
 local t=readTracking()
 if t[1] then return t[1].index,t[1].on,t[1].set,t[2] and t[2].on end
end
local buttons={}
local function allowed()
 local db=C.DB()
 return db and db.findMineralsReminder~=false and not dead() and not taxi() and not combat()
end
local function refreshTracking()
 local t=allowed() and readTracking() or {}
 local both=t[1] and not t[1].on and t[2] and not t[2].on
 for k,b in ipairs(buttons) do
  local v=t[k]
  if v and not v.on then
   local x=both and (k==1 and -21 or 21) or 0
   local y=math.floor(UIParent:GetHeight()*.25)
   if x~=b.rx or y~=b.ry then
    b:ClearAllPoints();b:SetPoint("CENTER",UIParent,"CENTER",x,y);b.rx=x;b.ry=y
   end
   b.label=v.name or (k==1 and "Buscar minerales" or "Buscar hierbas")
   local icon=v.icon or (k==1 and 136025 or 133939)
   if icon~=b.tex then b.icon:SetTexture(icon);b.tex=icon end
   b:Show()
  else b:Hide() end
 end
end
for k=1,2 do
 local b=CreateFrame("Button",nil,UIParent)
 buttons[k]=b
 b:SetSize(36,36);b:SetFrameStrata("HIGH");b:RegisterForClicks("LeftButtonUp")
 local border=b:CreateTexture(nil,"BACKGROUND")
 border:SetAllPoints();border:SetColorTexture(.06,.06,.06,.96)
 b.icon=b:CreateTexture(nil,"ARTWORK")
 b.icon:SetPoint("TOPLEFT",1,-1);b.icon:SetPoint("BOTTOMRIGHT",-1,1)
 b.icon:SetTexCoord(.07,.93,.07,.93)
 local glow=b:CreateTexture(nil,"HIGHLIGHT")
 glow:SetAllPoints();glow:SetColorTexture(1,1,1,.22)
 b:SetScript("OnEnter",function(self)
  GameTooltip:SetOwner(self,"ANCHOR_TOP");GameTooltip:SetText(self.label);GameTooltip:Show()
 end)
 b:SetScript("OnLeave",function() GameTooltip:Hide() end)
 b:SetScript("OnHide",function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
 b:SetScript("OnClick",function()
  if not allowed() then return end
  local v=readTracking()[k]
  if v and not v.on then
   local ok=pcall(v.set,v.index,true)
   if not ok then C.Print("No se pudo activar el rastreo. Prueba desde el minimapa.") end
  end
  refreshTracking()
 end)
 b:Hide()
end

local name,S=...
_G.RASPUIShared=S
S.Debuffs,S.Mail,S.legacy={},{},{}
S.font="Interface\\AddOns\\RASPUI\\Fonts\\Oswald_400Regular.ttf"
S.bold="Interface\\AddOns\\RASPUI\\Fonts\\Oswald_700Bold.ttf"
S.white="Interface/Buttons/WHITE8X8"
-- Monetary values stay in copper. Only the displayed text includes textures.
local icons={}
function S.coin(kind,size)
 size=size or 12
 icons[size]=icons[size] or {}
 local set=icons[size]
 if not set[kind] then
  set[kind]=("|TInterface\\MoneyFrame\\UI-%sIcon:%d:%d:0:0|t"):format(kind,size,size)
 end
 return set[kind]
end
function S.money(value,size)
 if value==nil then return (S.L and S.L("Sin precio") or "Sin precio") end
 local n=math.floor(value)
 local amount=math.abs(n)
 local g,s,c=math.floor(amount/10000),math.floor(amount/100)%100,amount%100
 local parts={}
 if g>0 then parts[#parts+1]=g..S.coin("Gold",size) end
 if s>0 then parts[#parts+1]=s..S.coin("Silver",size) end
 if c>0 or amount==0 then parts[#parts+1]=c..S.coin("Copper",size) end
 return (n<0 and "-" or "")..table.concat(parts," ")
end
S.old={Roster="RASPU_RaidRoster",Debuffs="RaspuRaidDebuffs",Farm="RaspuFarm",Mail="RaspuMail",Logs="RaspuRaidLog",Stats="RaspuStats"}
local loaded=C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
for key,id in pairs(S.old) do
 if loaded and loaded(id) then S.legacy[key]=true end
end
local f=CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent",function(self,event,id)
 if event=="ADDON_LOADED" then
  if id~=name then return end
  self:UnregisterEvent(event)
  RASPUIDB=RASPUIDB or {}
  S.db=RASPUIDB
  RASPUISetupDB=RASPUISetupDB or {}
  local d=RASPUISetupDB d.active=d.active or {} d.layout=d.layout or {} d.profiles=d.profiles or {} d.active.Tools=nil
  -- Inhabilita también una copia de la alpha anterior instalada encima.
  d.active.Bags=nil
  d.layout.RUIBags=nil
  if d.defaults then d.defaults.RUIBags=nil end
  for _,profile in pairs(d.profiles) do
   if profile.active then profile.active.Bags=nil end
   if profile.layout then profile.layout.RUIBags=nil end
  end
  -- Retired modules are disabled even if their old folders are still installed.
  for _,key in ipairs({"Cooldowns","Alts","Craft"}) do
   d.active[key]=nil d.layout["RUI"..key]=nil
   if d.defaults then d.defaults["RUI"..key]=nil end
   for _,profile in pairs(d.profiles) do
    if profile.active then profile.active[key]=nil end
    if profile.layout then profile.layout["RUI"..key]=nil end
   end
  end
  -- Newly installed published modules start enabled, without overriding an explicit choice.
  local get=C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo
  for _,key in ipairs({"BiS","Mail","Farm","Repair","Trinkets","Logs","Stats","Pull","Pockets","Journal","Wintersaber"}) do
   if d.active[key]==nil and get and get("RASPUI_"..key) then d.active[key]=true end
  end
  S.cfg=d S.live={} for k,v in pairs(d.active) do S.live[k]=v end
  return
 end
 local active,copied={},{}
 for key in pairs(S.legacy) do
  local old=S.old[key]
  active[#active+1]=old
  local target="RASPUI"..key.."DB"
  local data=_G[key=="Roster" and "RaspuRosterDB" or old.."DB"]
  -- Keep the original table live until logout. Never overwrite an existing import.
  if key~="Stats" and _G[target]==nil and type(data)=="table" then
   _G[target]=data
   copied[#copied+1]=old
  end
 end
 if #copied>0 then print("|cff57dbcbRASPUI|r • "..S.L("Datos importados de").." "..table.concat(copied,", ")) end
 if #active>0 then print("|cffe9bb8aRASPUI|r • "..S.L("Vuelve a selección de personaje y desactiva las versiones separadas de").." "..table.concat(active,", ")) end
end)

function S.enabled(key)
 if key=="Cooldowns" or key=="Alts" or key=="Craft" then return false end
 return S.live and S.live[key]==true
end

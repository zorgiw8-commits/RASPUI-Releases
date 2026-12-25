local LL=RASPUIShared.L or function(key) return key end
local addon,S="RASPUI",RASPUIShared
if not S.enabled("Pull") then return end
local T,W=S.tools,S.widgets
local rect,text,button=W.rect,W.text,W.button
local function plate(id,w,h,y)
 local p=CreateFrame("Frame",id,UIParent,"BackdropTemplate")
 p:SetSize(w,h) p:SetPoint("CENTER",0,y) p:SetFrameStrata("HIGH") p:SetClampedToScreen(true)
 p:SetBackdrop({bgFile=S.white,edgeFile=S.white,edgeSize=1})
 p:SetBackdropColor(.056,.061,.071,.96) p:SetBackdropBorderColor(.49,.37,.24,1)
 p:Hide()
 return p
end
-- Floating alerts have no backdrop or border.
local function floating(id,y,size)
 local p=CreateFrame("Frame",id,UIParent)
 p:SetSize(380,size*2) p:SetPoint("CENTER",0,y) p:SetFrameStrata("HIGH")
 p:EnableMouse(false) p:Hide()
 local t=text(p,0,0,380,"",size,true)
 t:ClearAllPoints() t:SetPoint("CENTER") t:SetJustifyH("CENTER")
 t:SetShadowColor(0,0,0,1) t:SetShadowOffset(1,-2)
 return p,t
end
local pull,number=floating("RASPUIPull",144,76)
local progress=pull:CreateTexture(nil,"ARTWORK")
progress:SetPoint("TOPLEFT",pull,"CENTER",-90,-50)
progress:SetSize(180,4)
progress:SetColorTexture(.29,.76,.71,1)
local ends,preview,shown,duration,sound
local function silence()
 if sound and StopSound then pcall(StopSound,sound) end
 sound=nil
end
local function cancel()
 silence()
 ends=nil preview=nil shown=nil
 number:SetText("") progress:Hide() pull:Hide()
end
local function render()
 if not ends then return end
 local left=ends-GetTime()
 local n=math.ceil(left)
 if n<=0 then cancel() return end
 progress:SetWidth(math.max(1,180*math.min(1,left/duration)))
 if n==shown then return end
 shown=n
 silence()
 if not T.me.mutePull and n<=5 and PlaySoundFile then
  local ok,played,handle=pcall(PlaySoundFile,"Interface\\AddOns\\"..addon.."\\Audio\\Pull"..n..".ogg","Master")
  if ok and played then sound=handle end
 end
 progress:Show()
 number:SetText(tostring(n))
 if T.me.pullRGB then number:SetTextColor(unpack(T.me.pullRGB)) elseif n<=3 then number:SetTextColor(1,.68,.36) else number:SetTextColor(.93,.95,.97) end
end
local function countdown(n,test,total)
 if not T.safe(n) or type(n)~="number" then return end
 if n<=0 then cancel() return end
 preview=test ends=GetTime()+n shown=nil
 duration=T.safe(total) and type(total)=="number" and math.max(total,n) or n
 pull:Show() render()
end
pull:SetScript("OnUpdate",render)
function T.timer()
 return S.Debuffs.db and S.Debuffs.db.markers or T.db
end
function T.pull(n,test)
 n=math.floor(tonumber(n) or T.timer().seconds or 5)
 if n~=0 and (n<3 or n>60) then T.say(LL("Elige entre 3 y 60 segundos.")) return end
 if test or not IsInGroup() or n==0 and preview then countdown(n,true) return end
 if IsInRaid() and not UnitIsGroupLeader("player") and not UnitIsGroupAssistant("player") then T.say(LL("Necesitas líder o ayudante de banda.")) return end
 if C_PartyInfo and C_PartyInfo.DoCountdown then
  local ok=pcall(C_PartyInfo.DoCountdown,n)
  if not ok then T.say(LL("WoW no ha aceptado la cuenta atrás.")) end
 else T.say(LL("Cuenta atrás de grupo no disponible.")) end
end
T.on("START_PLAYER_COUNTDOWN",function(_,who,n,total) countdown(n,false,total) end)
T.on("CANCEL_PLAYER_COUNTDOWN",cancel)
S.options("Pull",LL("Cuenta atrás"),{
 {LL("Duración (3–60 s)"),function() return T.timer().seconds or 5 end,function(n) T.timer().seconds=math.floor(n) end,3,60},
 {LL("Tamaño"),function() return T.me.pullSize or 76 end,function(n) T.me.pullSize=n number:SetFont(S.bold,n,"") end,20,160},
 S.toggle("mutePull",LL("Audio del 5 al 1"),true),
 {LL("Color"),LL("Cambiar"),function() S.color(T.me,"pullRGB") number:SetTextColor(unpack(T.me.pullRGB)) end},
 {LL("Vista previa"),LL("Probar"),function() T.pull(nil,true) end},
 {LL("Cuenta atrás de grupo"),LL("Iniciar"),function() T.pull() end},
 {LL("Detener"),LL("Cancelar"),function() T.pull(0) end}
},function() return LL("Iniciar para enviar la cuenta atrás al grupo · Cancelar para detener") end)
T.on("PLAYER_LOGIN",function() number:SetFont(S.bold,T.me.pullSize or 76,"") end)

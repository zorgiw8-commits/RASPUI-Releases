local S=RASPUIShared
local E=CreateFrame("Frame")
local hidden=false
local db,m,f,labels,preview,team,faction,requestAt
local function safe(v) return not issecretvalue or not issecretvalue(v) end
local function num(v) if safe(v) and type(v)=="number" and v>=0 then return v end end
local function call(fn,...)
 if type(fn)=="function" then
  local ok,v=pcall(fn,...)
  if ok and safe(v) then return v end
 end
end
local function reputation()
 local a=C_Reputation and call(C_Reputation.GetFactionDataByID,faction)
 local rank,low,v
 if a then rank,low,v=a.reaction,a.currentReactionThreshold,a.currentStanding
 elseif GetFactionInfoByID then
  local ok,_,_,r,l,_,s=pcall(GetFactionInfoByID,faction)
  if ok then rank,low,v=r,l,s end
 end
 local base=({[4]=0,[5]=3000,[6]=9000,[7]=21000,[8]=42000})[num(rank) or 0]
 if safe(rank) and rank and rank==8 then return 42000 end
 if base and safe(low) and safe(v) and type(low)=="number" and type(v)=="number" then return base+v-low end
end
local function runtime()
 local v=num(call(GetBattlefieldInstanceRunTime))
 if v and v>0 then return math.floor(v/1000) end
end
local function av()
 local n,k,_,_,_,_,_,id=GetInstanceInfo()
 return safe(k) and k=="pvp" and (num(id)==30 or (safe(n) and (n=="Alterac Valley" or n=="Valle de Alterac")) or call(C_Map and C_Map.GetBestMapForUnit,"player")==91)
end
local function score()
 local g=call(UnitGUID,"player")
 local p=C_PvP or {}
 local a=g and call(p.GetScoreInfoByPlayerGuid,g)
 if not a then
  local name=call(UnitName,"player")
  for i=1,math.min(80,num(call(GetNumBattlefieldScores)) or 0) do
   local r=call(p.GetScoreInfo,i)
   if not r and GetBattlefieldScore then
    local ok,n,k,_,_,h,t,_,_,_,_,d=pcall(GetBattlefieldScore,i)
    if ok then r={name=n,killingBlows=k,damageDone=d,bonusHonor=h,faction=t} end
   end
   if r and ((g and safe(r.guid) and r.guid==g) or (safe(r.name) and r.name==name and name)) then a=r break end
  end
 end
 if a then
  m.k=num(a.killingBlows) or m.k
  m.d=num(a.damageDone) or m.d
  m.bonus=num(a.bonusHonor) or m.bonus
  m.team=num(a.faction) or m.team
 end
end
local function stamp(t)
 if not t then return "—" end
 t=math.floor(t)
 return ("%02d:%02d"):format(math.floor(t/60),t%60)
end
local function value(n) return n and tostring(math.floor(n)) or "—" end
local function summary()
 local w,l,t,k,d,rep,secs,count=0,0,0,nil,nil,0,0,0
 for _,a in ipairs(db.games) do
  if a.result==1 then w=w+1 elseif a.result==0 then l=l+1 end
  t=t+a.duration
  if a.k then k=math.max(k or 0,a.k) end
  if a.d then d=math.max(d or 0,a.d) end
  if a.rep and not a.partial then rep=rep+a.rep secs=secs+a.duration count=count+1 end
 end
 local current=reputation()
 local eta="Hasta Exaltado  ·  Faltan datos"
 if current and current>=42000 then eta="Exaltado"
 elseif current and rep>0 then
  local left=42000-current
  eta=("~%d partidas  ·  %.1f h hasta Exaltado"):format(math.ceil(left*count/rep),left*secs/rep/3600)
 end
 local avg=#db.games>0 and stamp(t/#db.games) or "—"
 return ("%d V   %d D   ·   Media %s"):format(w,l,avg),eta,"Récords   "..value(k).." bajas  ·  "..value(d).." daño"
end
local function draw()
 if not f or hidden then return end
 if not m and not preview then f:Hide() return end
 local a=m or db.games[1] or {}
 local t=a.duration or (m and math.max(0,time()-m.start))
 local status=({[1]="Victoria",[0]="Derrota",[2]="Empate"})[a.result]
 labels[1]:SetText("Alterac Valley")
 labels[2]:SetText(status or (m and stamp(t) or "Historial"))
 labels[3]:SetText(value(a.rep))
 labels[4]:SetText(value(a.honor))
 labels[5]:SetText(t and t>0 and value(a.honor and a.honor*3600/t) or "—")
 local history,eta,records=summary()
 labels[6]:SetText(history) labels[7]:SetText(eta) labels[8]:SetText(records)
 labels[9]:SetText(value(a.k).." bajas  ·  "..value(a.d).." daño"..(status and "  ·  "..stamp(t) or ""))
 f:Show()
end
local function sample(winner)
 if not m then return end
 local cur=reputation()
 if cur then m.base=m.base or cur m.rep=math.max(0,cur-m.base) end
 score()
 local h=num(call(GetHonorCurrency))
 if h then m.initial=m.initial or h end
 local diff=h and h-m.initial
 m.honor=(diff and diff>0 and diff) or m.chat or (m.bonus and m.bonus>0 and m.bonus) or (diff==0 and 0 or nil)
 winner=num(winner) or num(call(GetBattlefieldWinner)) or num(call(C_PvP and C_PvP.GetActiveMatchWinner))
 if not m.result and (winner==0 or winner==1 or winner==255) then
  m.result=winner==255 and 2 or (winner==(m.team or team) and 1 or 0)
  m.duration=math.max(1,time()-m.start)
  table.insert(db.games,1,m)
  if #db.games>100 then table.remove(db.games) end
 end
 if m.result then db.games[1]=m end
 draw()
end
local function enter()
 preview=false
 if not av() then db.current=nil m=nil draw() return end
 local now=time()
 local run=runtime()
 local a=db.current
 if not a or (run and a.origin and math.abs(now-run-a.origin)>15) then
  a={start=now,origin=run and now-run,base=reputation(),partial=run and run>90}
  db.current=a
 end
 m=a
 requestAt=0
 sample()
end
local function build()
 local rect,text=S.widgets.rect,S.widgets.text
 f=CreateFrame("Frame","RASPUIAlteracPanel",UIParent)
 f:SetSize(284,186) f:SetPoint("CENTER",db.x or -335,db.y or 150)
 f:SetMovable(true) f:SetClampedToScreen(true) f:EnableMouse(true) f:RegisterForDrag("LeftButton")
 f:SetScript("OnDragStart",function() f:StartMoving() end)
 f:SetScript("OnDragStop",function()
  f:StopMovingOrSizing()
  local x,y=f:GetCenter()
  local u,v=UIParent:GetCenter()
  db.x,db.y=x-u,y-v
 end)
 local bg=f:CreateTexture(nil,"BACKGROUND",nil,-1)
 bg:SetAllPoints() bg:SetColorTexture(.056,.061,.071,1)
 rect(f,1,1,282,26,.091,.099,.111)
 for _,y in ipairs({0,185}) do rect(f,0,y,284,1,.49,.37,.24) end
 for _,x in ipairs({0,283}) do rect(f,x,1,1,184,.49,.37,.24) end
 rect(f,1,27,64,2,.29,.76,.71)
 rect(f,10,95,264,1,.25,.23,.21)
 labels={}
 local function field(i,x,y,w,n)
  labels[i]=text(f,x,y,w,"",n,n>=15)
 end
 field(1,11,5,146,15) labels[1]:SetTextColor(.91,.73,.54)
 field(2,155,6,98,13) labels[2]:SetJustifyH("RIGHT")
 for i,name in ipairs({"Reputación","Honor ~","Honor/h ~"}) do
  local x=11+(i-1)*90
  text(f,x,33,86,name,12):SetTextColor(.78,.79,.82)
  field(i+2,x,49,86,15)
 end
 field(9,11,73,262,12)
 for i=6,8 do field(i,11,102+(i-6)*20,262,13) end
 labels[7]:SetTextColor(.34,.86,.8)
 text(f,11,164,260,"Últimas 100 partidas   ·   ~ estimado",11):SetTextColor(.65,.68,.73)
 local close=CreateFrame("Button",nil,f)
 close:SetPoint("TOPRIGHT",-2,-2) close:SetSize(24,24)
 text(close,6,1,18,"×",16)
 close:SetScript("OnClick",function() preview=false f:Hide() end)
 f:Hide()
end
local function login()
 if not S.enabled("Alterac") then return end
 RASPUIAlteracDB=RASPUIAlteracDB or {games={}}
 db=RASPUIAlteracDB
 team=UnitFactionGroup("player")=="Alliance" and 1 or 0
 faction=team==1 and 730 or 729
 build()
 f:HookScript("OnHide",function() if m then hidden=true end end)
 function S.openAlterac()
  preview=true hidden=false draw()
 end
 for _,ev in ipairs({"PLAYER_ENTERING_WORLD","UPDATE_BATTLEFIELD_SCORE","UPDATE_FACTION","CHAT_MSG_COMBAT_HONOR_GAIN","PVP_MATCH_COMPLETE","PLAYER_LOGOUT"}) do
  pcall(E.RegisterEvent,E,ev)
 end
end
E:RegisterEvent("PLAYER_LOGIN")
E:SetScript("OnEvent",function(_,ev,arg)
 if ev=="PLAYER_LOGIN" then login() return end
 if ev=="PLAYER_ENTERING_WORLD" then hidden=false enter() return end
 if not m then return end
 if ev=="CHAT_MSG_COMBAT_HONOR_GAIN" and safe(arg) and type(arg)=="string" then
  local n=tonumber(arg:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):match("(%d+)%D*$") or "")
  if n then m.chat=(m.chat or 0)+n end
 elseif ev=="PVP_MATCH_COMPLETE" then sample(arg)
 elseif ev=="UPDATE_BATTLEFIELD_SCORE" or ev=="PLAYER_LOGOUT" then sample() end
end)
local elapsed=0
E:SetScript("OnUpdate",function(_,dt)
 if not m then return end
 elapsed=elapsed+dt
 if elapsed<1 then return end
 elapsed=0
 if GetTime()>=requestAt and not m.result then
  requestAt=GetTime()+15
  call(RequestBattlefieldScoreData or (C_PvP and C_PvP.RequestScoreInfo))
 end
 sample()
end)

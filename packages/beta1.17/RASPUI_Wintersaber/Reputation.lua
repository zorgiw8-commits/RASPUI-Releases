local S=RASPUIShared
local T=S and S.tigerGang
if not T then return end
local cfg=T.cfg
local quests={[4970]=true,[5201]=true,[5981]=true}
local ranks={[4]="Neutral",[5]="Amistoso",[6]="Honorable",[7]="Venerado",[8]="Exaltado"}
local base={[4]=0,[5]=3000,[6]=9000,[7]=21000,[8]=42000}
local function read()
    local r,a,b,v
    if C_Reputation and C_Reputation.GetFactionDataByID then
        local d=C_Reputation.GetFactionDataByID(589)
        if d then r,a,b,v=d.reaction,d.currentReactionThreshold,d.nextReactionThreshold,d.currentStanding end
    end
    if not r and GetFactionInfoByID then
        local name,desc
        name,desc,r,a,b,v=GetFactionInfoByID(589)
    end
    if not base[r] then return end
    if r==8 then return r,42000,0 end
    return r,math.min(42000,base[r]+v-a),math.max(0,b-v)
end
local f=CreateFrame("Frame",nil,UIParent)
f:SetSize(266,23)
f:SetClampedToScreen(true)
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
local function place()
    f:ClearAllPoints()
    if cfg.repX and cfg.repY then f:SetPoint("CENTER",UIParent,"CENTER",cfg.repX,cfg.repY)
    else f:SetPoint("TOP",UIParent,"TOP",0,-2) end
end
place()
f:SetScript("OnDragStart",function() if IsShiftKeyDown() then f:StartMoving() end end)
f:SetScript("OnDragStop",function()
    f:StopMovingOrSizing()
    local x,y=f:GetCenter()
    local u,v=UIParent:GetCenter()
    cfg.repX,cfg.repY=x-u,y-v
    place()
end)
local bg=f:CreateTexture(nil,"BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(.025,.035,.05,.92)
local fill=f:CreateTexture(nil,"ARTWORK")
fill:SetPoint("TOPLEFT",1,-1)
fill:SetHeight(21)
fill:SetColorTexture(.05,.46,.43,.92)
local function label(y,size)
    local l=f:CreateFontString(nil,"OVERLAY","GameFontNormal")
    l:SetFont(S.bold or "Interface\\AddOns\\RASPUI\\Fonts\\Oswald_400Regular.ttf",size,"OUTLINE")
    l:SetPoint("TOP",0,y)
    l:SetTextColor(1,1,1)
    return l
end
local title,eta,count=label(-3,14),label(-24,13),label(-41,13)
f:Hide()
local function number(n) return tostring(n):reverse():gsub("(%d%d%d)(%d)","%1.%2"):reverse() end
local inside,started,elapsed,last,delta,stamp,pending,n,gained,measured
local duration=label(-58,13)
local names={[4970]="Frostsaber Provisions",[5201]="Winterfall Intrusion",[5981]="Rampaging Giants"}
local recent=""
local function track(event,id,second)
    if event=="QUEST_ACCEPTED" and quests[second] then id=second end
    if not quests[id] then return end
    if type(RASPUITigerQuestStarts)~="table" then RASPUITigerQuestStarts={} end
    local starts=RASPUITigerQuestStarts
    local clock=GetServerTime or time
    if event=="QUEST_ACCEPTED" then
        starts[id]=clock()
    elseif event=="QUEST_TURNED_IN" then
        local start=starts[id]
        starts[id]=nil
        if type(start)~="number" then
            recent="Última entrega · Sin hora de inicio"
            return
        end
        local sec=math.max(0,clock()-start)
        local stamp=string.format("%02d:%02d",math.floor(sec/60)%60,sec%60)
        if sec>=3600 then stamp=math.floor(sec/3600)..":"..stamp end
        recent=names[id].."  ·  "..stamp
        T.say(recent)
    end
end
local function update(_,event,id,second)
    if event=="QUEST_ACCEPTED" or event=="QUEST_TURNED_IN" then track(event,id,second) end
    local now=GetTime()
    local here=T.inWinter()
    if not here then inside=false; f:Hide(); return end
    if not inside or event=="PLAYER_ENTERING_WORLD" then
        inside,started,elapsed,last,delta,pending,n,gained,measured=true,nil,0,nil,nil,nil,0,0,0
    end
    if started then elapsed=elapsed+now-started end
    started=nil
    if not UnitIsAFK("player") then started=now end
    if event=="QUEST_TURNED_IN" and quests[id] then pending=now end
    local ok,r,total,left=pcall(read)
    if not ok or not r then f:Hide(); return end
    if last and total>last then delta,stamp=total-last,now end
    last=total
    -- UPDATE_FACTION may arrive on either side of QUEST_TURNED_IN.
    if pending and delta and now-pending<=3 and now-stamp<=3 then
        n,gained,measured=n+1,gained+delta,elapsed
        pending,delta=nil,nil
    end
    title:SetText(ranks[r].."   "..number(total).." / 42.000")
    fill:SetWidth(math.max(.01,264*total/42000))
    fill:SetShown(total>0)
    eta:SetText("")
    count:SetText("")
    if r<8 and n>0 then
        local remaining=42000-total
        local mins=math.ceil(remaining*measured/gained/60)
        eta:SetText(string.format("Hasta Exaltado  ~%d h %02d min",math.floor(mins/60),mins%60))
        local nextCount=math.ceil(left*n/gained)
        count:SetText(r==7 and ("Exaltado  ~"..nextCount.." misiones") or
            (ranks[r+1].."  ~"..nextCount.."  ·  Exaltado  ~"..math.ceil(remaining*n/gained).." misiones"))
        
    end
    duration:ClearAllPoints()
    duration:SetPoint("TOP",0,(r<8 and n>0) and -58 or -24)
    duration:SetText(recent)
    if cfg.repEnabled==false then f:Hide() else f:Show() end
end
for _,e in ipairs({"PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","ZONE_CHANGED","PLAYER_FLAGS_CHANGED","QUEST_COMPLETE","QUEST_ACCEPTED","QUEST_TURNED_IN","UPDATE_FACTION"}) do f:RegisterEvent(e) end
function T.refreshRep() update(nil,"REFRESH") end
function T.resetRep() cfg.repX,cfg.repY=nil,nil; place(); T.refreshRep() end
f:SetScript("OnEvent",update)

local LL=RASPUIShared.L or function(key) return key end
local _,S=...
local T={events={}}
S.tools=T
local f=CreateFrame("Frame")
function T.on(event,fn)
 if not T.events[event] then
  T.events[event]={}
  pcall(f.RegisterEvent,f,event)
 end
 table.insert(T.events[event],fn)
end
f:SetScript("OnEvent",function(_,event,...)
 for _,fn in ipairs(T.events[event]) do
  local ok,err=pcall(fn,event,...)
  if not ok then
   if geterrorhandler then geterrorhandler()(err) else error(err) end
  end
 end
end)
function T.safe(v) return not (issecretvalue and issecretvalue(v)) end
function T.call(fn,...)
 if type(fn)~="function" then return end
 local ok,a,b,c,d=pcall(fn,...)
 if ok and T.safe(a) and T.safe(b) and T.safe(c) and T.safe(d) then return a,b,c,d end
end
function T.say(s) print("|cff57dbcbRASPUI|r  "..s) end
T.money=S.money
function T.left(t)
 local s=math.ceil(t-time())
 if s<=0 then return LL("Listo") end
 if s>=86400 then return math.floor(s/86400).." d "..math.floor(s/3600)%24 .." h" end
 return ("%02d:%02d:%02d"):format(math.floor(s/3600),math.floor(s/60)%60,s%60)
end
local me,db
local function changed() T.dirty=true end
local C=C_Container
function T.walk(lo,hi,visit)
 if not C then return 0 end
 local slots=0
 for bag=lo,hi do
  local n=T.call(C.GetContainerNumSlots,bag) or 0
  slots=slots+n
  for i=1,n do
   local a=T.call(C.GetContainerItemInfo,bag,i)
   if a and T.safe(a.itemID) and a.itemID and T.safe(a.stackCount) then visit(a,bag,i) end
  end
 end
 return slots
end
local bankOpen=false
local function inventory(bank)
 if not me or bank and not bankOpen then return end
 local list={}
 local function collect(a)
  local id=a.itemID
  list[id]=(list[id] or 0)+(a.stackCount or 1)
  if T.safe(a.hyperlink) and a.hyperlink then db.names[id]=a.hyperlink:match("%[(.-)%]") or db.names[id] end
 end
 local n=T.walk(bank and 6 or 0,bank and 14 or 5,collect)
 if bank then n=n+T.walk(-1,-1,collect) end
 if n>0 then
  local k=bank and "bank" or "bags"
  me[k]=list me[k.."At"]=time() changed()
 end
end
local queued=false
local function bags()
 if not me or queued then return end
 queued=true C_Timer.After(.3,function() queued=false inventory(false) inventory(true) end)
end
function T.name(id)
 return db.names[id] or T.call(C_Item and C_Item.GetItemNameByID,id) or (LL("Objeto").." "..id)
end
function T.price(id)
 local a=Auctionator and Auctionator.API and Auctionator.API.v1
 local v=a and T.call(a.GetAuctionPriceByItemID,"RASPUI",id)
 if not v and a and a.GetAuctionPriceByItemLink then
  local _,link=T.call(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
  if link then v=T.call(a.GetAuctionPriceByItemLink,"RASPUI",link) end
 end
 if type(v)=="number" and v>0 then return v end
end
local function tooltip(t,data)
 if not db or t~=GameTooltip then return end
 if data and not T.safe(data) then return end
 local id=data and data.id
 if not T.safe(id) then return end
 if not id then
  local _,link=t:GetItem()
  if T.safe(link) and link then id=tonumber(link:match("item:(%d+)")) end
 end
 if not id then return end
 if S.bisTip then S.bisTip(t,id) end
 if S.stockTip then S.stockTip(t,id) end
end
local function setupTips()
 if TooltipDataProcessor and Enum and Enum.TooltipDataType then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item,tooltip)
 elseif GameTooltip then pcall(GameTooltip.HookScript,GameTooltip,"OnTooltipSetItem",tooltip) end
end
local D=C_TradeSkillUI
local tradeOpen=false
local function readCD(id,label,title)
 local cd,_,charges=T.call(D.GetRecipeCooldown,id)
 if type(cd)=="number" and cd>0 then
  me.cds[id]={name=label,prof=title,ends=time()+math.ceil(cd),charges=charges}
 elseif me.cds[id] and me.cds[id].ends<=time() then me.cds[id].charges=nil end
end
local function recipes()
 if not me or InCombatLockdown() or not tradeOpen or not D or T.call(D.IsTradeSkillLinked) or T.call(D.IsTradeSkillGuild) or T.call(D.IsTradeSkillNPC) then return end
 local ids=T.call(D.GetAllRecipeIDs) or T.call(D.GetFilteredRecipeIDs)
 if not ids then return end
 local prof=T.call(D.GetBaseProfessionInfo)
 local title=prof and (prof.professionName or prof.name) or "Profesión"
 if prof and title~="Profesión" then me.prof[title]=prof.skillLevel or prof.skillLevelCurrent or true end
 for _,id in ipairs(ids) do
  local info=T.call(D.GetRecipeInfo,id)
  if info then
   local label=info.name or (LL("Receta").." "..id)
   readCD(id,label,title)
   local s=T.call(D.GetRecipeSchematic,id,false)
   if s and s.outputItemID and s.outputItemID>0 and s.reagentSlotSchematics then
    local r={name=label,prof=title,id=s.outputItemID,n=s.quantityMin or 1,mats={}}
    for _,slot in ipairs(s.reagentSlotSchematics) do
     if (slot.reagentType==1 or (not slot.reagentType and slot.required~=false)) and (slot.quantityRequired or 0)>0 then
      local choices={}
      for _,alt in ipairs(slot.reagents or {}) do if alt.itemID then table.insert(choices,alt.itemID) end end
      if #choices==0 then r.incomplete=true end
      r.mats[#r.mats+1]={n=slot.quantityRequired,ids=choices}
     end
    end
    r.learned=info.learned r.source=info.sourceText r.skill=info.minSkillLineRank me.recipes[id]=r
   end
  end
 end
 changed()
end
local tradePending=false
local function delayed()
 if tradePending then return end
 tradePending=true C_Timer.After(.55,function() tradePending=false recipes() end)
end
function T.margin(r,price)
 local cost,known,lines=0,not r.incomplete,{}
 for _,mat in ipairs(r.mats) do
  local best,id
  for _,key in ipairs(mat.ids) do
   local p=price(key)
   if p and (not best or p<best) then best=p id=key end
  end
  if not best then known=false else cost=cost+best*mat.n end
  lines[#lines+1]=(id or mat.ids[1]) and (T.name(id or mat.ids[1]).." ×"..mat.n.."    "..T.money(best and best*mat.n)) or LL("Material desconocido")
 end
 local unit=price(r.id)
 local net=unit and math.floor(unit*r.n*(100-db.cut)/100)
 return known and cost or nil,net,known and net and net-cost or nil,lines
end
T.on("PLAYER_LOGIN",function()
 S.db.tools=S.db.tools or {chars={},names={},cut=5}
 db=S.db.tools T.db=db db.cities=db.cities or {}
 T.who=UnitName("player").."-"..GetRealmName()
 db.chars[T.who]=db.chars[T.who] or {history={},bags={},bank={},runs={},resets={},locks={},prof={},recipes={},cds={},keys={}}
 me=db.chars[T.who] T.me=me
 if S.enabled("Alts") or S.enabled("Craft") then bags() end
 if S.enabled("BiS") or S.enabled("Alts") then setupTips() end
end)
T.on("PLAYER_LOGIN",function()
 if S.enabled("Alts") or S.enabled("Craft") then
T.on("BAG_UPDATE_DELAYED",bags)
T.on("BANKFRAME_OPENED",function() bankOpen=true bags() end)
 T.on("BANKFRAME_CLOSED",function() bankOpen=false end) T.on("PLAYERBANKSLOTS_CHANGED",bags)
 end
 if S.enabled("Craft") or S.enabled("Cooldowns") then
T.on("TRADE_SKILL_SHOW",function() tradeOpen=true delayed() end)
T.on("TRADE_SKILL_CLOSE",function() tradeOpen=false end)
for _,e in ipairs({"TRADE_SKILL_LIST_UPDATE","TRADE_SKILL_DATA_SOURCE_CHANGED","NEW_RECIPE_LEARNED"}) do T.on(e,delayed) end
T.on("UNIT_SPELLCAST_SUCCEEDED",function(_,unit,_,id)
 if unit~="player" or not me or not D or not T.safe(id) then return end
 local r=me.recipes[id] or me.cds[id]
 if r then
  C_Timer.After(.4,function() readCD(id,r.name,r.prof) changed() end)
 end
 if tradeOpen then delayed() end
end)
 end
end)
local function expired()
 if not me or not S.enabled("Cooldowns") or me.muteCD then return end
 for _,r in pairs(me.cds) do
  if not r.notified and r.ends<=time() then
   r.notified=true T.say(LL("Profesión disponible")..": "..r.name)
  end
 end
end
T.on("PLAYER_LOGIN",function() expired() C_Timer.NewTicker(30,expired) end)
T.on("PLAYER_REGEN_ENABLED",function() if tradeOpen then delayed() end end)
T.scan=recipes
local W=S.widgets
function S.options(key,title,fields,refresh,after)
 local f
 S.page(key,function(msg)
  if after and after(msg) then return end
  if not f then
   f=S.window("RUI"..key,title,560,114+#fields*36)
   local function update()
    for _,a in ipairs(fields) do
     if a.b then a.b.caption:SetText(type(a[2])=="function" and a[2]() or a[2]) end
    end
    if refresh then f.note:SetText(refresh() or "") end
   end
   f.note=W.text(f,15,62+#fields*36,530,"",13)
   for i,a in ipairs(fields) do
    local y=61+(i-1)*36 W.text(f,16,y,245,a[1],15)
    if a[4] then
     S.field(f,267,y,276,tostring(a[2]()),function(s)
      if a[4]=="text" then a[3](s:gsub("|","")) elseif tonumber(s) and tonumber(s)>=a[4] and tonumber(s)<=a[5] then a[3](tonumber(s)) end
      update()
     end)
    else a.b=W.button(f,267,y,276,"",function() a[3]() update() end) end
   end
   f:SetScript("OnShow",update)
  end
  f:Show()
 end)
end
function S.toggle(key,label,reverse,cb)
 return {label,function() return (not not T.me[key])~= (reverse==true) and "|cff57dbcb"..LL("Activado").."|r" or LL("Desactivado") end,function() T.me[key]=not T.me[key] if cb then cb() end end}
end
function S.color(d,k)
 local nextKey=k.."Index" d[nextKey]=(d[nextKey] or 0)%5+1
 d[k]=({{.34,.86,.8},{1,.35,.23},{1,1,1},{.12,1,.22},{.96,.74,.43}})[d[nextKey]]
end
function S.browser(key,title,fetch,controls)
 local p=S.window("RUI"..key,title,796,554)
 local rows,offset,q={},0,""
 local foot=W.text(p,16,518,760,"",13)
 local function draw()
  local data,summary=fetch() local list={}
  for _,v in ipairs(data) do if strlower(v[1].." "..(v[2] or "").." "..(v[3] or "")):find(q,1,true) then list[#list+1]=v end end
  offset=math.max(0,math.min(#list-10,offset))
  for i,b in ipairs(rows) do
   local r=list[offset+i] b:SetShown(r~=nil) b.data=r
   if r then
    b.pic:SetTexture(r.icon or (r.id and T.call(C_Item and C_Item.GetItemIconByID or GetItemIcon,r.id)) or 134400)
    b.a:SetText(r[1]) b.b:SetText(r[2] or "") b.c:SetText(r[3] or "")
   end
  end
  foot:SetText(#list.."   ·   "..(summary or ""))
 end
 local e=S.field(p,15,61,186,"",function(s) q=strlower(s) offset=0 draw() end)
 local hint=W.text(e,7,3,155,"|cff969ba2"..LL("Buscar…").."|r")
 e:HookScript("OnTextChanged",function() hint:SetShown(e:GetText()=="") end)
 if controls then controls(p,draw) end
 for i=1,10 do
  local b=CreateFrame("Button",nil,p) rows[i]=b b:SetSize(766,39) b:SetPoint("TOPLEFT",15,-98-(i-1)*41)
  W.rect(b,0,0,766,39,.126,.133,.148)
  b.pic=b:CreateTexture(nil,"ARTWORK") b.pic:SetPoint("LEFT",5,0) b.pic:SetSize(31,31)
  b.a=W.text(b,46,8,257,"",15,true) b.b=W.text(b,309,10,244,"",13) b.c=W.text(b,558,10,203,"",13)
  b:SetHighlightTexture(S.white) b:GetHighlightTexture():SetVertexColor(.34,.86,.8,.13)
  b:SetScript("OnEnter",function()
   local r=b.data if not r then return end
   GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
   if r.id then GameTooltip:SetHyperlink("item:"..r.id) else GameTooltip:SetText(r[1]) end
   for _,l in ipairs(r.lines or {}) do GameTooltip:AddLine(l,.86,.88,.92,true) end GameTooltip:Show()
  end)
  b:SetScript("OnLeave",function() GameTooltip:Hide() end)
  b:SetScript("OnClick",function() if b.data.click then b.data.click() draw() end end)
 end
 p:EnableMouseWheel(true) p:SetScript("OnMouseWheel",function(_,d) offset=offset-d draw() end)
 p:SetScript("OnShow",draw)
 local elapsed=0 p:SetScript("OnUpdate",function(_,dt) elapsed=elapsed+dt if elapsed>2 then elapsed=0 draw() end end)
 if key then S.page(key,function() p:Show() end) end
 return p
end

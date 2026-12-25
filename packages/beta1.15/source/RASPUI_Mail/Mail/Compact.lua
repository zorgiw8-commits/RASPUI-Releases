local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Mail") then return end
local _ = ...
local S = _G.RASPUIShared
if S.legacy.Mail then return end
local M=S.Mail
local text,button,rect,font=M.ui.text,M.ui.button,M.ui.rect,M.ui.font
local root,body,more,title,count,empty,search,hint,nav,all,open,back,gold,stop
local rows,tabs={},{}
local view,page,anchor="box",1
local pages=1
local function tip(b,s)
 b:SetScript("OnEnter",function(self)
  GameTooltip:SetOwner(self,"ANCHOR_RIGHT") GameTooltip:SetText(s) GameTooltip:Show()
 end)
 b:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
local function money(v) return v>0 and M.money(v,11) or "" end
local function selected()
 for i,v in pairs(M.sel) do if v and M.list[i] then return true end end
 return false
end
local function run(mode,force,sales)
 if M.busy or M.sending() or view~="box" then return end
 if mode=="gold" then M.takeAllGold(sales) return end
 M.visible={}
 for i in ipairs(M.list) do M.visible[i]=true end
 M.run(mode,force)
end
local function selectRow(b)
 local r=b.entry
 if not r or M.busy or view~="box" or M.list[r.i]~=r then return end
 local from=IsShiftKeyDown() and anchor and M.list[anchor.i]==anchor and anchor.i or r.i
 local value=not M.sel[r.i]
 for j=math.min(from,r.i),math.max(from,r.i) do M.sel[j]=value end
 anchor=r M.drawCompact()
end
local function readRow(b,key)
 local r=b.entry
 if not r or M.busy then return end
 if view=="history" then
  if key=="RightButton" then
   M.confirm(LL("¿Quitar este movimiento del historial local?"),function()
    for i,v in ipairs(M.db.log) do if v==r then table.remove(M.db.log,i) break end end
    M.draw()
   end)
  else M.show("send",r.dir=="out" and r.to or r.from) end
 elseif key=="RightButton" or IsShiftKeyDown() or IsControlKeyDown() then selectRow(b)
 elseif M.list[r.i]==r then
  local bodyText=GetInboxText(r.i)
  StaticPopup_Show("RASPUMAIL_READ",LL("De").." "..r.from.."\n"..r.title.."\n"..(bodyText or LL("Sin texto")))
 end
end
local function makeRow(k)
 local b=CreateFrame("Button","RASPUICompactRow"..k,body)
 b:SetPoint("TOPLEFT",0,-(k-1)*68) b:SetSize(388,66)
 b.bg=rect(b,0,0,388,66,.12,.13,.145)
 b:SetHighlightTexture(S.white) b:GetHighlightTexture():SetVertexColor(.35,.91,.85,.07)
 b:RegisterForClicks("LeftButtonUp","RightButtonUp") b:SetScript("OnClick",readRow)
 b.tick=CreateFrame("Button",nil,b) b.tick:SetSize(28,66) b.tick:SetPoint("LEFT")
 rect(b.tick,7,26,15,15,.36,.38,.4) rect(b.tick,8,27,13,13,.065,.07,.08)
 b.mark=b.tick:CreateTexture(nil,"ARTWORK") b.mark:SetSize(19,19) b.mark:SetPoint("CENTER")
 b.mark:SetTexture("Interface/Buttons/UI-CheckBox-Check")
 b.tick:SetScript("OnClick",function() selectRow(b) end)
 b.who=text(b,32,3,226,"",14,true)
 b.when=text(b,262,5,116,"",12) b.when:SetJustifyH("RIGHT")
 b.subject=text(b,32,22,222,"",12)
 b.amount=text(b,254,21,124,"",12) b.amount:SetJustifyH("RIGHT")
 b.icons={}
 for j=1,16 do
  local icon=CreateFrame("Button",nil,b)
  icon:SetSize(20,20) icon:SetPoint("TOPLEFT",32+(j-1)*22,-41)
  icon.pic=icon:CreateTexture(nil,"ARTWORK") icon.pic:SetAllPoints() icon.pic:SetTexCoord(.07,.93,.07,.93)
  icon.qty=icon:CreateFontString(nil,"OVERLAY","NumberFontNormalSmall") icon.qty:SetPoint("BOTTOMRIGHT",1,0)
  icon:SetScript("OnEnter",function(self)
   local a=self.item
   if not a then return end
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
   if a.link then GameTooltip:SetHyperlink(a.link) else GameTooltip:SetText(a.name) end
   if view=="box" then
    GameTooltip:AddLine((b.entry.c>0 or b.entry.gm) and LL("Usa el buzón original") or LL("Clic para recoger esta pila"),.35,.86,.78)
   end
   GameTooltip:Show()
  end)
  icon:SetScript("OnLeave",function() GameTooltip:Hide() end)
  icon:SetScript("OnClick",function(self)
   if not self.item or not b.entry then return end
   if IsShiftKeyDown() then
    if self.item.link then ChatEdit_InsertLink(self.item.link) end
   elseif view=="box" then
    GameTooltip:Hide()
    if b.entry.c>0 or b.entry.gm then M.say(LL("Para esta carta usa … > Buzón original.")) return end
    M.takeOne(b.entry,self.item)
   end
  end)
  b.icons[j]=icon
 end
 return b
end
local function list()
 if view=="box" then return M.list end
 local q=strlower(search:GetText())
 local out={}
 for _,r in ipairs(M.db.log) do
  if r.dir=="out" or r.dir=="in" or r.dir=="sale" then
   local ok=q=="" or strlower((r.to or "").." "..(r.from or "").." "..(r.title or "")):find(q,1,true)
   if not ok then
    for _,a in ipairs(r.items or {}) do if strlower(a.name or ""):find(q,1,true) then ok=true break end end
   end
   if ok then out[#out+1]=r end
  end
 end
 return out
end
function M.drawCompact()
 if not M.compactActive or not root then return end
 local box=view=="box"
 local history=view=="history"
 local send=view=="send"
 for id,b in pairs(tabs) do
  local active=id==view
  b.fill:SetColorTexture(active and .12 or .075,active and .17 or .08,active and .19 or .09,1)
  b.indicator:SetShown(active)
  b.caption:SetTextColor(active and .34 or .66,active and .86 or .69,active and .80 or .73,1)
  b:SetEnabled(not active)
 end
 body:SetShown(not send) nav:SetShown(not send)
 title:SetText(box and LL("Bandeja de entrada") or send and LL("Enviar correo") or LL("Historial"))
 if send then count:SetText("") return end
 local data=list()
 pages=math.max(1,math.ceil(#data/7)) page=math.max(1,math.min(pages,page))
 local marked=selected()
 local n=0
 for i,v in pairs(M.sel) do if v and M.list[i] then n=n+1 end end
 count:SetText((box and marked and n.." "..LL("marcados").."    " or "")..page.." / "..pages)
 empty:SetShown(#data==0) empty:SetText(history and LL("Sin movimientos") or LL("Buzón vacío"))
 for i,b in ipairs(rows) do
  local r=data[(page-1)*7+i]
  b.entry=r b:SetShown(r~=nil)
  if r then
   b.tick:SetShown(box)
   local checked=box and M.sel[r.i]
   b.mark:SetShown(not not checked)
   if checked then b.bg:SetColorTexture(.08,.22,.21,1)
   elseif i%2==1 then b.bg:SetColorTexture(.124,.131,.146,1)
   else b.bg:SetColorTexture(.1,.106,.12,1) end
   b.who:SetText((box and not r.read and "|cffffd499" or "|cffe8ebed")..(box and "" or (r.dir=="out" and "→ " or "← "))..M.address((box or r.dir~="out") and r.from or r.to).."|r")
   b.subject:SetText("|cffbdc3cb"..(r.title or "").."|r")
   b.when:SetText(history and date("%d/%m/%y  %H:%M",r.time) or (r.days<2 and "|cffff9378"..math.ceil(r.days*24).." h|r" or "|cff93cfb1"..math.ceil(r.days).." "..LL("días").."|r"))
   b.amount:SetText((r.c or 0)>0 and "|cffff9279CR|r  "..money(r.c) or money(r.g or 0))
   for j,icon in ipairs(b.icons) do
    local item=r.items and r.items[j]
    icon.item=item icon:SetShown(item~=nil)
    if item then icon.pic:SetTexture(item.tex or 134400) icon.qty:SetText((item.n or 1)>1 and item.n or "") end
   end
  end
 end
 all:SetShown(box and not M.busy) open:SetEnabled(marked) back:SetEnabled(marked)
 open:SetShown(box and not M.busy)
 back:SetShown(box and not M.busy)
 gold:SetShown(box and not M.busy)
 stop:SetShown(box and M.busy)
 search:SetShown(history)
 nav.prev:SetEnabled(page>1) nav.next:SetEnabled(page<pages)
end
local function move(d)
 page=math.max(1,math.min(pages,page+d)) M.drawCompact()
end
local function build()
 root=CreateFrame("Frame","RASPUICompactMail",MailFrame)
 root:Hide() root:SetSize(408,600) root:SetPoint("TOPLEFT",MailFrame,"TOPLEFT",-2,2)
 root:SetFrameLevel(MailFrame:GetFrameLevel()+80)
 root:EnableMouse(true)
 rect(root,0,0,408,600,.06,.065,.076)
 rect(root,0,0,408,43,.099,.105,.119)
 rect(root,0,42,408,1,.26,.56,.52)
 title=text(root,14,9,185,"",18,true)
 count=text(root,184,14,143,"",12) count:SetJustifyH("RIGHT")
 button(root,336,9,27,"…",function() more:SetShown(not more:IsShown()) end)
 button(root,370,9,27,"×",function() CloseMail() end)
 body=CreateFrame("Frame",nil,root) body:SetSize(388,476) body:SetPoint("TOPLEFT",10,-84)
 body:EnableMouseWheel(true) body:SetScript("OnMouseWheel",function(_,d) move(-d) end)
 empty=text(body,0,208,388,"",15) empty:SetJustifyH("CENTER")
 for i=1,7 do rows[i]=makeRow(i) end
 nav=CreateFrame("Frame",nil,root) nav:SetPoint("TOPLEFT",10,-565) nav:SetSize(388,26)
 nav.prev=button(nav,0,0,30,"<",function() move(-1) end)
 nav.next=button(nav,358,0,30,">",function() move(1) end)
 all=button(nav,35,0,90,"|cff57dbcb"..LL("Abrir todo").."|r",function() M.openAll() end)
 tip(all,LL("Recoge el oro y los objetos de todo el buzón. Omite los contra reembolso y el correo de GM."))
 open=button(nav,130,0,58,LL("Abrir"),function() run("open") end)
 back=button(nav,193,0,75,LL("Devolver"),function() run("back") end)
 gold=button(nav,273,0,80,"|cffffd27a"..LL("Solo oro").."|r",function() run("gold") end)
 tip(gold,LL("Recoge el oro de todo el buzón, aunque haya cartas marcadas. Conserva los objetos."))
 stop=button(nav,92,0,204,LL("Detener recogida"),function() M.stop(LL("Recogida detenida.")) end)
 for _,b in ipairs({nav.prev,all,open,back,gold,nav.next,stop}) do
  local label=b.caption
  label:ClearAllPoints()
  label:SetPoint("CENTER",b,"CENTER",0,0)
  label:SetHeight(b:GetHeight())
  label:SetJustifyH("CENTER")
  label:SetJustifyV("MIDDLE")
 end
 search=CreateFrame("EditBox",nil,nav,"InputBoxTemplate")
 search:SetPoint("TOPLEFT",55,0) search:SetSize(278,25) search:SetAutoFocus(false)
 hint=text(search,5,4,270,"|cff969ba2"..LL("Buscar por nombre, asunto u objeto").."|r",12)
 search:SetScript("OnTextChanged",function(e) hint:SetShown(e:GetText()=="") page=1 M.drawCompact() end)
 search:SetScript("OnEscapePressed",function(e) e:ClearFocus() end)
 -- Connected tab strip, rather than two standalone action buttons.
 rect(root,10,78,388,1,.20,.27,.29)
 for i,p in ipairs({{"box",LL("Recibidos")},{"send",LL("Enviar correo")}}) do
  local id=p[1]
  local b=CreateFrame("Button",nil,root)
  b:SetPoint("TOPLEFT",10+(i-1)*194,-46) b:SetSize(194,31)
  b.fill=rect(b,0,0,194,31,.075,.08,.09)
  b.indicator=rect(b,0,0,194,2,.34,.86,.80)
  b.caption=text(b,0,8,194,p[2],13,true) b.caption:SetJustifyH("CENTER")
  b:SetHighlightTexture("Interface/Buttons/WHITE8X8")
  b:GetHighlightTexture():SetVertexColor(.34,.86,.80,.08)
  b:SetScript("OnClick",function() M.show(id) end)
  tabs[id]=b
 end
 more=CreateFrame("Frame",nil,root)
 more:SetFrameLevel(root:GetFrameLevel()+70) more:SetSize(178,154) more:SetPoint("TOPRIGHT",-45,-37)
 more:EnableMouse(true) rect(more,0,0,178,154,.048,.052,.06) more:Hide()
 local function option(i,s,fn)
  button(more,5,5+(i-1)*30,168,s,function()
   more:Hide()
   if M.busy or M.sending() then M.say(LL("Espera a que termine la operación.")) return end
   fn()
  end)
 end
 option(1,LL("Cobrar ventas de la AH"),function() M.openCompact("box") run("gold",true,true) end)
 option(2,LL("Agenda"),function() M.show("book") end)
 option(3,LL("Vista ampliada"),function() M.show("wide") end)
 option(4,LL("Buzón original"),M.useOriginal)
 option(5,LL("Historial"),function() M.show("history") end)
end
function M.abortCompose()
 if not M.compactActive or view~="send" then return end
 view="box"
 M.composeCompact(root,false)
 M.drawCompact()
end
function M.suspendCompact()
 if not M.compactActive then return end
 if view=="send" then M.composeMode(false) end
 M.compactActive=false
 M.composeCompact(root,false)
 more:Hide() root:Hide() anchor=nil
 M.nativeDraw()
end
function M.useOriginal()
 if not M.open or M.sending() or M.busy then return end
 M.classic=true M.hide() M.suspendCompact() M.nativePage("box")
end
function M.openCompact(id,name)
 if not M.open or not MailFrame or M.classic then return false end
 if M.busy or M.sending() then M.say(LL("Espera a que termine la operación.")) return true end
 if not root then build() end
 if not M.compactActive then
  page=1 anchor=nil
  if search:GetText()~="" then search:SetText("") end
  M.compactActive=true M.hide() M.nativeClose()
  if OpenMailFrame and OpenMailFrame:IsShown() then OpenMailFrame:Hide() end
  local w,h=MailFrame:GetWidth(),MailFrame:GetHeight()
  local scale=math.max(1,math.min(1.25,math.max((w+4)/408,(h+38)/600)))
  root:SetScale(scale)
  root:Show()
 end
 if id=="send" then
  if not M.composeMode(true) then
   M.composeMode(false)
   M.say(LL("No se pudo activar el envío de WoW. Usa el buzón original y arrastra los objetos."))
   id="box"
  end
 elseif view=="send" then M.composeMode(false) end
 if view~=id then page=1 end
 more:Hide() search:ClearFocus()
 view=id
 M.composeCompact(root,view=="send",name)
 M.drawCompact()
 return true
end

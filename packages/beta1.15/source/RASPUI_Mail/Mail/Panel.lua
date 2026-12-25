local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Mail") then return end
local packageName = ...
local Suite = _G.RASPUIShared
if Suite.legacy.Mail then return end
local addon,M=packageName,Suite.Mail
local shell,tab,search,filter,title,sub,status,count,empty,percent,scope
local offset,mode,mine=0,1,false
local rows,nav,actions={}, {}, {}
local sections={{"box",LL("Bandeja de entrada")},{"out",LL("Enviados")},{"in",LL("Recibidos")},{"sale",LL("Ventas de la AH")},{"book",LL("Agenda")}}
local filters={LL("Todos"),LL("Con oro"),LL("Con objetos"),LL("Contra reembolso"),LL("Menos de 48 h")}
local white="Interface/Buttons/WHITE8X8"
local function rect(p,x,y,w,h,r,g,b)
 local t=p:CreateTexture(nil,"BACKGROUND")
 t:SetPoint("TOPLEFT",x,-y) t:SetSize(w,h) t:SetColorTexture(r,g,b,1)
 return t
end
local function font(t,n,b)
 t:SetFont(b and RASPUIShared.bold or RASPUIShared.font,n,"")
end
local function text(p,x,y,w,s,n,b)
 local t=p:CreateFontString(nil,"OVERLAY","GameFontHighlight")
 font(t,n or 13,b) t:SetPoint("TOPLEFT",x,-y) t:SetWidth(w) t:SetJustifyH("LEFT") t:SetWordWrap(false) t:SetText(s)
 return t
end
local function button(p,x,y,w,s,fn)
 local b=CreateFrame("Button",nil,p)
 b:SetPoint("TOPLEFT",x,-y) b:SetSize(w,25)
 rect(b,0,0,w,25,.25,.23,.21)
 b.fill=rect(b,1,1,w-2,23,.135,.142,.159)
 b:SetHighlightTexture(white) b:GetHighlightTexture():SetVertexColor(.93,.67,.39,.2)
 b.caption=text(b,2,4,w-4,s,13) b.caption:SetJustifyH("CENTER")
 b:SetScript("OnClick",fn)
 return b
end
M.ui={rect=rect,text=text,button=button,font=font}
local function scale()
 shell:SetScale(math.min(M.db.scale/100,UIParent:GetWidth()/948,UIParent:GetHeight()/624))
 percent:SetText(M.db.scale.."%")
end
StaticPopupDialogs.RASPUMAIL_READ={text="%s",button1=OKAY,timeout=0,whileDead=true,hideOnEscape=true}
StaticPopupDialogs.RASPUMAIL_CONFIRM={text="%s",button1=YES,button2=NO,timeout=0,whileDead=true,hideOnEscape=true,
 OnAccept=function(_,fn) if fn then fn() end end,preferredIndex=3}
function M.confirm(msg,fn) StaticPopup_Show("RASPUMAIL_CONFIRM",msg,nil,fn) end
local form,sendTab
local pages={}
local function compose(name)
 if not M.open then M.say(LL("Acércate a un buzón y ábrelo para enviar correo.")) return end
 if M.busy or M.sending() then M.say(LL("Espera a que termine la operación en curso.")) return end
 M.show("send",name)
end
local function sendShowing(on)
 if SetSendMailShowing and M.open then
  pcall(SetSendMailShowing,on or (SendMailFrame and SendMailFrame:IsShown()) or false)
 end
end
local function wipe(all)
 if not form then return end
 form.clearing=true
 form.token={}
 form.to:SetText("")
 form.to:ClearFocus()
 for _,e in ipairs(form.fields) do
  e:ClearFocus()
  if all then e:SetText("") end
 end
 if all then form.cod=false form.auto=nil form.generated=nil form.manualBody=nil form.order=nil end
 form.clearing=false
end
local function fillRecipient(name)
 if name and name~="" then form.to:SetText(name)
 elseif form.to:GetText()=="" then form.to:SetText(M.lastRecipient()) end
 if form.to:GetText()~="" then form.subject:SetFocus() else form.to:SetFocus() end
end
local function outgoing()
 local a=M.attachments()
 local key={}
 for _,v in ipairs(a) do
  key[#key+1]=table.concat({v.slot,v.id or v.name,v.n,v.link or ""},":")
 end
 return a,table.concat(key,";")
end
local function paintSend()
 local a=M.attachments()
 local message=M.updateMessage(form,a)
 local by={}
 for _,v in ipairs(a) do by[v.slot]=v end
 for i,b in ipairs(form.slots) do
  local v=by[i]
  b.pic:SetShown(v~=nil) b.num:SetText(v and v.n>1 and v.n or "")
  if v then b.pic:SetTexture(v.tex or 134400) end
 end
 if form.subject:GetText()=="" or form.subject:GetText()==form.auto then
  local v=a[1]
  form.auto=v and (v.name..(v.n>1 and " ("..v.n..")" or "")) or message or ""
  form.subject:SetText(form.auto)
 end
 form.mode.caption:SetText(form.cod and "|cffffb168"..LL("Contra reembolso").."|r" or LL("Enviar dinero"))
 form.fee:SetText(LL("Franqueo").."    "..M.money(GetSendMailPrice and GetSendMailPrice() or 0))
 form.submit.caption:SetText(M.sending() and LL("Enviando…") or "|cff57dbcb"..LL("Enviar").."|r")
 form.submit:SetEnabled(not M.sending())
 local info=form.info or status
 info:SetText(#a.." / "..#form.slots.." "..LL("adjuntos").."     •     "..(form.cod and LL("El destinatario pagará el importe indicado.") or LL("El dinero se enviará al destinatario.")))
end
function M.sendResult(ok)
 if not form then return end
 if ok then
  local current=form.to:GetText()
  wipe(true)
  if M.open and tab=="send" and form:IsVisible() then
   if current~="" and M.address(current)~=M.lastRecipient() then fillRecipient(current)
   else fillRecipient() end
  end
 end
 if ok then M.say(LL("Correo enviado.")) else M.say(LL("No se pudo enviar. Revisa los adjuntos y el destinatario.")) end
 M.draw()
end
function M.closeDraft() wipe(true) end
local function readDraft()
 local function clean(e) return (e:GetText():gsub("^%s+",""):gsub("%s+$","")) end
 local to,title=M.address(clean(form.to)),clean(form.subject)
 local body=form.body:GetText()
 local g,s,c=tonumber(form.gold:GetText()) or 0,tonumber(form.silver:GetText()) or 0,tonumber(form.copper:GetText()) or 0
 if to=="" or to:find("%-$") or to:find("[|%c]") then return nil,LL("Escribe un destinatario válido.") end
 if title=="" then return nil,LL("Escribe el asunto.") end
 if s>99 or c>99 or g<0 or s<0 or c<0 then return nil,LL("Plata y cobre deben estar entre 0 y 99.") end
 local amount=g*10000+s*100+c
 local a,key=outgoing()
 if form.cod and (#a==0 or amount==0) then return nil,LL("Para cobrar un reembolso añade objetos e indica un importe.") end
 local fee=GetSendMailPrice and GetSendMailPrice() or 0
 if GetMoney() < fee+(form.cod and 0 or amount) then return nil,LL("No tienes dinero suficiente para el envío.") end
 return {to=to,title=title,body=body,g=form.cod and 0 or amount,c=form.cod and amount or 0,fee=fee,items=a,key=key}
end
local function submit()
 if M.sending() or not M.open or M.busy then return end
 local d,err=readDraft()
 if not d then M.say(err) return end
 local session,token=M.session,{}
 form.token=token
 local names={}
 for _,v in ipairs(d.items) do names[#names+1]=v.name.." ×"..v.n end
 local summary=LL("¿Enviar a").." |cff57dbcb"..d.to.."|r?\n"..d.title:gsub("|","||").."\n"..(#names>0 and table.concat(names,", ") or LL("Sin adjuntos"))
 summary=summary.."\n"..(d.c>0 and LL("Cobrar al destinatario")..": "..M.money(d.c) or LL("Dinero enviado")..": "..M.money(d.g)).."\n"..LL("Franqueo")..": "..M.money(d.fee)
 M.confirm(summary,function()
  if not M.open or session~=M.session or form.token~=token or tab~="send" or not form:IsVisible() or M.sending() or M.busy then return end
  form.token={}
  local now=readDraft()
  for _,k in ipairs({"to","title","body","key","g","c","fee"}) do
   if not now or now[k]~=d[k] then M.say(LL("El borrador ha cambiado. Revisa el envío y confirma de nuevo.")) return end
  end
  M.dispatch(d)
  M.draw()
 end)
end
local function bindAlts()
 local e=form.to
 local menu=CreateFrame("Frame",nil,form,"BackdropTemplate")
 form.suggestions=menu
 menu:SetPoint("TOPLEFT",e,"BOTTOMLEFT",-86,-2) menu:SetClampedToScreen(true)
 menu:SetFrameLevel(form:GetFrameLevel()+30)
 menu:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1})
 menu:SetBackdropColor(.056,.061,.071,1) menu:SetBackdropBorderColor(.49,.37,.24,1)
 menu:EnableMouse(true) menu:EnableMouseWheel(true) menu:Hide()
 local cap=text(menu,10,5,394,"",12)
 local list,buttons,first,selected={}, {},1,0
 local maxRows=8
 local function close()
  menu:Hide() list={} selected=0 first=1
 end
 local function choose(index)
  local alt=list[index]
  if not alt or tab~="send" or not menu:IsShown() or not M.open or M.sending() then return end
  close()
  e:SetText(alt.to)
  form.subject:SetFocus()
 end
 local function render()
  if #list==0 then close() return end
  menu:SetSize(420,30+26*math.min(maxRows,#list))
  cap:SetText("|cff57dbcb"..LL("Personajes y contactos").."|r    "..first.."–"..math.min(#list,first+maxRows-1).." de "..#list..(#list>maxRows and "    •    "..LL("Rueda para ver más") or ""))
  for i,b in ipairs(buttons) do
   local n=first+i-1
   local alt=list[n]
   b:SetShown(alt~=nil)
   if alt then
    b.char:SetText(alt.name) b.realm:SetText(alt.realm)
    if n==selected then b.fill:SetColorTexture(.08,.27,.25,1)
    else b.fill:SetColorTexture(.095,.102,.115,1) end
   end
  end
  menu:Show()
 end
 for i=1,maxRows do
  local b=CreateFrame("Button",nil,menu)
  b:SetSize(408,25) b:SetPoint("TOPLEFT",6,-25-(i-1)*26)
  b.fill=rect(b,0,0,408,25,.095,.102,.115)
  b.char=text(b,7,3,242,"",14,true) b.char:SetTextColor(.91,.73,.54)
  b.realm=text(b,251,4,149,"",12) b.realm:SetJustifyH("RIGHT")
  b:SetHighlightTexture(white) b:GetHighlightTexture():SetVertexColor(.35,.91,.85,.2)
  b:RegisterForClicks("LeftButtonDown")
  b:SetScript("OnClick",function() choose(first+i-1) end)
  buttons[i]=b
 end
 menu:SetScript("OnMouseWheel",function(_,d)
  first=math.max(1,math.min(first-d,#list-maxRows+1)) selected=0 render()
 end)
 e:HookScript("OnTextChanged",function(self,user)
  close()
  if not user or not M.open or tab~="send" or M.sending() then return end
  list=M.altChoices(self:GetText()) render()
 end)
 e:SetScript("OnArrowPressed",function(_,key)
  if not menu:IsShown() or (key~="UP" and key~="DOWN") then return end
  if selected==0 then selected=first else selected=math.max(1,math.min(#list,selected+(key=="UP" and -1 or 1))) end
  first=math.max(selected-maxRows+1,math.min(first,selected)) render()
 end)
 e:SetScript("OnEnterPressed",function()
  if selected>0 then choose(selected) else close() form.subject:SetFocus() end
 end)
 e:SetScript("OnEscapePressed",function(self) if menu:IsShown() then close() else self:ClearFocus() end end)
 e:HookScript("OnEditFocusLost",function()
  C_Timer.After(0,function() if not e:HasFocus() then close() end end)
 end)
 form:HookScript("OnHide",close)
end
local function buildSend(parent)
 form=CreateFrame("Frame",nil,parent or shell)
 form:SetSize(380,490)
 form:SetPoint("TOPLEFT",parent and 14 or 350,parent and -92 or -94) form:Hide()
 form.info=text(form,4,451,374,"",12)
 form.fields={} form.slots={} form.cod=false
 local function field(key,x,y,w,max,numeric)
  local e=CreateFrame("EditBox",nil,form,"InputBoxTemplate")
  e:SetSize(w,26) e:SetPoint("TOPLEFT",x,-y) e:SetAutoFocus(false)
  e:SetMaxLetters(max) font(e,14)
  if numeric then e:SetNumeric(true) end
  e:SetScript("OnEscapePressed",function(s) s:ClearFocus() end)
  form.fields[#form.fields+1]=e form[key]=e
 end
 text(form,4,5,73,LL("Para"),14,true)
 field("to",72,0,213,77)
 button(form,294,0,82,LL("Agenda"),function() M.show("book") end)
 text(form,4,43,73,LL("Asunto"),14,true)
 field("subject",72,38,304,64)
 text(form,4,81,120,LL("Mensaje"),14,true)
 rect(form,4,107,372,112,.094,.1,.116)
 local scroll=CreateFrame("ScrollFrame",nil,form,"UIPanelScrollFrameTemplate")
 scroll:SetSize(336,101) scroll:SetPoint("TOPLEFT",12,-112)
 local body=CreateFrame("EditBox",nil,scroll)
 form.body=body form.fields[#form.fields+1]=body
 body:SetSize(332,101) body:SetMultiLine(true) body:SetAutoFocus(false) body:SetMaxLetters(500) font(body,14)
 body:SetScript("OnEscapePressed",function(s) s:ClearFocus() end)
 body:SetScript("OnTextChanged",function(_,user) if user then form.manualBody=true end end)
 scroll:SetScrollChild(body)
 scroll:SetScript("OnMouseDown",function() body:SetFocus() end)
 text(form,4,231,370,LL("Adjuntos   ·   Arrastra desde las bolsas. Clic derecho para retirar."),13)
 for i=1,math.min(12,ATTACHMENTS_MAX_SEND or 12) do
  local b=CreateFrame("Button",nil,form)
  b:SetSize(28,28) b:SetPoint("TOPLEFT",4+31*(i-1),-259)
  rect(b,0,0,28,28,.38,.30,.21) rect(b,1,1,26,26,.091,.099,.111)
  b.pic=b:CreateTexture(nil,"ARTWORK") b.pic:SetPoint("CENTER") b.pic:SetSize(24,24)
  b.num=b:CreateFontString(nil,"OVERLAY","NumberFontNormalSmall") b.num:SetPoint("BOTTOMRIGHT",-2,3)
  b:RegisterForClicks("LeftButtonUp","RightButtonUp")
  local function interact(_,key)
   if not M.open or M.sending() or M.busy then return end
   local cursor=GetCursorInfo()
   if key=="RightButton" then
    if not cursor and GetSendMailItem(i) then ClickSendMailItemButton(i,true) end
   elseif cursor=="item" or not cursor and GetSendMailItem(i) then ClickSendMailItemButton(i) end
   M.draw()
  end
  b:SetScript("OnReceiveDrag",interact) b:SetScript("OnClick",interact)
  b:SetScript("OnEnter",function(self)
   local link=GetSendMailItemLink and GetSendMailItemLink(i)
   if link then GameTooltip:SetOwner(self,"ANCHOR_TOP") GameTooltip:SetHyperlink(link) GameTooltip:Show() end
  end)
  b:SetScript("OnLeave",function() GameTooltip:Hide() end)
  form.slots[i]=b
 end
 form.mode=button(form,4,302,145,LL("Enviar dinero"),function()
  if not M.sending() then form.cod=not form.cod M.draw() end
 end)
 for i,v in ipairs({{"gold","Gold"},{"silver","Silver"},{"copper","Copper"}}) do
  local x=4+(i-1)*127
  text(form,x+8,350,27,Suite.coin(v[2],16),16) field(v[1],x+36,346,76,i==1 and 6 or 2,true)
 end
 local function moneyChanged()
  if not form.clearing and tab=="send" and M.open and not M.sending() then paintSend() end
 end
 for _,e in ipairs({form.gold,form.silver,form.copper}) do e:HookScript("OnTextChanged",moneyChanged) end
 for i,e in ipairs(form.fields) do
  e:SetScript("OnTabPressed",function() form.fields[i%#form.fields+1]:SetFocus() end)
 end
 bindAlts()
 form.fee=text(form,4,402,202,"",14)
 form.submit=button(form,214,398,162,LL("Enviar"),submit)
end
function M.composeCompact(parent,on,name)
 if not on then
  if form and tab=="send" then
   wipe(false) form:Hide() tab="box"
  end
  return
 end
 if not form then buildSend(parent) end
 tab="send" form:Show() paintSend()
 fillRecipient(name)
end
local function matches(r,q)
 if mode==2 and r.g==0 or mode==3 and #r.items==0 or mode==4 and r.c==0 or mode==5 and (not r.days or r.days>=2) then return false end
 if q=="" then return true end
 local s=r.from.." "..r.to.." "..r.title.." "..(r.invoice or "")
 for _,v in ipairs(r.items) do s=s.." "..v.name end
 return strlower(s):find(q,1,true)
end
local function totals()
 local today=date("%Y%m%d")
 local t=date("*t") t.hour=12
 local monday=date("%Y%m%d",time(t)-((t.wday+5)%7)*86400)
 local d,w,a=0,0,0
 for who,days in pairs(M.db.sales) do
  if not mine or who==M.me then
   for k,v in pairs(days) do
    if k==today then d=d+v end
    if k>=monday then w=w+v end
    a=a+v
   end
  end
 end
 return LL("Hoy").."   "..M.money(d).."      •      "..LL("Desde el lunes").."   "..M.money(w).."      •      "..LL("Total").."   "..M.money(a)
end
local function remove(r)
 local book=tab=="book"
 M.confirm(book and (LL("¿Quitar de la agenda a").." "..r.to.."?") or LL("¿Eliminar esta entrada del historial local?"),function()
  if book then M.db.book[r.to]=nil else
   for i,v in ipairs(M.db.log) do if v==r then table.remove(M.db.log,i) break end end
  end
  M.draw()
 end)
end
local function click(b,key)
 local r=b.r
 if not r then return end
 if tab=="box" then
  if M.busy then return end
  if key=="RightButton" then
   if M.open then
    local body=GetInboxText(r.i)
    StaticPopup_Show("RASPUMAIL_READ",LL("De").." "..r.from.."\n"..r.title.."\n"..(body or LL("Sin texto")))
   end
  else M.sel[r.i]=not M.sel[r.i] M.draw() end
 elseif key=="RightButton" then remove(r)
 elseif tab~="sale" then compose(tab=="in" and r.from or r.to) end
end
local function row(k)
 local b=CreateFrame("Button",nil,shell)
 b:SetPoint("TOPLEFT",211,-144-(k-1)*59) b:SetSize(705,58)
 b.bg=rect(b,0,0,705,58,.098,.103,.116)
 b.line=rect(b,0,0,2,58,.29,.76,.71)
 b:SetHighlightTexture(white) b:GetHighlightTexture():SetVertexColor(.93,.67,.39,.1)
 b:RegisterForClicks("LeftButtonUp","RightButtonUp") b:SetScript("OnClick",click)
 b.tick=CreateFrame("Frame",nil,b) b.tick:SetSize(16,16) b.tick:SetPoint("LEFT",7,0)
 rect(b.tick,0,0,16,16,.48,.37,.25) rect(b.tick,1,1,14,14,.05,.06,.07)
 b.mark=b.tick:CreateTexture(nil,"ARTWORK") b.mark:SetAllPoints() b.mark:SetTexture("Interface/Buttons/UI-CheckBox-Check")
 b.date=text(b,32,3,118,"",12) b.name=text(b,153,2,295,"",14,true)
 b.other=text(b,448,3,248,"",12) b.other:SetJustifyH("RIGHT")
 b.subject=text(b,32,20,482,"",12)
 b.value=text(b,511,23,185,"",13) b.value:SetJustifyH("RIGHT")
 b.icons={}
 for i=1,16 do
  local x=CreateFrame("Button",nil,b) x:SetSize(20,20) x:SetPoint("TOPLEFT",32+(i-1)*23,-36)
  x.pic=x:CreateTexture(nil,"ARTWORK") x.pic:SetAllPoints() x.pic:SetTexCoord(.07,.93,.07,.93)
  x.n=x:CreateFontString(nil,"OVERLAY","NumberFontNormalSmall") x.n:SetPoint("BOTTOMRIGHT",2,0)
  x:SetScript("OnEnter",function(self)
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
   if self.a.link then GameTooltip:SetHyperlink(self.a.link) else GameTooltip:SetText(self.a.name) end
   if tab=="box" and b.r then
    GameTooltip:AddLine((b.r.c>0 or b.r.gm) and LL("Abrir en el buzón de WoW") or LL("Clic para recoger solo este adjunto"),.34,.86,.8)
    if self.a.link then GameTooltip:AddLine(LL("Mayús + clic para enlazar"),.9,.9,.9) end
   end
   GameTooltip:Show()
  end)
  x:SetScript("OnLeave",function() GameTooltip:Hide() end)
  x:SetScript("OnClick",function(self)
   if not self.a then return end
   if IsShiftKeyDown() then
    if self.a.link then ChatEdit_InsertLink(self.a.link) end
    return
   end
   if tab=="box" then
    GameTooltip:Hide()
    M.takeOne(b.r,self.a)
   else click(b,"LeftButton") end
  end)
  b.icons[i]=x
 end
 return b
end
function M.draw()
 M.nativeDraw()
 if M.compactActive then
  M.drawCompact()
  if tab=="send" and form then paintSend() end
 end
 if not shell or not shell:IsShown() then return end
 local writing=tab=="send"
 if form then form:SetShown(writing) end
 for _,b in ipairs(pages) do b:SetShown(not writing) end
 search:SetShown(not writing) count:SetShown(not writing)
 sendTab.fill:SetColorTexture(writing and .07 or .135,writing and .32 or .142,writing and .29 or .159,1)
 if writing then
  for _,b in ipairs(nav) do b.fill:SetColorTexture(.135,.142,.159,1) end
  for _,b in ipairs(rows) do b:Hide() end
  for _,b in ipairs(actions) do b:Hide() end
  filter:Hide() scope:Hide() empty:Hide()
  title:SetText(LL("Enviar correo"))
  sub:SetText(LL("Escribe una letra para ver tus alters. Elige con clic o con las flechas y Enter."))
  paintSend()
  return
 end
 local box,book=tab=="box",tab=="book"
 local list,q={},strlower(search:GetText())
 if book then
  for who in pairs(M.db.book) do
   if who~=M.me and strlower(who):find(q,1,true) then list[#list+1]={from=M.me,to=who,title=LL("Clic para escribir"),items={},g=0,c=0} end
  end
  table.sort(list,function(a,b) return a.to<b.to end)
 else
  for _,r in ipairs(box and M.list or M.db.log) do
   if (box or r.dir==tab and (not mine or r.from==M.me or r.to==M.me)) and matches(r,q) then list[#list+1]=r end
  end
 end
 M.filtered=list
 M.visible={}
 if box then for _,r in ipairs(list) do M.visible[r.i]=true end end
 offset=math.max(0,math.min(offset,#list-7))
 for i,v in ipairs(sections) do
  if tab==v[1] then title:SetText(v[2]) nav[i].fill:SetColorTexture(.31,.23,.16,1)
  else nav[i].fill:SetColorTexture(.135,.142,.159,1) end
 end
 sub:SetText(tab=="sale" and totals() or book and LL("Escribe un nombre o Nombre-Reino y pulsa Añadir.") or box and LL("Clic en un objeto para recogerlo. Marca la fila para usar Open o Return. Abrir todo usa todo el filtro.") or LL("Buscar por nombre, asunto u objeto   •   Shift + clic en un objeto para enlazarlo"))
 count:SetText(box and (#list.." / "..(M.total or #list)) or (#list.." "..LL("registros")))
 empty:SetText(box and not M.open and LL("Abre un buzón para consultar el correo.") or LL("Sin resultados"))
 empty:SetShown(#list==0)
 filter:SetShown(not book) filter.caption:SetText(filters[mode])
 scope:SetShown(not book and not box) scope.caption:SetText(mine and LL("Personaje") or LL("Cuenta"))
 for _,b in ipairs(actions) do b:SetShown(b.kind==(box and "box" or book and "book" or "history")) end
 local n=0
 for _,v in pairs(M.sel) do if v then n=n+1 end end
 status:SetText(box and ((M.busy and LL("Procesando…") or n.." "..LL("marcados")).."     •     "..LL("Sesión").."   "..M.money(M.gold).."     •     "..LL("Clic derecho para leer")) or (tab=="sale" and LL("Importes cobrados de la AH. Los totales se conservan al borrar el historial.") or LL("Clic para escribir   •   Clic derecho para quitar del registro local")))
 for k,b in ipairs(rows) do
  local r=list[offset+k] b.r=r b:SetShown(r~=nil)
  if r then
   local checked=box and M.sel[r.i]
   b.tick:SetShown(box) b.mark:SetShown(not not checked) b.line:SetShown(not not checked)
   if checked then b.bg:SetColorTexture(.08,.22,.21,1)
   elseif k%2==0 then b.bg:SetColorTexture(.098,.103,.116,1) else b.bg:SetColorTexture(.073,.079,.089,1) end
   b.date:SetText(book and LL("CONTACTO") or box and ("#"..r.i..(r.read and "" or "   •   "..LL("Nuevo"))) or date("%d/%m/%Y %H:%M",r.time))
   b.name:SetText("|cffe9bb8a"..M.address((tab=="out" or book) and r.to or r.from).."|r")
   b.other:SetText(box and ((r.days<2 and "|cffff785e" or "|cff57dbcb")..math.ceil(24*r.days).." "..LL("h restantes").."|r") or book and "" or tab=="out" and LL("De").." "..M.address(r.from) or LL("Para").." "..M.address(r.to))
   b.subject:SetText(r.title)
   b.value:SetText(r.c>0 and "|cffff785e"..LL("Contra reembolso").."  "..M.money(r.c).."|r" or r.g>0 and "|cffffcf73"..M.money(r.g).."|r" or "")
   for j,x in ipairs(b.icons) do
    local a=r.items[j] x.a=a x:SetShown(a~=nil)
    if a then x.pic:SetTexture(a.tex or 134400) x.n:SetText(a.n>1 and a.n or "") end
   end
  end
 end
end
local function build()
 shell=CreateFrame("Frame","RaspuMailPanel",UIParent,"BackdropTemplate")
 shell:Hide() shell:SetSize(930,606) shell:SetFrameStrata("DIALOG") shell:SetClampedToScreen(true)
 shell:SetMovable(true) shell:EnableMouse(true) shell:RegisterForDrag("LeftButton")
 shell:SetScript("OnDragStart",shell.StartMoving)
 shell:SetScript("OnDragStop",function(s)
  s:StopMovingOrSizing()
  local x,y=s:GetCenter() local z=s:GetEffectiveScale()/UIParent:GetEffectiveScale()
  M.db.x=(x-UIParent:GetWidth()/2/z)*z M.db.y=(y-UIParent:GetHeight()/2/z)*z
 end)
 shell:SetScript("OnHide",function()
  if tab=="send" then sendShowing(false) end
  wipe(false)
  if M.busy then M.stop(LL("Proceso detenido.")) end
  if M.open and not M.classic and not M.compactActive then
   C_Timer.After(0,function() if M.open and not M.classic and not M.compactActive and not shell:IsShown() then M.openCompact("box") end end)
  end
 end)
 table.insert(UISpecialFrames,"RaspuMailPanel")
 shell:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1})
 shell:SetBackdropColor(.056,.061,.071,1) shell:SetBackdropBorderColor(.49,.37,.24,1)
 local function bar(...) rect(shell,...) end
 bar(1,1,197,604,.082,.086,.096) bar(198,1,1,604,.31,.26,.21)
 bar(199,1,730,92,.091,.099,.111) bar(199,93,730,1,.42,.33,.23)
 bar(199,93,121,2,.29,.76,.71) bar(1,93,197,1,.31,.26,.21)
 bar(1,561,928,1,.31,.26,.21) bar(58,25,1,43,.48,.37,.25)
 text(shell,18,19,39,"|cffe9bb8aR|r",36,true)
 text(shell,74,22,112,"RASPU",21,true) text(shell,74,53,112,"MAIL",12)
 text(shell,18,111,160,"|cffe9bb8aCORREO|r",12)
 for i,v in ipairs(sections) do nav[i]=button(shell,17,137+(i-1)*32,164,v[2],function() M.show(v[1]) end) end
 bar(16,309,164,1,.25,.24,.23)
 sendTab=button(shell,17,327,164,"|cff57dbcb"..LL("Enviar correo").."|r",function() compose() end)
 button(shell,17,359,164,LL("Buzón de WoW"),M.hide)
 text(shell,18,409,160,"|cffe9bb8aESCALA|r",12)
 percent=text(shell,81,443,55,"")
 for _,v in ipairs({-5,5}) do button(shell,v<0 and 17 or 138,439,43,v<0 and "−" or "+",function() M.db.scale=math.max(70,math.min(125,M.db.scale+v)) scale() end) end
 scale() shell:SetPoint("CENTER",UIParent,"CENTER",(M.db.x or 0)/shell:GetScale(),(M.db.y or 0)/shell:GetScale())
 button(shell,17,504,164,"<  "..LL("Panel principal"),function() Suite.home() end)
 text(shell,18,578,165,"|cffe9bb8aRASPU|r    v1.9.1",12)
 title=text(shell,226,17,420,"",23,true) sub=text(shell,227,56,684,"",13)
 button(shell,888,12,28,"X",M.hide)
 search=CreateFrame("EditBox",nil,shell,"InputBoxTemplate") search:SetSize(203,24) search:SetPoint("TOPLEFT",223,-107)
 search:SetAutoFocus(false) font(search,13) search:SetMaxLetters(90)
 search:SetScript("OnEscapePressed",function(s) s:ClearFocus() end)
 search:SetScript("OnTextChanged",function() offset=0 M.sel={} M.draw() end)
 local hint=text(search,5,4,190,"|cff999999"..LL("Buscar…").."|r")
 search:HookScript("OnTextChanged",function(s) hint:SetShown(s:GetText()=="") end)
 filter=button(shell,438,106,108,"",function() mode=mode%(tab=="box" and 5 or 4)+1 offset=0 M.sel={} M.draw() end)
 scope=button(shell,554,106,104,"",function() mine=not mine offset=0 M.draw() end)
 count=text(shell,804,110,110,"") count:SetJustifyH("RIGHT")
 empty=text(shell,284,288,560,"",16) empty:SetJustifyH("CENTER")
 status=text(shell,216,577,485,"",12)
 local function action(kind,x,y,w,s,fn)
  local b=button(shell,x,y,w,s,fn) b.kind=kind actions[#actions+1]=b
 end
 action("box",556,106,108,LL("Abrir"),function() M.run("open") end)
 action("box",671,106,108,LL("Devolver"),function() M.run("back") end)
 action("box",608,21,91,LL("Solo oro"),function() M.takeAllGold() end)
 action("box",705,21,105,LL("Solo objetos"),function() M.run("item",true) end)
 action("box",684,572,110,LL("Abrir todo"),function() M.run("open",true) end)
 action("box",817,21,64,LL("Parar"),function() M.stop(LL("Detenido.")) end)
 action("book",438,106,107,LL("Añadir"),function()
  local who=strtrim(search:GetText())
  if who=="" or who:find("[|%c%d]") then M.say(LL("Revisa el nombre.")) return end
  M.db.book[who]=true search:SetText("") M.draw()
 end)
 action("history",667,106,126,LL("Borrar historial"),function()
  local set={} for _,r in ipairs(M.filtered) do set[r]=true end
  M.confirm(LL("¿Borrar las").." "..#M.filtered.." "..LL("entradas filtradas del historial local?"),function()
   for i=#M.db.log,1,-1 do if set[M.db.log[i]] then table.remove(M.db.log,i) end end M.draw()
  end)
 end)
 for i=1,7 do rows[i]=row(i) end
 shell:EnableMouseWheel(true) shell:SetScript("OnMouseWheel",function(_,d) offset=offset-d M.draw() end)
 for _,v in ipairs({-1,1}) do pages[#pages+1]=button(shell,v<0 and 808 or 865,572,50,v<0 and "<" or ">",function() offset=offset+7*v M.draw() end) end
end
function M.show(id,name)
 if name and id=="send" then name=M.address(name) end
 if M.open and not M.classic and (id=="box" or id=="send" or id=="history") and M.openCompact(id,name) then return end
 if M.compactActive then M.suspendCompact() end
 if (id=="box" or id=="send" or id=="history") and M.nativePage(id,name) then return end
 if id=="history" then id="out" end
 if id=="wide" then id="box" end
 if not shell then build() end
 if id=="send" and not M.open then M.say(LL("Abre el buzón para enviar correo.")) return end
 if id=="send" and not form then buildSend() end
 if tab=="send" or id=="send" then wipe(false) sendShowing(id=="send") end
 tab=id or "out" offset=0 mode=1 M.sel={} search:SetText("") search:ClearFocus()
 shell:Show() M.draw()
 if id=="send" then
  fillRecipient(name)
 end
end
function M.hide() if shell then shell:Hide() end end
function Suite.openMail()
 if shell and shell:IsShown() then M.hide()
 else M.show(M.open and "history" or "out") end
end

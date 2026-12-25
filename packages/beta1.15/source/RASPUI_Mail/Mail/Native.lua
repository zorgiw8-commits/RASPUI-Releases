local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Mail") then return end
local _ = ...
local S = _G.RASPUIShared
if S.legacy.Mail then return end
local M=S.Mail
local root,inbox,bar,history,historyTab,menu,search,summary,auction
local ticks,rows,choices={},{},{}
local last,offset,first,alts=nil,0,1,{}
local function label(p,x,y,w,font)
 local t=p:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
 t:SetPoint("TOPLEFT",x,-y) t:SetWidth(w) t:SetJustifyH("LEFT") t:SetWordWrap(false)
 return t
end
local function panel(p)
 local f=CreateFrame("Frame",nil,p,"BackdropTemplate")
 f:SetBackdrop({bgFile="Interface/Buttons/WHITE8X8",edgeFile="Interface/Buttons/WHITE8X8",edgeSize=1})
 f:SetBackdropColor(.06,.065,.075,1) f:SetBackdropBorderColor(.5,.4,.25,1)
 f:EnableMouse(true) f:Hide()
 return f
end
local function button(p,name,w,caption,fn)
 local b=CreateFrame("Button",name,p,"UIPanelButtonTemplate")
 b:SetSize(w,23) b:SetText(caption) b:SetScript("OnClick",fn)
 return b
end
local function page()
 return math.max(1,tonumber(inbox.pageNum) or 1)
end
local function drawHistory()
 if not history or not history:IsShown() then return end
 local filtered={}
 local q=strlower(search:GetText())
 for _,r in ipairs(M.db.log) do
  if r.dir=="out" then
   local found=q=="" or strlower((r.to or "").." "..(r.from or "").." "..(r.title or "")):find(q,1,true)
   if not found then
    for _,v in ipairs(r.items or {}) do if strlower(v.name or ""):find(q,1,true) then found=true break end end
   end
   if found then filtered[#filtered+1]=r end
  end
 end
 local capacity=math.max(1,math.min(#rows,math.floor((history:GetHeight()-68)/55)))
 offset=math.max(0,math.min(offset,#filtered-capacity))
 summary:SetText(#filtered.." "..LL("envíos"))
 for i,b in ipairs(rows) do
  local r=i<=capacity and filtered[offset+i]
  b.r=r b:SetShown(not not r)
  if r then
   b.who:SetText(M.address(r.to))
   b.when:SetText(date("%d/%m %H:%M",r.time))
   b.subject:SetText((r.title or "").."  |cffaaaaaa· "..M.address(r.from or "").."|r")
   b.money:SetText((r.c or 0)>0 and "CR "..M.money(r.c,10) or (r.g or 0)>0 and M.money(r.g,10) or "")
   for j,icon in ipairs(b.icons) do
    local item=r.items and r.items[j]
    icon.item=item icon:SetShown(item~=nil)
    if item then icon.pic:SetTexture(item.tex or 134400) icon.n:SetText((item.n or 1)>1 and item.n or "") end
   end
  end
 end
end
local function buildHistory()
 history=panel(root)
 history:SetPoint("TOPLEFT",root,"TOPLEFT",9,-62)
 history:SetPoint("BOTTOMRIGHT",root,"BOTTOMRIGHT",-9,9)
 history:SetFrameLevel(root:GetFrameLevel()+40)
 history:EnableMouseWheel(true)
 history:SetScript("OnMouseWheel",function(_,d) offset=offset-d drawHistory() end)
 label(history,10,9,180,"GameFontNormal"):SetText(LL("Correo enviado"))
 summary=label(history,200,10,100)
 search=CreateFrame("EditBox",nil,history,"InputBoxTemplate")
 search:SetPoint("TOPLEFT",16,-28) search:SetSize(174,24) search:SetAutoFocus(false)
 local hint=label(search,2,6,170) hint:SetText("|cffaaaaaa"..LL("Nombre, asunto u objeto").."|r")
 search:SetScript("OnTextChanged",function(e) hint:SetShown(e:GetText()=="") offset=0 drawHistory() end)
 search:SetScript("OnEscapePressed",function(e) e:ClearFocus() history:Hide() end)
 button(history,nil,98,LL("Más opciones"),function() history:Hide() M.show("out") end):SetPoint("TOPLEFT",196,-28)
 for i=1,8 do
  local b=CreateFrame("Button",nil,history)
  b:SetPoint("TOPLEFT",6,-56-(i-1)*55) b:SetPoint("TOPRIGHT",-6,-56-(i-1)*55) b:SetHeight(54)
  local bg=b:CreateTexture(nil,"BACKGROUND") bg:SetAllPoints() bg:SetColorTexture(.14,.15,.17,i%2==0 and .5 or .95)
  b:SetHighlightTexture("Interface/QuestFrame/UI-QuestTitleHighlight")
  b.who=label(b,5,3,179,"GameFontNormalSmall") b.when=label(b,192,3,92)
  b.subject=label(b,5,18,277) b.money=label(b,207,36,96,"GameFontNormalSmall")
  b:RegisterForClicks("LeftButtonUp","RightButtonUp")
  b:SetScript("OnClick",function(self,key)
   local r=self.r
   if not r then return end
   if key=="RightButton" then
    M.confirm(LL("¿Quitar este envío del historial local?"),function()
     for j,v in ipairs(M.db.log) do if v==r then table.remove(M.db.log,j) break end end
     drawHistory()
    end)
   else M.show("send",r.to) end
  end)
  b.icons={}
  for j=1,12 do
   local icon=CreateFrame("Button",nil,b)
   icon:SetSize(16,16) icon:SetPoint("TOPLEFT",5+(j-1)*17,-34)
   icon.pic=icon:CreateTexture(nil,"ARTWORK") icon.pic:SetAllPoints()
   icon.n=icon:CreateFontString(nil,"OVERLAY","NumberFontNormalSmall") icon.n:SetPoint("BOTTOMRIGHT",1,0)
   icon:SetScript("OnEnter",function(self)
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    if self.item.link then GameTooltip:SetHyperlink(self.item.link) else GameTooltip:SetText(self.item.name or "") end
    GameTooltip:Show()
   end)
   icon:SetScript("OnLeave",function() GameTooltip:Hide() end)
   icon:SetScript("OnClick",function(self) if IsShiftKeyDown() and self.item.link then ChatEdit_InsertLink(self.item.link) end end)
   b.icons[j]=icon
  end
  rows[i]=b
 end
 history:SetScript("OnShow",function() offset=0 search:SetText("") drawHistory() end)
 history:SetScript("OnHide",function() search:ClearFocus() end)
end
local function renderAlts()
 first=math.min(math.max(1,first),math.max(1,#alts-7))
 if #alts==0 then menu:Hide() return end
 menu:SetSize(208,27+23*math.min(8,#alts))
 menu.title:SetText(LL("Personajes y contactos").."  ·  "..first.."–"..math.min(first+7,#alts).." / "..#alts)
 for i,b in ipairs(choices) do
  local a=alts[first+i-1]
  b:SetShown(a~=nil)
  if a then b:SetText(a.to) b.to=a.to end
 end
 menu:Show()
end
local function buildAlts()
 local e=SendMailNameEditBox
 menu=panel(SendMailFrame)
 menu:SetPoint("TOPLEFT",root,"TOPRIGHT",2,-54)
 menu:SetFrameStrata("DIALOG") menu:SetClampedToScreen(true)
 menu.title=label(menu,8,7,194,"GameFontNormalSmall")
 menu:EnableMouseWheel(true)
 menu:SetScript("OnMouseWheel",function(_,d) first=first-d renderAlts() end)
 for i=1,8 do
  local b=button(menu,nil,198,"",function(self)
   if not M.open or M.sending() then return end
   menu:Hide() M.choose(self.to) e:ClearFocus()
   if SendMailSubjectEditBox then SendMailSubjectEditBox:SetFocus() end
  end)
  b:SetPoint("TOPLEFT",5,-22-(i-1)*23) b:RegisterForClicks("LeftButtonDown")
  choices[i]=b
 end
 e:HookScript("OnTextChanged",function(self,user)
  if not M.open or M.sending() or not user or self:GetText()=="" then menu:Hide() return end
  local typed=self:GetText()
  local pos=self:GetCursorPosition()
  if pos and pos>0 and pos<#typed then typed=typed:sub(1,pos) end
  first=1 alts=M.altChoices(typed) renderAlts()
 end)
 e:HookScript("OnEditFocusLost",function() C_Timer.After(0,function() if not e:HasFocus() then menu:Hide() end end) end)
 SendMailFrame:HookScript("OnHide",function() menu:Hide() end)
end
local function tickClick(b)
 if not M.open or M.busy or not b.index or M.list[b.index]~=b.entry then M.nativeDraw() return end
 local i=b.index
 local value=not M.sel[i]
 local start=IsShiftKeyDown() and last and M.list[last.i]==last and last.i or i
 for j=math.min(i,start),math.max(i,start) do M.sel[j]=value end
 last=b.entry M.nativeDraw()
end
local function rowAt(i)
 return _G["MailItem"..i.."Button"] or _G["MailItem"..i] or inbox["MailItem"..i]
end
function M.nativeDraw()
 if not bar then return end
 local show=M.open and not M.compactActive and inbox:IsShown() and not history:IsShown()
 bar:SetShown(show)
 historyTab:SetShown(M.open and not M.compactActive or false)
 local per=INBOXITEMS_TO_DISPLAY or 7
 local sum=0
 for _,r in ipairs(M.list) do if r.sale and r.c==0 then sum=sum+r.g end end
 auction.gold=sum
 for i=1,per do
  local row=rowAt(i)
  local tick=ticks[i]
  if row and not tick then
   tick=CreateFrame("CheckButton","RASPUIInboxCheck"..i,inbox,"UICheckButtonTemplate")
   tick:SetSize(23,23) tick:SetPoint("RIGHT",row,"LEFT",0,0)
   tick:SetFrameLevel(math.max(row:GetFrameLevel(),inbox:GetFrameLevel())+8)
   tick:SetClampedToScreen(true)
   tick:SetScript("OnClick",tickClick)
   ticks[i]=tick
  end
  if tick then
   local index=(page()-1)*per+i
   tick.index=index tick.entry=M.list[index]
   tick:SetShown(show and M.list[index]~=nil and row and row:IsShown() or false)
   tick:SetChecked(not not M.sel[index]) tick:SetEnabled(not M.busy)
  end
 end
 drawHistory()
end
local function run(mode,all,sales)
 if M.busy or M.sending() then return end
 if mode=="gold" then M.takeAllGold(sales) return end
 if all then
  M.visible={}
  for i,r in ipairs(M.list) do M.visible[i]=not sales or r.sale end
 end
 M.run(mode,all)
end
local function selectTab(n)
 local t=_G["MailFrameTab"..n] or root["Tab"..n]
 if t and t.Click then t:Click()
 elseif MailFrameTab_OnClick then MailFrameTab_OnClick(nil,n) end
end
function M.nativePage(id,name)
 if not M.open or not root then return false end
 if M.busy or M.sending() then M.say(LL("Espera a que termine el correo en curso.")) return true end
 M.hide() history:Hide()
 if id=="send" then
  if not SendMailFrame:IsShown() then selectTab(2) end
  if not SendMailFrame:IsShown() then M.say(LL("Pulsa Enviar correo en el buzón.")) return true end
  if name then M.choose(name) else SendMailNameEditBox:SetFocus() end
 elseif id=="history" or id=="box" then
  if not inbox:IsShown() then selectTab(1) end
  if id=="history" then history:Show() end
 end
 M.nativeDraw()
 return true
end
function M.launch()
 if root or not MailFrame or not SendMailFrame or not SendMailNameEditBox then return end
 inbox=InboxFrame or MailFrame.InboxFrame
 if not inbox or type(inbox)=="function" then return end
 root=MailFrame
 buildHistory() buildAlts()
 historyTab=button(root,"RASPUIHistoryTab",86,LL("Historial"),function()
  if history:IsShown() then history:Hide() M.nativeDraw()
  else
   if OpenMailFrame and OpenMailFrame:IsShown() then OpenMailFrame:Hide() end
   M.nativePage("history")
  end
 end)
 local second=MailFrameTab2 or root.Tab2
 if second then historyTab:SetPoint("LEFT",second,"RIGHT",3,0)
 else historyTab:SetPoint("TOPRIGHT",root,"BOTTOMRIGHT",-8,-1) end
 for i=1,2 do
  local t=_G["MailFrameTab"..i] or root["Tab"..i]
  if t then t:HookScript("OnClick",function() history:Hide() M.nativeDraw() end) end
 end
 bar=panel(inbox)
 bar:SetSize(316,29) bar:SetPoint("BOTTOM",root,"TOP",0,1) bar:SetClampedToScreen(true)
 local x=3
 local function add(name,w,caption,fn)
  local b=button(bar,"RASPUIInbox"..name,w,caption,fn)
  b:SetPoint("TOPLEFT",x,-3) x=x+w+1
  return b
 end
 add("Open",55,LL("Abrir"),function() run("open") end)
 add("Return",61,LL("Devolver"),function() run("back") end)
 add("All",71,LL("Abrir todo"),function() run("open",true) end)
 add("Gold",43,LL("Oro"),function() run("gold",true) end)
 auction=add("AH",36,"AH",function() run("gold",true,true) end)
 auction:SetScript("OnEnter",function(b)
  GameTooltip:SetOwner(b,"ANCHOR_RIGHT") GameTooltip:SetText(LL("Cobrar ventas de subasta"))
  GameTooltip:AddLine(M.money(b.gold or 0),1,.8,.25) GameTooltip:Show()
 end)
 auction:SetScript("OnLeave",function() GameTooltip:Hide() end)
 add("Stop",39,LL("Parar"),function() if M.busy then M.stop(LL("Detenido.")) end end)
 local function sync() M.nativeDraw() end
 inbox:HookScript("OnShow",sync)
 inbox:HookScript("OnHide",function() history:Hide() sync() end)
 if type(InboxFrame_Update)=="function" then hooksecurefunc("InboxFrame_Update",sync) end
 if type(inbox.Update)=="function" then hooksecurefunc(inbox,"Update",sync) end
 local prev
 bar:SetScript("OnUpdate",function()
  local n=page()
  if n~=prev then prev=n sync() end
 end)
 M.nativeDraw()
end
function M.nativeStatus()
 if not M.open then M.say(LL("Abre el buzón para consultar su estado.")) return end
 if not bar then M.say(LL("1.9.1 • Falta el marco de Blizzard. MailFrame").." "..tostring(MailFrame~=nil)..", InboxFrame "..tostring(inbox~=nil)..LL(", Para").." "..tostring(SendMailNameEditBox~=nil)) return end
 M.say((LL("1.9.1 • Buzón original • página %d • %d filas • %d correos cargados")):format(page(),#ticks,#M.list))
end
function M.nativeClose()
 last=nil
 if history then history:Hide() menu:Hide() M.nativeDraw() end
end

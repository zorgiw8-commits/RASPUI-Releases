local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Mail") or RASPUIShared.legacy.Mail then return end
local M=RASPUIShared.Mail
-- Keep Blizzard's native bag action in charge. Never use an item to attach it.
local active, changing, hooked, watching
local function visible()
 return M.open and MailFrame and MailFrame:IsVisible() and SendMailFrame and SendMailFrame:IsVisible()
end
local function setMode(on)
 local fn=SetSendMailShowing or (C_Mail and C_Mail.SetSendMailShowing)
 if not fn then return true end -- clients that rely on the native tab alone
 changing=true
 local ok,result=pcall(fn,on)
 changing=false
 return ok and result~=false
end
local function selectPage(n)
 local b=_G["MailFrameTab"..n] or MailFrame["Tab"..n]
 if b and b.Click then return pcall(b.Click,b) end
 if MailFrameTab_OnClick then return pcall(MailFrameTab_OnClick,b,n) end
 return false
end
local function stopWriting()
 if not active then return end
 active=nil
 if M.open and M.compactActive then
  M.say(LL("WoW ha desactivado el envío. No uses el clic derecho. Vuelve a abrir Enviar correo."))
  M.abortCompose()
 end
end
local function checkMode()
 if not active then return end
 if active~=M.session or not visible() or not setMode(true) then stopWriting() end
end
local function watch()
 if not hooked then
  SendMailFrame:HookScript("OnHide",stopWriting)
  hooked=true
 end
 if not watching and hooksecurefunc then
  local function changed(on)
   if active and not changing and not on then checkMode() end
  end
  if SetSendMailShowing then watching=pcall(hooksecurefunc,"SetSendMailShowing",changed)
  elseif C_Mail and C_Mail.SetSendMailShowing then watching=pcall(hooksecurefunc,C_Mail,"SetSendMailShowing",changed) end
 end
end
function M.composeMode(on)
 if not on then
  active=nil
  if M.open and MailFrame and MailFrame:IsVisible() and SendMailFrame and SendMailFrame:IsShown() then
   selectPage(1)
  end
  if M.open and not visible() then setMode(false) end
  return true
 end
 if not M.open or not MailFrame or not MailFrame:IsVisible() or not SendMailFrame then return false end
 watch()
 if not visible() then selectPage(2) end
 if not visible() or not setMode(true) then return false end
 active=M.session
 M.recheckCompose()
 return true
end
function M.recheckCompose()
 local session=active
 if not session then return end
 C_Timer.After(0,function() if session==active then checkMode() end end)
end

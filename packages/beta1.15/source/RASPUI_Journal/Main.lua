local LL=RASPUIShared.L or function(key) return key end
local S=RASPUIShared
if not S.enabled("Journal") then return end
local ids={"ForeverDungeonJournal","DungeonJournal"}
local A=C_AddOns or {}
local loaded=A.IsAddOnLoaded or IsAddOnLoaded
local function active()
 if not loaded then return false end
 for _,id in ipairs(ids) do if loaded(id) then return true end end
 return false
end
local function handler()
 -- Invoke the official addon's registered opener, not a RASPUI slash command.
 if not active() then return end
 for _,k in ipairs({"FOREVERDUNGEONJOURNAL","DUNGEONJOURNAL"}) do
  if type(SlashCmdList[k])=="function" then return SlashCmdList[k] end
 end
 for k,v in pairs(_G) do
  if type(k)=="string" and type(v)=="string" and v:lower()=="/dj" then
   local id=k:match("^SLASH_(.-)%d+$")
   if id and id:upper():find("JOURNAL",1,true) and type(SlashCmdList[id])=="function" then return SlashCmdList[id] end
  end
 end
end
local panel,status
local function copyLink()
 local e=panel.link
 e:SetFocus() e:HighlightText()
end
local function openOfficial()
 local fn=handler()
 if not fn then return false end
 local ok=pcall(fn,"")
 return ok
end
local function showHelp()
 if not panel then
  panel=S.window("RASPUIJournalBridge",LL("Diario de aventuras"),580,235)
  local W=S.widgets
  W.text(panel,16,63,548,"ForeverDungeonJournal · Exehn",17,true)
  status=W.text(panel,16,96,548,"",13)
  W.text(panel,16,122,548,LL("Instala o activa el addon oficial desde tu gestor de addons."),13)
  panel.link=S.field(panel,16,148,548,"https://www.curseforge.com/wow/addons/dungeonjournal",function() end)
  panel.link:SetScript("OnEditFocusGained",function(self) self:HighlightText() end)
  W.button(panel,16,191,155,LL("Seleccionar enlace"),copyLink)
  W.button(panel,183,191,185,LL("Abrir diario oficial"),function()
   if openOfficial() then panel:Hide() else status:SetText(active() and LL("Usa el icono del diario oficial en el minimapa.") or LL("Activa el addon oficial y recarga la interfaz.")) end
  end)
 end
 status:SetText(active() and LL("El diario oficial está activo. Usa su icono si no se abre.") or LL("El diario oficial no está cargado."))
 panel:Show()
end
function S.openJournal()
 if openOfficial() then if panel then panel:Hide() end return end
 showHelp()
end

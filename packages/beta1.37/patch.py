from pathlib import Path
import sys
p=Path(sys.argv[1]) if len(sys.argv)>1 else Path("RASPUI_Rutas")
f=p/"Herbs.lua"
s=f.read_text()
def repl(a,b):
 global s
 assert s.count(a)==1, a
 s=s.replace(a,b)
repl('local S=RASPUIShared','local ADDON,NS=...\nlocal S=RASPUIShared')
repl('local W=S.widgets','local W=S.widgets\nlocal Skin=NS and NS.Skin\nif not Skin then return end')
a=s.index('local function label(f,y,font)')
b=s.index('local blanks,picks,chosen',a)
s=s[:a]+'''-- Both professions use the mining skin: same typography, palette, chrome,
-- button states, resize grip, and arrow asset. Observation tools remain separate.
local panelID=legacy and "RUIRoutesHerbs" or "RUIHerbs"
local panel=CreateFrame("Frame",panelID,UIParent,"BackdropTemplate")
panel:SetSize(326,490);panel:SetPoint("RIGHT",UIParent,"RIGHT",-109,-161)
panel:SetFrameStrata("DIALOG");drag(panel)
Skin.Panel(panel,true);Skin.Chrome(panel)
local function text(x,y,w,value,size,bold,wrap)
 local t=Skin.Label(panel,nil,"OVERLAY",bold and "GameFontNormal" or "GameFontHighlight")
 W.font(t,size or 13,bold)
 t:SetPoint("TOPLEFT",x,-y);t:SetWidth(w);t:SetJustifyH("LEFT");t:SetWordWrap(not not wrap);t:SetText(value)
 return t
end
local title=text(12,9,92,"RaspuRutas",16,true)
title:SetTextColor(unpack(Skin.Accent))
local zoneTitle=text(111,11,127,"BURNING STEPPES",12)
zoneTitle:SetTextColor(.864,.828,.744)
local close=Skin.Close(panel,true)
close:ClearAllPoints();close:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-6,-9)
close:SetScript("OnClick",function() panel:Hide() end)
local function button(x,y,w,s,fn,style,h)
 local b=Skin.Button(panel,nil,style)
 b:SetPoint("TOPLEFT",x,-y);b:SetSize(w,h or 22);b:SetText(s)
 b.caption=b:GetFontString();b:SetScript("OnClick",fn)
 return b
end
button(242,6,56,"Inicio",function() panel:Hide();S.home() end)
S.windows[panelID]="RaspuRutas · Herboristería"
table.insert(UISpecialFrames,panelID)
panel:Hide()
S.openHerbs=function() panel:Show() end
local function section(y,title)
 local t=text(12,y,302,title,15,true)
 t:SetTextColor(unpack(Skin.Accent))
end
section(41,"Herboristería · Ruta")
Skin.Block(panel,9,-120,308,54,.126,.133,.148,.78)
local stats=text(15,124,296,"",14,true,true)
local status=text(15,147,296,"",13,false,true)
Skin.Block(panel,12,-182,302,1,.31,.26,.21,1)
section(190,"Observación manual")
local instructions=text(12,301,302,"Marca la planta en tu posición. El botín se registra automáticamente.",12,false,true)
local reminder=text(12,329,302,"Inicio y × mantienen la sesión activa. Usa Pausar para detenerla.",12,false,true)
local info=text(12,357,302,"Sin precios disponibles",12,false,true)
info:SetTextColor(unpack(Skin.Muted))
Skin.Block(panel,12,-389,302,1,.31,.26,.21,1)
local report=text(12,397,302,"Elige capa para comparar observaciones.",13,false,true)
local summary=text(12,430,302,"Sin parejas repetidas",13,false,true)
local hud=CreateFrame("Frame",nil,UIParent);hud:SetPoint("CENTER",0,175);hud:SetSize(210,108);drag(hud);hud:Hide()
local arrow=hud:CreateTexture(nil,"ARTWORK");arrow:SetSize(52,52);arrow:SetPoint("TOP",0,-7);arrow:SetTexture("Interface\\\\AddOns\\\\"..ADDON.."\\\\tmb_arrow")
local function navLabel(y,font,size,color)
 local t=Skin.Label(hud,nil,"OVERLAY",font)
 t:SetPoint("TOP",0,y);t:SetWidth(210);t:SetJustifyH("CENTER")
 W.font(t,size);t:SetTextColor(unpack(color));t:SetShadowColor(0,0,0,1);t:SetShadowOffset(1,-1)
 return t
end
local yards=navLabel(-63,"GameFontHighlight",13,{1,1,1})
local target=navLabel(-80,"GameFontHighlightSmall",13,{.84,.80,.71})
''' + s[b:]
for a,b in [
 ('button(343,369,150,','button(12,459,302,'),
 ('button(17,414,174,','button(12,269,145,'),
 ('button(201,414,125,','button(169,269,145,'),
 ('button(16,89,100,','button(12,65,145,'),
 ('button(122,89,146,','button(169,65,145,'),
 ('button(274,89,100,','button(12,93,145,'),
 ('button(16,225,164,','button(12,215,145,'),
 ('button(186,225,112,','button(169,215,145,'),
 ('button(304,225,92,','button(12,242,145,'),
 ('button(402,225,92,','button(169,242,145,'),
 ('button(380,89,114,','button(169,93,145,'),
 ('status:SetText(run and "Registro activo en Burning" or "Registro en pausa")\nend)','status:SetText(run and "Registro activo en Burning" or "Registro en pausa")\nend,"primary")'),
]: repl(a,b)
# Match mining arrow coloring without modifying route calculations.
repl('hud:Show();arrow:SetRotation(angle)','hud:Show();arrow:SetRotation(angle);arrow:SetVertexColor(.93,.67,.39)')
f.write_text(s)
f=p/"Interface.lua"; s=f.read_text()
# RASPUI is the only minimap launcher; retain master/menu methods.
a=s.index('local minimapButton = CreateFrame("Button", "TMBMinerMinimapButton"')
b=s.index('local function SetMasterEnabled',a)
s=s[:a]+s[b:]
a=s.index('local function ButtonTooltip(self)')
b=s.index('------------------------------------------------------------------------',a)
s=s[:a]+s[b:]
s=s.replace('  RefreshButton()\n','')
a='  PositionMinimapButton()\n  minimapButton:Show()\n  RequestMinimapCollection()\n'
assert a in s
s=s.replace(a,'')
assert 'minimapButton' not in s and 'RefreshButton' not in s
s=s.replace('-- Master switch and minimap launcher','-- Master switch and RASPUI menu entry')
f.write_text(s)
f=p/"RASPUI_Rutas.toc";s=f.read_text();repl('## Version: 2.0.0-beta1.36','## Version: 2.0.0-beta1.37');f.write_text(s)

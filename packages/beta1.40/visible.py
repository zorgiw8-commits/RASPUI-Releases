from pathlib import Path
import sys
root=Path(sys.argv[1])
def change(name,pairs):
 p=root/name;s=p.read_text()
 for a,b in pairs:
  assert s.count(a)==1,(name,a)
  s=s.replace(a,b)
 p.write_text(s)
change("Interface.lua",[
 (' W.rect(browser,16,494,588,1,.31,.26,.21)', ''' W.rect(browser,16,494,588,1,.31,.26,.21)
 -- A persistent control on the mining directory, independent of the selected tab.
 local stop=W.button(browser,16,503,210,"Detener farmeo",function()
  if S.stopRoutes then S.stopRoutes() end
 end)
 stop.fill:SetColorTexture(.28,.11,.12,1)
 stop.caption:SetTextColor(1,.78,.78)'''),
])
change("Herbs.lua",[
 ('panel:SetSize(326,490)','panel:SetSize(326,522)'),
 ('S.windows[panelID]="Rutas · Herboristería"','''local stopButton=button(12,489,302,"Detener farmeo",function()
 if S.stopRoutes then S.stopRoutes() end
end,nil,25)
stopButton:SetBackdropColor(.28,.11,.12,1)
stopButton:SetBackdropBorderColor(.65,.27,.27,1)
stopButton.caption:SetTextColor(1,.78,.78)
S.windows[panelID]="Rutas · Herboristería"'''),
 ('Inicio y × mantienen la sesión activa. Usa Pausar para detenerla.','Inicio y × mantienen la sesión. Usa Detener farmeo para terminar.'),
])
change("RASPUI_Rutas.toc",[("2.0.0-beta1.39","2.0.0-beta1.40")])

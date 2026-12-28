from pathlib import Path
root=Path("RASPUI_Rutas")
p=root/"Utilities.lua"
s=p.read_text()
s=s[:s.index('local function mineralTracking()')]+Path(__file__).with_name('tracking.lua').read_text()+'\n'+s[s.index('-- Known Forever item'):]
p.write_text(s.replace('Find Minerals reminder','Tracking reminder').replace('mineral-tracking','profession tracking'))
p=root/"Interface.lua"
p.write_text(p.read_text().replace('Recordar Buscar minerales','Recordar rastreo de profesiones'))
p=root/"RASPUI_Rutas.toc"
p.write_text(p.read_text().replace('2.0.0-beta1.43','2.0.0-beta1.47'))

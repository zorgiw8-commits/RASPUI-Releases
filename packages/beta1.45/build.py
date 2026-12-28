from pathlib import Path
import shutil
root=Path("RASPUI_Gather")
for name in ["Compass.tga","Panel.lua"]: (root/name).unlink()
shutil.copy(Path(__file__).with_name("Herbs.lua"),root/"Herbs.lua")
p=root/"RASPUI_Gather.toc"
p.write_text(p.read_text().replace("1.44","1.45").replace("Panel.lua\n","").replace("Pulsa Parar para desactivarlo.","Usa /raspugather pausar para desactivarlo.").replace("RASPUI_Rutas, RASPUI, Auctionator","RASPUI"))
p=root/"HerbData.lua"
p.write_text(p.read_text().split("},maps={")[0]+"},maps={}}\n")
p=root/"GuildHerbs.lua"
s=p.read_text().replace("zones[m] and zones[m][k]","m>0 and m<100000 and N.HerbData.plants[k]").replace(" · Parar","").replace("Compartir con hermandad","Sincronización pausada")
s=s.replace("function G.toggle()","function G.setSharing(on)").replace("state.on=not state.on","state.on=on").replace(" if not active() or guild()~=key or not codes[event]", " refresh()\n if not active() or guild()~=key or not codes[event]")
p.write_text(s)
(root/"LEEME.txt").write_text("""Gather 1.45 · Herboristería automática. Sin panel ni flecha. Para navegación utiliza Rutas.
Registra las plantas del catálogo al obtener botín de una veta de hierbas identificada o tras una recolección reconocida con una sola especie. Requiere posición de mapa y aumento de inventario. Omite casos dudosos.
La sincronización por hermandad está activa por defecto. Comparte mapa, coordenadas, hora y especie. Los miembros pueden guardar y reenviar los datos. No se asigna capa. Se conserva el historial.
Opcional: /raspugather muestra el estado, /raspugather pausar y /raspugather activar cambian el intercambio para la hermandad actual. Pausar no elimina las copias previas.
""")

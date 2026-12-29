local db={winterspring={doneMessage="Nos volvemos a casa",villageMessage="Todos en el poblado. ¡Empezamos!"}}
for _,loc in ipairs({"enUS","esES","enGB","esMX"}) do
 RASPUIShared={enabled=function()return true end,db=db,locale=loc}
 dofile("RASPUI_Wintersaber/Config.lua")
 local cfg=db.winterspring
 assert(cfg.doneMessage=="Nos volvemos a casa")
 local en=loc:sub(1,2)=="en"
 assert(cfg.villageMessage==(en and "Everyone is at the village. Let's start!" or "Todos en el poblado. ¡Empezamos!"))
 print(loc,"OK")
end

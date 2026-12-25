local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Debuffs") then return end
local packageName = ...
local Suite = _G.RASPUIShared
if Suite.legacy.Debuffs then return end
local R=Suite.Debuffs
R.catalog={}
R.index={}
function R.add(id,group,alias)
 if R.index[id] then return R.index[id] end
 local info=C_Spell.GetSpellInfo(id)
 if not info then return end
 local item={id=id,group=group,name=info.name,icon=info.iconID,alias=alias or ""}
 R.index[id]=item
 table.insert(R.catalog,item)
 return item
end
R.defaults={11597,9907,1311680,11581,11556,20355,14325}
function R.load()
 local function group(k,ids)
  for _,id in ipairs(ids) do R.add(id,k) end
 end
 R.add(11597,"Guerrero","Sunder Armor Hender armadura")
 R.add(9907,"Druida","Faerie Fire Fuego feérico")
 R.add(1311680,"Brujo","Curse of the Elements Maldición de los elementos")
 R.add(11581,"Guerrero","Thunder Clap Atronar")
 R.add(11556,"Guerrero","Demoralizing Shout Grito desmoralizador")
 R.add(20355,"Paladín","Judgement of Wisdom Sentencia de sabiduría")
 R.add(14325,"Cazador","Hunter's Mark Marca del cazador")
 R.add(11198,"Pícaro","Expose Armor Exponer armadura")
 group("Druida",{17392,9898,24977,8921,1822,1079,9005,339,2637,2908,16922,5211,6795})
 group("Guerrero",{772,12721,12294,1715,12323,7922,12809,676,355,72,20253,20511,1161})
 group("Pícaro",{703,1943,2818,13218,3409,5760,1833,408,2094,1776,6770,1330,18425,14251,16511})
 group("Brujo",{402791,17794,11717,11708,11719,172,980,603,348,18265,18223,6789,5782,5484,710,6358,17800,18273,689,5138,1120,19660})
 group("Cazador",{3043,1978,3034,5116,2974,19386,19306,19185,3355,19229,13812,13797,1265904,24579,24340,1513,19577})
 group("Paladín",{20303,20346,20184,26017,853,20066,10326})
 group("Sacerdote",{589,15258,19285,2944,15407,15487,8122,9484,605,10797,2096})
 group("Mago",{12654,22959,12579,116,122,120,12494,31589,118,12355,18469})
 group("Chamán",{8050,8056,3600,17364})
 group(LL("Objetos"),{21992,11374})
 for _,id in ipairs(R.db.extra) do R.add(id,"Personalizado") end
end

-- IDs de rangos y variantes del catálogo de Naowh Forever 2.6.0 (build 70790).
R.ranks={
 [703]={8631,8632,8633,11289,11290}, [1943]={8639,8640,11273,11274,11275},
 [2818]={2819,11353,11354,25349}, [13218]={13222,13223,13224},
 [408]={8643}, [1776]={1777,8629,11285,11286}, [6770]={2070,11297}, [16511]={17347,17348},
 [11597]={7386,7405,8380,11596,11597,11971,13444,15502,15572,16145,21081,24317,25051,27991,365663},
 [11556]={1160,6190,11554,11555,11556,13730,16244,19778,23511,27579},
 [11581]={6343,8198,8204,8205,11580,11581,13532,413589,461810,461826,461827,461828,461829,461830},
 [11198]={8647,8649,8650,11197,11198},
 [9907]={770,778,6950,9749,9907,13424,13752,16498,20656,21670,1288561,1289452},
 [9898]={99,1735,9490,9747,9898,10968,15727,15971,20753,27551},
 [11717]={704,7658,7659,11717,16231,1225841},
 [1311680]={402792,440892,1311676,1311677,1311680},
 [402791]={402791},
 [17794]={17794},
 [14325]={1130,14323,14324,14325,1213268},
 [20355]={20186,20354,20355,25757},
 [20346]={20185,20344,20345,20346,25752,28775},
 [20303]={20188,20300,20301,20302,20303,21183,25942,456496},
 [15258]={15257,15258},
 [12579]={11180,12579},
 [22959]={22959},
}

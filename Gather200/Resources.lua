local _,N=...
-- Append only. The first 15 indices are already used by the guild protocol.
local plants=N.HerbData.plants
for _,p in ipairs({
 {401,"Peacebloom",2447,1618},{402,"Silverleaf",765,1617},{403,"Earthroot",2449,1619},
 {404,"Mageroyal",785,1620},{405,"Briarthorn",2450,1621},{408,"Bruiseweed",2453,1622},
 {409,"Wild Steelbloom",3355,1623},{411,"Kingsblood",3356,1624},{412,"Liferoot",3357,2041},
 {413,"Fadeleaf",3818,2042},{416,"Wintersbite",3819,2044},{417,"Firebloom",4625,2866},
 {423,"Ghost Mushroom",8845,142144},{4401,"Demonsage",248821,566786},{4402,"Marefoil",248823,566788},
}) do plants[#plants+1]={code=p[1],name=p[2],item=p[3],object=p[4]} end
N.Ore={[201]=2770,[202]=2771,[203]=2772,[204]=2775,[205]=2776,[206]=3858,[207]=3858,
 [208]=7911,[209]=2775,[210]=2776,[211]=7911,[212]=10620,[213]=10620,[214]=10620,
 [215]=10620,[217]=11370,[218]=4278,[219]=3340,[225]=22203,[226]=22202,[4201]=10620}
N.Herb={}
for _,p in ipairs(plants) do N.Herb[p.code]=p.item end

if not RASPUIShared.enabled("BiS") then return end
local S=RASPUIShared
local T=S.tools
-- WoWSims Forever database: https://wowsims.com/forever/assets/database/db.json
-- Source project: https://github.com/wowsims/forever (MIT). Only enchant names, IDs and slot restrictions.
local catalog={
{15,"Light Armor Kit",{5,7,9,10},0},
{24,"Enchant Chest - Minor Intellect",{5},0},
{30,"Crude Scope",{14},0},
{32,"Standard Scope",{14},0},
{33,"Accurate Scope",{14},0},
{34,"Weapon Counterweight",{13},1},
{36,"Enchant: Fiery Blaze",{13},0},
{37,"Weapon Chain",{13},0},
{41,"Enchant Chest - Inferior Stamina",{5},0},
{41,"Enchant Bracer - Inferior Stamina",{6},0},
{43,"Iron Shield Spike",{13},2},
{44,"Enchant Chest - Minor Absorption",{5},0},
{63,"Enchant Chest - Lesser Absorption",{5},0},
{65,"Enchant Cloak - Minor Resistance",{4},0},
{66,"Enchant Bracer - Minor Stamina",{6},0},
{66,"Enchant Boots - Minor Stamina",{10},0},
{66,"Enchant Shield - Minor Stamina",{13},2},
{241,"Enchant Weapon - Lesser Striking",{13},0},
{242,"Enchant Chest - Lesser Stamina",{5},0},
{243,"Enchant Bracer - Minor Spirit",{6},0},
{246,"Enchant Chest - Lesser Intellect",{5},0},
{246,"Enchant Bracer - Minor Intellect",{6},0},
{247,"Enchant Cloak - Minor Agility",{4},0},
{247,"Enchant Bracer - Minor Agility",{6},0},
{247,"Enchant Boots - Minor Agility",{10},0},
{248,"Enchant Bracer - Minor Strength",{6},0},
{249,"Enchant Weapon - Minor Beastslayer",{13},0},
{250,"Enchant Weapon - Minor Striking",{13},0},
{254,"Enchant Chest - Stamina",{5},0},
{254,"Enchant Bracer - Lesser Stamina",{6},0},
{254,"Enchant Boots - Lesser Stamina",{10},0},
{255,"Enchant Shield - Lesser Spirit",{13},2},
{256,"Enchant Cloak - Lesser Fire Resistance",{4},0},
{463,"Mithril Shield Spike",{13},2},
{464,"Mithril Spurs",{10},0},
{663,"Deadly Scope",{14},0},
{664,"Sniper Scope",{14},0},
{723,"Enchant 2H Weapon - Lesser Intellect",{13},1},
{744,"Enchant Cloak - Lesser Protection",{4},0},
{783,"Enchant Cloak - Minor Protection",{4},0},
{803,"Enchant Weapon - Fiery Weapon",{13},0},
{804,"Enchant Cloak - Lesser Shadow Resistance",{4},0},
{805,"Enchant 2H Weapon - Minor Impact",{13},1},
{805,"Enchant Weapon - Greater Striking",{13},0},
{823,"Enchant Bracer - Lesser Strength",{6},0},
{843,"Enchant Chest - Intellect",{5},0},
{844,"Enchant Gloves - Mining",{7},0},
{845,"Enchant Gloves - Herbalism",{7},0},
{846,"Enchant Gloves - Fishing",{7},0},
{847,"Enchant Chest - Minor Stats",{5},0},
{848,"Enchant Cloak - Defense",{4},0},
{848,"Enchant Shield - Lesser Protection",{13},2},
{849,"Enchant Cloak - Lesser Agility",{4},0},
{850,"Enchant Chest - Greater Stamina",{5},0},
{851,"Enchant Bracer - Spirit",{6},0},
{851,"Enchant Boots - Spirit",{10},0},
{851,"Enchant 2H Weapon - Lesser Spirit",{13},1},
{851,"Enchant Shield - Spirit",{13},2},
{852,"Enchant Bracer - Stamina",{6},0},
{852,"Enchant Boots - Stamina",{10},0},
{852,"Enchant Shield - Lesser Stamina",{13},2},
{853,"Enchant Weapon - Lesser Beastslayer",{13},0},
{854,"Enchant Weapon - Lesser Elemental Slayer",{13},0},
{856,"Enchant Necklace - Strength",{2},0},
{856,"Enchant Bracer - Strength",{6},0},
{857,"Enchant Chest - Greater Intellect",{5},0},
{863,"Enchant Shield - Lesser Block",{13},2},
{865,"Enchant Gloves - Skinning",{7},0},
{866,"Enchant Chest - Lesser Stats",{5},0},
{884,"Enchant Cloak - Greater Defense",{4},0},
{903,"Enchant Cloak - Resistance",{4},0},
{904,"Enchant Necklace - Agility",{2},0},
{904,"Enchant Bracer - Agility",{6},0},
{904,"Enchant Boots - Agility",{10},0},
{905,"Enchant Bracer - Intellect",{6},0},
{906,"Enchant Gloves - Advanced Mining",{7},0},
{907,"Enchant Bracer - Greater Spirit",{6},0},
{907,"Enchant Shield - Greater Spirit",{13},2},
{908,"Enchant Chest - Superior Stamina",{5},0},
{909,"Enchant Gloves - Advanced Herbalism",{7},0},
{910,"Enchant Cloak - Stealth",{4},0},
{911,"Enchant Boots - Minor Speed",{10},0},
{912,"Enchant Weapon - Demonslaying",{13},0},
{913,"Enchant Chest - Superior Intellect",{5},0},
{923,"Enchant Bracer - Deflection",{6},0},
{924,"Enchant Bracer - Minor Deflect",{6},0},
{925,"Enchant Necklace - Deflection",{2},0},
{925,"Enchant Bracer - Lesser Deflection",{6},0},
{926,"Enchant Shield - Frost Resistance",{13},2},
{927,"Enchant Bracer - Greater Strength",{6},0},
{927,"Enchant Gloves - Strength",{7},0},
{928,"Enchant Chest - Stats",{5},0},
{929,"Enchant Bracer - Greater Stamina",{6},0},
{929,"Enchant Boots - Greater Stamina",{10},0},
{929,"Enchant Shield - Stamina",{13},2},
{930,"Enchant Gloves - Riding Skill",{7},0},
{931,"Enchant Gloves - Minor Haste",{7},0},
{943,"Enchant Weapon - Striking",{13},0},
{963,"Enchant 2H Weapon - Greater Impact",{13},1},
{1483,"Lesser Arcane Amalgamation",{1,9},0},
{1503,"Lesser Arcanum of Constitution",{1,9},0},
{1504,"Lesser Arcanum of Tenacity",{1,9},0},
{1505,"Lesser Arcane Amalgamation",{1,9},0},
{1506,"Lesser Arcanum of Voracity - Strength",{1,9},0},
{1507,"Lesser Arcanum of Voracity - Stamina",{1,9},0},
{1508,"Lesser Arcanum of Voracity - Agility",{1,9},0},
{1509,"Lesser Arcanum of Voracity - Intellect",{1,9},0},
{1510,"Lesser Arcanum of Voracity - Spirit",{1,9},0},
{1704,"Thorium Shield Spike",{13},2},
{1883,"Enchant Bracer - Greater Intellect",{6},0},
{1884,"Enchant Bracer - Superior Spirit",{6},0},
{1885,"Enchant Bracer - Superior Strength",{6},0},
{1886,"Enchant Bracer - Superior Stamina",{6},0},
{1886,"Enchant Shield - Greater Stamina",{13},2},
{1887,"Enchant Bracer - Greater Agility",{6},0},
{1887,"Enchant Gloves - Agility",{7},0},
{1887,"Enchant Boots - Greater Agility",{10},0},
{1888,"Enchant Cloak - Greater Resistance",{4},0},
{1889,"Enchant Cloak - Superior Defense",{4},0},
{1890,"Enchant Shield - Superior Spirit",{13},2},
{1891,"Enchant Chest - Greater Stats",{5},0},
{1892,"Enchant Chest - Major Stamina",{5},0},
{1893,"Enchant Chest - Major Intellect",{5},0},
{1894,"Enchant Weapon - Icy Chill",{13},0},
{1896,"Enchant 2H Weapon - Superior Impact",{13},1},
{1897,"Enchant 2H Weapon - Lesser Impact",{13},1},
{1897,"Enchant Weapon - Superior Striking",{13},0},
{1898,"Enchant Weapon - Lifestealing",{13},0},
{1899,"Enchant Weapon - Unholy Weapon",{13},0},
{1900,"Enchant Weapon - Crusader",{13},0},
{1901,"Enchant Bracer - Superior Intellect",{6},0},
{1903,"Enchant 2H Weapon - Major Spirit",{13},1},
{1904,"Enchant 2H Weapon - Major Intellect",{13},1},
{2443,"Enchant Weapon - Winter's Might",{13},0},
{2463,"Enchant Cloak - Fire Resistance",{4},0},
{2483,"Flame Mantle of the Dawn",{3},0},
{2484,"Frost Mantle of the Dawn",{3},0},
{2485,"Arcane Mantle of the Dawn",{3},0},
{2486,"Nature Mantle of the Dawn",{3},0},
{2487,"Shadow Mantle of the Dawn",{3},0},
{2488,"Chromatic Mantle of the Dawn",{3},0},
{2503,"Core Armor Kit",{5,7,9,10},0},
{2504,"Enchant Weapon - Spell Power",{13},0},
{2505,"Enchant Weapon - Healing Power",{13},0},
{2523,"Biznicks 247x128 Accurascope",{14},0},
{2543,"Arcanum of Rapidity",{1,9},0},
{2544,"Arcanum of Focus",{1,9},0},
{2545,"Arcanum of Protection",{1,9},0},
{2563,"Enchant Gloves - Superior Strength",{7},0},
{2563,"Enchant Weapon - Strength",{13},0},
{2563,"Enchant 2H Weapon - Lesser Strength",{13},1},
{2564,"Enchant Gloves - Superior Agility",{7},0},
{2564,"Enchant Weapon - Agility",{13},0},
{2565,"Enchant Bracer - Mana Regeneration",{6},0},
{2566,"Enchant Bracer - Healing Power",{6},0},
{2567,"Enchant Weapon - Mighty Spirit",{13},0},
{2568,"Enchant Weapon - Mighty Intellect",{13},0},
{2583,"Presence of Might",{1,9},0},
{2584,"Syncretist's Sigil",{1,9},0},
{2585,"Death's Embrace",{1,9},0},
{2586,"Falcon's Call",{1,9},0},
{2587,"Vodouisant's Vigilant Embrace",{1,9},0},
{2588,"Presence of Sight",{1,9},0},
{2589,"Hoodoo Hex",{1,9},0},
{2590,"Prophetic Aura",{1,9},0},
{2591,"Animist's Caress",{1,9},0},
{2603,"Eternium Fishing Line",{13},0},
{2604,"Zandalar Signet of Serenity",{3},0},
{2605,"Zandalar Signet of Mojo",{3},0},
{2606,"Zandalar Signet of Might",{3},0},
{2613,"Enchant Gloves - Threat",{7},0},
{2614,"Enchant Gloves - Shadow Power",{7},0},
{2615,"Enchant Gloves - Frost Power",{7},0},
{2616,"Enchant Gloves - Fire Power",{7},0},
{2617,"Enchant Gloves - Healing Power",{7},0},
{2618,"Enchant 2H Weapon - Lesser Agility",{13},1},
{2619,"Enchant Cloak - Greater Fire Resistance",{4},0},
{2620,"Enchant Cloak - Greater Nature Resistance",{4},0},
{2621,"Enchant Cloak - Subtlety",{4},0},
{2622,"Enchant Cloak - Dodge",{4},0},
{2646,"Enchant 2H Weapon - Agility",{13},1},
{2681,"Savage Guard",{1,9},0},
{2682,"Ice Guard",{1,9},0},
{2683,"Shadow Guard",{1,9},0},
{2715,"Resilience of the Scourge",{3},0},
{2716,"Fortitude of the Scourge",{3},0},
{2717,"Might of the Scourge",{3},0},
{2721,"Power of the Scourge",{3},0},
{7210,"Enchant Weapon - Dismantle",{13},0},
{7223,"Enchant Chest - Retricutioner",{5},0},
{7603,"Enchant Shield - Law of Nature",{13},2},
{7645,"Enchant Chest - Living Stats",{5},0},
{7646,"Enchant Gloves - Holy Power",{7},0},
{7647,"Enchant Gloves - Arcane Power",{7},0},
{7655,"Enchant Bracer - Spell Power",{6},0},
{7656,"Enchant Bracer - Superior Agility",{6},0},
{7656,"Enchant Bracer - Agility",{6},0},
{7659,"Enchant Off-Hand - Superior Intellect",{13},5},
{7660,"Enchant Off-Hand - Excellent Spirit",{13},5},
{7661,"Enchant Off-Hand - Wisdom",{13},5},
{7662,"Enchant 2H Weapon - Spellblasting",{13},1},
{7663,"Enchant Shield - Excellent Stamina",{13},2},
{7664,"Enchant Shield - Critical Strike",{13},2},
{7665,"Enchant Bracer - Greater Spellpower",{6},0},
{7667,"Enchant Cloak - Agility",{4},0},
{7940,"Enchant Weapon - Grand Crusader",{13},0},
{7941,"Enchant 2H Weapon - Grand Arcanist",{13},1},
{7942,"Enchant Weapon - Grand Sorcerer",{13},0},
{7943,"Enchant 2H Weapon - Grand Inquisitor",{13},0},
{8203,"Enchant Bracer - Lesser Spirit",{6},0},
{8203,"Enchant Boots - Lesser Spirit",{10},0},
{8204,"Enchant Bracer - Lesser Agility",{6},0},
{8204,"Enchant Boots - Lesser Agility",{10},0},
{8205,"Enchant 2H Weapon - Impact",{13},1},
{8206,"Enchant Gloves - Greater Agility",{7},0},
{8207,"Enchant Gloves - Greater Strength",{7},0},
{8208,"Enchant Bracer - Minor Healing Power",{6},0},
{8209,"Enchant Bracer - Lesser Healing Power",{6},0},
{8210,"Enchant Gloves - Advanced Skinning",{7},0},
{8211,"Enchant 2H Weapon - Mighty Spell Power",{13},1},
{8212,"Enchant 2H Weapon - Mighty Healing Power",{13},1},
{8213,"Enchant Gloves - Natural Power",{7},0},
{8214,"Enchant Bracer - Superior Deflection",{6},0},
{8215,"Enchant 2H Weapon - Strength",{13},1},
{8216,"Enchant Weapon - Insight",{13},0},
{8217,"Enchant Weapon - Revelation",{13},0},
{8218,"Enchant Necklace - Spell Power",{2},0},
{8219,"Enchant Necklace - Healing Power",{2},0},
{8220,"Enchant Chest - Absorption",{5},0},
{8481,"Medium Armor Kit",{5,7,9,10},0},
{8482,"Mystic Medium Armor Kit",{5,7,9,10},0},
{8483,"Forceful Medium Armor Kit",{5,7,9,10},0},
{8484,"Heavy Armor Kit",{5,7,9,10},0},
{8485,"Mystic Heavy Armor Kit",{5,7,9,10},0},
{8486,"Forceful Heavy Armor Kit",{5,7,9,10},0},
{8487,"Thick Armor Kit",{5,7,9,10},0},
{8488,"Forceful Thick Armor Kit",{5,7,9,10},0},
{8489,"Mystic Thick Armor Kit",{5,7,9,10},0},
{8490,"Rugged Armor Kit",{5,7,9,10},0},
{8491,"Forceful Rugged Armor Kit",{5,7,9,10},0},
{8492,"Mystic Rugged Armor Kit",{5,7,9,10},0},
{8695,"Enchant Gloves - Lotus Claw",{7},0},
{8719,"Wild Leather Armor Kit",{5,7,9,10},0},
{8720,"SAF-T Ultra Precision Scope",{14},0},
{8721,"Enchant Weapon - Recovery",{13},0},
{8726,"Arcanum of Binding",{13},0},
{8734,"Enchant Bracer - Lesser Intellect",{6},0},
{8737,"Enchant Boots - Speed",{10},0},
}
local slotTypes={1,2,3,4,5,6,7,8,9,10,11,11,12,12,13,13,14,14}
local function kind(item)
 local c=C_Item or {}
 local _,_,_,t=T.call(c.GetItemInfoInstant or GetItemInfoInstant,item and (item.link or item.id))
 return t
end
local function accepts(row,k,item)
 local found
 for _,typ in ipairs(row[3]) do if typ==slotTypes[k] then found=true break end end
 if not found or k==18 then return false end
 local r=row[4]
 if slotTypes[k]~=13 then return true end
 local t=kind(item)
 if r==1 then return k==15 and (t=="INVTYPE_2HWEAPON" or (not t and item and item.two)) end
 if r==2 then return k==16 and t=="INVTYPE_SHIELD" end
 if r==5 then return k==16 and t=="INVTYPE_HOLDABLE" end
 if r==4 then return false end
 if k==16 and (t=="INVTYPE_SHIELD" or t=="INVTYPE_HOLDABLE") then return false end
 return t~="INVTYPE_NON_EQUIP"
end
local function trim(s) return (s or ""):match("^%s*(.-)%s*$") end
function S.bisEnchantLookup(query,k,item)
 local q=trim(tostring(query or "")):lower()
 if q=="" then return nil end
 local id=tonumber(q)
 local found,other
 for _,r in ipairs(catalog) do
  if (id and r[1]==id or r[2]:lower()==q) and accepts(r,k,item) then
   if found and found[1]~=r[1] then return nil,"Nombre ambiguo; introduce el ID del efecto." end
   found=r
  elseif not id and r[2]:lower()==q then other=true end
 end
 if not found then return nil,other and "Encantamiento no compatible con esta pieza." or "No consta en el catálogo de WoWSims." end
 return found
end
function S.bisLinkEnchant(link)
 if type(link)~="string" then return nil end
 local id,e=link:match("item:(%d+):(%d*)")
 if id then return tonumber(e) or 0 end
end
function S.bisEnchantInfo(item,k)
 if not item then return "",nil end
 local id=item.enchantID
 if id==nil then id=S.bisLinkEnchant(item.link) end
 if id~=nil then
  if id==0 then return "Sin encantamiento",0 end
  local row=S.bisEnchantLookup(id,k,item)
  return row and row[2] or ("Encantamiento #"..id),id
 end
 if item.source=="Equipado" or item.inspected then return "Encantamiento desconocido",nil end
 if item.enchant and item.enchant~="" then
  local row=S.bisEnchantLookup(item.enchant,k,item)
  return item.enchant,row and row[1] or nil
 end
 return "",nil
end
function S.bisEnchantSelection(query,k,item)
 if trim(query)=="0" then return 0,"Sin encantamiento" end
 local row,err=S.bisEnchantLookup(query,k,item)
 if not row then return nil,err end
 return row[1],row[2]
end

local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("BiS") then return end
local _ = ...
local S = _G.RASPUIShared
local titles={["pre-raid"]="Pre-Raid",["pre-raid-realistic"]=LL("Pre-Raid realista"),tier1="T1",phase1="T1",t1="T1",["tier-1"]="T1",["1"]="T1",["phase-1"]="T1"}
function S.bisPhase(spec,db,advance)
 local extra=S.bisExtra[spec.slug] or {}
 local keys,main={},false
 for k in pairs(extra) do
  if titles[k:lower()]=="T1" then main=k else keys[#keys+1]=k end
 end
 table.sort(keys)
 table.insert(keys,1,main or "T1")
 local pos=1
 for i,k in ipairs(keys) do if k==db.phase then pos=i end end
 if advance then pos=pos%#keys+1 end
 local k=keys[pos]
 db.phase=k
 local label=titles[k:lower()] or k
 if not extra[k] then return spec,label end
 local s={title=spec.title,items={},slug=spec.slug.."@"..k,options={}}
 for _,r in ipairs(extra[k]) do
  local slot,opts=r[1],r[3]
  if slot==17 and (db.class=="DRUID" or db.class=="SHAMAN" or db.class=="PALADIN") then slot=18 end
  local top=opts[1]
  s.items[#s.items+1]={slot,top[2],top[3],"",r[2],"",top[1]}
  s.options[slot]=opts
 end
 return s,label
end

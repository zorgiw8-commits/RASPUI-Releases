local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Mail") or RASPUIShared.legacy.Mail then return end
local M=RASPUIShared.Mail
-- Keep attachment order independent of the slot numbers reused by WoW.
function M.updateMessage(f,items)
 if f.clearing then return end
 local coins={}
 if not f.cod then
  for _,v in ipairs({{"gold",LL("oro")},{"silver",LL("plata")},{"copper",LL("cobre")}}) do
   local n=tonumber(f[v[1]]:GetText()) or 0
   if n>0 then coins[#coins+1]=n..((RASPUIShared.locale or "esES")=="esES" and " de " or " ")..(RASPUIShared.L or tostring)(v[2]) end
  end
 end
 local money=table.concat(coins,", ")
 local values,order={},{}
 for _,v in ipairs(items) do
  local key=v.slot..":"..(v.id or v.name)
  values[key]=v.name
  order[#order+1]=key
 end
 if money~="" then values.money=money order[#order+1]="money" end
 local queue,seen={},{}
 local function keep(key)
  if values[key] and not seen[key] then queue[#queue+1]=key seen[key]=true end
 end
 for _,key in ipairs(f.order or {}) do keep(key) end
 for _,key in ipairs(order) do keep(key) end
 f.order=queue
 local msg=values[queue[1]] or ""
 if not f.manualBody and f.body:GetText()==(f.generated or "") and f.body:GetText()~=msg then
  f.generated=msg
  f.body:SetText(msg)
 end
 return msg
end

local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Mail") then return end
local packageName = ...
local Suite = _G.RASPUIShared
if Suite.legacy.Mail then return end
local M=Suite.Mail
local db,me,seen,pending,job,warning
M.list,M.sel,M.gold={}, {},0
local function say(s) print("|cff57dbcbRaspuMail|r  "..s) end
M.say=say
M.money=Suite.money
-- This account-wide index never learns names from outgoing mail or arbitrary contacts.
local function safe(v) return not issecretvalue or not issecretvalue(v) end
local function lower(s)
 return (strlower(s):gsub("Á","á"):gsub("É","é"):gsub("Í","í"):gsub("Ó","ó"):gsub("Ú","ú"):gsub("Ñ","ñ"):gsub("Ü","ü"))
end
local function homeRealm()
 return (GetRealmName() or ""):gsub("^%s+",""):gsub("%s+$","")
end
local function realmKey(realm)
 return (lower(realm):gsub("%s",""))
end
local function normalize(who)
 if not safe(who) or type(who)~="string" or who:find("[|%c]") then return end
 -- Older suggestions can contain "Name-" or "Name--Realm".
 who=who:gsub("^%s+",""):gsub("[%s%-]+$","")
 if who=="" or who:sub(1,1)=="-" then return end
 local name,realm=who:match("^([^%-]+)%-+(.+)$")
 name=(name or who):gsub("%s+$","")
 realm=realm and realm:gsub("^%s+","") or homeRealm()
 local suffix=realmKey(realm)
 return lower(name)..(suffix~="" and "-"..suffix or ""),name,realm
end
function M.address(who)
 local _,name,realm=normalize(who)
 if not name then return who end
 if realm=="" or realmKey(realm)==realmKey(homeRealm()) then return name end
 return name.."-"..realm:gsub("%s","")
end
local function remember(who)
 local key,name,realm=normalize(who)
 if not key then return end
 db.alts[key]=name..(realm~="" and "-"..realm or "")
end
local function syncAlts()
 local previous=db.alts
 db.alts={}
 for _,who in pairs(previous) do remember(who) end
 remember(me)
 local chars=RASPUIDB and RASPUIDB.tools and RASPUIDB.tools.chars
 for who in pairs(chars or {}) do remember(who) end
end
function M.altChoices(prefix)
 local results={}
 if not db or not safe(prefix) or type(prefix)~="string" then return results end
 prefix=prefix:gsub("^%s+","")
 if prefix=="" or prefix:find("[|%c]") then return results end
 local q=lower(prefix)
 local flags=Enum and Enum.AutoCompleteEntryFlag
 local get=C_AutoComplete and C_AutoComplete.GetAutoCompleteResults
 if get and flags and flags.AccountCharacter then
  local ok,list=pcall(get,prefix,100,#prefix,true,flags.AccountCharacter,0)
  if ok and safe(list) and type(list)=="table" then
   for _,entry in ipairs(list) do
    if safe(entry) and type(entry)=="table" then remember(entry.name) end
   end
  end
 end
 local selfKey=normalize(me)
 local candidates={}
 for k,v in pairs(db.alts) do candidates[k]=v end
 local function offer(who) local k=normalize(who) if k then candidates[k]=who end end
 if C_FriendList and C_FriendList.GetNumFriends and C_FriendList.GetFriendInfoByIndex then
  for i=1,C_FriendList.GetNumFriends() do local f=C_FriendList.GetFriendInfoByIndex(i) if f then offer(f.name) end end
 end
 if GetNumGuildMembers and GetGuildRosterInfo then
  for i=1,(Suite.tools.call(GetNumGuildMembers,true) or Suite.tools.call(GetNumGuildMembers) or 0) do offer(Suite.tools.call(GetGuildRosterInfo,i)) end
 end
 for key,who in pairs(candidates) do
  local _,name,realm=normalize(who)
  if name and key~=selfKey and (lower(who):sub(1,#q)==q or key:sub(1,#q)==q) then
   results[#results+1]={key=key,name=name,realm=realm,to=M.address(who)}
  end
 end
 table.sort(results,function(a,b) return a.key<b.key end)
 return results
end
local function save(r)
 r.time=time()
 table.insert(db.log,1,r)
 if #db.log>5000 then table.remove(db.log) end
end
local function items(i)
 local a={}
 for s=1,(i and (ATTACHMENTS_MAX_RECEIVE or 16) or (ATTACHMENTS_MAX_SEND or 12)) do
  local name,id,tex,n,link
  if i then
   name,id,tex,n=GetInboxItem(i,s)
   if name and GetInboxItemLink then link=GetInboxItemLink(i,s) end
  else
   name,id,tex,n=GetSendMailItem(s)
   if name and GetSendMailItemLink then link=GetSendMailItemLink(s) end
  end
  if name or id then name=name or (LL("Objeto").." "..id) a[#a+1]={slot=s,name=name,id=id,tex=tex,n=n or 1,link=link} end
 end
 return a
end
function M.attachments() return items() end
local function read(i)
 local _,_,from,title,g,c,d,h,readFlag,ret,_,reply,gm=GetInboxHeaderInfo(i)
 if title==nil or not d then return end
 local kind,item
 if GetInboxInvoiceInfo then kind,item=GetInboxInvoiceInfo(i) end
 local r={i=i,from=from or "?",to=me,title=title,g=g or 0,c=c or 0,days=d,
  gm=gm,sale=kind=="seller",invoice=item,read=readFlag,items=items(i),dir="in",
  back=from and not gm and not ret and not kind and not InboxItemCanDelete(i) and true or false}
 if (h==true and #r.items==0) or (type(h)=="number" and h>#r.items) then return end
 r.base=table.concat({r.from,title,r.c,tostring(ret),tostring(gm)},"\031")
 r.key=r.base.."\031"..r.g
 for _,a in ipairs(r.items) do r.key=r.key.."/"..(a.id or a.name).."x"..a.n end
 return r
end
local function scan()
 local a={}
 local n,total=GetInboxNumItems()
 for i=1,n do
  local r=read(i)
  if not r then return end
  a[i]=r
 end
 return a,total or n
end
local function same(a,b)
 if not a or #a~=#b then return false end
 for i,r in ipairs(a) do if r.key~=b[i].key then return false end end
 return true
end
-- Match identical messages by multiplicity, then match partially emptied mail.
local function record(a)
 local counts,rest={},{}
 for _,r in ipairs(seen) do counts[r.key]=(counts[r.key] or 0)+1 end
 local fresh={}
 for _,r in ipairs(a) do
  if (counts[r.key] or 0)>0 then counts[r.key]=counts[r.key]-1 else fresh[#fresh+1]=r end
 end
 for _,r in ipairs(seen) do
  if counts[r.key]>0 then rest[r.base]=(rest[r.base] or 0)+1 counts[r.key]=counts[r.key]-1 end
 end
 for _,r in ipairs(fresh) do
  if (rest[r.base] or 0)>0 then rest[r.base]=rest[r.base]-1 else save(r) end
 end
 seen={}
 local expires
 for i,r in ipairs(a) do
  seen[i]={key=r.key,base=r.base}
  local t=time()+math.floor(r.days*86400)
  if not expires or expires>t then expires=t end
 end
 db.seen[me]=seen
 db.expiry[me]=expires
 if expires and expires-time()<172800 and not warning then
  warning=true say(LL("Hay correo que caduca en menos de 48 horas."))
 end
end
local function stop(msg)
 job=nil M.busy=false M.sel={}
 if msg then say(msg) end
 M.draw()
end
M.stop=stop
local function credited(r)
 M.gold=M.gold+r.g
 if r.sale then
  local day=date("%Y%m%d")
  local t=db.sales[me] or {}
  db.sales[me]=t
  t[day]=(t[day] or 0)+r.g
  save({dir="sale",from=r.from,to=me,g=r.g,c=0,title=r.invoice or r.title,items=r.items})
 end
end
-- Count only confirmed removals of money from messages requested by the player.
-- Several native pickups can share one inbox update, including identical sales.
local function reconcileManual(old,current)
 local changes={}
 local function count(list,sign)
  for _,r in ipairs(list) do
   if r.g>0 then
    local k=r.base.."\031"..r.g
    changes[k]=(changes[k] or 0)+sign
   end
  end
 end
 count(old,1)
 count(current,-1)
 for r in pairs(M.manual) do
  local k=r.base.."\031"..r.g
  if (changes[k] or 0)>0 then
   credited(r)
   changes[k]=changes[k]-1
   M.manual[r]=nil
  end
 end
 if not next(M.manual) then M.manual=nil end
end
local step
local function collectQueue(list,sales,openAll)
 local q,skip={},0
 for i,r in ipairs(list) do
  if (r.g>0 or (openAll and (#r.items>0 or not r.read))) and (not sales or r.sale) then
   if r.c==0 and not r.gm then q[#q+1]=i else skip=skip+1 end
  end
 end
 return q,skip
end
local function schedule()
 local j=job
 local delay=j and (j.delays or 0)>0 and math.min(.15,.025*j.delays) or 0
 if not j then return end
 if j.collectAll then delay=math.max(delay,j.pause or 0) end
 j.pause=nil
 local ticket={}
 j.ticket=ticket
 C_Timer.After(delay,function()
  if job==j and j.ticket==ticket and M.open and not j.wait and not j.loading then step() end
 end)
end
local function resumeBatch(j)
 j.wait=nil j.token=nil j.checked=nil
 j.q=collectQueue(M.list,j.sales,j.openAll)
 j.touched={}
 schedule()
end
local function retryBatch(j,msg)
 j.retries=(j.retries or 0)+1
 if j.retries>3 then stop(msg) return end
 j.pause=.7*j.retries
 resumeBatch(j)
end
-- Only the transition from a paid/attached letter to its empty envelope qualifies.
local function deletable(i,r)
 if not r or r.g~=0 or r.c~=0 or r.gm or #r.items~=0 or r.from=="?" then return false end
 local _,_,sender,title,money,cod,days,count,_,_,_,_,gm=GetInboxHeaderInfo(i)
 return sender==r.from and title==r.title and days and money==0 and cod==0
  and (count==nil or count==false or count==0) and not gm
  and type(DeleteInboxItem)=="function" and InboxItemCanDelete(i)
end
local function refresh()
 if not M.open then return end
 local a,total=scan()
 if not a then
  if not M.retry and (M.attempts or 0)<12 then M.attempts=(M.attempts or 0)+1 M.retry=true C_Timer.After(.5,function() M.retry=nil refresh() end) end
  return
 end
 M.attempts=0
 local old=M.list
 local selected=M.sel
 local changed=not same(a,old)
 M.list,M.total=a,total
 record(a)
 if changed then M.sel={} end
 if job and job.loading then
  local j=job
  if changed or total~=j.previousTotal then
   if #a>#old then j.checked=nil end
   j.loading=nil j.q=collectQueue(a,j.sales,j.openAll) j.touched={}
   schedule()
  end
  M.draw()
  return
 end
 if job and changed then
  local j=job
  local i=j.wait
  j.cleanup=nil
  if j.collectAll and not i then
   resumeBatch(j)
   M.draw()
   return
  end
  local r=old[i]
  local ok=false
  if r then
   local copy={}
   for k,v in ipairs(old) do copy[k]=v end
   if #a==#old-1 then
    table.remove(copy,i)
    ok=same(a,copy) and (j.action=="delete" or j.action=="bundle" or j.action=="back" or (j.action=="gold" and #r.items==0) or (j.action=="item" and #r.items==1 and r.g==0))
   elseif #a==#old and a[i].base==r.base then
    copy[i]=a[i]
    local key=r.base.."\031"..(j.action=="gold" and 0 or r.g)
    for k,v in ipairs(r.items) do
     if j.action~="item" or v.slot~=j.slot then key=key.."/"..(v.id or v.name).."x"..v.n end
    end
    if j.action=="bundle" then
     -- AutoLootMailItem can report money and stacks in separate updates.
     local nextMail=a[i]
     local available={}
     local function keyOf(v) return tostring(v.id or v.name).."x"..v.n end
     for _,v in ipairs(r.items) do
      local k=keyOf(v) available[k]=(available[k] or 0)+1
     end
     ok=same(a,copy) and (nextMail.g==0 or nextMail.g==r.g)
     for _,v in ipairs(nextMail.items) do
      local k=keyOf(v)
      if not available[k] or available[k]<1 then ok=false break end
      available[k]=available[k]-1
     end
     if ok and (nextMail.g>0 or #nextMail.items>0) then
      if r.g>0 and nextMail.g==0 then credited(r) end
      M.draw()
      return
     end
    else
     ok=j.action~="back" and same(a,copy) and a[i].key==key
    end
   end
  end
  local verifiedTransition=ok
  -- A full mailbox may refill immediately when a money-only letter disappears.
  -- Accept this only when every other old letter remains in order and the
  -- collected letter's removed signature is not present in the new tail.
  local emptied=r and ((j.action=="gold" and #r.items==0) or j.action=="bundle" or (j.action=="item" and #r.items==1 and r.g==0))
  if not ok and j.collectAll and (emptied or j.action=="delete") and #a>=#old-1 then
   local copy={}
   for k,v in ipairs(old) do if k~=i then copy[#copy+1]=v end end
   ok=true
   for k,v in ipairs(copy) do if not a[k] or a[k].key~=v.key then ok=false break end end
   if ok then for k=#copy+1,#a do if a[k].key==r.key then ok=false break end end end
  end
  if ok and (j.action=="gold" or j.action=="bundle") and r.g>0 then credited(r) end
  if j.collectAll and not ok then
   retryBatch(j,LL("El buzón sigue cambiando. Revisa los correos pendientes."))
   M.draw()
   return
  end
  if ok then j.retries=0 end
  if not ok then stop(LL("El buzón ha cambiado. Revisa la selección antes de continuar.")) return end
  if emptied and #a==#old and a[i].base==r.base and (r.g>0 or #r.items>0)
    and verifiedTransition and deletable(i,a[i]) then
   -- Do not confuse an already empty, identical neighbour with this envelope.
   local unique=true
   for n,v in ipairs(old) do if n~=i and v.key==a[i].key then unique=false break end end
   if unique then
    j.cleanup=a[i] j.wait=nil j.token=nil
    if j.single then M.sel=selected end
    schedule() M.draw() return
   end
  end
  if j.single then
   -- Keep other marked messages aligned if the server removes an empty envelope.
   for n,checked in pairs(selected) do
    if checked and (#a==#old or n~=i) then
     M.sel[(#a<#old and n>i) and n-1 or n]=true
    end
   end
   job=nil M.busy=false M.draw()
   return
  end
  if j.collectAll then
   j.q=collectQueue(a,j.sales,j.openAll) j.touched={} j.checked=nil
  elseif #a<#old then table.remove(j.q) end
  j.wait=nil schedule()
 elseif changed and M.manual then
  reconcileManual(old,a)
 end
 M.draw()
end
step=function()
 local j=job
 if C_Mail and C_Mail.IsCommandPending and C_Mail.IsCommandPending() then
  if j.single and not j.cleanup then job=nil M.busy=false M.draw() say(LL("Buzón ocupado. Vuelve a pulsar el objeto.")) return end
  j.delays=(j.delays or 0)+1
  if j.delays>45 then stop(LL("El buzón sigue ocupado.")) else schedule() end
  return
 end
 j.delays=0
 local liveList=M.open and scan()
 if j.collectAll then
  if not liveList then retryBatch(j,LL("No se ha podido cargar el buzón completo.")) return end
  if not same(liveList,M.list) then refresh() if job==j then schedule() end return end
  M.list=liveList
  j.q=collectQueue(liveList,j.sales,j.openAll)
 end
 if not liveList or not same(liveList,M.list) then stop(LL("Buzón actualizado. Vuelve a seleccionar.")) refresh() return end
 if j.cleanup then j.q[#j.q+1]=j.cleanup.i end
 while #j.q>0 do
  local i=j.q[#j.q]
  local r=M.list[i]
  if j.mode~="back" and r.c>0 then stop(LL("Contra reembolso omitido.")) return end
  local fn,arg
  if j.cleanup then
   local target=j.cleanup
   j.cleanup=nil
   table.remove(j.q)
   if liveList[i].key~=target.key or not deletable(i,liveList[i])
     or (OpenMailFrame and OpenMailFrame:IsShown()) then
    stop(LL("El correo ha cambiado o no se puede borrar. Se ha conservado.")) return
   end
   j.action="delete" fn=DeleteInboxItem
  elseif j.single then
   local live=liveList[i]
   local item=live.items[j.index]
   local wanted=j.single
   if live.c>0 or live.gm or not item or item.slot~=wanted.slot or item.id~=wanted.id
     or item.n~=wanted.n or item.name~=wanted.name or item.link~=wanted.link then
    stop(LL("El adjunto ha cambiado. Revisa el correo.")) refresh() return
   end
   j.action="item" fn=TakeInboxItem arg=item.slot
  elseif j.mode=="back" then
   local live=read(i)
   if not live or not live.back then stop(LL("No se puede devolver este correo.")) return end
   j.action="back" fn=ReturnInboxItem
  elseif not j.split and j.mode=="open" and (#r.items>1 or (#r.items==1 and r.g>0)) and type(AutoLootMailItem)=="function" then
   j.action="bundle" fn=AutoLootMailItem
  elseif r.g>0 and j.mode~="item" then
   j.action="gold" fn=TakeInboxMoney
  elseif #r.items>0 and j.mode~="gold" then
   j.action="item" fn=TakeInboxItem arg=r.items[#r.items].slot
  elseif j.mode=="open" and not r.read and not j.touched[i] then
   pcall(GetInboxText,i)
  end
  if fn then
   j.slot=arg j.wait=i j.touched[i]=true
   local token={} j.token=token
   local ok
   if arg then ok=pcall(fn,i,arg) else ok=pcall(fn,i) end
   if not ok then
    if j.action=="bundle" then j.split=true j.wait=nil j.token=nil schedule()
    else stop(LL("WoW ha rechazado la acción.")) end
    return
   end
   if job==j and j.wait then M.draw() end
   C_Timer.After(6,function()
    if job==j and j.wait and j.token==token then refresh()
     if job==j and j.wait and j.token==token then
      if j.action=="bundle" then j.split=true end
      if j.collectAll then retryBatch(j,LL("Sin respuesta. Comprueba las bolsas y el correo."))
      else stop(LL("Sin respuesta. Comprueba las bolsas y el correo.")) end
     end
    end
   end)
   return
  end
  table.remove(j.q)
 end
 if j.collectAll and (M.total or #M.list)>#M.list then
  if not j.checked and type(CheckInbox)=="function" then
   j.checked=true j.loading=true j.previousTotal=M.total
   local ok=pcall(CheckInbox)
   if ok then
    C_Timer.After(6,function()
     if job~=j or not j.loading then return end
     refresh()
     if job==j and j.loading then
      stop(j.openAll and LL("Quedan cartas sin cargar. Pulsa Abrir todo cuando aparezcan.") or LL("Oro accesible recogido. Quedan cartas sin cargar; vuelve a pulsar Solo oro cuando aparezcan."))
     end
    end)
    return
   end
  end
  stop(j.openAll and LL("Quedan cartas sin cargar. Pulsa Abrir todo cuando aparezcan.") or LL("Oro accesible recogido. Quedan cartas sin cargar; vuelve a pulsar Solo oro cuando aparezcan."))
  return
 end
 stop(LL("Proceso terminado."))
end
function M.takeOne(r,item)
 if pending or not M.open or not r or M.list[r.i]~=r or not item then return end
 if job then say(LL("Espera a que termine la operación en curso.")) return end
 if r.c>0 then say(LL("Contra reembolso. Usa el buzón de WoW para confirmar el pago.")) return end
 if r.gm then say(LL("Abre este correo desde el buzón de WoW.")) return end
 if OpenMailFrame and OpenMailFrame:IsShown() then say(LL("Cierra la carta abierta en WoW.")) return end
 for k,v in ipairs(r.items) do
  if v==item then
   M.manual=nil
   job={single=item,index=k,q={r.i},mode="item",touched={}}
   M.busy=true M.draw() step()
   return
  end
 end
end
function M.run(mode,all,goldScope)
 if not M.open or job or pending then return end
 if OpenMailFrame and OpenMailFrame:IsShown() then say(LL("Cierra la carta abierta en WoW.")) return end
 local before=M.list
 local session=M.session
 local q,skip={},0
 local allGold=mode=="gold" and (goldScope=="all" or goldScope=="sales")
 local openAll=mode=="open" and goldScope=="mailbox"
 local collectAll=allGold or openAll
 if collectAll then q,skip=collectQueue(before,goldScope=="sales",openAll)
 else
 for i,r in ipairs(before) do
  if ((all and M.visible[i]) or (not all and M.sel[i])) and (mode~="gold" or r.g>0) then
   if (mode=="back" and r.back) or (mode~="back" and r.c==0 and not r.gm) then q[#q+1]=i else skip=skip+1 end
  end
 end
 end
 if skip>0 then say(LL("Correos omitidos")..": "..skip) end
 if #q==0 and not collectAll then say(LL("No hay correos válidos seleccionados.")) return end
 if #q==0 and collectAll and (M.total or #before)<=#before then say(openAll and LL("No hay cartas pendientes de abrir.") or LL("No hay oro disponible para recoger.")) return end
 local function go()
  if session~=M.session or not M.open or job or not same(before,M.list) then say(LL("Selección caducada.")) return end
  M.manual=nil job={q=q,mode=mode,touched={},collectAll=collectAll,openAll=openAll,sales=goldScope=="sales"} M.busy=true M.draw() step()
 end
 if mode=="back" then
  local names={}
  for k=1,math.min(3,#q) do local r=before[q[k]] names[k]=r.from.." — "..r.title end
  M.confirm(LL("¿Devolver").." "..#q.." "..LL("correo(s)?").."\n"..table.concat(names,"\n")..(#q>3 and "\n…" or ""),go)
 else go() end
end
function M.openAll() M.run("open",true,"mailbox") end
function M.takeAllGold(sales) M.run("gold",true,sales and "sales" or "all") end
-- Never rewrite the native field from OnTextChanged. Blizzard can report
-- paste, autocomplete and reply edits as programmatic changes.
local function clear()
 local e=SendMailNameEditBox
 if e and e:GetText()~="" then e:SetText("") end
end
function M.lastRecipient()
 local name=db and db.lastRecipient and db.lastRecipient[me]
 if normalize(name) then return M.address(name) end
 return ""
end
local function restoreNative()
 local e=SendMailNameEditBox
 if not M.open or M.compactActive or not e or not SendMailFrame or not SendMailFrame:IsVisible() then return end
 if e:GetText()=="" and M.lastRecipient()~="" then M.choose(M.lastRecipient()) end
end
function M.sending() return pending~=nil end
local function resetAmounts()
 if SetSendMailMoney then SetSendMailMoney(0) end
 if SetSendMailCOD then SetSendMailCOD(0) end
end
function M.dispatch(d)
 if pending or job or not M.open then return end
 local send=SendMail or (C_Mail and C_Mail.SendMail)
 if not send then say(LL("Envío no disponible en este cliente.")) return end
 local entry={from=me,to=d.to,title=d.title,dir="out",items=d.items,g=d.g,c=d.c,localForm=true}
 pending=entry
 local ok=pcall(function()
  resetAmounts()
  if d.g>0 then SetSendMailMoney(d.g) end
  if d.c>0 then SetSendMailCOD(d.c) end
  if (GetSendMailMoney and (GetSendMailMoney() or 0)~=d.g) or (GetSendMailCOD and (GetSendMailCOD() or 0)~=d.c) then error("amount") end
  send(d.to,d.title,d.body)
 end)
 if not ok then
  pending=nil pcall(resetAmounts) M.sendResult(false)
 end
end
local function attach()
 if M.hooked then M.launch() return end
 if not SendMailFrame or not SendMailNameEditBox then return end
 M.hooked=true
 function M.choose(name)
  name=M.address(name)
  SendMailNameEditBox:SetText(name)
  SendMailNameEditBox:SetCursorPosition(#name)
 end
 SendMailFrame:HookScript("OnShow",restoreNative)
 SendMailFrame:HookScript("OnHide",clear)
 MailFrame:HookScript("OnHide",clear)
 if SendMailMailButton then
  SendMailMailButton:HookScript("PreClick",function() M.draft=items() end)
 end
 local function sent(to,title)
  if pending and pending.localForm then return end
  local a=items()
  if #a==0 then a=M.draft or {} end
  local amount=SendMailMoney and MoneyInputFrame_GetCopper and MoneyInputFrame_GetCopper(SendMailMoney) or 0
  local cod=SendMailCODButton and SendMailCODButton:GetChecked()
  local due=GetSendMailCOD and GetSendMailCOD() or 0
  local gift=GetSendMailMoney and GetSendMailMoney() or 0
  if due>0 then cod=true amount=due elseif gift>0 then amount=gift end
  pending={from=me,to=to,title=title or "",dir="out",items=a,g=cod and 0 or amount,c=cod and amount or 0}
  M.draft=nil
 end
 if SendMail then hooksecurefunc("SendMail",sent) elseif C_Mail and C_Mail.SendMail then hooksecurefunc(C_Mail,"SendMail",sent) end
 local function watch(i)
  if job or not M.open then return end
  local r=M.list[i]
  if not r or r.g<=0 then return end
  M.manual=M.manual or {}
  local requests=M.manual
  requests[r]=true
  C_Timer.After(6,function()
   if M.manual~=requests then return end
   requests[r]=nil
   if not next(requests) then M.manual=nil end
  end)
 end
 for _,k in ipairs({"TakeInboxMoney","AutoLootMailItem"}) do if _G[k] then hooksecurefunc(k,watch) end end
 M.launch()
end
local f=CreateFrame("Frame")
for _,e in ipairs({"PLAYER_LOGIN","MAIL_SHOW","MAIL_CLOSED","MAIL_INBOX_UPDATE","MAIL_SEND_SUCCESS","MAIL_FAILED","MAIL_SEND_INFO_UPDATE"}) do f:RegisterEvent(e) end
f:SetScript("OnEvent",function(_,e)
 if e=="PLAYER_LOGIN" then
  RASPUIMailDB=RASPUIMailDB or {log={},sales={},expiry={},seen={},book={},scale=100}
  db=RASPUIMailDB M.db=db
  local realm=homeRealm()
  me=UnitName("player")..(realm~="" and "-"..realm or "")
  db.lastRecipient=db.lastRecipient or {}
  if not db.lastRecipient[me] then
   for _,r in ipairs(db.log) do
    if r.dir=="out" and r.from==me and normalize(r.to) then db.lastRecipient[me]=M.address(r.to) break end
   end
  end
  M.me=me db.alts=db.alts or {} syncAlts() db.book[me]=true seen=db.seen[me] or {}
  for who,t in pairs(db.expiry) do if t>time() and t-time()<172800 then say(who.." "..LL("tiene correo próximo a caducar según la última visita.")) end end
  attach()
 elseif e=="MAIL_SHOW" then
  if M.open then refresh() return end
  M.gold=0 M.manual=nil
  attach() clear() M.session={} M.open=true M.attempts=0 warning=nil M.total=0 M.list={} M.sel={}
  M.classic=false M.hide() M.nativeClose() M.openCompact("box") M.draw()
  local session=M.session
  C_Timer.After(.15,function()
   if M.open and session==M.session then attach() refresh() end
  end)
 elseif e=="MAIL_CLOSED" then
  if not M.open then return end
  local total=M.gold
  M.open=false M.gold=0 M.suspendCompact() M.nativeClose() M.closeDraft() M.manual=nil M.draft=nil clear() stop() M.hide()
  if total>0 then
   local amount=M.money(total,14)
   print("|cff57dbcbRASPUI|r  "..LL("Has recogido").." "..amount.." "..LL("del buzón."))
  end
 elseif e=="MAIL_INBOX_UPDATE" then refresh()
 elseif e=="MAIL_SEND_INFO_UPDATE" then
  if M.open and not pending then M.draft=items() M.draw() end
 elseif e=="MAIL_SEND_SUCCESS" then
  if M.recheckCompose then M.recheckCompose() end
  if pending then
   local ours=pending.localForm
   if normalize(pending.to) then db.lastRecipient[me]=M.address(pending.to) end
   pending.localForm=nil save(pending) pending=nil
   if ours then M.sendResult(true) else
    local session=M.session
    C_Timer.After(0,function() if session==M.session then restoreNative() end end)
   end
  end
  M.draft=nil M.draw()
 elseif e=="MAIL_FAILED" then
  if M.recheckCompose then M.recheckCompose() end
  if pending then
   local ours=pending.localForm
   pending=nil
   if ours then pcall(resetAmounts) M.sendResult(false) end
  end
  M.manual=nil
  if job and job.collectAll and job.wait then
   if job.action=="bundle" then job.split=true end
   retryBatch(job,LL("WoW ha rechazado la recogida varias veces. Comprueba las bolsas."))
  elseif job then stop(LL("Operación interrumpida por WoW.")) end
 end
end)

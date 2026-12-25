from zipfile import ZipFile
from pathlib import Path
src=Path('packages/beta1.7/RASPUI.zip')
def change(data,a,b):
 assert data.count(a.encode())==1,a
 return data.replace(a.encode(),b.encode())
with ZipFile(src) as old,ZipFile('RASPUI.zip','w') as new:
 for info in old.infolist():
  data=old.read(info)
  for path,version in [('RASPUI/RASPUI.toc','2.0.0-beta1.7'),('RASPUI/Hub.lua','2.0.0 Beta 1.7')]:
   if info.filename==path:
    data=change(data,version,version[:-1]+'13')
  if info.filename=='RASPUI/Edit.lua':
   data=change(data,'local function finish(save)','local afterEdit\nlocal function finish(save)')
   data=change(data,' focus=nil\nend',' focus=nil\n local done=afterEdit afterEdit=nil\n if done then done(save and not InCombatLockdown()) end\nend')
   data=change(data,'function S.edit()\n if active then finish(false) return end','''function S.edit(only,done)
 if active then finish(false) if not only then return end end
 if only and not _G[only] then return end''')
   data=change(data,' for _,group in ipairs({names,S.windows,hud}) do',''' afterEdit=done
 local groups=only and {{[only]="High Chief Winterfall"}} or {names,S.windows,hud}
 for _,group in ipairs(groups) do''')
   data=change(data,'if f and (hud[k] or f:IsShown())','if f and (only or hud[k] or f:IsShown())')
   data=change(data,'set(h,x,y) h:Show()','set(h,x,y) h:Show() if only then selectHandle(h) end')
   data=change(data,'end\nlocal profiles',' return true\nend\nlocal profiles')
   data+=b'\nS.editTigerChief=function(done) return S.edit("RASPUIChiefAlert",done) end\n'
  new.writestr(info,data)

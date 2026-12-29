from pathlib import Path
import re,zipfile,subprocess
for name,version in [('RASPUI',72),('RASPUI_Rutas',69),('RASPUI_Wintersaber',63)]:
 subprocess.run(['gh','release','download','addon-v2.0.0-beta1.'+str(version),'-p',name+'.zip','-D','prior'],check=True)
 new=name.replace('Wintersaber','TigerGang')
 with zipfile.ZipFile('prior/'+name+'.zip') as src,zipfile.ZipFile(new+'.zip','w',zipfile.ZIP_DEFLATED) as out:
  for item in src.namelist():
   if item.endswith('/'):continue
   assert item.startswith(name+'/') and '..' not in item.split('/')
   data=src.read(item)
   if item.endswith(('.lua','.toc')):
    s=data.decode('utf8')
    if item.endswith('.toc'):
     s=s.replace('2.0.0-beta1.'+str(version),'2.0.0-beta1.73')
     assert '2.0.0-beta1.73' in s
    if name=='RASPUI_Rutas':
     s=s.replace('RASPUIMiningDB','RASPUIRutasDB').replace('RUIMiningCompass','RUIRutasCompass').replace('RUIMiningRespawns','RUIRutasRespawns')
     if item.endswith('.toc'):
      s=s.replace('## SavedVariablesPerCharacter: RASPUIRutasDB','## SavedVariablesPerCharacter: RASPUIRutasDB, RASPUIMiningDB')
     if item.endswith('/Bridge.lua'):
      s=s.replace('RASPUIRutasDB=RASPUIRutasDB or {}','RASPUIRutasDB=RASPUIRutasDB or RASPUIMiningDB or {}\n RASPUIMiningDB=nil')
      assert 'RASPUIMiningDB=nil' in s
    if name=='RASPUI_Wintersaber' or item in ['RASPUI/Hub.lua','RASPUI/Init.lua']:
     s=re.sub(r'(?<!Raspu)Wintersaber','TigerGang',s).replace('Winterspring TIGER GANG','Tiger Gang')
     s=re.sub(r'RASPUITiger(ChiefEnd|ChiefOptions|QuestStarts|Hands)',r'RASPUITigerGang\1',s)
    data=s.encode()
    if item.endswith('.lua'):subprocess.run(['luac5.1','-p','-'],input=data.decode('utf-8-sig').encode(),check=True)
   out.writestr(item.replace('RASPUI_Wintersaber','RASPUI_TigerGang'),data)
 with zipfile.ZipFile(new+'.zip') as z:
  assert z.testzip()==None
  assert new+'/'+new+'.toc' in z.namelist()
  if new=='RASPUI_TigerGang':assert b'openTigerGang' in z.read(new+'/Main.lua')
  if new=='RASPUI':assert b'TigerGang' in z.read('RASPUI/Hub.lua')
 print('PASS package',new)

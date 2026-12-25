from zipfile import ZipFile
from pathlib import Path
src=Path('packages/beta1.7/RASPUI.zip')
with ZipFile(src) as old,ZipFile('RASPUI.zip','w') as new:
 for info in old.infolist():
  data=old.read(info)
  for path,version in [('RASPUI/RASPUI.toc',b'2.0.0-beta1.7'),('RASPUI/Hub.lua',b'2.0.0 Beta 1.7')]:
   if info.filename==path:
    assert data.count(version)==1
    data=data.replace(version,version[:-1]+b'10')
  new.writestr(info,data)


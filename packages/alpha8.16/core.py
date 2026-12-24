from zipfile import ZipFile
with ZipFile('core.zip') as src, ZipFile('dist/RASPUI.zip','w') as dst:
 for info in src.infolist():
  data=src.read(info)
  if info.filename=='RASPUI/RASPUI.toc':
   assert b'2.0.0-alpha8.13' in data
   data=data.replace(b'2.0.0-alpha8.13',b'2.0.0-alpha8.16')
  dst.writestr(info,data)

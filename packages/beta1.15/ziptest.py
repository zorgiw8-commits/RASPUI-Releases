from pathlib import Path as P
import zipfile
for folder in P('dist').glob('RASPUI*'):
 with zipfile.ZipFile('built/'+folder.name+'.zip','w',zipfile.ZIP_DEFLATED) as z:
  for f in sorted(folder.rglob('*')):
   if f.is_file():z.writestr(str(f.relative_to('dist')),f.read_bytes())

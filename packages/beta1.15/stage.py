from pathlib import Path
from zipfile import ZipFile
from shutil import copytree
copytree('source','dist')
# Reuse only unchanged files from previous packages. The manifest pins all inputs.
for version,module in [('7','RASPUI'),('7','RASPUI_BiS'),('12','RASPUI_Debuffs'),('13','RASPUI_Wintersaber'),('9','RASPUI_Mail')]:
 with ZipFile('../beta1.'+version+'/'+module+'.zip') as z:
  for item in z.infolist():
   if item.is_dir():continue
   path=Path(item.filename)
   assert path.parts[0]==module and '..' not in path.parts
   if not (Path('dist')/path).exists():z.extract(item,'dist')
assert len(list(Path('dist').glob('RASPUI*')))==14
Path('built').mkdir()

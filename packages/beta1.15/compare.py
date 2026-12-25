import sys,hashlib,zipfile
from pathlib import Path
expected={n:h for h,n in (s.split('  ',1) for s in Path('checksums.txt').read_text().splitlines())}
archives=list(Path(sys.argv[1]).glob('*.zip'))
assert len(archives)==14
seen={}
for a in archives:
 with zipfile.ZipFile(a) as z:
  assert '## Version: 2.0.0-beta1.15' in z.read(a.stem+'/'+a.stem+'.toc').decode().splitlines()
  for f in z.namelist():
   assert f.startswith(a.stem+'/') and f not in seen
   seen[f]=hashlib.sha256(z.read(f)).hexdigest()
assert seen==expected
print('PASS',len(archives),'ZIP',len(seen),'files')

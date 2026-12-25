from pathlib import Path as P
import re,json
langs=list(P('dist/RASPUI/Languages').glob('*.lua'))
assert len(langs)==9
ref=None
for p in langs:
 data={}
 for line in p.read_text().splitlines()[3:-1]:
  k,v=line.strip()[1:-1].split(']=',1)
  k,v=json.loads(k),json.loads(v)
  assert k not in data and v.strip() and re.findall(r'%[.0-9]*[dsf]',v)==re.findall(r'%[.0-9]*[dsf]',k),(k,v)
  data[k]=v
 if ref is None:ref=set(data)
 assert set(data)==ref
s='\n'.join(p.read_text() for p in P('dist').rglob('*.lua') if p.parent.name!='Languages')
calls=set(re.findall(r'\bL{1,2}\("([^"]*)"',s))
print('Keys',len(ref),'Missing',calls-ref,'Dynamic',sorted(k for k in ref-calls if k not in s and not k.startswith('STAT_')))
assert not calls-ref
for p in P('dist').glob('*/*.toc'):
 for line in p.read_text().splitlines():
  if line.endswith('.lua'):assert (p.parent/line).is_file()

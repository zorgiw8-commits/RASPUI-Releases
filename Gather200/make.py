from pathlib import Path
import zlib,base64,struct,collections,re
src=Path(__file__).parent
d=Path('RASPUI_Gather')
db=collections.defaultdict(list)
rows=zlib.decompress(base64.b64decode((src/'nodes.z64').read_bytes())).decode().splitlines()
assert len(rows)==35218
for line in rows:
 m,k,key,c=line.split(',')
 if k=='T':continue
 key=int(key)//100
 x,y=divmod(key,10000)
 assert 0<x<=10000 and 0<y<=10000
 db[int(m)].append('%04d%04d%04d'%(x,y,int(c)))
assert len(db)==46
with (d/'Atlas.lua').open('w') as f:
 f.write('local _,N=...\nN.Atlas={\n')
 for m,v in sorted(db.items()):
  f.write(' [%d]="%s",\n'%(m,''.join(sorted(set(v)))))
 f.write('}\n')
print('Atlas:',len(db),sum(len(set(v)) for v in db.values()))
for name in ['Pins.lua','Resources.lua']:(d/name).write_bytes((src/name).read_bytes())
p=d/'Herbs.lua'
s=p.read_text()
assert 'objects[p.object]=i end' in s
s=s.replace('objects[p.object]=i end','objects[p.object]=i end\nobjects[657410]=items[248821];objects[657411]=items[248823]')
s=s.replace('if id and id>0 and not objects[id] then return false end','if id and id>0 and not objects[id] and not (cast and GetTime()-cast<2) then return false end')
p.write_text(s)
p=d/'RASPUI_Gather.toc'
s=re.sub(r'## Version: .*','## Version: 2.0.0',p.read_text()).replace('HerbData.lua','HerbData.lua\nResources.lua\nAtlas.lua').replace('Herboristería colaborativa independiente.', 'Mapa y minimapa de plantas y minerales. Herboristería colaborativa.')
p.write_text(s.rstrip()+'\nPins.lua\n')
with (d/'Ring.tga').open('wb') as f:
 f.write(struct.pack('<BBBHHBHHHHBB',0,0,2,0,0,0,0,0,32,32,32,40))
 for i in range(32):
  for j in range(32):
   r=((i-15.5)**2+(j-15.5)**2)**.5
   f.write(bytes([255,255,255,int(255*max(0,min(1,2.4-abs(r-13))))]))

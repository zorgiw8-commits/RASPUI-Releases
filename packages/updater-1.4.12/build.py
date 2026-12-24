from pathlib import Path as P
import lzma,struct,zlib,hashlib,base64
pkg=P(__file__).resolve().parent
d=base64.b64decode(b''.join(p.read_bytes() for p in sorted((pkg.parent/'updater-1.4.11').glob('part-*'))))
assert hashlib.sha256(d).hexdigest()=='60df589e78b874cf78778d2455b7af64fd82abc98307689ea8cc055b65ce8013'
raw=lzma.LZMADecompressor(format=lzma.FORMAT_RAW,filters=[dict(id=lzma.FILTER_LZMA1,dict_size=8388608)]).decompress(d[135713:])
def original(offset):
 return raw[offset+4:offset+4+struct.unpack_from('<I',raw,offset)[0]]
ps=(pkg/'Loot.ps1').read_text(encoding='utf8')
js=(pkg/'loot.cjs').read_text(encoding='utf8')
changes={622938:js.encode(),398665:ps.replace('\n','\r\n').encode()}
for i in [547089,630643]:changes[i]=original(i).replace(b'1.4.11',b'1.4.12')

hdr=bytearray(original(0).replace('1.4.11'.encode('utf-16le'),'1.4.12'.encode('utf-16le')))
def read(b,i):return struct.unpack_from('<I',b,i)[0]
def pack(n):return struct.pack('<I',n)
buf=bytearray();offsets={};j=46166
while j<len(raw):
 n=read(raw,j);data=changes.get(j,raw[j+4:j+4+n]);offsets[j-46166]=len(buf)
 buf+=pack(len(data))+data;j+=4+n
for k in range(838):
 i=6900+28*k;op=read(hdr,i)
 if op in (20,62):
  x=i+(12 if op==20 else 8);hdr[x:x+4]=pack(offsets[read(hdr,x)])
body=pack(len(hdr))+hdr+buf
filters=[dict(id=lzma.FILTER_LZMA1,dict_size=8388608)]
z=lzma.compress(body,format=lzma.FORMAT_RAW,filters=filters)
out=d[:135704]+pack(37+len(z))+d[135708:135713]+z
out+=pack(zlib.crc32(out[512:]))
assert len(out)==read(out,135704)+135680
assert lzma.decompress(out[135713:-4],format=lzma.FORMAT_RAW,filters=filters)==body
for old,new in offsets.items():
 pos=new+46166
 assert body[pos+4:pos+4+read(body,pos)]==changes.get(old+46166,original(old+46166))
print(len(offsets),len(out),len(ps))
assert zlib.crc32(out[512:-4])==read(out,len(out)-4)
print(hashlib.sha256(out).hexdigest())
P('RASPUI_Updater_Setup_v1.4.12.exe').write_bytes(out)

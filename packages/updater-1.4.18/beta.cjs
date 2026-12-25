const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const root=path.resolve('verify/Engine'),rel=require(root+'/releases.cjs'),upd=require(root+'/update.cjs'),ZIP=require(root+'/node_modules/jszip'),names=Object.keys(require(root+'/modules.json'))
const target='2.0.0-beta1'
async function build(){
 const {addon}=await rel.check()
 assert(addon && names.length===14)
 assert(rel.key(target)>rel.key('2.0.0-alpha8.22'))
 fs.mkdirSync('dist',{recursive:true})
 for(const name of names){
  const piece=addon.pieces[name] || (['RASPUI_Debuffs','RASPUI_Roster'].includes(name)?{local:true,version:'2.0.0-alpha8.2'}:null)
  assert(piece && rel.key(piece.version)<=rel.key(target),name)
  const src=piece.local?fs.readFileSync(path.join(__dirname,name+'.zip')):piece.bundled?fs.readFileSync(root+'/'+name+'.zip'):await upd.download(piece)
  const a=await upd.readArchive(src)
  assert(a.modules.size===1&&a.modules.has(name))
  const z=await ZIP.loadAsync(src,{checkCRC32:true})
  const toc=name+'/'+name+'.toc'
  for(const entry of Object.values(z.files)){
   if(entry.dir||!entry.name.startsWith(name+'/')||!/[.](lua|toc)$/i.test(entry.name))continue
   const raw=await entry.async('nodebuffer')
   let s=raw.toString('utf8')
   if(!Buffer.from(s).equals(raw)){assert(entry.name!==toc);continue}
   if(entry.name===toc)s=s.replace(/^## Version:[^\r\n]*/mi,'## Version: '+target)
   s=s.replace(/2\.0(?:\.0)?[- ](?:alpha|α)8(?:\.\d+)?/gi,'2.0.0 Beta 1')
   if(!Buffer.from(s).equals(raw))z.file(entry.name,s)
  }
  const bytes=await z.generateAsync({type:'nodebuffer',compression:'DEFLATE'})
  const result=await upd.readArchive(bytes)
  assert.equal(result.versions[name],target)
  assert.equal(result.modules.get(name).length,a.modules.get(name).length)
  fs.writeFileSync('dist/'+name+'.zip',bytes)
  console.log(name,a.versions[name],target)
 }
}
build().catch(e=>{console.error(e);process.exitCode=1})

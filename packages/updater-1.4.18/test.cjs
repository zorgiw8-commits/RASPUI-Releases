const fs=require('node:fs'),path=require('node:path'),os=require('node:os'),assert=require('node:assert/strict'),crypto=require('node:crypto')
const engine=path.resolve(process.argv[2],'Engine')
const rel=require(path.join(engine,'releases.cjs')),ZIP=require(path.join(engine,'node_modules/jszip'))
const base=fs.mkdtempSync(path.join(os.tmpdir(),'raspui-')),dest=path.join(base,'Interface','AddOns')
fs.mkdirSync(dest,{recursive:true})
const toc=n=>path.join(dest,n,n+'.toc')
function put(n,v){fs.mkdirSync(path.join(dest,n),{recursive:true});fs.writeFileSync(toc(n),'## Version: '+v)}
async function test(){
 const files={},pieces={},v='2.0.0-alpha8.16'
 for(const n of ['RASPUI','RASPUI_Mail','RASPUI_Farm','RASPUI_BiS']){
  const z=new ZIP();z.file(n+'/'+n+'.toc','## Version: '+v)
  let data=await z.generateAsync({type:'nodebuffer'})
  if(process.argv[3]&&['RASPUI','RASPUI_Mail'].includes(n))data=fs.readFileSync(path.join(process.argv[3],n+'.zip'))
  const url='https://github.com/'+n+'.zip'
  files[url]=data;pieces[n]={url,version:'v'+v,tag:n+'.zip',size:data.length,digest:'sha256:'+crypto.createHash('sha256').update(data).digest('hex')}
 }
 const calls=[]
 global.fetch=async url=>{calls.push(url);return new Response(files[url])}
 const run=()=>rel.autoUpdate({pieces},dest,()=>{})
 await run();assert.equal(calls.length,0)
 put('RASPUI','2.0.0-alpha8.13');await run();assert.equal(calls.length,0)
 put('RASPUI_Mail','2.0.0-alpha8.7');put('RASPUI_BiS','2.0.0-alpha8.20');put('RASPUI_Other','1.0.0')
 const digest=pieces.RASPUI_Mail.digest;pieces.RASPUI_Mail.digest='sha256:'+'0'.repeat(64)
 await assert.rejects(run(),/SHA-256/);assert.match(fs.readFileSync(toc('RASPUI'),'utf8'),/alpha8.13/)
 pieces.RASPUI_Mail.digest=digest;calls.length=0
 const r=await run()
 assert.equal(calls.length,2);assert(fs.existsSync(path.join(r.backup,'RASPUI_Mail','RASPUI_Mail.toc')))
 assert.equal(r.modules.RASPUI_Mail,v);assert.equal(r.modules.RASPUI,v)
 assert.equal(r.modules.RASPUI_BiS,'2.0.0-alpha8.20');assert.equal(r.modules.RASPUI_Other,'1.0.0')
 assert(!fs.existsSync(path.join(dest,'RASPUI_Farm')))
 await run();assert.equal(calls.length,2)
 console.log('PASS',r.message)
}
test().finally(()=>fs.rmSync(base,{recursive:true,force:true}))


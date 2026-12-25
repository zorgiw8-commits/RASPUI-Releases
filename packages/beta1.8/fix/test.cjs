const fs=require('fs'),p=require('path'),assert=require('assert/strict'),crypto=require('crypto')
const rel=require(p.resolve('Engine/releases.cjs'))
const names=['RASPUI','RASPUI_Wintersaber'],v='2.0.0-beta1.8',tag='addon-v'+v
const base=fs.mkdtempSync(p.join(require('os').tmpdir(),'tiger-')),dest=p.join(base,'Interface','AddOns')
if(!process.argv.includes('--live')){
 const assets=names.map(n=>{
  const name=n+'.zip',b=fs.readFileSync(name)
  return {name,size:b.length,digest:'sha256:'+crypto.createHash('sha256').update(b).digest('hex'),browser_download_url:'https://github.com/zorgiw8-commits/RASPUI-Releases/releases/download/'+tag+'/'+name}
 })
 global.fetch=async url=>url.startsWith('https://api.github.com/')?new Response(JSON.stringify([{tag_name:tag,assets}])):new Response(fs.readFileSync(p.basename(url)))
}
;(async()=>{
 const {addon}=await rel.check()
 for(const n of names){
  assert.equal(addon.pieces[n].version,'v'+v)
  fs.mkdirSync(p.join(dest,n),{recursive:true})
  fs.writeFileSync(p.join(dest,n,n+'.toc'),'## Version: 2.0.0-beta1.'+(n==='RASPUI'?7:4))
 }
 const result=await rel.autoUpdate(addon,dest,console.log)
 for(const n of names)assert.equal(result.modules[n],v)
 assert(fs.existsSync(p.join(dest,names[1],'Chief.lua')))
 assert.deepEqual(await rel.autoUpdate(addon,dest,console.log),{})
 console.log('PASS',result.modules)
})().finally(()=>fs.rmSync(base,{recursive:true,force:true}))

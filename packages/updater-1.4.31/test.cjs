const path=require('node:path'),fs=require('node:fs'),assert=require('node:assert/strict')
const root=path.resolve('verify/Engine'),rel=require(path.join(root,'releases.cjs')),mods=require(path.join(root,'modules.json'))
const selected=['RASPUI_Farm','RASPUI_Journal','RASPUI_Pull']
;(async()=>{
 const tag='addon-v2.0.0-beta1.2'
 const assets=['RASPUI',...selected].map(n=>({name:n+'.zip',size:1,digest:'sha256:'+'1'.repeat(64),browser_download_url:'https://github.com/zorgiw8-commits/RASPUI-Releases/releases/download/'+tag+'/'+n+'.zip'}))
 const fixture=await rel.check(async url=>new Response(JSON.stringify(new URL(url).searchParams.get('page')==='1'?Array.from({length:100},(_,i)=>({tag_name:'other-'+i,assets:[]})):[{tag_name:tag,assets}])))
 for(const id of selected)assert(fixture.addon.pieces[id])
 const c=await rel.check()
 for(const id of Object.keys(mods)){
  const v=c.addon.pieces[id]?.version
  console.log(id,v)
  assert(v,'Sin versión: '+id)
 }
 const dest=path.resolve('test-game/Interface/AddOns')
 fs.mkdirSync(dest,{recursive:true})
 await rel.install({confirmed:true,selected},dest,()=>{})
 for(const id of selected){
  const toc=fs.readFileSync(path.join(dest,id,id+'.toc'),'utf8')
  assert(toc.includes(c.addon.pieces[id].version.replace(/^v/,'')),id)
 }
 console.log('PASS catalog and install')
})().catch(err=>{console.error(err);process.exitCode=1})

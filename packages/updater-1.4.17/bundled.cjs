const fs=require('fs'),p=require('path'),assert=require('assert/strict'),rel=require(process.cwd()+'/verify/Engine/releases.cjs')
const base=fs.mkdtempSync(p.join(require('os').tmpdir(),'raspu-')),dest=p.join(base,'Interface','AddOns'),n='RASPUI_Wintersaber'
const put=(name,v)=>{fs.mkdirSync(p.join(dest,name),{recursive:true});fs.writeFileSync(p.join(dest,name,name+'.toc'),'## Version: '+v)}
let tag='v2.0.0-alpha8.18'
global.fetch=async()=>new Response(JSON.stringify([{tag_name:tag,assets:['RASPUI',n].map(name=>({name:name+'.zip',browser_download_url:'https://github.com/zorgiw8-commits/RASPUI-Releases/releases/download/'+tag+'/'+name+'.zip',size:1,digest:'sha256:'+'1'.repeat(64)}))}]))
;(async()=>{
put('RASPUI',tag.slice(1))
const r=await rel.install({confirmed:true,selected:[n]},dest,()=>{})
assert.equal(r.modules[n],'2.0.0-alpha8.22')
for(const x of ['Ready.lua','Echo.lua','Main.lua'])assert(fs.existsSync(p.join(dest,n,x)))
assert(!fs.existsSync(p.join(dest,'RASPUI_Echo')))
put(n,'2.0.0-alpha8.19')
assert.equal((await rel.autoUpdate((await rel.check()).addon,dest,()=>{})).modules[n],'2.0.0-alpha8.22')
tag='v2.0.0-alpha8.23';assert(!(await rel.check()).addon.pieces[n].bundled)
console.log('PASS')
})().finally(()=>fs.rmSync(base,{recursive:true,force:true}))

const fs=require('fs'),path=require('path'),assert=require('node:assert/strict'),crypto=require('crypto')
const rel=require(path.resolve('verify/Engine/releases.cjs'))
const game=fs.mkdtempSync(path.resolve('gps-test-')),dest=path.join(game,'Interface/AddOns')
const sv=path.join(game,'WTF/Account/A/R/C/SavedVariables')
fs.mkdirSync(sv,{recursive:true})
for(const id of ['RASPUI','RASPUI_Brujula','RASPUI_Wintersaber','RASPUI_Rutas']){
 fs.mkdirSync(path.join(dest,id),{recursive:true})
 fs.writeFileSync(path.join(dest,id,id+'.toc'),'## Version: 2.0.0-beta1.69\n')
}
fs.writeFileSync(path.join(sv,'RASPUI_Brujula.lua'),'RASPUI_BrujulaDB = { x=71 }')
fs.writeFileSync(path.join(sv,'RASPUI_Wintersaber.lua'),'RASPUITigerHands = {}')
const pieces={},files={}
for(const id of ['RASPUI','RASPUI_GPS','RASPUI_TigerGang','RASPUI_Rutas']){
 const data=fs.readFileSync(id+'.zip'),url='https://github.com/'+id+'.zip'
 files[url]=data
 pieces[id]={url,version:'v2.0.0-beta1.73',tag:id+'.zip',size:data.length,digest:'sha256:'+crypto.createHash('sha256').update(data).digest('hex')}
}
global.fetch=async url=>new Response(files[url])
;(async()=>{
 const run=()=>rel.autoUpdate({pieces},dest,()=>{})
 await run()
 assert.deepEqual(fs.readdirSync(dest).filter(x=>x.startsWith('RASPUI')).sort(),Object.keys(pieces).sort())
 assert.equal(fs.readFileSync(path.join(sv,'RASPUI_GPS.lua'),'utf8'),'RASPUI_GPSDB = { x=71 }')
 assert.equal(fs.readFileSync(path.join(sv,'RASPUI_TigerGang.lua'),'utf8'),'RASPUITigerGangHands = {}')
 await run()
 console.log('PASS migration and repeat')
})().catch(e=>{console.error(e);process.exitCode=1})


// Move the old module out of AddOns only after the new module is installed.
;(()=>{
 const fs=require('node:fs'),path=require('node:path')
 const update=module.exports.autoUpdate
 if(typeof update!=='function')throw Error('Missing autoUpdate')
 module.exports.autoUpdate=async function(catalog,dest,...rest){
  const run=()=>update.call(this,catalog,dest,...rest)
  if(!catalog?.pieces?.RASPUI_Rutas||typeof dest!=='string')return run()
  const old=path.join(dest,'RASPUI_Mining'),next=path.join(dest,'RASPUI_Rutas')
  const toc=path.join(next,'RASPUI_Rutas.toc')
  if(!fs.existsSync(path.join(old,'RASPUI_Mining.toc'))||fs.lstatSync(old).isSymbolicLink())return run()
  const seed=!fs.existsSync(next)
  if(seed){
   fs.mkdirSync(next)
   fs.writeFileSync(toc,'## Version: 2.0.0-beta1.25\n',{flag:'wx'})
  }
  try{
   const result=await run()
   if(fs.existsSync(toc)&&fs.existsSync(path.join(next,'Routes.lua'))&&fs.readFileSync(toc,'utf8').includes('RaspuRutas')){
    const root=path.dirname(dest)
    for(const dir of [path.join(root,'..','WTF','Account')]){
     if(!fs.existsSync(dir))continue
     const copy=(d,depth)=>{
      if(depth<0||!fs.existsSync(d)||fs.lstatSync(d).isSymbolicLink())return
      if(path.basename(d)==='SavedVariables'){
       const src=path.join(d,'RASPUI_Mining.lua'),dst=path.join(d,'RASPUI_Rutas.lua')
       if(fs.existsSync(src)&&!fs.existsSync(dst)&&fs.lstatSync(src).isFile())fs.copyFileSync(src,dst,fs.constants.COPYFILE_EXCL)
       return
      }
      for(const entry of fs.readdirSync(d,{withFileTypes:true}))if(entry.isDirectory()&&!entry.isSymbolicLink())copy(path.join(d,entry.name),depth-1)
     }
     copy(dir,4)
    }
    fs.renameSync(old,path.join(root,'RaspuRutas-backup-'+Date.now()))
   }
   return result
  }finally{
   if(seed&&fs.existsSync(toc)&&fs.readFileSync(toc,'utf8')==='## Version: 2.0.0-beta1.25\n'){
    fs.unlinkSync(toc);if(!fs.readdirSync(next).length)fs.rmdirSync(next)
   }
  }
 }
})()

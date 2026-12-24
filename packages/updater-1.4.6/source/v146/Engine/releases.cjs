'use strict';
const fs=require('node:fs'),path=require('node:path'),upd=require('./update.cjs'),{boundedJSON}=require('./bis.cjs'),mods=require('./modules.json');
const repo='zorgiw8-commits/RASPUI-Releases', version='1.4.6';
function key(v){
 const m=/^v?(\d+)\.(\d+)(?:\.(\d+))?(?:-?(alpha|beta|rc)(\d+)(?:\.(\d+))?)?$/i.exec(v);
 if(!m)return '';
 return [m[1],m[2],m[3],({alpha:1,beta:2,rc:3})[m[4]?.toLowerCase()]||4,m[5],m[6]].map(x=>String(x||0).padStart(9,'0')).join('.');
}
function asset(a,tag){
 const u=new URL(a.browser_download_url);
 if(u.origin!=='https://github.com'||u.username||u.password||u.pathname!=='/'+repo+'/releases/download/'+tag+'/'+a.name||!Number.isSafeInteger(a.size)||a.size<=0||!/^sha256:[a-f0-9]{64}$/i.test(a.digest))throw Error('Paquete sin verificación válida.');
 return {url:u.href,digest:a.digest,size:a.size,tag:a.name};
}
async function check(get=fetch){
 const list=await boundedJSON(await get('https://api.github.com/repos/'+repo+'/releases?per_page=50',{signal:AbortSignal.timeout(15000),redirect:'error',headers:{'User-Agent':'RASPUI-Updater'}}),8000000);
 if(!Array.isArray(list))throw Error('No se pudo comprobar la versión.');
 let manager=null,addon=null;
 for(const r of list){
  if(r.draft||!/^[-a-zA-Z0-9._]+$/.test(r.tag_name))continue;
  const tag=r.tag_name;
  for(const a of r.assets||[]){
   const m=/^RASPUI_Updater_Setup_v(\d+\.\d+\.\d+)\.exe$/.exec(a.name);
   if(m&&!r.prerelease&&key(m[1])>key(manager?.version||version)&&['v'+m[1],m[1],'updater-v'+m[1]].includes(tag)){
    manager={version:m[1],notes:String(r.body||'').slice(0,600),file:asset(a,tag)};
   }
  }
  const v=tag.replace(/^addon-/,'');
  if(key(v)<key('2.0.0-alpha8.2'))continue;
  const pieces={};
  for(const n of Object.keys(mods)){
   const a=r.assets.find(a=>a.name===n+'.zip');
   if(a)pieces[n]={...asset(a,tag),version:v};
  }
  if(pieces.RASPUI && Object.keys(pieces).length>1){
   if(!addon)addon={version:v,pieces:{}};
   if(key(v)>key(addon.version))addon.version=v;
   for(const [n,piece] of Object.entries(pieces)){
    if(!addon.pieces[n]||key(v)>key(addon.pieces[n].version))addon.pieces[n]=piece;
   }
  }
 }
 return {manager,addon};
}
async function install(req,dest,report){
 if(req.confirmed!==true||!Array.isArray(req.selected))throw Error('Confirma los módulos antes de instalar.');
 const chosen=[...new Set(req.selected||[])];
 if(!chosen.length||chosen.some(n=>n==='RASPUI'||!Object.hasOwn(mods,n)))throw Error('Selecciona al menos un módulo.');
 const existing=upd.installed(dest);
 const remove=(req.remove||[]).filter(n=>Object.hasOwn(mods,n)&&n!=='RASPUI'&&existing[n]&&!chosen.includes(n));
 const {addon}=await check();
 if(!addon)throw Error('Aún no hay módulos publicados. No se ha modificado WoW.');
 if(req.remote&&addon.version!==req.remote)throw Error('Ha cambiado la versión disponible. Vuelve a comprobarla.');
 const unavailable=chosen.filter(n=>!addon.pieces[n]&&!existing[n]);
 if(unavailable.length)throw Error('Módulos aún no publicados: '+unavailable.join(', ')+'. No se ha modificado WoW.');
 // Installed modules without a release are retained byte-for-byte.
 const selected=['RASPUI',...chosen.filter(n=>addon.pieces[n])];
 const preserved=chosen.filter(n=>!addon.pieces[n]);
 const pending=selected.filter(n=>!existing[n]||key(addon.pieces[n].version)>key(existing[n]));
 if(!pending.length&&!remove.length)return {message:'Los módulos publicados ya están al día. Se conservan los demás.',modules:existing};
 const archive={modules:new Map(),versions:{}};
  for(const n of pending){
    const part=await upd.readArchive(await upd.download(addon.pieces[n],report));
    if(!part.modules.has(n)||part.modules.size!==1)throw Error('Paquete de módulo incorrecto.');
    archive.modules.set(n,part.modules.get(n));archive.versions[n]=part.versions[n];
   }
 for(const n of pending){
  if(!archive.modules.has(n))throw Error('Falta el módulo '+n);
  if(existing[n]&&key(existing[n])>=key(archive.versions[n])){
   const toc=path.join(dest,n,n+'.toc');
   if(!fs.existsSync(toc))throw Error('Módulo incompleto');
   archive.modules.delete(n);delete archive.versions[n];
  }
 }
 const apply=selected.filter(n=>archive.modules.has(n));
 if(!apply.length&&!remove.length)return {message:'Ya tienes una versión posterior.',modules:existing};
 const result=await upd.installArchive(null,dest,report,{selected:apply,archive,remove});
 return {...result,modules:upd.installed(dest),message:result.message+(preserved.length?' Los demás módulos instalados se han conservado.':'')};
}
async function manager(req,folder,report){
 const m=(await check()).manager;
 if(!m||m.version!==req.version||m.file.digest!==req.digest)throw Error('La versión ha cambiado. Vuelve a comprobarla.');
 const bytes=await upd.download(m.file,report);
 if(bytes.toString('ascii',0,2)!=='MZ')throw Error('Formato de actualización incorrecto.');
 fs.writeFileSync(path.join(folder,'Setup.exe'),bytes,{flag:'wx'});
 return {message:'Descarga verificada.',digest:m.file.digest.slice(7)};
}
module.exports={check,install,manager,key};

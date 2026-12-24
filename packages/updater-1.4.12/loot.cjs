'use strict';
const fs=require('node:fs'),path=require('node:path');
const repo='zorgiw8-commits/RASPUI-Releases',file='loot/history.csv';
const api='https://api.github.com/repos/'+repo+'/contents/'+file;
const raw='https://raw.githubusercontent.com/'+repo+'/main/'+file;
const fields=['date','player','class','item','boss','instance','response','itemId','id'];
const check=(ok,msg='Formato de historial incorrecto')=>{if(!ok)throw Error(msg)};
function lua(src){
 const start=/^RCLootCouncilLootDB\s*=\s*/m.exec(src);
 check(start,'Falta RCLootCouncilLootDB. Esperando a que WoW termine de guardar.');
 let pos=start.index+start[0].length,count=0;
 const space=/(?:\s+|--[^\r\n]*)*/y,number=/-?\d+(?:\.\d+)?(?:[Ee][+-]?\d+)?|true|false|nil/y;
 function peek(){space.lastIndex=pos;space.exec(src);pos=space.lastIndex;return src[pos]}
 function value(depth){
  check(depth<32&&++count<1500000);
  const c=peek();
  if(c==='{'){
   pos++;const obj=Object.create(null);let n=1;
   while(peek()!=='}'){
    let key;
    if(peek()==='['){pos++;key=value(depth+1);check(['string','number'].includes(typeof key));check(peek()===']');pos++;check(peek()==='=');pos++}
    else key=n++;
    check(!Object.hasOwn(obj,key));obj[key]=value(depth+1);
    if(peek()===','||peek()===';')pos++;else check(peek()==='}');
   }
   pos++;return obj;
  }
  if(c==='"'||c==="'"){
   pos++;let out='';
   while(pos<src.length){
    let ch=src[pos++];if(ch===c)return out;
    if(ch==='\\'){
     ch=src[pos++];if(/\d/.test(ch)){let digits=ch;while(digits.length<3&&/\d/.test(src[pos]))digits+=src[pos++];ch=String.fromCharCode(+digits)}
     else ch=({n:'\n',r:'\r',t:'\t'})[ch]??ch;
    }
    out+=ch;check(out.length<100000);
   }
   throw Error('Archivo incompleto');
  }
  number.lastIndex=pos;const m=number.exec(src);check(m);pos=number.lastIndex;
  return m[0]==='nil'?null:m[0]==='true'?true:m[0]==='false'?false:Number(m[0]);
 }
 const db=value(0);check(db?.factionrealm&&typeof db.factionrealm==='object');
 return db.factionrealm;
}
function validate(r){
 for(const k of fields)check(typeof r[k]==='string'&&r[k].length>0&&r[k].length<=240&&!/[\x00-\x1f]|^\s*[=+@-]/.test(r[k]));
 check(/^\d{4}-\d\d-\d\d$/.test(r.date)&&/^\d{1,10}$/.test(r.itemId)&&/^\d{8,14}-\d{1,8}$/.test(r.id)&&/^[A-Z_]{2,20}$/.test(r.class));
 return r;
}
function awards(src,realm,owner){
 const group=lua(src)[realm];check(group,'No se encuentra la facción y reino configurados.');
 const rows=[];
 for(const [player,list] of Object.entries(group))for(const a of Object.values(list)){
  if(owner&&a.owner!==owner)continue;
  const item=/\|Hitem:(\d+)[^|]*\|h\[([^\]]+)\]/.exec(a.lootWon);
  check(item,'Hay una adjudicación sin enlace de objeto válido.');
  rows.push(validate({date:a.date.replaceAll('/','-'),player,class:a.class,item:item[2],boss:a.boss||'Unknown',instance:a.instance||'Unknown',response:a.response||'Unknown',itemId:item[1],quality:quality(a.lootWon),id:a.id}));
 }
 return rows;
}
function parseCSV(data){
 const lines=data.replace(/^\uFEFF/,'').trimEnd().split(/\r?\n/);
 function columns(line){
  const values=[];let i=0;
  while(i<line.length){
   const pattern=/"((?:""|[^"])*)"(,|$)/y;pattern.lastIndex=i;
   const m=pattern.exec(line);check(m);values.push(m[1].replaceAll('""','"'));i=pattern.lastIndex;
  }
  check(values.length===fields.length&&!line.endsWith(','));return values;
 }
 check(columns(lines.shift()).every((v,i)=>v===fields[i]));
 const rows=lines.map(line=>{const values=columns(line);return validate(Object.fromEntries(fields.map((k,i)=>[k,values[i]])))});
 check(rows.length&&new Set(rows.map(r=>r.id)).size===rows.length);return rows;
}
function csv(rows){return [fields,...rows.map(r=>fields.map(k=>r[k]))].map(line=>line.map(v=>'"'+v.replaceAll('"','""')+'"').join(',')).join('\n')+'\n'}
function merge(old,local){
 const seen=new Map(old.map(r=>[r.id,r])),fresh=[];
 for(const r of local){
  const prior=seen.get(r.id);
  if(prior){check(prior.player===r.player&&prior.itemId===r.itemId,'Conflicto de ID '+r.id+'. Revisa el reparto antes de publicar.');continue}
  fresh.push(r);seen.set(r.id,r);
 }
 return [...fresh,...old].sort((a,b)=>b.date.localeCompare(a.date)||Number(b.id.split('-')[0])-Number(a.id.split('-')[0]));
}
async function request(fetcher,url,init={}){
 const res=await fetcher(url,{...init,redirect:'error',signal:AbortSignal.timeout(18000)});
 if(!res.ok)throw Object.assign(Error('GitHub HTTP '+res.status+([401,403,404].includes(res.status)?' · Revisa permisos o límite de consultas.':'')),{status:res.status});
 let size=0,buf=[];for await(const part of res.body){size+=part.length;check(size<4000000,'Historial demasiado grande');buf.push(part)}
 return Buffer.concat(buf).toString('utf8');
}
function fillLocalQuality(result,root){
 if(!root||!result.rows.some(r=>!r.quality))return;
 try{
  if(path.basename(root).toLowerCase()==='addons')root=path.dirname(path.dirname(root));
  const folder=path.join(root,'WTF','Account'),known=new Map();
  for(const entry of fs.readdirSync(folder,{withFileTypes:true})){
   if(!entry.isDirectory())continue;
   const file=path.join(folder,entry.name,'SavedVariables','RCLootCouncil.lua');
   if(!fs.existsSync(file))continue;
   const stat=fs.lstatSync(file);
   if(!stat.isFile()||stat.size>64000000)continue;
   const src=fs.readFileSync(file,'utf8').split(/^RCLootCouncilLootDB\s*=/m)[1]||'';
   for(const hit of src.matchAll(/\["lootWon"\]\s*=\s*"([^"\r\n]*?\|Hitem:(\d+)[^"\r\n]*)"/g)){
    const q=quality(hit[1]);if(q)known.set(hit[2],q);
   }
  }
  for(const r of result.rows)if(!r.quality)r.quality=known.get(r.itemId)||'';
 }catch{}
}

function quality(link){
 const q=/\|cnIQ([0-8]):/i.exec(link)?.[1];
 if(q)return q;
 const color=/\|c[\da-f]{2}([\da-f]{6})/i.exec(link)?.[1].toLowerCase();
 return ({'9d9d9d':'0',ffffff:'1','1eff00':'2','0070dd':'3','0070ff':'3',a335ee:'4',ff8000:'5',e6cc80:'6','00ccff':'7'})[color]||'';
}
async function withQuality(result,local,headers,fetcher){
 const pathQ='loot/item-quality.json',urlQ=api.replace(file,pathQ);
 const known=new Set(result.rows.map(r=>r.itemId)),types=new Map();
 for(const r of local)if(known.has(r.itemId)&&r.quality)types.set(r.itemId,r.quality);
 try{
  let meta,data={};
  try{
   if(headers.Authorization){
    meta=JSON.parse(await request(fetcher,urlQ+'?ref=main',{headers}));
    data=JSON.parse(Buffer.from(meta.content,'base64').toString('utf8'));
   }else data=JSON.parse(await request(fetcher,raw.replace(file,pathQ)+'?t='+Math.floor(Date.now()/120000),{headers}));
  }catch(e){if(e.status!==404)throw e}
  const out=Object.create(null);
  for(const [k,v] of Object.entries(data))if(/^\d{1,10}$/.test(k)&&/^[0-8]$/.test(String(v)))out[k]=String(v);
  let dirty=false;
  for(const [k,v] of types)if(out[k]!==v){out[k]=v;dirty=true}
  for(const [k,v] of Object.entries(out))types.set(k,v);
  if(headers.Authorization&&dirty){
   const content=Buffer.from(JSON.stringify(out)).toString('base64');
   await request(fetcher,urlQ,{method:'PUT',headers:{...headers,'Content-Type':'application/json'},body:JSON.stringify({branch:'main',message:'Loot Council · Calidades de objetos',sha:meta?.sha,content})});
  }
 }catch{result.warning='Calidades pendientes de sincronización.'}
 for(const r of result.rows)r.quality=types.get(r.itemId)||'';
 return result;
}

async function sync(opt,fetcher=fetch){
 const headers={'User-Agent':'RASPUI-Loot','Accept':'application/vnd.github+json'};
 if(!opt.token)return withQuality({rows:parseCSV(await request(fetcher,raw+'?t='+Math.floor(Date.now()/120000),{headers})),added:0},[],headers,fetcher);
 check(opt.owner?.trim()&&opt.realm?.trim()&&path.basename(opt.source).toLowerCase()==='rclootcouncil.lua','Selecciona el archivo activo y el responsable del reparto.');
 const st=fs.lstatSync(opt.source);
 check(st.isFile()&&st.size<64000000&&Date.now()-st.mtimeMs>1800,'WoW está guardando o el archivo no es válido.');
 const src=fs.readFileSync(opt.source,'utf8'),after=fs.statSync(opt.source);
 check(st.mtimeMs===after.mtimeMs&&st.size===after.size,'WoW está guardando.');
 const local=awards(src,opt.realm,opt.owner);
 check(local.length,'No hay adjudicaciones del responsable indicado.');
 headers.Authorization='Bearer '+opt.token;
 for(let retry=0;retry<3;retry++){
  const meta=JSON.parse(await request(fetcher,api+'?ref=main',{headers}));
  check(meta.encoding==='base64'&&meta.content&&/^[a-f0-9]{40}$/.test(meta.sha),'No se pudo validar el historial remoto.');
  const old=parseCSV(Buffer.from(meta.content,'base64').toString('utf8')),rows=merge(old,local),added=rows.length-old.length;
  if(!added)return withQuality({rows,added},local,headers,fetcher);
  const data=Buffer.from(csv(rows));check(data.length<1000000,'Historial cercano al límite. Se requiere archivado.');
  try{
   const saved=JSON.parse(await request(fetcher,api,{method:'PUT',headers:{...headers,'Content-Type':'application/json'},body:JSON.stringify({branch:'main',message:'Loot Council · '+added+' nuevas adjudicaciones',sha:meta.sha,content:data.toString('base64')})}));
   check(saved.content?.sha);return withQuality({rows,added},local,headers,fetcher);
  }catch(e){if(![409,422].includes(e.status)||retry===2)throw e}
 }
}
module.exports={lua,awards,parseCSV,csv,merge,sync};
if(require.main===module)(async()=>{
 try{
  let input='';for await(const part of process.stdin)input+=part;
  const opt=JSON.parse(Buffer.from(input,'base64').toString('utf8'));
  let result;
  try{result=await sync(opt)}catch(e){
   if(!opt.token)throw e;
   result=await sync({});
   result.warning='Publicación pendiente. '+(e.name==='Error'&&!e.code?e.message:'Revisa el archivo y la conexión.');
  }
  fillLocalQuality(result,opt.gameRoot);
  process.stdout.write(JSON.stringify({ok:true,...result}));
 }catch(e){process.stdout.write(JSON.stringify({ok:false,message:e.message?.startsWith('GitHub HTTP')||e.name==='Error'&&!e.code?e.message:'No se pudo leer el historial. Se conserva la última copia.'}));}
})();

const fs=require('fs'),p=require('path'),os=require('os'),crypto=require('crypto'),assert=require('assert'),cp=require('child_process');
const eng=p.resolve('updater146/extracted/Engine'),lib=require(eng+'/releases.cjs'),upd=require(eng+'/update.cjs');
function hash(f){return crypto.createHash('sha256').update(fs.readFileSync(f)).digest('hex')}
function files(d){return Object.fromEntries(fs.readdirSync(d,{recursive:true}).sort().filter(f=>fs.statSync(p.join(d,f)).isFile()).map(f=>[f,hash(p.join(d,f))]))}
(async()=>{
 const root=fs.mkdtempSync(p.join(os.tmpdir(),'raspui146-'));try{
 cp.execFileSync('unzip',['-q','RASPUI_2.0_alpha8.2_Completa.zip','-d',root]); const toc=cp.execFileSync('find',[root,'-name','RASPUI.toc'],{encoding:'utf8'}).trim().split('\n')[0]; const origin=p.dirname(p.dirname(toc));
 const dest=p.join(root,'Test','Interface','AddOns');fs.mkdirSync(dest,{recursive:true});for(const n of fs.readdirSync(origin).filter(n=>n.startsWith('RASPUI')&&fs.statSync(p.join(origin,n)).isDirectory()))fs.cpSync(p.join(origin,n),p.join(dest,n),{recursive:true});
 const installed=upd.installed(dest),chosen=Object.keys(installed).filter(n=>n!=='RASPUI'&&Object.hasOwn(require(eng+'/modules.json'),n));
 const preserved=Object.keys(installed).filter(n=>!['RASPUI','RASPUI_BiS'].includes(n));assert(preserved.length>10);const before=Object.fromEntries(preserved.map(n=>[n,files(p.join(dest,n))]));
 const vars=p.join(root,'Test','WTF','Account','test','SavedVariables');fs.mkdirSync(vars,{recursive:true});fs.writeFileSync(p.join(vars,'RASPUI.lua'),'test = {123}');const varsHash=hash(p.join(vars,'RASPUI.lua'));
 const online=await lib.check();assert.equal(online.addon.version,'v2.0.0-alpha8.3');
 console.log('PREVIOUS',installed);
 const result=await lib.install({confirmed:true,selected:chosen,remove:[],remote:online.addon.version},dest,console.log);
 assert.equal(result.modules.RASPUI,'2.0.0-alpha8.3');assert.equal(result.modules.RASPUI_BiS,'2.0.0-alpha8.3');
 for(const n of preserved)assert.deepEqual(files(p.join(dest,n)),before[n],n);
 assert.equal(hash(p.join(vars,'RASPUI.lua')),varsHash);
 assert(fs.existsSync(p.join(result.backup,'RASPUI_BiS')));
 console.log('PASS',preserved.length,'unchanged modules, saved variables unchanged, old core/BiS backed up');
 const second=await lib.install({confirmed:true,selected:chosen,remove:[],remote:online.addon.version},dest,()=>{throw Error('unexpected download')});console.log('PASS repeat',second.message);
 const fresh=p.join(root,'Fresh','Interface','AddOns');fs.mkdirSync(fresh,{recursive:true});
 await assert.rejects(lib.install({confirmed:true,selected:['RASPUI_Debuffs']},fresh,()=>{}),/no publicados/);assert.deepEqual(fs.readdirSync(fresh),[]);
 console.log('PASS unavailable fresh module rejected');
 }finally{fs.rmSync(root,{recursive:true,force:true})}
})().catch(e=>{console.error(e);process.exit(1)});

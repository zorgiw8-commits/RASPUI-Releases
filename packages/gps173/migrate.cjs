// Migration is limited to modules present in this WoW installation.
const migrations = {RASPUI_Brujula:"RASPUI_GPS",RASPUI_Wintersaber:"RASPUI_TigerGang"};
function migrateNames(dest,selected){
 const fs=require('node:fs'),path=require('node:path'),join=path.join;
 const dir=p=>fs.lstatSync(p,{throwIfNoEntry:false})?.isDirectory();
 const file=p=>fs.lstatSync(p,{throwIfNoEntry:false})?.isFile();
 const game=path.resolve(dest,'../..');
 if(!dir(dest)||!dir(path.dirname(path.resolve(dest))))return;
 for(const [old,id] of Object.entries(migrations)){
  if(!selected.includes(id))continue;
  const src=join(dest,old),target=join(dest,id);
  if(!dir(src)||!file(join(src,old+'.toc'))||!dir(target)||!file(join(target,id+'.toc')))continue;
  const toc=fs.readFileSync(join(src,old+'.toc'),'utf8');
  if(!/## Version:\s*2\.0\.0-beta1\.\d+/.test(toc))continue;
  function walk(p,depth){
   if(!dir(p))return;
   if(depth){
    for(const entry of fs.readdirSync(p,{withFileTypes:true}))if(entry.isDirectory())walk(join(p,entry.name),depth-1);
    return;
   }
   const sv=join(p,'SavedVariables'),from=join(sv,old+'.lua'),to=join(sv,id+'.lua');
   if(!dir(sv)||!file(from)||fs.existsSync(to))return;
   const data=fs.readFileSync(from,'utf8').replace(/^(\uFEFF?\s*)RASPUI_BrujulaDB(?=\s*=)/gm,'$1RASPUI_GPSDB')
     .replace(/^(\uFEFF?\s*)RASPUITiger(ChiefEnd|ChiefOptions|QuestStarts|Hands)(?=\s*=)/gm,'$1RASPUITigerGang$2');
   fs.writeFileSync(to,data,{flag:'wx'});
  }
  if(dir(join(game,'WTF')))walk(join(game,'WTF','Account'),3);
  const backup=fs.mkdtempSync(join(path.dirname(path.resolve(dest)),'RASPUI-migration-'));
  fs.renameSync(src,join(backup,old));
 }
}


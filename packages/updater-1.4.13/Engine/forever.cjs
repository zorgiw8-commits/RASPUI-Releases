'use strict';
const check=(v,msg)=>{if(!v)throw Error(msg)};
function sanitize(html){
 check(typeof html==='string' && html.length<100000,'tooltip');
 const out=html.replace(/<!--[\s\S]*?-->/g,'').split(/(<[^>]*>)/g).map((part,i)=>{
  if(!(i%2))return part.replaceAll('<','&lt;');
  const tag=/^<(\/?)(table|tbody|tr|td|th|b|strong|em|i|u|small|span|div|p|br|a|ul|li|sup|s)(?=[\s/>])/i.exec(part);
  if(!tag)return '';
  const name=tag[2].toLowerCase()==='a'?'span':tag[2].toLowerCase();
  if(tag[1])return '</'+name+'>';
  const cls=(/\sclass\s*=\s*["']([a-z0-9 _-]{1,120})["']/i.exec(part)||[])[1];
  return '<'+name+(cls?' class="'+cls+'"':'')+'>';
 }).join('');
 check(out.replace(/<[^>]*>/g,'').trim().length>8,'empty');
 return out;
}
function xmlField(xml,name){
 const m=new RegExp('<'+name+'(?:\\s[^>]*)?>([\\s\\S]*?)</'+name+'>','i').exec(xml);
 return (m?.[1]||'').trim().replace(/^<!\[CDATA\[([\s\S]*)\]\]>$/,'$1');
}
async function get(url,fetcher,timeout){
 const res=await fetcher(url,{redirect:'error',signal:AbortSignal.timeout(timeout),headers:{'User-Agent':'RASPUI-Updater/1.4.13','Accept-Language':'en-US,en;q=0.9'}});
 check(res.ok,'HTTP '+res.status);
 let size=0,chunks=[];
 for await(const part of res.body){size+=part.length;check(size<=1024*1024,'size');chunks.push(part)}
 return Buffer.concat(chunks);
}
async function tooltip(id,fetcher=fetch){
 check(/^[1-9]\d{0,9}$/.test(id),'id');
 let html,icon,source,quality,errors=[];
 for(const format of ['json','xml']){
  try{
   const url=format==='json'?'https://nether.wowhead.com/forever/tooltip/item/'+id:'https://www.wowhead.com/forever/item='+id+'&xml';
   const raw=(await get(url,fetcher,6000)).toString('utf8');
   let data;
   if(format==='json')data=JSON.parse(raw);
   else{
    check(raw.includes('<wowhead')&&new RegExp('<item\\s+id=["\']'+id+'["\']').test(raw),'xml');
    data={tooltip:xmlField(raw,'htmlTooltip'),icon:xmlField(raw,'icon'),quality:/<quality id="(\d)"/.exec(raw)?.[1]};
   }
   check(!data.error&&(!data.id||String(data.id)===id),'item');
   html=sanitize(data.tooltip);icon=data.icon;quality=String(data.quality??'');source=format;break;
  }catch(e){errors.push(e.message)}
 }
 check(html,errors.join(' / '));
 let image='';
 if(typeof icon==='string'&&/^[a-z0-9_-]{1,120}$/i.test(icon)){
  try{
   const jpg=await get('https://wow.zamimg.com/images/wow/icons/large/'+icon.toLowerCase()+'.jpg',fetcher,3000);
   if(jpg[0]===255&&jpg[1]===216)image=jpg.toString('base64');
  }catch{}
 }
 return {id,html,image,source,quality};
}
module.exports={tooltip,sanitize};
if(require.main===module)tooltip(process.argv[2]).then(r=>process.stdout.write(JSON.stringify(r))).catch(e=>{process.stderr.write(e.message);process.exitCode=1});


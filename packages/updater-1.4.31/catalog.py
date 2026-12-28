from pathlib import Path
for name in ['v1423/RASPUI-Updater.ps1','setup1424.nsi','smoke1424.ps1','TrayTest.ps1']:
 p=Path(name)
 s=p.read_text(encoding='utf-8-sig')
 assert '1.4.30' in s
 p.write_text(s.replace('1.4.30','1.4.31'),encoding='utf-8-sig' if name.endswith('.ps1') else 'utf8')
p=Path('v1423/Engine/releases.cjs')
s=p.read_text(encoding='utf8')
assert s.count('releases?per_page=50')==1
s=s.replace(' const list=await boundedJSON',""" let manager=null,addon=null;
 const pages=new Set();
 for(let page=1;;page++){
 const list=await boundedJSON""").replace("releases?per_page=50'","releases?per_page=100&page='+page")
s=s.replace(' let manager=null,addon=null;\n for(const r of list){',' for(const r of list){')
s=s.replace(' if(addon){',""" if(list.length<100)break;
 const head=list[0].tag_name;
 if(pages.has(head))throw Error('GitHub repitió una página del catálogo. Vuelve a comprobar.');
 pages.add(head);
 }
 if(addon){""",1)
assert s.count('let manager=null,addon=null;')==1
p.write_text(s,encoding='utf8')

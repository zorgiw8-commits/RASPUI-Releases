const assert=require('node:assert/strict'), l=require('./loot.cjs')
const row={player:'Test',class:'ROGUE',item:'Example',date:'2026-01-01',boss:'Boss',instance:'Raid',response:'Banking',itemId:'67890',id:'1234567890-1'}
const source='RCLootCouncilLootDB = { ["factionrealm"] = { ["Test"] = { ["Test"] = { { ["date"]="2026/01/01", ["class"]="ROGUE", ["lootWon"]="|cnIQ2:|Hitem:67890::::|h[Example]|h|r", ["id"]="1234567890-1", ["response"]="Banking", ["owner"]="Officer", }, }, }, }, }'
assert.equal(l.awards(source,'Test')[0].quality,'2')
assert.equal(l.awards(source.replace('cnIQ2:','cff0070dd'),'Test')[0].quality,'3')
assert.equal(l.awards(source.replace('cnIQ2:','cffa335ee'),'Test')[0].quality,'4')
let data=l.csv([row])
const fetcher=async url=>new Response(url.includes('item-quality')?'{"67890":"2","67891":"4"}':data)
;(async()=>{
 const first=await l.sync({},fetcher);assert.equal(first.rows[0].quality,'2')
 data=l.csv([...first.rows,{...row,itemId:'67891',id:'1234567890-2',response:'Disenchant'}])
 const second=await l.sync({},fetcher);assert.equal(second.rows[1].quality,'4')
 assert.equal(second.rows[1].response,'Disenchant')
})()

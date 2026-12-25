const rel=require(process.cwd()+'/old/Engine/releases.cjs'),fs=require('fs'),assert=require('assert/strict');
(async()=>{
const {manager:m,addon}=await rel.check();
assert.equal(Object.keys(addon.pieces).length,14);
for(const p of Object.values(addon.pieces))assert.equal(p.version.replace(/^v/,''),'2.0.0-beta1');
assert.equal(m?.version,'1.4.18');
assert.equal(m.file.digest,'sha256:0d7d6bf153c8cc55705b97719762cde4ea250446a3c03164b1d23f4876e6eb2e');
const dir=fs.mkdtempSync('check-');
await rel.manager({version:m.version,digest:m.file.digest},dir,()=>{});
assert(fs.readFileSync(dir+'/Setup.exe').equals(fs.readFileSync('packages/updater-1.4.18/RASPUI_Updater_Setup_v1.4.18.exe')));
console.log('PASS 1.4.17 -> 1.4.18');
})()

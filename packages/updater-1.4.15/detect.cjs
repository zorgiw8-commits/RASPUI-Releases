const rel=require(process.cwd()+'/old/Engine/releases.cjs'),fs=require('fs'),assert=require('assert/strict');
(async()=>{
const m=(await rel.check()).manager;
assert.equal(m?.version,'1.4.15');
assert.equal(m.file.digest,'sha256:91b75949e1839d0c8336e5fd49fa33c148849365729ea598bb76c03b695eac4d');
const dir=fs.mkdtempSync('check-');
await rel.manager({version:m.version,digest:m.file.digest},dir,()=>{});
assert(fs.readFileSync(dir+'/Setup.exe').equals(fs.readFileSync('packages/updater-1.4.15/RASPUI_Updater_Setup_v1.4.15.exe')));
console.log('PASS 1.4.14 -> 1.4.15');
})()

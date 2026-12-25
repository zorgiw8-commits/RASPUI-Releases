const rel=require(process.cwd()+'/old/Engine/releases.cjs'),fs=require('fs'),assert=require('assert/strict');
(async()=>{
const m=(await rel.check()).manager;
assert.equal(m?.version,'1.4.18');
assert.equal(m.file.digest,'sha256:cc135a4c32f7921a0889860727949ce0a73ad26ac4b26e475cab1659c99f03f3');
const dir=fs.mkdtempSync('check-');
await rel.manager({version:m.version,digest:m.file.digest},dir,()=>{});
assert(fs.readFileSync(dir+'/Setup.exe').equals(fs.readFileSync('packages/updater-1.4.18/RASPUI_Updater_Setup_v1.4.18.exe')));
console.log('PASS 1.4.17 -> 1.4.18');
})()

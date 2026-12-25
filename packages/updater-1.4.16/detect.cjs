const rel=require(process.cwd()+'/old/Engine/releases.cjs'),fs=require('fs'),assert=require('assert/strict');
(async()=>{
const m=(await rel.check()).manager;
assert.equal(m?.version,'1.4.16');
assert.equal(m.file.digest,'sha256:83d6dc2f4922239aa490e821780d1f48e9f95df800f7729e6d2d12fd5c9146fe');
const dir=fs.mkdtempSync('check-');
await rel.manager({version:m.version,digest:m.file.digest},dir,()=>{});
assert(fs.readFileSync(dir+'/Setup.exe').equals(fs.readFileSync('packages/updater-1.4.16/RASPUI_Updater_Setup_v1.4.16.exe')));
console.log('PASS 1.4.15 -> 1.4.16');
})()

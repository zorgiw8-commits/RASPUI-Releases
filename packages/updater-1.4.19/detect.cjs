const rel=require(process.cwd()+'/old/Engine/releases.cjs'),fs=require('fs'),assert=require('assert/strict');
(async()=>{
const m=(await rel.check()).manager;
assert.equal(m?.version,'1.4.19');
assert.equal(m.file.digest,'sha256:4e242f788ae699a410e4ef7663de675425e4e29b2a3f21f05676e8fbdf286bfb');
const dir=fs.mkdtempSync('check-');
await rel.manager({version:m.version,digest:m.file.digest},dir,()=>{});
assert(fs.readFileSync(dir+'/Setup.exe').equals(fs.readFileSync('packages/updater-1.4.19/RASPUI_Updater_Setup_v1.4.19.exe')));
console.log('PASS 1.4.18 -> 1.4.19');
})()

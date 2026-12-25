const rel=require(process.cwd()+'/old/Engine/releases.cjs'),fs=require('fs'),assert=require('assert/strict');
(async()=>{
const m=(await rel.check()).manager;
assert.equal(m?.version,'1.4.17');
assert.equal(m.file.digest,'sha256:abb1232ab24b0c447f9d3e5e99ef82d9bc36651a433923568b1deb847bc1336d');
const dir=fs.mkdtempSync('check-');
await rel.manager({version:m.version,digest:m.file.digest},dir,()=>{});
assert(fs.readFileSync(dir+'/Setup.exe').equals(fs.readFileSync('packages/updater-1.4.17/RASPUI_Updater_Setup_v1.4.17.exe')));
console.log('PASS 1.4.16 -> 1.4.17');
})()

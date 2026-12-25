const rel=require(process.cwd()+'/old/Engine/releases.cjs'),fs=require('fs'),assert=require('assert/strict');
(async()=>{
const m=(await rel.check()).manager;
assert.equal(m?.version,'1.4.16');
assert.equal(m.file.digest,'sha256:d9c526ace3f4f2788b61852d55f764779e07ec2492e4948903232d76675b196c');
const dir=fs.mkdtempSync('check-');
await rel.manager({version:m.version,digest:m.file.digest},dir,()=>{});
assert(fs.readFileSync(dir+'/Setup.exe').equals(fs.readFileSync('packages/updater-1.4.16/RASPUI_Updater_Setup_v1.4.16.exe')));
console.log('PASS 1.4.15 -> 1.4.16');
})()

from pathlib import Path
import shutil
def patch(path,old,new):
 p=Path('RASPUI')/path
 s=p.read_text()
 assert s.count(old)==1,old
 p.write_text(s.replace(old,new))
patch('Init.lua','"Journal","Wintersaber"','"Journal","Wintersaber","Alterac"')
patch('Hub.lua',' {"Wintersaber",',' {"Alterac","Alterac Valley","Honor, reputación y récords","","INV_BannerPVP_02"},\n {"Wintersaber",')
# Retain the old saved variable declaration for users upgrading before installing the module.
patch('RASPUI.toc','RASPUIFarmDB, RASPUISetupDB','RASPUIFarmDB, RASPUISetupDB, RASPUIAlteracDB')
p=Path('RASPUI_Alterac')
p.mkdir()
shutil.copy('../../beta1.22/Alterac.lua',p/'Alterac.lua')
s=(p/'Alterac.lua').read_text()
s=s.replace('local S=RASPUIShared','local S=RASPUIShared\nif not S or not S.enabled("Alterac") then return end',1)
(p/'Alterac.lua').write_text(s)
(p/'RASPUI_Alterac.toc').write_text("""## Interface: 16001, 16002
## Title: RASPUI - Alterac Valley
## Version: 2.0.0-beta1.23
## Dependencies: RASPUI
## SavedVariablesPerCharacter: RASPUIAlteracHistory
Alterac.lua
""")
s=s.replace('RASPUIAlteracDB=RASPUIAlteracDB or {games={}}','RASPUIAlteracHistory=RASPUIAlteracHistory or RASPUIAlteracDB or {games={}}\n RASPUIAlteracDB=nil').replace('db=RASPUIAlteracDB','db=RASPUIAlteracHistory')
assert 'db=RASPUIAlteracHistory' in s
(p/'Alterac.lua').write_text(s)
assert not Path('RASPUI/Alterac.lua').exists() and 'Alterac.lua' not in Path('RASPUI/RASPUI.toc').read_text()

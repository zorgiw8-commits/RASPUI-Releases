from pathlib import Path
import shutil
def patch(path,old,new):
 p=Path('RASPUI')/path
 s=p.read_text()
 assert s.count(old)==1,old
 p.write_text(s.replace(old,new))
patch('Init.lua',' S.cfg=d S.live={}',' if d.active.Alterac==nil then d.active.Alterac=true end\n  S.cfg=d S.live={}')
patch('Hub.lua','local function available(key)','local function available(key)\n if key=="Alterac" then return true end')
patch('Hub.lua',' {"Wintersaber",',' {"Alterac","Alterac Valley","Honor, reputación y récords","","Ability_Warrior_RallyingCry"},\n {"Wintersaber",')
patch('RASPUI.toc','RASPUIFarmDB, RASPUISetupDB','RASPUIFarmDB, RASPUISetupDB, RASPUIAlteracDB')
patch('RASPUI.toc','Hub.lua','Hub.lua\nAlterac.lua')

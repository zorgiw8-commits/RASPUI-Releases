from pathlib import Path
p=Path('RASPUI_Mail/Mail/BulkAttach.lua')
s=p.read_text()
def replace(a,b):
 global s
 assert s.count(a)==1,a
 s=s.replace(a,b)
replace('local function bagSlot(button)', '''-- Some unrelated frames return a FontString or protected value from GetName.
local function frameName(frame)
 local value=call(frame.GetName,frame)
 if safe(value) and type(value)=="string" then return value end
 return ""
end
local function bagSlot(button)''')
replace('local name=call(button.GetName,button) or ""','local name=frameName(button)')
replace('local name=call(f.GetName,f)','local name=frameName(f)')
replace('if (name and (name:match','if (name~="" and (name:match')
replace('or (f.GetBagID and f.GetSlotID and f.IsObjectType and f:IsObjectType("Button"))','or (type(f.GetBagID)=="function" and type(f.GetSlotID)=="function" and call(f.IsObjectType,f,"Button")==true)')
replace('if not button or not button.GetScript or not button.SetScript then return end','if not button or type(button.GetScript)~="function" or type(button.SetScript)~="function" then return end')
replace('local original=button:GetScript("OnClick")','local original=call(button.GetScript,button,"OnClick")')
replace('if not original or (installed[button]', 'if type(original)~="function" or (installed[button]')
p.write_text(s)
for filename in ('RASPUI/RASPUI.toc','RASPUI/Hub.lua','RASPUI_Mail/RASPUI_Mail.toc'):
 p=Path(filename)
 s=p.read_text()
 replace('1.15','1.16')
 p.write_text(s)

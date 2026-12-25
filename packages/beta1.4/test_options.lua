local controls,buttons,labels={}, {}, {}
local proto={}
function proto:SetScript(k,v)self[k]=v end
function proto:SetText(s)self.text=s end
function proto:CreateTexture()return setmetatable({},{__index=proto})end
function proto:SetPoint(...)self.point={...}end
function proto:Show()self.visible=true end
setmetatable(proto,{__index=function()return function()end end})
local function frame()return setmetatable({},{__index=proto})end
CreateFrame=function(kind)
 local f=frame()
 if kind=="Button" then controls[#controls+1]=f end
 return f
end
local panel
local W={}
W.text=function(p,x,y,w,s)local f=frame();f.text=s;labels[s]=f;return f end
W.rect=function()return frame()end
W.button=function(p,x,y,w,s,cb)
 local f=frame();f.OnClick=cb
 buttons[s]=buttons[s] or {};table.insert(buttons[s],f)
 return f
end
RASPUIShared={enabled=function()return true end,db={},widgets=W,window=function(_,title,w,h)
 assert(title=="Winterspring TIGER GANG" and w==600 and h==530)
 panel=frame();return panel
end}
dofile("RASPUI_Wintersaber/Config.lua")
local T=RASPUIShared.tigerGang
local checked,ready,eko=0,0,0
T.reevaluate=function()checked=checked+1 end
T.testReady=function()ready=ready+1 end
T.testEko=function()eko=eko+1 end
dofile("RASPUI_Wintersaber/Options.lua")
T.open(false)
assert(panel.visible and #controls==9)
controls[1].OnClick();assert(not T.cfg.autoFFA and checked==1)
controls[2].OnClick();assert(not T.cfg.onlyWinter and checked==2)
controls[3].OnClick();assert(not T.cfg.ffaNotice and checked==2)
buttons["+"][1].OnClick();assert(T.cfg.readyDuration==3)
buttons["+"][3].OnClick();assert(T.cfg.iconSize==80)
buttons["+"][4].OnClick();assert(T.cfg.positionX==20)
buttons["Probar Ready"][1].OnClick();buttons["Probar EKO"][1].OnClick()
assert(ready==1 and eko==1)
buttons["Restaurar valores iniciales"][1].OnClick()
assert(T.cfg.autoFFA and T.cfg.onlyWinter and T.cfg.ffaNotice and T.cfg.iconSize==72 and T.cfg.positionX==0)
T.open(true);assert(#controls==9)
print("PASS panel: all controls, adjustment, preview, reset, reopen")

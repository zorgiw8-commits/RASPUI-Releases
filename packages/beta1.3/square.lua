RASPUIShared={enabled=function() return true end}
local count,sounds=0,0
local f=setmetatable({},{__index=function() return function() end end})
function CreateFrame() return f end
local crops=0
function f:SetTexCoord(a,b,c,d) assert(a==0.08 and b==0.92 and a==c and b==d) crops=crops+1 end
function f:SetSize(w,h) if w==72 then assert(h==72) end end
function f:CreateTexture() return f end
function f:CreateFontString() return f end
function f:SetScript(k,v) self[k]=v end
function f:SetText(v) self.text=v end
function UnitGUID(u) return u end
function UnitName(u) return u end
GetUnitName=UnitName
function GetTime() return 0 end
function IsInGroup() return true end
function IsInRaid() return false end
function PlaySound() sounds=sounds+1 end
function SendChatMessage(m,c) assert(m=="EKO" and c=="PARTY") count=count+1 end
SlashCmdList={}
dofile("RASPUI_Wintersaber/Echo.lua")
local function loot(n,u,i) f:OnEvent("CHAT_MSG_LOOT","|Hitem:"..i..":",u,nil,nil,nil,nil,nil,nil,nil,nil,n,u) end
loot(1,"player",12431)
assert(f.text:match("^EKO") and f.text:match("Tú"))
loot(1,"player",12431)
loot(2,"player",124310)
loot(3,"party1",12431)
assert(f.text:match("^EKO") and f.text:match("party1") and count==1 and sounds==2)
SlashCmdList.RASPUIECHO()
assert(count==1 and sounds==3)
IsInGroup=function() return false end
loot(4,"player",12431)
assert(count==1 and sounds==4)
print("PASS")
assert(crops==4)

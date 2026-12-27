for f in io.lines("RASPUI_Rutas.toc") do if f:match("%.lua$") then assert(loadfile(f)) end end
local function nop() end
local function widget() return setmetatable({SetText=function(self,s) self.val=s end,GetText=function(self)return self.val end,CreateTexture=function()return widget()end,CreateFontString=function()return widget()end,SetScript=function(self,k,v)self[k]=v end},{__index=function()return nop end}) end
local driver,btn,t,x,y=nil,{},100,16.6,56.3
function CreateFrame()driver=widget();return driver end
function GetServerTime()return t end
C_Map={GetBestMapForUnit=function()return 1428 end,GetPlayerMapPosition=function()return {GetXY=function()return x/100,y/100 end}end}
GetPlayerFacing=function()return 0 end
math.atan2=math.atan
RASPUIShared={modules={},window=widget,cfg={},live={},enabled=function()return true end,widgets={text=widget,font=nop,rect=nop,button=function(_,a,b,c,s,fn)local w=widget();w.caption=widget();w.caption:SetText(s);btn[s]=function() t=t+20;fn(w) end;return w end}}
dofile('Herbs.lua')
driver:OnEvent("PLAYER_LOGIN")
btn.Iniciar();driver:OnUpdate(.25)
local db=RaspuRutasHerbsDB.trial136
local function sequence()
 x,y=16.6,56.3;btn["Vacío"]()
 x,y=18.1,50.3;btn["Recogida manual"]()
 btn["Revisar vacío"]();x,y=16.6,56.3;btn.Vista()
end
sequence();assert(not next(db.links))
btn["Capa · ?"]();sequence();sequence()
assert(db.links["D02 > D01"].n==2)
btn["Probar pareja"]();driver:OnUpdate(.3)
btn["Vacío"]();btn["Capa · ?"]();x,y=18.1,50.3;btn["Recogida manual"]();x,y=16.6,56.3;btn.Vista()
assert(db.links["D02 > D01"].n==2)
print("passed")
local amount=0
function GetNumLootItems()return 1 end
function GetLootSlotLink()return 'item:13463' end
function GetLootSlotInfo()return nil,nil,1 end
function GetItemCount()return amount end
function GetLootSourceInfo()return 'GameObject-0-1-2-3-176584-123' end
C_Timer={After=function(_,f) f() end}
btn["Vacío"]();x,y=18.1,50.3;t=t+20
driver:OnEvent("LOOT_READY");amount=1;driver:OnEvent("LOOT_CLOSED")
x,y=16.6,56.3;btn.Vista()
assert(db.links["D02 > D01"].n==3)
print("auto passed")

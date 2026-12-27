for f in io.lines("RASPUI_Rutas.toc") do if f:match("%.lua$") then assert(loadfile(f)) end end
local function nop() end
local function widget() return setmetatable({Show=function(self)self.visible=true end,Hide=function(self)self.visible=false end,IsShown=function(self)return self.visible end,SetText=function(self,s) self.val=s end,GetText=function(self)return self.val end,CreateTexture=function()return widget()end,CreateFontString=function()return widget()end,SetScript=function(self,k,v)self[k]=v end},{__index=function()return nop end}) end
local driver,btn,t,x,y=nil,{},100,16.6,56.3
local herbHUD
function CreateFrame(_,name,parent)
 driver=widget()
 if parent and parent==UIParent and not name then herbHUD=driver end
 return driver
end
function GetServerTime()return t end
C_Map={GetBestMapForUnit=function()return 1428 end,GetPlayerMapPosition=function()return {GetXY=function()return x/100,y/100 end}end}
GetPlayerFacing=function()return 0 end
math.atan2=math.atan
-- Exercise real Herb callbacks with an instrumented version of the shared mining skin.
unpack=unpack or table.unpack
UISpecialFrames={}
UIParent={}
local skinCalls={panel=0,chrome=0,button=0,label=0}
local Skin={Accent={.93,.67,.39},Muted={.71,.73,.76}}
function Skin.Panel() skinCalls.panel=skinCalls.panel+1 end
function Skin.Chrome() skinCalls.chrome=skinCalls.chrome+1 end
function Skin.Label() skinCalls.label=skinCalls.label+1;return widget() end
function Skin.Close()return widget()end
function Skin.Block()return widget()end
function Skin.Button(_,_,style)
 skinCalls.button=skinCalls.button+1
 local w=widget()
 local caption=widget()
 w.GetFontString=function()return caption end
 w.SetText=function(self,s)caption:SetText(s);btn[s]=function()t=t+20;self:OnClick()end end
 return w
end
RASPUIShared={modules={},window=widget,cfg={},live={},windows={},home=nop,enabled=function()return true end,widgets={font=nop}}
assert(loadfile('Herbs.lua'))('RASPUI_Rutas',{Skin=Skin})
assert(skinCalls.panel==1 and skinCalls.chrome==1 and skinCalls.button==13 and skinCalls.label>=10)
assert(RASPUIShared.windows.RUIHerbs and UISpecialFrames[1]=='RUIHerbs')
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

btn.Inicio();assert(RASPUIShared.burningHerbRun==true)
btn.Iniciar();assert(not RASPUIShared.burningHerbRun)
local interface=assert(io.open("Interface.lua")):read("*a")
assert(not interface:find("TMBMinerMinimapButton",1,true))
assert(interface:find("OpenMenu=OpenMenuFromLauncher",1,true))
print("shared appearance, navigation, pause and single launcher passed")


-- Stop through the actual menu, with an active session and an unsettled loot event.
local S=RASPUIShared
local menuButton,menu
S.window=function()menu=widget();return menu end
S.widgets.text=function()return widget()end
S.widgets.button=function(_,x,y,w,label,callback)
 local b=widget();b.fill=widget();b.caption=widget()
 if label=="Detener farmeo" then menuButton=callback end
 return b
end
S.modules={{"Rutas","Rutas"}}
local miningStops=0
assert(loadfile("Routes.lua"))("RASPUI_Rutas",{Interface={StopFarm=function()miningStops=miningStops+1 end}})
btn.Iniciar();driver:OnUpdate(.25)
assert(herbHUD:IsShown() and S.burningHerbRun)
local rows=#RaspuRutasHerbsDB.rows
driver:OnEvent("LOOT_READY")
S.openRoutes();assert(menu:IsShown() and menuButton)
menuButton()
assert(miningStops==1 and not S.burningHerbRun and not herbHUD:IsShown() and not menu:IsShown())
amount=amount+1;driver:OnEvent("LOOT_CLOSED");driver:OnUpdate(1)
assert(#RaspuRutasHerbsDB.rows==rows and not herbHUD:IsShown())
btn.Iniciar();driver:OnUpdate(.25)
assert(herbHUD:IsShown() and S.burningHerbRun)
menuButton();assert(miningStops==2 and not herbHUD:IsShown())
print("Global stop, cancellation, and manual restart passed")

-- Run the genuine mining stop implementation against observed subsystem calls.
local prefix=[[
local DB={enabled=true,pinned=true,selectedFarm="burning",standaloneGoldOpen=true}
local selectedFarm="burning"
local standaloneMode=true
local running={gold=true,preview=true,compass=true,notice=true,options=true,browser=true,bars=true,pins=true}
local navs={}
local function window(key)return {Hide=function()running[key]=false end}end
local standalone,opt,cacheWarning=window("gold"),window("options"),window("notice")
local f={}
local optionsSource=f
local GT={Pause=function()running.gold=false end,Running=function()return running.gold end}
local NS={Interface={},WorldMap={ClearPreview=function()running.preview=false end,Refresh=function()end}}
for _,key in ipairs({"Navigation","AzNavigation","UngoroNavigation","BurningNavigation","BadlandsNavigation","ElwynnNavigation","MulgoreNavigation"}) do
 navs[key]=true
 NS[key]={SetMasterEnabled=function(_,enabled)navs[key]=enabled end}
end
function NS.HideFarmBrowser()running.browser=false end
function NS.hideCompass()running.compass=false end
local function UpdateVisibility()running.bars=DB.enabled and DB.pinned;running.pins=DB.enabled end
local function UpdateRing()running.range=DB.enabled end
local function refreshUtilities()running.glow=DB.enabled end
local function SetStandaloneMode(v)standaloneMode=v;DB.standaloneGoldOpen=v end
local function Print()end
]]
local master=assert(interface:match("(local function SetMasterEnabled.-)local function OpenMenuFromLauncher"))
local stop=assert(interface:match("(function NS.Interface.CloseFarm.-)f.closeFarmButton:SetScript"))
local check=[[
NS.Interface.StopFarm()
assert(not DB.enabled and not DB.pinned and not DB.selectedFarm and not selectedFarm and not DB.standaloneGoldOpen)
for k,v in pairs(running) do assert(not v,k) end
for k,v in pairs(navs) do assert(not v,k) end
NS.Interface.StopFarm()
print("Mining master, all seven runners, gold, preview, overlays and repeated stop passed")
]]
assert((loadstring or load)(prefix..master..stop..check))()


-- Direct herb button calls the same global stop, not merely Hide().
btn.Iniciar();driver:OnUpdate(.25);assert(herbHUD:IsShown())
btn["Detener farmeo"]()
assert(miningStops==3 and not S.burningHerbRun and not herbHUD:IsShown())
-- Execute the mining footer's actual button creation with recorded geometry and click.
local footer=assert(interface:match("(local stop=W.button%(browser,16,503,210.-)"..string.char(10).."end"..string.char(10).."do"))
local clicked=0
local widget={fill={SetColorTexture=function()end},caption={SetTextColor=function()end}}
local W={button=function(parent,x,y,w,label,fn)
 assert(x==16 and y==503 and w==210 and y+25<=538 and label=="Detener farmeo")
 widget.click=fn;return widget
end}
local browser={}
local S={stopRoutes=function()clicked=clicked+1 end}
local compile=loadstring or load
assert(compile("local W,browser,S=...;"..footer))(W,browser,S)
widget.click();assert(clicked==1)
print("Direct mining and herb stop controls passed")

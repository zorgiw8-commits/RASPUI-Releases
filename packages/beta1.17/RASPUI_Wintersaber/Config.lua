local S=RASPUIShared
if not S or not S.enabled("Wintersaber") then return end
local defaults={
    repEnabled=true, autoFFA=true, onlyWinter=true, ffaNotice=true,
    readyScreen=true, readyChat=true, readySound=true, readyDuration=2,
    ekoScreen=true, ekoChat=true, ekoSound=true, ekoDuration=3, iconSize=72,
    positionX=0, positionY=0,
}
local db=S.db
db.winterspring=type(db.winterspring)=="table" and db.winterspring or {}
local cfg=db.winterspring
for k,v in pairs(defaults) do
    if type(cfg[k])~=type(v) then cfg[k]=v end
end
local limits={readyDuration={1,10},ekoDuration={1,10},iconSize={40,128},positionX={-600,600},positionY={-350,350}}
for k,r in pairs(limits) do
    if cfg[k]~=cfg[k] then cfg[k]=defaults[k] end
    cfg[k]=math.max(r[1],math.min(r[2],cfg[k]))
end
local T={cfg=cfg}
S.tigerGang=T
function T.reset()
    for k,v in pairs(defaults) do cfg[k]=v end
    if T.resetRep then T.resetRep() end
    if T.reevaluate then T.reevaluate() end
end
function T.place(frame,extraY)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER",UIParent,"CENTER",cfg.positionX,cfg.positionY+(extraY or 0))
end
function T.say(message)
    print("|cff57dbcbTIGER GANG|r · "..message)
end

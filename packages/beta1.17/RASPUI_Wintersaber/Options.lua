local LL=RASPUIShared.L or function(key) return key end
local S=RASPUIShared
local T=S and S.tigerGang
if not T then return end
local cfg=T.cfg
local panel,status,refresh
local function build()
    panel=S.window("RASPUIWintersaberPanel","Winterspring TIGER GANG",600,744)
    local W=S.widgets
    local callbacks={}
    local function text(x,y,w,s,size,bold)
        return W.text(panel,x,y,w,s,size,bold)
    end
    local function section(x,y,w,label)
        W.rect(panel,x,y,w,27,.095,.102,.113)
        local l=text(x+9,y+4,w-18,label,15,true)
        l:SetTextColor(.91,.73,.47)
    end
    local function toggle(x,y,w,label,key,changed,source)
        local cfg=source or cfg
        local l=text(x,y+3,w-55,label,14)
        local sw=CreateFrame("Button",nil,panel)
        sw:SetPoint("TOPLEFT",x+w-44,-y)
        sw:SetSize(44,23)
        local function dot(a,sz,layer)
            local p=sw:CreateTexture(nil,layer)
            p:SetSize(sz,sz)
            p:SetTexture("Interface\\AddOns\\RASPUI\\Circle")
            p:SetPoint("LEFT",a,0)
            return p
        end
        local track={dot(0,22,"BACKGROUND"),W.rect(sw,11,.5,22,22,1,1,1),dot(22,22,"BACKGROUND")}
        local knob=dot(3,16,"ARTWORK")
        local function draw()
            local on=cfg[key]
            for _,p in ipairs(track) do
                if on then p:SetVertexColor(.19,.76,.69) else p:SetVertexColor(.32,.34,.37) end
            end
            knob:ClearAllPoints()
            knob:SetPoint("LEFT",on and 25 or 3,0)
            l:SetTextColor(.9,.91,.94)
        end
        callbacks[#callbacks+1]=draw
        sw:SetScript("OnClick",function()
            cfg[key]=not cfg[key]
            if key=="repEnabled" then T.refreshRep() end
            draw()
            if source then T.chiefRefresh() elseif changed and T.reevaluate then T.reevaluate() end
        end)
    end
    local function step(x,y,w,label,key,lo,hi,amount,unit,source)
        local cfg=source or cfg
        text(x,y+3,w-120,label,14)
        local value=text(x+w-89,y+4,58,"",13,true)
        value:SetJustifyH("CENTER")
        local function draw() value:SetText(tostring(cfg[key])..(unit or "")) end
        callbacks[#callbacks+1]=draw
        local function adjust(d)
            cfg[key]=math.max(lo,math.min(hi,cfg[key]+d))
            if source then T.chiefRefresh() end
            draw()
        end
        W.button(panel,x+w-119,y,27,"−",function() adjust(-amount) end)
        W.button(panel,x+w-28,y,28,"+",function() adjust(amount) end)
    end
    status=text(16,60,568,"",13)
    text(16,82,568,LL("Rivern Frostwind · Acepta y entrega misiones. Mantén Mayús para hacerlo manualmente."),12)
    section(16,106,568,LL("GESTIÓN DE GRUPO"))
    toggle(315,139,260,"Barra de reputación","repEnabled")
    W.button(panel,315,168,260,"Centrar arriba",T.resetRep)
    text(315,200,260,"Mayús + arrastrar para mover",13)
    toggle(25,139,255,LL("Free for All automático"), "autoFFA",true)
    toggle(25,168,255,LL("Solo en Winterspring"), "onlyWinter",true)
    toggle(25,197,267,LL("Aviso en el chat al cambiar el botín"), "ffaNotice")
    section(16,234,276,"READY")
    section(308,234,276,"EKO")
    toggle(24,266,260,LL("Aviso en pantalla"),"readyScreen")
    toggle(316,266,260,LL("Aviso en pantalla"),"ekoScreen")
    toggle(24,295,260,LL("Mensaje en grupo"),"readyChat")
    toggle(316,295,260,LL("Mensaje en grupo"),"ekoChat")
    toggle(24,324,260,LL("Sonido"),"readySound")
    toggle(316,324,260,LL("Sonido"),"ekoSound")
    step(24,353,260,LL("Duración"),"readyDuration",1,10,1," s")
    step(316,353,260,LL("Duración"),"ekoDuration",1,10,1," s")
    step(316,382,260,LL("Icono"),"iconSize",40,128,8," px")
    section(16,417,568,LL("POSICIÓN DE READY Y EKO"))
    step(24,450,260,LL("Horizontal"),"positionX",-600,600,20,"")
    step(316,450,260,LL("Vertical"),"positionY",-350,350,20,"")
    local o=T.chiefOptions()
    section(16,487,568,"HIGH CHIEF WINTERFALL")
    toggle(24,520,260,LL("Aviso en pantalla"),"visible",false,o)
    toggle(316,520,260,LL("Sincronizar grupo y banda"),"sync",false,o)
    step(24,550,260,LL("Aviso previo"),"warning",1,333,1," s",o)
    step(316,550,260,LL("Tamaño de letra"),"size",10,36,1," px",o)
    local function field(y,label,key,n)
        text(24,y+3,130,label,14)
        local syncing=false
        local e=S.field(panel,158,y,418,key=="message" and o[key]=="High Chief Winterfall · Ya podría salir" and LL(o[key]) or o[key],function(value)
            local v=value:gsub("|",""):match("^%s*(.-)%s*$")
            if not syncing and v~="" then o[key]=v end
        end)
        e:SetMaxLetters(n)
        local function sync()
            syncing=true
            e:SetText(key=="message" and o[key]=="High Chief Winterfall · Ya podría salir" and LL(o[key]) or o[key])
            e:SetCursorPosition(0)
            syncing=false
        end
        e:SetScript("OnEditFocusLost",function() sync(); T.chiefRefresh() end)
        callbacks[#callbacks+1]=sync
        sync()
    end
    field(581,LL("Cuenta atrás"),"title",48)
    field(611,LL("Mensaje final"),"message",64)
    text(24,645,86,LL("Sonido"),14)
    local sound
    local function tone() sound.caption:SetText(T.chiefSounds[o.sound]) end
    sound=W.button(panel,114,641,170,"",function()
        o.sound=o.sound%#T.chiefSounds+1
        tone()
        T.chiefPlay(o)
    end)
    callbacks[#callbacks+1]=tone
    W.button(panel,316,641,124,LL("Mover"),function() T.moveChief(panel) end)
    W.button(panel,452,641,124,LL("Probar élite"),T.testChief)
    W.rect(panel,16,680,568,1,.25,.23,.21)
    W.button(panel,16,696,132,LL("Probar Ready"),function()
        if T.testReady then T.testReady() else T.say(LL("Aviso Ready no disponible.")) end
    end)
    W.button(panel,158,696,132,LL("Probar EKO"),function()
        if T.testEko then T.testEko() else T.say(LL("Desactiva RASPUI_Echo independiente para usar este aviso.")) end
    end)
    W.button(panel,373,696,211,LL("Restaurar valores iniciales"),function()
        T.reset()
        T.resetChief()
        refresh()
    end)
    refresh=function()
        for _,draw in ipairs(callbacks) do draw() end
    end
end
function T.open(legacy)
    if not panel then build() end
    status:SetText(legacy and "|cffe9bb8a"..LL("Desactiva RaspuWintersaber independiente para evitar duplicados.").."|r"
        or "|cff57dbcb"..LL("Automatización activa · Los ajustes se guardan automáticamente.").."|r")
    refresh()
    panel:Show()
end

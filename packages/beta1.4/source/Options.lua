local S=RASPUIShared
local T=S and S.tigerGang
if not T then return end
local cfg=T.cfg
local panel,status,refresh
local function build()
    panel=S.window("RASPUIWintersaberPanel","Winterspring TIGER GANG",600,530)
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
    local function toggle(x,y,w,label,key,changed)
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
            draw()
            if changed and T.reevaluate then T.reevaluate() end
        end)
    end
    local function step(x,y,w,label,key,lo,hi,amount,unit)
        text(x,y+3,w-120,label,14)
        local value=text(x+w-89,y+4,58,"",13,true)
        value:SetJustifyH("CENTER")
        local function draw() value:SetText(tostring(cfg[key])..(unit or "")) end
        callbacks[#callbacks+1]=draw
        local function adjust(d)
            cfg[key]=math.max(lo,math.min(hi,cfg[key]+d))
            draw()
        end
        W.button(panel,x+w-119,y,27,"−",function() adjust(-amount) end)
        W.button(panel,x+w-28,y,28,"+",function() adjust(amount) end)
    end
    status=text(16,60,568,"",13)
    text(16,82,568,"Rivern Frostwind · Acepta y entrega misiones. Mantén Mayús para hacerlo manualmente.",12)
    section(16,106,568,"GESTIÓN DE GRUPO")
    toggle(25,139,550,"Free for All automático", "autoFFA",true)
    toggle(25,168,550,"Solo en Winterspring", "onlyWinter",true)
    toggle(25,197,550,"Aviso en el chat al cambiar el botín", "ffaNotice")
    section(16,234,276,"READY")
    section(308,234,276,"EKO")
    toggle(24,266,260,"Aviso en pantalla","readyScreen")
    toggle(316,266,260,"Aviso en pantalla","ekoScreen")
    toggle(24,295,260,"Mensaje en grupo","readyChat")
    toggle(316,295,260,"Mensaje en grupo","ekoChat")
    toggle(24,324,260,"Sonido","readySound")
    toggle(316,324,260,"Sonido","ekoSound")
    step(24,353,260,"Duración","readyDuration",1,10,1," s")
    step(316,353,260,"Duración","ekoDuration",1,10,1," s")
    step(316,382,260,"Icono","iconSize",40,128,8," px")
    section(16,417,568,"POSICIÓN DE LOS AVISOS")
    step(24,450,260,"Horizontal","positionX",-600,600,20,"")
    step(316,450,260,"Vertical","positionY",-350,350,20,"")
    W.button(panel,16,491,132,"Probar Ready",function()
        if T.testReady then T.testReady() else T.say("Aviso Ready no disponible.") end
    end)
    W.button(panel,158,491,132,"Probar EKO",function()
        if T.testEko then T.testEko() else T.say("Desactiva RASPUI_Echo independiente para usar este aviso.") end
    end)
    W.button(panel,373,491,211,"Restaurar valores iniciales",function()
        T.reset()
        refresh()
    end)
    refresh=function()
        for _,draw in ipairs(callbacks) do draw() end
    end
end
function T.open(legacy)
    if not panel then build() end
    status:SetText(legacy and "|cffe9bb8aDesactiva RaspuWintersaber independiente para evitar duplicados.|r"
        or "|cff57dbcbAutomatización activa · Los ajustes se guardan automáticamente.|r")
    refresh()
    panel:Show()
end

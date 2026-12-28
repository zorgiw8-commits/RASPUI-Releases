local _,N=...
local function order(a,b)
 if a.n==b.n then return a.name<b.name end
 return a.n>b.n
end
function N.report()
 local s=N.GuildHerbs.currentRecords()
 local people,byName={},{}
 if not s then return people end
 for id,rows in pairs(s.logs) do
  for seq,row in ipairs(rows) do
   local m,k,t,x,y=row:match("^(%d+),(%d+),%d+,(%d+),R,(%d+),(%d+),")
   if m then
    m,k,t=tonumber(m),tonumber(k),tonumber(t)
    local who=s.byCharacter and s.byCharacter[id] and s.byCharacter[id][seq]
    local label=who or (s.id==id and "Mi cuenta" or "Origen "..id)
    local p=byName[label]
    if not p then
     p={name=label,known=who~=nil,n=0,maps={},index={}}
     byName[label]=p;people[#people+1]=p
    end
    local z=p.index[m]
    if not z then
     local info=C_Map.GetMapInfo(m)
     z={name=info and info.name or "Mapa "..m,id=m,n=0,spots={},index={}}
     p.index[m]=z;p.maps[#p.maps+1]=z
    end
    local key=x..","..y
    local q=z.index[key]
    if not q then
     q={x=tonumber(x)/100,y=tonumber(y)/100,n=0,herbs={},last=0}
     z.index[key]=q;z.spots[#z.spots+1]=q
    end
    q.herbs[k]=(q.herbs[k] or 0)+1;q.last=math.max(q.last,t)
    q.n=q.n+1;z.n=z.n+1;p.n=p.n+1
   end
  end
 end
 table.sort(people,order)
 for _,p in ipairs(people) do table.sort(p.maps,order) end
 return people
end
local people,person,zone,page,window,bar,rows,title,footer
local pins={}
local function hide()
 for _,p in ipairs(pins) do p:Hide() end
end
local function panel(name,w,h)
 local f=CreateFrame("Frame",name,UIParent,"BackdropTemplate")
 f:SetSize(w,h);f:SetFrameStrata("FULLSCREEN_DIALOG");f:SetClampedToScreen(true)
 f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
 f:SetBackdropColor(.035,.06,.065,.98);f:SetBackdropBorderColor(.19,.62,.48,1)
 f:EnableMouse(true);f:SetMovable(true);f:RegisterForDrag("LeftButton")
 f:SetScript("OnDragStart",f.StartMoving);f:SetScript("OnDragStop",f.StopMovingOrSizing)
 f:Hide();return f
end
local function text(f,x,y,w)
 local t=f:CreateFontString(nil,"OVERLAY","GameFontHighlight")
 t:SetPoint("TOPLEFT",x,-y);t:SetWidth(w);t:SetJustifyH("LEFT");t:SetWordWrap(false)
 return t
end
local function button(f,x,y,w,label,fn)
 local b=CreateFrame("Button",nil,f)
 b:SetSize(w,25);b:SetPoint("TOPLEFT",x,-y)
 local bg=b:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.085,.15,.15,1)
 local hot=b:CreateTexture(nil,"HIGHLIGHT");hot:SetAllPoints();hot:SetColorTexture(.26,.9,.65,.25)
 b.label=text(b,7,6,w-12);b.label:SetText(label)
 b:SetScript("OnClick",fn);return b
end
local function pin(canvas,i)
 local p=pins[i]
 if not p then
  p=CreateFrame("Frame",nil,canvas);pins[i]=p;p:EnableMouse(true)
  local bg=p:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.03,.08,.07,1)
  p.dot=p:CreateTexture(nil,"ARTWORK");p.dot:SetPoint("TOPLEFT",1,-1);p.dot:SetPoint("BOTTOMRIGHT",-1,1)
  p:SetScript("OnEnter",function(self)
   local q=self.data
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(person.name)
   GameTooltip:AddLine(("%.2f, %.2f · %d recogidas"):format(q.x,q.y,q.n),1,.8,.25)
   for k,n in pairs(q.herbs) do GameTooltip:AddLine((N.HerbData.plants[k] or {}).name or tostring(k),.5,1,.76);GameTooltip:AddLine("× "..n,1,1,1) end
   GameTooltip:AddLine(date("%d/%m/%Y · %H:%M",q.last),.8,.8,.8);GameTooltip:Show()
  end)
  p:SetScript("OnLeave",function()GameTooltip:Hide()end)
 elseif p:GetParent()~=canvas then p:SetParent(canvas) end
 return p
end
local function draw()
 local map=WorldMapFrame
 if not map or not map:IsShown() then bar:Hide();hide();return end
 local z=person.maps[zone]
 if map:GetMapID()~=z.id then hide();bar.caption:SetText("Vuelve a "..z.name.." con el botón Mapa");return end
 bar.caption:SetText(person.name.." · "..z.name.." · "..z.n.." recogidas / "..#z.spots.." puntos")
 local c=map.GetCanvas and map:GetCanvas() or (map.ScrollContainer and map.ScrollContainer.Child)
 if not c then return end
 local w,h=c:GetWidth(),c:GetHeight()
 local r=map:GetEffectiveScale()/c:GetEffectiveScale()
 local om=OpenMapAPI
 if om and (not om.IsStitched or not om.IsStitched()) then om=nil end
 local top=om and om.ArtTopLevel and om.ArtTopLevel() or 4000
 local level=math.max(c:GetFrameLevel()+30,top+55)
 for i,q in ipairs(z.spots) do
  local p=pin(c,i);p.data=q
  local x,y=q.x/100,q.y/100
  if om and om.CanvasFromWorldPos and C_Map.GetWorldPosFromMapPos and CreateVector2D then
   local continent,wp=C_Map.GetWorldPosFromMapPos(z.id,CreateVector2D(x,y))
   if wp then
    local u,v=om.CanvasFromWorldPos(continent,wp:GetXY())
    if u and v then x,y=u,v end
   end
  end
  local size=(q.n>1 and 11 or 8)*r
  p:SetFrameLevel(level);p:SetSize(size,size);p:ClearAllPoints()
  p:SetPoint("CENTER",c,"TOPLEFT",w*x,-h*y)
  if q.n>1 then p.dot:SetColorTexture(1,.74,.15,1) else p.dot:SetColorTexture(.15,1,.63,1) end
  p:Show()
 end
 for i=#z.spots+1,#pins do pins[i]:Hide() end
end
local function showMap(i)
 zone=(i-1)%#person.maps+1
 if not WorldMapFrame and C_AddOns then C_AddOns.LoadAddOn("Blizzard_WorldMap") end
 local m=WorldMapFrame
 if not m then print("Gather · Abre el mapa con M y vuelve a intentarlo.");return end
 if not m:IsShown() then ShowUIPanel(m) end
 m:SetMapID(person.maps[zone].id)
 window:Hide();bar:Show();draw()
end
local function render()
 local list=person and person.maps or people
 local pages=math.max(1,math.ceil(#list/10))
 page=math.max(1,math.min(page,pages))
 local known,total=0,0
 for _,p in ipairs(people) do if p.known then known=known+1 end;total=total+p.n end
 title:SetText(person and (person.name.." · "..person.n.." recogidas") or ("Gather · "..known.." personajes identificados · "..total.." recogidas"))
 footer:SetText("Página "..page.." / "..pages)
 window.back:SetShown(person~=nil)
 window.hint:SetText(person and "Mapa                                          Recogidas / Puntos" or "Personaje u origen                         Recogidas / Mapas")
 for i,b in ipairs(rows) do
  local entry=list[(page-1)*10+i]
  b.entry=entry;b:SetShown(entry~=nil)
  if entry then
   b.label:SetText(entry.name);b.count:SetText(entry.n.."  /  "..(person and #entry.spots or #entry.maps))
  end
 end
 if #list==0 then window.hint:SetText("Sin registros compartidos en esta hermandad") end
 window:Show()
end
local function open()
 if bar then bar:Hide();hide() end
 people=N.report();page=1;person=nil;render()
end
local function create()
 window=panel("RaspuGatherInforme",432,404);window:SetPoint("CENTER")
 table.insert(UISpecialFrames,"RaspuGatherInforme")
 title=text(window,14,17,376);title:SetTextColor(.43,1,.76)
 button(window,394,9,26,"×",function()window:Hide()end)
 window.hint=text(window,16,50,403)
 rows={}
 for i=1,10 do
  local b=button(window,12,72+(i-1)*28,408,"",function(self)
   if person then showMap((page-1)*10+self.row)
   else person=self.entry;page=1;showMap(1) end
  end)
  b.row=i;b.label:SetWidth(286);b.count=text(b,300,6,98);b.count:SetJustifyH("RIGHT");rows[i]=b
 end
 footer=text(window,222,368,118)
 button(window,12,362,94,"Actualizar",open)
 window.back=button(window,112,362,99,"Personas",open)
 button(window,342,362,34,"<",function()page=page-1;render()end)
 button(window,382,362,34,">",function()page=page+1;render()end)
 window:EnableMouseWheel(true);window:SetScript("OnMouseWheel",function(_,d)page=page-d;render()end)
 bar=panel("RaspuGatherZona",480,68);bar:SetPoint("TOP",UIParent,"TOP",0,-36)
 bar.caption=text(bar,12,10,455)
 button(bar,10,34,92,"Personas",open)
 button(bar,108,34,82,"Zonas",function()bar:Hide();hide();page=1;render()end)
 button(bar,196,34,38,"<",function()showMap(zone-1)end)
 button(bar,240,34,70,"Mapa",function()showMap(zone)end)
 button(bar,316,34,38,">",function()showMap(zone+1)end)
 button(bar,360,34,110,"Cerrar",function()bar:Hide();hide()end)
 local elapsed=0
 bar:SetScript("OnUpdate",function(_,dt)
  elapsed=elapsed+dt
  if elapsed>.35 then elapsed=0;draw() end
 end)
end
SLASH_RASPUINFORME1="/rgpuntos"
SlashCmdList.RASPUINFORME=function()
 if not window then create() end
 open()
end

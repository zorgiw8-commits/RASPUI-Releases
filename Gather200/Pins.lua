local _,N=...
local G=N.GuildHerbs
local aliases={[36]=1428,[83]=1452,[76]=1447,[78]=1449}
local herb,mine,revision=false,false,0
local history,seen,scope,sharing={}, {},nil,nil
local cache,icons={},{}
local function profession()
 local h,m=false,false
 local function check(id,name)
  if id==182 or name=="Herbalism" or name=="Herboristería" or name=="Herboristeria" then h=true end
  if id==186 or name=="Mining" or name=="Minería" or name=="Mineria" then m=true end
 end
 if GetProfessions and GetProfessionInfo then
  for _,i in pairs({GetProfessions()}) do
   local name,_,_,_,_,_,id=GetProfessionInfo(i)
   check(id,name)
  end
 end
 if GetNumSkillLines and GetSkillLineInfo then
  for i=1,GetNumSkillLines() do check(nil,GetSkillLineInfo(i)) end
 end
 local known=IsPlayerSpell or IsSpellKnown or (C_SpellBook and C_SpellBook.IsSpellKnown)
 if known then
  h=h or known(2383) or known(2366)
  m=m or known(2580) or known(2575)
 end
 if h~=herb or m~=mine then herb,mine=h,m end
end
local function remember(map,k,x,y)
 local p=N.HerbData.plants[tonumber(k)]
 map,x,y=tonumber(map),tonumber(x),tonumber(y)
 if not p or not map or map<=0 or not x or not y or x>10000 or y>10000 or x+y==0 then return end
 map=aliases[map] or map
 local t=history[map] or {};history[map]=t
 local key=p.code*1e9+x*10001+y
 if not t[key] then
  t[key]={x=x/10000,y=y/10000,c=p.code}
  cache[map]=nil;revision=revision+1
 end
end
local function ingest(rows,own)
 for i=(seen[rows] or 0)+1,#rows do
  local m,k,x,y
  if own then
   m,k,x,y=rows[i]:match("^RH2,[^,]+,%d+,%d+,(%d+),%d+,RECOGIDA,(%d+),(%d+),(%d+),")
  else
   m,k,x,y=rows[i]:match("^(%d+),(%d+),%d+,%d+,R,(%d+),(%d+),")
  end
  if m then remember(m,k,x,y) end
 end
 seen[rows]=#rows
end
local function sync()
 local s=G.currentRecords()
 local on=s and s.on
 if scope~=s or sharing~=on then
  scope,sharing=s,on
  history,seen,cache={},{},{}
  revision=revision+1
 end
 if RaspuGatherDB and RaspuGatherDB.rows then ingest(RaspuGatherDB.rows,true) end
 if on then for _,rows in pairs(s.logs) do ingest(rows,false) end end
end
local function points(m)
 if cache[m] then return cache[m] end
 local result,grid={},{}
 local function add(x,y,c)
  local a,b=math.floor(x*500),math.floor(y*500)
  for i=a-1,a+1 do for j=b-1,b+1 do
   local cell=grid[i*1024+j]
   if cell then for _,p in ipairs(cell) do
    if p.c==c and (x-p.x)^2+(y-p.y)^2<0.00000064 then return end
   end end
  end end
  local p={x=x,y=y,c=c}
  local id=a*1024+b
  grid[id]=grid[id] or {};table.insert(grid[id],p)
  result[#result+1]=p
 end
 local s=N.Atlas[m] or ""
 for i=1,#s,12 do
  add(tonumber(s:sub(i,i+3))/10000,tonumber(s:sub(i+4,i+7))/10000,tonumber(s:sub(i+8,i+11)))
 end
 for _,p in pairs(history[m] or {}) do add(p.x,p.y,p.c) end
 cache[m]=result
 return result
end
local function icon(c)
 if icons[c] then return icons[c] end
 local item=N.Herb[c] or N.Ore[c]
 local get=C_Item and C_Item.GetItemIconByID or GetItemIcon
 local id=get and get(item)
 if not id then
  local info=C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
  if info then id=select(5,info(item)) end
 end
 icons[c]=id
 return id or (N.Herb[c] and 134400 or 134566)
end
local function visible(c) return (herb and N.Herb[c]) or (mine and N.Ore[c]) end
local world,mini={},{}
local function trim(pool,n)
 for i=n+1,pool.used or 0 do pool[i]:Hide() end
 pool.used=n
end
local function draw(pool,parent,n,x,y,size,c,near)
 local t=pool[n]
 if not t then
  t=parent:CreateTexture(nil,"ARTWORK",nil,1)
  if t.SetMouseClickEnabled then t:SetMouseClickEnabled(false) end
  if t.SetMouseMotionEnabled then t:SetMouseMotionEnabled(false) end
  pool[n]=t
 end
 t:ClearAllPoints()
 t:SetPoint("CENTER",parent,pool==mini and "CENTER" or "TOPLEFT",x,y)
 t:SetSize(size,size)
 if near then
  t:SetTexture("Interface\\AddOns\\RASPUI_Gather\\Ring.tga")
  t:SetVertexColor(.22,1,.91,.20)
 else
  t:SetTexture(icon(c))
  t:SetVertexColor(1,1,1,pool==mini and .77 or .92)
 end
 t:Show()
end
local previous,canvas
local function updateMap()
 local w=WorldMapFrame
 if not w or not w:IsVisible() or not w.GetCanvas or not w.GetMapID or not (herb or mine) then
  trim(world,0);previous=nil;return
 end
 local parent=w:GetCanvas()
 local id=w:GetMapID()
 if not parent or not id then trim(world,0);previous=nil;return end
 if canvas~=parent then trim(world,0);world={};canvas=parent end
 local width,height=parent:GetSize()
 local scale=w.GetCanvasScale and w:GetCanvasScale() or 1
 local key=table.concat({id,width,height,scale,revision,herb and 1 or 0,mine and 1 or 0},":")
 if previous==key then return end
 local n=0
 for _,p in ipairs(points(aliases[id] or id)) do
  if visible(p.c) then
   n=n+1;draw(world,parent,n,width*p.x,-height*p.y,13/math.max(.1,scale),p.c,false)
  end
 end
 trim(world,n);previous=key
end
local diameters={466.667,400,333.333,266.667,200,133.333}
local indoor={300,240,180,120,80,50}
local function updateMini()
 local mm=Minimap
 if not mm or not mm:IsVisible() or not (herb or mine) then trim(mini,0);return end
 local m,x,y=N.visitPosition()
 if not m then trim(mini,0);return end
 local width,height=C_Map.GetMapWorldSize(m)
 if not width or width<=0 or not height or height<=0 then trim(mini,0);return end
 local radius=C_Minimap and C_Minimap.GetViewRadius and C_Minimap.GetViewRadius()
 if not radius or radius<=0 then
  local sizes=IsIndoors and IsIndoors() and indoor or diameters
  radius=(sizes[mm:GetZoom()+1] or sizes[1])/2
 end
 local size=math.min(mm:GetWidth(),mm:GetHeight())/2
 local rot=GetCVarBool or (C_CVar and C_CVar.GetCVarBool)
 local angle=rot and rot("rotateMinimap") and GetPlayerFacing() or 0
 local sin,cos=math.sin(angle),math.cos(angle)
 local n=0
 for _,p in ipairs(points(m)) do
  if visible(p.c) then
   local dx,dy=(p.x-x/100)*width,(y/100-p.y)*height
   local d=dx*dx+dy*dy
   if d<radius^2 and d*size^2<(size-6)^2*radius^2 then
    n=n+1
    draw(mini,mm,n,(dx*cos+dy*sin)*size/radius,(dy*cos-dx*sin)*size/radius,d<=80^2 and 11 or 8,p.c,d<=80^2)
   end
  end
 end
 trim(mini,n)
end
local f=CreateFrame("Frame")
local dt,slow,ready=0,0,false
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","SKILL_LINES_CHANGED","SPELLS_CHANGED","PLAYER_GUILD_UPDATE","ZONE_CHANGED_NEW_AREA"}) do
 f:RegisterEvent(event)
end
f:SetScript("OnEvent",function(_,event)
 if event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" then ready=true end
 slow=5;previous=nil
end)
f:SetScript("OnUpdate",function(_,elapsed)
 if not ready then return end
 dt=dt+elapsed;slow=slow+elapsed
 if dt<.15 then return end
 dt=0
 if slow>=1 then
  slow=0;profession();sync()
 end
 updateMap();updateMini()
end)

local _,M=...
local R=M.routes
local max,min=math.max,math.min
local function d(a,b)
 return ((a[1]-b[1])^2+((a[2]-b[2])*2/3)^2)^.5
end
local function nearest(points,p)
 local key,dist
 for i,q in ipairs(points) do
  local h=d(q,p)
  if not dist or h<dist then key,dist=i,h end
 end
 return key,dist
end
local function left(s,k)
 return max(0,(s.ends[k] or 0)-s.now,(s.retry[k] or 0)-s.now)
end
local function cost(t,w,n)
 return max(t,w)+.12*t+.1*max(0,w-t)-min(4,n*1.5)
end
local function choose(s,path,key)
 s.waiting=nil
 s.queue=path
 s.key=key
 s.idx=path[1]
end
local function yards(s,i)
 return d(s.p,s.path[i])*s.scale
end
local function step(s)
 table.remove(s.queue,1)
 s.idx=s.queue[1]
end
local function miss(s,key)
 s.retry[key]=s.now+35
 s.previous=key
end
local function burning(s)
 local lanes={{"bs3",1,2},{"bs1",3,4,5},{"bs2",6,7,8,9}}
 local after={bs3="bs1",bs1="bs2",bs2="bs3"}
 if s.previous=="bs3" or s.p[1]>=49.2 then lanes[3]={"bs2",9,8,7,10} end
 local best,path,key
 for _,a in ipairs(lanes) do
  local k=table.remove(a,1)
  local score=cost(yards(s,a[1])/s.speed,left(s,k),1)
  for j=2,#a do score=score+.25*s.scale*d(s.path[a[j]],s.path[a[j-1]])/s.speed end
  if after[s.previous]~=k then score=score+3 end
  if (s.retry[k] or 0)>s.now then score=score+25 end
  if k=="bs1" and s.previous=="bs3" and left(s,k)==0 and left(s,"bs2")==0 then score=-100 end
  if not best or score<best then best,path,key=score,a,k end
 end
 choose(s,path,key)
end
R[1].path[10]={34.9,66.8}
-- Unique corridor vertices. Numbers refer to the surveyed checkpoints.
local g=R[2].path
local v={}
for _,i in ipairs({1,2,3,4,6,7,8,9,10,11,12,14,17,18,19,20,21,22,23,24,25,26,34,33}) do v[#v+1]=g[i] end
v[25]={61.7,82.5};v[26]={56.5,80.2};v[27]={58,86.3};v[28]={58.1,87.7}
R[2].path=v
local links={{1,2,3,4,5},{1,3,6,7,8,9,10,11,12},{1,6,2},{7,9,13,14,15,17,18,19,20,21,22},
 {7,10,13},{8,10},{7,25,8},{11,26,12},{14,27,15},{14,28,15},{14,17},{18,20}}
local west={{12,23,24,16,15},{26,23},{16,27},{16,17}}
local scout={{12,23,24,17},{26,23},{15,24,27},{28,24}}
local tunnel={[3]=4,[6]=7,[10]=11,[13]=14,[17]=18,[20]=21,[23]=24}
local clearing={[5]=true,[8]=true,[12]=true,[15]=true,[27]=true,[19]=true,[22]=true}
local function reach(s)
 local i=s.idx
 local cave=tunnel[i] or tunnel[i-1]==i
 if #s.queue>1 then return cave and 17 or 18 end
 if clearing[i] then return 35 end
 return (cave or i==9) and 23 or 24
end
local function corridor(s,goal,mode)
 local source=s.vertex or nearest(v,s.p)
 if source==goal then return {goal},0 end
 local extra=mode=="scout" and scout or mode~="home" and west
 local western=mode=="scout" and s.p[2]>=84 or mode=="south" and (source==12 or source==26)
 local dist,prev,done={[source]=0},{},{}
 local function edge(a,b)
  if done[b] or not dist[a] then return end
  if western and ((a==10 and b==11) or (a==11 and b==10)) then return end
  local cave=tunnel[a]==b or tunnel[b]==a
  local t=dist[a]+s.scale*d(v[a],v[b])/(cave and (s.caveSpeed or 7) or s.speed)+(cave and 4 or 0)
  if not dist[b] or t<dist[b] then dist[b],prev[b]=t,a end
 end
 for i=1,#v do
  local a
  for k,t in pairs(dist) do if not done[k] and (not a or t<dist[a]) then a=k end end
  if not a or a==goal then break end
  done[a]=true
  local function walk(chains)
   for _,chain in ipairs(chains) do
    for j=2,#chain do
     local x,y=chain[j-1],chain[j]
     if a==x then edge(a,y) elseif a==y then edge(a,x) end
    end
   end
  end
  walk(links)
  if extra then walk(extra) end
  if mode then
   if a==13 then edge(13,7) elseif a==7 then edge(7,13) end
  end
 end
 local eta=dist[goal]
 if not eta then return corridor(s,goal) end
 local result={}
 while goal and goal~=source do table.insert(result,1,goal); goal=prev[goal] end
 return result,eta
end
M.corridorPath=corridor
local visits={{1,"north"},{3,"north"},{5,"north"},{8,"north","mid"},{9,"mid"},{12,"mid","north"},{15,"mid","south"},{19,"south"},{22,"south"}}
-- Number of visible candidates per group at each clearing.
local visibility={{1},{1},{2},{1,1},{1},{2,1},{2,2},{2},{2}}
local function gorge(s)
 local choices,base,first,soon={},nil,nil,nil
 local function offer(i,key,point,count,mode,delay)
  local path,eta=corridor(s,point,mode)
  local penalty=0
  if i then
   if i<s.visit then penalty=4
   else first=first or i;penalty=min(10,(i-first)*2.5) end
  end
  local option={index=i,key=key,point=point,path=path,delay=delay,
    score=cost(eta,delay or 0,count)+penalty}
  choices[#choices+1]=option
  if delay then
   if not soon or soon.delay>delay then soon=option end
  elseif i>=s.visit and not base then base=option end
 end
 local north,mid,south=left(s,"north"),left(s,"mid"),left(s,"south")
 local redOnly=north>0 and mid>0
 for i,a in ipairs(visits) do
  local count,key=0,nil
  for j=2,#a do
   local group=a[j]
   if left(s,group)==0 and not s.seen[i] and not (i==6 and group=="north" and s.checkedNW) then
    count=count+visibility[i][j-1]
    key=key or group
   end
  end
  if key then
   local point=i==7 and south>0 and 27 or a[1]
   offer(i,key,point,count,i>=7 and redOnly and "south" or nil)
  end
 end
 if not base then
  for _,o in ipairs(choices) do if not base or o.score<base.score then base=o end end
 end
 if north>0 then offer(nil,"north",2,1,"home",north) end
 if mid>0 then
  local point=25
  if redOnly and south>0 then
   local _,east=corridor(s,25,"wait")
   local _,westTime=corridor(s,26,"wait")
   if westTime<east then point=26 end
  end
  offer(nil,"mid",point,1,"wait",mid)
 end
 if south>0 then offer(nil,"south",28,1,"south",south) end
 base=base or soon
 local best=base
 if not (s.first and north==0) then
  for _,o in ipairs(choices) do
   if o.score<best.score-(best==base and 5 or 0) then best=o end
  end
 end
 local goal=best and best.point
 if s.visit==10 and s.previous=="south" and mid>0 and not s.checkedNW and not s.scouted then
  local path,eta=corridor(s,12,"scout")
  if north<=min(45,15+eta) then s.scouted=true;choose(s,path,"north");return end
 end
 if best and goal~=2 and not s.scouted then
  s.visit=best.index or s.visit
  s.preposition=best.delay and (best.key=="mid" and (goal==26 and 6 or 4) or 7)
  choose(s,best.path,best.key)
  return
 end
 do
  s.returning=true
  if not s.scouted and not s.checkedNW and left(s,"mid")>0 and left(s,"south")>0 and yards(s,2)>24 then
   local path,eta=corridor(s,12,"scout")
   if left(s,"north")<=min(45,15+eta) then
    s.scouted=true
    choose(s,path,"north")
    return
   end
  end
  s.home=true
  choose(s,corridor(s,2,"home"),"north")
  return
 end
end
local water={az4={1,2,3,4,24,23},az5={5,6,7,18,19,20,21,22},az6={8,9,10,11,13}}
R[3].path[25]={52.5,66.8}
local function coverage(s,i,k,mark)
 local a=0
 for n,q in ipairs(s.r.pins) do
  if q[3]==k and not s.seen[n] and d(q,s.path[i])*s.scale<=190 then
   a=a+1
   if mark then s.seen[n]=true end
  end
 end
 return a
end
local function sea(s)
 if s.first and left(s,"az4")<=35 then choose(s,{1},"az4");return end
 local best,key,idx
 local x,y=s.p[1],s.p[2]
 local priority={}
 if y<39 then priority.az4={2,4,3,24}
 elseif y<=61 and x>=70 then priority.az4={23,24,4,3,2}
 else priority.az4={3,4,2,24} end
 if y>=70 then priority.az5={7,5,6}
 elseif y>61 then priority.az5={6}
 elseif s.previous=="az4" and x>=69 then priority.az5={22,21,19,6}
 elseif s.seen[7] and s.seen[8] and x>=65 then priority.az5={19,6} end
 if s.reverse then priority.az6={11,13,10,9,8}
 elseif y<61 then priority.az6={8} end
 for _,k in ipairs({"az4","az5","az6"}) do
  local function scout()
   for _,i in ipairs(priority[k] or {}) do if coverage(s,i,k)>0 then return i end end
   local candidate,weight
   for _,i in ipairs(water[k]) do
    local count=coverage(s,i,k)
    if count>0 then
     local value=yards(s,i)/count^.3
     if not weight or value<weight then candidate,weight=i,value end
    end
   end
   return candidate
  end
  local i=scout()
  if not i then
   for n,p in ipairs(s.r.pins) do if p[3]==k then s.seen[n]=nil end end
   miss(s,k)
   i=scout()
  end
  if i then
   local w=left(s,k)
   local travel=yards(s,i)/s.speed
   local early=max(0,w-80)
   local rank=max(travel,w)
   if w-travel<=35 then rank=max(travel,early)+.35*max(0,w-max(travel,early)) end
   if s.retry[k] then rank=rank+200 end
   if not best or rank<best then best,key,idx=rank,k,i end
  end
 end
 if s.retry[key] then s.retry={} end
 local q={idx}
 if idx==13 and s.p[2]<78 then q=s.p[2]>=74 and {12,13} or {11,12,13}
 elseif s.p[2]>80 and idx~=13 then q={12,11,idx}
 elseif (idx==8 or idx==9) and left(s,key)>yards(s,idx)/s.speed then q={25}
 elseif key=="az6" and s.p[2]<48 and left(s,"az5")<60 then q={s.p[1]>69 and 22 or 5,idx}
 elseif key=="az4" and s.p[2]>65 then q={18,idx} end
 choose(s,q,key)
end
R[4].path[22]={36.8,74.9};R[4].path[23]={35.3,74};R[4].path[24]={49.7,48.8}
local function crater(s)
 if s.first then choose(s,{21},"ug2");return end
 local best,plan,key
 local function offer(k,a,n)
  local eta=yards(s,a[1])/s.speed
  for j=2,#a do eta=eta+d(s.path[a[j-1]],s.path[a[j]])*s.scale/(k=="ug1" and 7 or s.speed) end
  local w=left(s,k)
  local rank=cost(eta,w,n)+(w>eta+5 and 4 or 0)
  if s.retry[k] then rank=rank+200 end
  if not best or rank<best then best,plan,key=rank,a,k end
 end
 offer("ug1",{1,2,3,4,5,6,7},5)
 offer("ug1",{14,13,12,11,10,9,8},5)
 if s.previous=="ug3" then offer("ug2",{19,20,21},2)
 else
  offer("ug2",{20,19,18},1)
  offer("ug2",{19,20,21},2)
  if not s.blueStart then offer("ug2",{21,20,19,18},2) end
 end
 if left(s,"ug3")>0 then offer("ug3",{23,17,16,15},3)
 elseif s.previous=="ug2" then offer("ug3",{22,17,16,15},3)
 else offer("ug3",{15,16,17,18},1);offer("ug3",{18,17,16,15},1) end
 if s.retry[key] then s.retry={} end
 if s.previous=="ug1" and s.p[1]>45 and s.p[2]>43 and s.p[2]<55 and key~="ug1" then
  local descent=key=="ug2" and {6,5,4,3,2,1} or {9,10,11,12,13,14}
  for _,i in ipairs(plan) do descent[#descent+1]=i end
  plan=descent
 end
 choose(s,plan,key)
end
local phases={{1},{2,3,4,5,6,7},{8,9,10,11},{12,13},{14,15,16},{17,18,19,20,21},{22}}
local keys={"az1","az1","az2","az4","az4","az5","az4"}
local required={[1]=true,[2]=true,[3]=true,[7]=true,[8]=true,[12]=true,[13]=true,[14]=true}
R[5].path[23]={72.1,53.2};R[5].path[24]={63,53.1};R[5].path[25]={72,46.9}
local function mixed(s)
 for n=1,8 do
  local k=keys[s.phase]
  local a=phases[s.phase]
  if s.phase==6 and s.p[1]>=69 and s.p[2]<=50 then a={23,21,24,18} end
  if s.phase==7 and (s.west or s.p[1]<67.5) then a={25} end
  local q={}
  for _,i in ipairs(a) do
   local optional=left(s,k)-80<=yards(s,i)/s.speed+20 and not s.taken[k]
   if (required[i] or optional) and not (s.phase==3 and s.taken.az2) then q[#q+1]=i end
  end
  if #q>0 then choose(s,q,k);return end
  s.phase=s.phase%7+1
  if s.phase==1 then s.taken={};s.west=nil end
 end
end
local plans={burning,gorge,sea,crater,mixed}
local mines={[9]={[2]={37,42.4,76.6,87.2},[10]={59.6,62.8,46.7,54.8}},[10]={[23]={30,35.95,58,67.2}}}
local function inside(p,a)
 return a and p[1]>=a[1] and p[1]<=a[2] and p[2]>=a[3] and p[2]<=a[4]
end
function M.newPlan(i,ends)
 return {id=i,r=R[i],path=R[i].path,ends=ends,first=true,visit=1,phase=5,seen={},retry={},taken={},speed=14.5}
end
function M.mark(s,k,now,x,y)
 if not k or s.r.delay<=0 then return end
 s.ends[k]=now+s.r.delay
 s.retry[k]=nil
 s.previous=k
 if s.id==5 then
  s.taken[k]=true
  if k=="az5" then s.west=x<67.5 end
  if s.queue and k==s.key then
   local q={}
   for _,i in ipairs(s.queue) do if required[i] and s.phase~=3 then q[#q+1]=i end end
   if #q==0 then
    s.phase=s.phase%7+1
    if s.phase==1 then s.taken={} end
    s.idx=nil
   else choose(s,q,k) end
  end
 elseif s.id<=4 then
  s.first=false
  s.manual=nil
  if s.id==2 then
   s.vertex=nearest(v,{x,y})
   s.last=nil;s.preposition=nil;s.home=false
   if k=="north" then s.visit=4;s.returning=false;s.home=false;s.scouted=false;s.checkedNW=nil;s.seen={}
   elseif k=="south" then s.visit=10;s.home=false end
  end
  if s.id==3 then
   s.reverse=k=="az5" and x>=68 and y>=50 and y<=61
   for n,p in ipairs(s.r.pins) do if p[3]==k then s.seen[n]=nil end end
  end
  s.idx=nil
 end
end
local function advance(s)
 s.turn=nil
 local i=s.idx
 if s.id>5 then s.idx=i%#s.path+1;s.hold=nil;return end
 if s.id==2 then s.vertex=i;if i==12 then s.checkedNW=true end end
 if s.id==5 and i==12 then s.landed=s.now+2 end
 if s.manual then s.manual=nil;s.idx=nil;s.first=false;return end
 if s.id==3 then coverage(s,i,s.key,true);if i==13 then s.reverse=nil end end
 step(s)
 s.first=false
 if s.idx then return end
 if s.id==1 then miss(s,s.key)
 elseif s.id==2 then
  if s.home then s.home=false;s.visit=2;s.returning=false;s.scouted=false;s.checkedNW=nil;s.seen={[1]=true}
  elseif s.preposition then s.visit=s.preposition;s.preposition=nil
  elseif not s.scouted then s.seen[s.visit]=true;s.visit=s.visit+1 end
 elseif s.id==4 then
  if i==21 and not s.blueStart then s.blueStart=true
  else miss(s,s.key);s.blueStart=false end
 elseif s.id==5 then
  s.phase=s.phase%7+1
  if s.phase==1 then s.taken={};s.west=nil end
 end
end
local function hit(s,radius)
 local q=s.path[s.idx]
 if yards(s,s.idx)<=radius then return true end
 local a=s.last
 if not a then return false end
 local dx,dy=s.p[1]-a[1],(s.p[2]-a[2])*2/3
 local len=dx*dx+dy*dy
 if len==0 or len*s.scale*s.scale>550^2 then return false end
 local t=((q[1]-a[1])*dx+(q[2]-a[2])*2/3*dy)/len
 return t>0 and t<1 and d(q,{a[1]+dx*t,a[2]+dy*1.5*t})*s.scale<=radius
end
function M.guide(s,x,y,t,scale,command)
 s.p={x,y};s.now=t;s.scale=scale>0 and scale or 35
 local speed=M.number(GetUnitSpeed,"player")
 if speed and speed>=5 and speed<=9 then s.caveSpeed=.8*(s.caveSpeed or 7)+.2*speed end
 if speed and speed>=10 and speed<=25 then s.speed=.8*s.speed+.2*speed end
 local id=s.id
 local stops=mines[id] or {}
 if s.idx and s.waiting and left(s,s.key)==0 then
  s.waiting=nil
  if id==2 and s.home then s.home=false;s.visit=2;s.returning=false;s.scouted=false;s.checkedNW=nil;s.seen={[1]=true};s.vertex=2;s.idx=nil end
 end
 if not s.idx then
  if plans[id] then plans[id](s)
  else
   s.idx=nearest(s.path,s.p)
   for i,a in pairs(stops) do if inside(s.p,a) then s.idx=i;s.hold=true end end
  end
 end
 local i=s.idx
 s.note=nil
 if command=="next" then advance(s)
 elseif command=="near" or command=="back" then
  local j=command=="near" and nearest(s.path,s.p) or (s.lastStep or (i-2)%#s.path+1)
  s.hold=nil
  if id<=5 then
   if id==2 then s.vertex=j
    for n,a in ipairs(visits) do if a[1]==j then s.visit=n end end
   elseif id==5 then
    for n,a in ipairs(phases) do for _,m in ipairs(a) do if m==j then s.phase=n end end end
   end
   choose(s,{j},s.key)
   s.manual=true
  else s.idx=j end
 elseif stops[i] and (s.hold or hit(s,35)) then
  s.hold=true
  local a,b=s.path[i],s.path[i+1]
  local progress=((x-a[1])*(b[1]-a[1])+(y-a[2])*(b[2]-a[2])*4/9)*s.scale/d(a,b)
  if not inside(s.p,stops[i]) and (progress>60 or yards(s,i+1)<35) then advance(s)
  else s.note="En la mina · > para seguir" end
 elseif id==5 and i~=12 and i~=13 and s.queue[2] and yards(s,s.queue[2])<yards(s,i) and yards(s,i)>25 then
  advance(s)
 elseif hit(s,id==2 and reach(s) or id==4 and i<=14 and 14 or id==5 and i==12 and 35 or (id>=8 and id<=10) and 35 or id==11 and 9 or 25) then
  local w=s.key and left(s,s.key) or 0
  if id==5 and i==13 and t<(s.landed or 0) then s.note="Descenso"
  elseif w>0 and ((id==5 and w<=20 and not required[i]) or (id<5 and #s.queue==1)) then
   s.waiting=true
   s.note=("Espera estimada · %d s"):format(w)
  else advance(s) end
 end
 if not s.idx then plans[id](s) end
 if id>=8 and id<=10 and i==s.idx and not stops[i] and not command then
  local a,b=s.path[i],s.path[i%#s.path+1]
  local len=d(a,b)
  local dx,dy=b[1]-a[1],(b[2]-a[2])*2/3
  local f=((x-a[1])*dx+(y-a[2])*2/3*dy)*s.scale/len
  local side=math.abs((x-a[1])*dy-(y-a[2])*2/3*dx)*s.scale/len
  local allow=true
  if id==8 and i==2 then
   if yards(s,i)<=60 then s.turn=min(s.turn or f,f) end
   allow=s.turn and f>=s.turn+15
  end
  if allow and f>=60 and f<=len*s.scale+60 and side<=60 then advance(s) end
 end
 if s.idx~=i then s.lastStep=i end
 s.last=s.p
 return s.idx,s.note
end
function M.miningLoot(id)
 local source,ore=false,false
 for slot=1,GetNumLootItems() do
  local link=GetLootSlotLink(slot)
  if link then
   local item=tonumber(link:match("item:(%d+)"))
   if item==10620 or item==7911 or (id==1 and item==11370) then ore=true end
  end
  if GetLootSourceInfo then
   local result={pcall(GetLootSourceInfo,slot)}
   if result[1] then
    for i=2,#result do
     local guid=result[i]
     if issecretvalue and issecretvalue(guid) then return false end
     if type(guid)=="string" and guid:find("-",1,true) then
      source=true
      local entry=tonumber(guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
      if entry==175404 or entry==2047 or (id==1 and entry==165658) or
        ((id==3 or id==5) and entry==181108) or ((id==2 or id==6) and entry==324) then return true end
     end
    end
   end
  end
 end
 return ore and not source
end


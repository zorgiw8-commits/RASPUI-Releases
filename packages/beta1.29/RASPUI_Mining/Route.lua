local _,M=...
-- Winterspring. Posiciones candidatas de torio rico, objeto 175404.
-- Referencias: DWG Mining Helper (Johnduff_tv) y TMB 1.0.3 (Treymanblok).
-- Grupos provisionales. El orden de visita se calcula al desplazarse.
M.groups={"Norte","Centro","Sur"}
M.points={
 {56.7,80.9,1},{59.5,77.6,1},{61.3,79.6,1},{62.5,82.7,1},{63.5,77.9,1},{65.5,79.6,1},
 {54.4,79.7,2},{56.6,77.5,2},{57.7,83,2},{58.4,86,2},{59.7,88.3,2},{62.1,85.3,2},
 {50.9,90.5,3},{52,85.7,3},{52.9,83.4,3},{53.5,89.1,3},{56,86,3},{56.4,89.4,3}
}
function M.distance(p,x,y)
 local dx,dy=(p[1]-x)*71,(p[2]-y)*47.33
 return math.sqrt(dx*dx+dy*dy),dx,dy
end
function M.period(g)
 local a=g.samples
 if not g.learn or #a<3 then return 190 end
 return g.median or 190
end
function M.left(g,t)
 if not g.last then return 0 end
 return math.max(0,(g.last or 0)+M.period(g)-t)
end
function M.record(db,x,y,t)
 local hit,d=nil,26
 for _,p in ipairs(M.points) do
  local r=M.distance(p,x,y)
  if r<d then hit,d=p,r end
 end
 if not hit then return end
 local g=db[hit[3]]
 local dt=t-(g.last or 0)
 if g.last and dt<35 then g.last=t return hit end
 -- Intervalos observados, filtrados para evitar vueltas completas perdidas.
 if g.last and dt>=145 and dt<=255 then
  local a=g.samples
  if #a>=9 then table.remove(a,1) end
  a[#a+1]=dt
  local sorted={}
  for i,v in ipairs(a) do sorted[i]=v end
  table.sort(sorted)
  g.median=sorted[math.ceil(#sorted/2)]
 end
 g.last=t
 g.count=(g.count or 0)+1
 return hit
end
function M.choose(db,x,y,t,speed,skip,current)
 local best,cost
 for i,p in ipairs(M.points) do
  if (skip[i] or 0)<=t then
   local travel=M.distance(p,x,y)/math.max(1,speed)
   local delay=M.left(db[p[3]],t)
   local score=math.max(travel,delay)+0.4*math.max(0,delay-travel)+(current==i and -3 or 0)
   if not cost or score<cost then best,cost=i,score end
  end
 end
 return best
end


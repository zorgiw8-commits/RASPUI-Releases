local M={}
assert(loadfile("RASPUI_Mining/Route.lua"))("RASPUI_Mining",M)
local db={{samples={}},{samples={}},{samples={}}}
assert(#M.points==18)
for i,p in ipairs(M.points) do
 assert(M.choose(db,p[1],p[2],1000,7,{})==i)
 assert(M.choose(db,p[1],p[2],1000,7,{[i]=1065})~=i)
end
assert(not M.record(db,1,1,1000))
M.record(db,56.7,80.9,1000)
M.record(db,56.7,80.9,1004)
assert(db[1].count==1 and M.left(db[1],1004)==190)
assert(M.points[M.choose(db,56.7,80.9,1004,7,{})][3]~=1)
assert(M.left(db[2],1004)==0 and M.left(db[1],1194)==0)
for _,t in ipairs({1204,1399,1604,2604}) do M.record(db,56.7,80.9,t) end
assert(M.period(db[1])==190)
db[1].learn=true
assert(M.period(db[1])==200 and #db[1].samples==3)
assert(loadfile("RASPUI_Mining/Mining.lua"))
print("PASS: routing, skip, cooldown, deduplication, sampling and syntax")

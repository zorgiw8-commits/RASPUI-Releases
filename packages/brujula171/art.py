import math,struct
def draw(name,n,fn):
 with open(name+'.tga','wb') as f:
  f.write(struct.pack('<BBBHHBHHHHBB',0,0,2,0,0,0,0,0,n,n,32,8))
  for j in range(n):
   for i in range(n):
    r,g,b,a=fn((2*i+1)/n-1,(2*j+1)/n-1)
    f.write(bytes([b,g,r,round(255*min(1,max(0,a)))]))
def dial(x,y):
 r=math.hypot(x,y)
 angle=math.atan2(x,y)
 tick=abs(math.sin(16*angle))<.15 and r>(.79 if abs(math.sin(4*angle))<.06 else .86) and r<.91
 if tick or abs(r-.92)<.012:return 152,218,239,.95
 return 9,17,25,.45 if r<.92 else 0
draw('Arrow',128,lambda x,y:(255,255,255, min((.87-y)*.39-abs(x),y+.38+abs(x)*.68)*60))
draw('Ray',128,lambda x,y:(158,215,255,(.93*math.exp(-72*x*x)+.38*math.exp(-5*x*x))*(1-y*y)**.45))
draw('Ring',256,lambda x,y:(155,216,255,1.3*math.exp(-((math.hypot(x,y)-.72)/.083)**2)+.32*math.exp(-((math.hypot(x,y)-.72)/.21)**2)))

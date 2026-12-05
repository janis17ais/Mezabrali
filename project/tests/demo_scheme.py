# Demo misijas „Slepenais kurjers” manevra shēma pavēlei: assets/history/schemes/demo.jpg.
# Apvidus dati no spēles (game.gd: FARM, BUNKER, START, WORLD_MIN/MAX; landscape.gd: road_x(), POND), 2 px uz metru, ziemeļi augšā.
# Lietošana (no project mapes): python3 tests/demo_scheme.py
from PIL import Image, ImageDraw, ImageFont
import math
D = {"bunker":[-468.0,402.0],"farm":[22.0,-18.0],"max":[75.0,470.0],"min":[-530.0,-70.0],"pond":[45.0,4.0],"start":[-105.0, 65.0],
     "road":[[-18.6, -70], [-16.8, -58], [-14.4, -46], [-11.2, -34], [-7.6, -22], [-3.5, -10], [0.7, 2], [4.9, 14], [8.8, 26], [12.4, 38], [15.3, 50], [17.5, 62], [19.0, 74], [19.6, 86], [19.6, 98], [18.9, 110], [17.7, 122], [16.2, 134], [14.6, 146], [13.0, 158], [11.5, 170], [10.4, 182], [9.7, 194], [9.5, 206], [9.7, 218], [10.3, 230], [11.1, 242], [12.1, 254], [13.0, 266], [13.8, 278], [14.1, 290], [14.0, 302], [13.2, 314], [11.7, 326], [9.5, 338], [6.7, 350], [3.3, 362], [-0.5, 374], [-4.6, 386], [-8.7, 398], [-12.6, 410], [-16.2, 422], [-19.2, 434], [-21.4, 446], [-23.0, 458]]}
S = 2.0
M = 40
W = int((D["max"][0]-D["min"][0])*S)+2*M
H = int((D["max"][1]-D["min"][1])*S)+2*M
def at(p): return (M+(p[0]-D["min"][0])*S, M+(p[1]-D["min"][1])*S)
font = lambda size, bold=False: ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf" % ("-Bold" if bold else ""), size)
im = Image.new("RGB",(W,H),"#dfe3d2")
g = ImageDraw.Draw(im)
g.rectangle([M,M,W-M,H-M],fill="#c9d6b8",outline="#5d6b55",width=2)          # mežs
for step in range(0,int(D["max"][0]-D["min"][0]),100):                          # 100 m režģis
    x = M+step*S; g.line([x,M,x,H-M],fill="#b7c6a6")
for step in range(0,int(D["max"][1]-D["min"][1]),100):
    y = M+step*S; g.line([M,y,W-M,y],fill="#b7c6a6")
g.line([at(p) for p in D["road"]],fill="#8a6d3b",width=6)                        # ceļš
px,py = at(D["pond"]); g.ellipse([px-12,py-9,px+12,py+9],fill="#7fa3b5",outline="#4f7486")
def dashed(a,b,color):
    ax,ay = at(a); bx,by = at(b); n = int(math.hypot(bx-ax,by-ay)/18)
    for i in range(0,n,2): g.line([ax+(bx-ax)*i/n,ay+(by-ay)*i/n,ax+(bx-ax)*(i+1)/n,ay+(by-ay)*(i+1)/n],fill=color,width=4)
    ang = math.atan2(by-ay,bx-ax)
    g.polygon([(bx,by),(bx-22*math.cos(ang-0.4),by-22*math.sin(ang-0.4)),(bx-22*math.cos(ang+0.4),by-22*math.sin(ang+0.4))],fill=color)
dashed(D["start"],D["farm"],"#1f4e9c")
dashed(D["farm"],D["bunker"],"#1f4e9c")
fx,fy = at(D["farm"]); g.rectangle([fx-14,fy-10,fx+14,fy+10],fill="#e8dcc0",outline="#3a3a3a",width=2)
g.text((fx-360,fy-44),"OBJ 1 — lauku sēta (dokumenti)",fill="#1d1d1d",font=font(20,True))
bx,by = at(D["bunker"]); g.rectangle([bx-12,by-9,bx+12,by+9],outline="#1f4e9c",width=3); g.line([bx-12,by-9,bx-12,by-22,bx+12,by-22,bx+12,by-9],fill="#1f4e9c",width=3)
g.text((bx+22,by-12),"OBJ 2 — bunkurs (sakarnieks)",fill="#1d1d1d",font=font(20,True))
sx,sy = at(D["start"]); g.rectangle([sx-20,sy-13,sx+20,sy+13],fill="#bcd4f2",outline="#1f4e9c",width=3); g.ellipse([sx-4,sy-4,sx+4,sy+4],fill="#1f4e9c")
g.text((sx+28,sy-12),"Kurjers — sākums",fill="#1f4e9c",font=font(20,True))
g.text((px+18,py-10),"dīķis",fill="#33586a",font=font(16))
rx,ry = at(D["road"][20]); g.text((rx+10,ry),"ceļš",fill="#5c4722",font=font(16))
# Pretinieks: sarkans rombs; raustīta kontūra un jautājuma zīme — vieta un skaits nav zināmi (pieņēmums).
def diamond(c,r,label):
    x,y = at(c); pts = [(x,y-r),(x+r,y),(x,y+r),(x-r,y)]
    for i in range(4):
        ax,ay = pts[i]; bx2,by2 = pts[(i+1)%4]
        for k in range(0,6,2): g.line([ax+(bx2-ax)*k/6,ay+(by2-ay)*k/6,ax+(bx2-ax)*(k+1)/6,ay+(by2-ay)*(k+1)/6],fill="#c0271c",width=4)
    g.text((x-6,y-12),"?",fill="#c0271c",font=font(20,True))
    if label: g.text((x+r+8,y-12) if x<W-300 else (x-r-8-g.textlength(label,font=font(17,True)),y-12),label,fill="#a1261c",font=font(17,True))
diamond([14.0,150.0],20,"patruļa ar suni")
diamond([-220.0,200.0],20,"patruļa")
g.text((M+12,M+10),"Pretinieka patruļas: skaits un maršruti nav zināmi — rombi rāda pieņēmumu",fill="#a1261c",font=font(18,True))
# Apzīmējumi
lx,ly = 590,H-M-150
g.rectangle([lx-8,ly-8,lx+430,ly+118],fill="#eef0e4",outline="#5d6b55",width=2)
g.rectangle([lx,ly,lx+30,ly+20],fill="#bcd4f2",outline="#1f4e9c",width=3); g.text((lx+42,ly),"savējie (kurjers)",fill="#1d1d1d",font=font(16))
g.line([(lx+15,ly+30),(lx+29,ly+44),(lx+15,ly+58),(lx+1,ly+44),(lx+15,ly+30)],fill="#c0271c",width=3); g.text((lx+42,ly+34),"pretinieks; „?” — vieta nav zināma",fill="#1d1d1d",font=font(16))
g.line([lx,ly+78,lx+12,ly+78],fill="#1f4e9c",width=4); g.line([lx+18,ly+78,lx+30,ly+78],fill="#1f4e9c",width=4); g.text((lx+42,ly+68),"kurjera ceļš (iecere)",fill="#1d1d1d",font=font(16))
g.line([lx,ly+104,lx+30,ly+104],fill="#8a6d3b",width=6); g.text((lx+42,ly+94),"ceļš; visa pārējā platība — mežs",fill="#1d1d1d",font=font(16))
g.line([M+20,H-M-24,M+20+100*S,H-M-24],fill="#1d1d1d",width=4); g.text((M+20,H-M-52),"100 m",fill="#1d1d1d",font=font(18))
g.line([W-M-40,M+90,W-M-40,M+30],fill="#1d1d1d",width=4); g.polygon([(W-M-40,M+18),(W-M-50,M+40),(W-M-30,M+40)],fill="#1d1d1d"); g.text((W-M-48,M+94),"Z",fill="#1d1d1d",font=font(20,True))
im.save("assets/history/schemes/demo.jpg",quality=88)
print(im.size)

# Pretinieka apzīmējumi (sarkans rombs) uz Kliģenes manevru shēmām un soļu kartēm.
# Shēmu zīmētājs nav saglabāts, tāpēc apzīmējumus uzliek virsū gatavajiem attēliem (visiem viens mērogs: 2 m uz pikseli,
# kartes (0, 0) ir attēla vidū, ziemeļi augšā). Vietas: scripts/site.gd — COUNCIL_M, SHOP_M; ceļš no Zaubes puses — tests/kligene_vesture.py, MAIN.
# Palaist vienreiz uz attēliem bez romba (no project mapes): python3 tests/scheme_enemy.py <mape ar sākotnējiem attēliem>
import sys, math
from PIL import Image, ImageDraw, ImageFont
SRC = sys.argv[1]
FILES = {"kligene.jpg":"assets/history/schemes/","kligene-lva.jpg":"assets/history/schemes/"}
for i in range(5): FILES["kligene-%d.jpg" % i] = "assets/history/steps/"
RED = "#b3211a"
def px(x, y): return (550+x/2.0, 550-y/2.0)
font = lambda size: ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", size)
def diamond(g, at, size, assumed=False):
    x, y = at
    points = [(x,y-size),(x+size,y),(x,y+size),(x-size,y)]
    if not assumed:
        g.polygon(points,fill="#f4b6ae",outline=RED)
        g.line(points+[points[0]],fill=RED,width=3)
    else: # pieņēmums — raustīta kontūra
        for a, b in zip(points,points[1:]+points[:1]):
            for k in range(0,6,2): g.line([a[0]+(b[0]-a[0])*k/6,a[1]+(b[1]-a[1])*k/6,a[0]+(b[0]-a[0])*(k+1)/6,a[1]+(b[1]-a[1])*(k+1)/6],fill=RED,width=3)
def label(g, at, words, size=13):
    g.text(at,words,fill=RED,font=font(size),stroke_width=3,stroke_fill="white")
def dashed(g, points, width=4):
    for a, b in zip(points,points[1:]):
        n = max(2,int(math.hypot(b[0]-a[0],b[1]-a[1])/9))
        for k in range(0,n,2): g.line([a[0]+(b[0]-a[0])*k/n,a[1]+(b[1]-a[1])*k/n,a[0]+(b[0]-a[0])*(k+1)/n,a[1]+(b[1]-a[1])*(k+1)/n],fill=RED,width=width)
    a, b = points[-2], points[-1]
    ang = math.atan2(b[1]-a[1],b[0]-a[0])
    g.polygon([b,(b[0]-16*math.cos(ang-0.45),b[1]-16*math.sin(ang-0.45)),(b[0]-16*math.cos(ang+0.45),b[1]-16*math.sin(ang+0.45))],fill=RED)
for name, folder in FILES.items():
    im = Image.open(SRC+"/"+name).convert("RGB")
    g = ImageDraw.Draw(im)
    council = px(23,55); shop = px(-51,7)
    diamond(g,council,11); diamond(g,shop,11)
    label(g,(council[0]+16,council[1]-22),"čekists pie ciema padomes")
    label(g,(shop[0]-168,shop[1]+12),"iznīcinātājs pie veikala")
    road = [px(-1040,345),px(-900,390),px(-700,402),px(-520,405)]
    dashed(g,road)
    diamond(g,(road[0][0]+6,road[0][1]-56),13,True)
    label(g,(road[0][0]+24,road[0][1]-74),"palīgspēki ar mašīnu\nno Zaubes puses (pieņēmums)")
    im.save(folder+name,quality=90)
    print(folder+name)

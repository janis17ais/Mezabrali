#!/usr/bin/env python3
"""Kliģenes apvidus slānis no PSRS Ģenerālštāba 1:25 000 kartes (assets/history/schemes/kligene.jpg, 2 m/px).

Ēkas, ceļi, upe un nosaukumi nolasīti ar roku no kartes (koordinātas — shēmas metri, kļūda ap 10–20 m);
meža robežas — ar roku pēc kartes zaļā krāsojuma; reljefs — LĢIA digitālais reljefa modelis (lāzerskenēšana, 20 m),
pārrēķināts vietējā 10 m režģī. Palaist no projekta saknes: python3 tests/kligene_vesture.py
"""
import json, math
import numpy as np
from scipy.interpolate import RegularGridInterpolator

PLAN = 'assets/history/plans/kligene.json'
RELIEF = 'assets/history/plans/kligene_reljefs.json'
DTM = 'assets/history/plans/kligene_dtm20.txt'
SCHEME = 'assets/history/schemes/kligene.jpg'

MAIN = [(-1100,320),(-900,390),(-700,402),(-480,405),(-305,325),(-240,295),(-130,290),(-70,275),(-40,235),(-25,150),(-27,35),(-20,-10),(-25,-60),(-35,-110),(-40,-170),(-20,-230),(0,-265),(50,-305),(90,-360),(125,-420),(160,-490),(230,-640)]
ROADS = [[(-27,35),(40,35),(95,45),(150,55),(200,75),(250,100),(310,135),(360,152),(400,190),(500,230),(600,255),(680,252),(850,235),(1000,225)]]
TRACKS = [
    [(170,640),(170,540),(157,440),(160,340),(160,270),(120,230),(60,170),(10,110),(-25,85)],
    [(110,195),(180,170),(235,135),(280,125),(310,135)],
    [(-430,8),(-395,-12),(-330,-32),(-255,-52),(-200,-65),(-150,-72),(-100,-55),(-60,-35),(-25,-20)],
    [(-150,-72),(-173,-125),(-167,-198),(-140,-218),(-53,-191),(-38,-180)],
    [(-262,447),(-285,420),(-300,340),(-305,325)],
    [(385,400),(423,273),(437,213)],
]
RIVER = [(300,640),(300,540),(285,480),(280,430),(300,400),(330,390),(360,360),(385,315),(400,270),(385,240),(360,225),(350,195),(358,160),(365,125),(385,85),(410,62),(430,42),(465,50),(500,35),(530,20),(580,-15),(595,-40),(585,-80),(575,-120),(575,-160),(560,-190),(570,-230),(587,-290),(570,-330),(530,-355),(470,-385),(440,-420),(435,-460),(455,-520),(480,-600)]
MILL_STREAM = [(960,440),(860,420),(750,395),(680,375),(615,335),(550,315),(475,325),(400,340),(372,348)]
DITCHES = [
    [(-480,132),(-370,125),(-310,92),(-320,35),(-295,-5),(-240,-25),(-160,-50),(-150,-65),(-135,-200),(-135,-305),(-180,-490)],
    [(-185,200),(-230,120),(-305,92)],
    [(212,267),(285,297),(360,250)],
]
# veids: seta — kartē kvadrāts ar pagalmu (dzīvojamā māja un saimniecības ēka), eka — melns taisnstūris,
# muris — svītrots (izcils vai mūra) taisnstūris, dzirnavas — ūdensdzirnavas pie Līčupes.
SITES = [
    ('seta',-262,447,'Pumpuri'),('seta',-430,8,'Priednieki'),('eka',-415,-45,''),
    ('eka',-55,112,''),('seta',15,-20,''),('eka',-2,-72,''),('eka',20,-85,''),
    ('seta',-12,-180,''),('seta',-72,-222,''),('muris',-40,-257,''),('muris',15,-247,''),
    ('eka',-57,-282,''),('eka',72,-332,''),('eka',230,62,''),
    ('dzirnavas',365,415,'Dzirnavas'),('eka',392,432,''),('eka',437,107,''),('eka',520,-85,''),
]
NAMES = [('Pumpuri',-262,470),('Priednieki',-400,40),('Kliģene',60,-150),('Dzirnavas',420,440),('Līčupe',610,-200)]
SPOTS = [(-362,-412,180.5)]
SIZES = {'seta':(11.0,6.5),'eka':(10.0,6.0),'muris':(12.5,8.0),'dzirnavas':(16.0,9.0)}

def nearest_angle(x, y, lines):
    best = (1e9, 0.0)
    for line in lines:
        for (ax,ay),(bx,by) in zip(line, line[1:]):
            dx,dy = bx-ax, by-ay
            t = max(0.0,min(1.0,((x-ax)*dx+(y-ay)*dy)/(dx*dx+dy*dy)))
            d = math.hypot(x-ax-t*dx, y-ay-t*dy)
            if d < best[0]: best = (d, math.atan2(dy,dx))
    return best[1]

def buildings():
    lines = [MAIN]+ROADS+TRACKS
    out = []
    for kind,x,y,name in SITES:
        angle = nearest_angle(x,y,lines)
        length,width = SIZES[kind]
        out.append({'x':x,'y':y,'garums':length,'platums':width,'lenkis':round(angle,3),'veids':kind,'nosaukums':name})
        if kind == 'seta':
            # Vidzemes viensēta: ēkas brīvi ap pagalmu — dzīvojamā māja, tai pretī kūts, sānos klēts un šķūnis
            # (izkārtojums pēc Brīvdabas muzeja sētām un viensētu aerofoto; kartē ir tikai sētas vieta).
            # (veids, nobīde gar māju, nobīde šķērsām, garums, platums, pagrieziens pret māju)
            for extra,along,across,length,width,turn in [('kuts',6.0,24.0,15.0,7.0,math.pi/2),('klets',-17.0,9.0,7.0,5.0,math.pi/2),('skunis',21.0,7.0,12.0,7.5,0.35)]:
                bx = x+math.cos(angle)*along+math.cos(angle+math.pi/2)*across
                by = y+math.sin(angle)*along+math.sin(angle+math.pi/2)*across
                out.append({'x':round(bx,1),'y':round(by,1),'garums':length,'platums':width,'lenkis':round(angle+turn,3),'veids':extra,'nosaukums':''})
    return out

# Meža robežas nolasītas ar roku: kartes zaļais krāsojums ir pārāk bāls drošai automātiskai nolasīšanai.
FORESTS = [
    # lielais mežs aiz Līčupes: no dzirnavu strauta dambja uz dienvidiem, gar upes austrumu krastu (starp upi un mežu vietām slapja pļava)
    [(385,340),(400,335),(475,318),(550,308),(615,328),(680,368),(750,388),(860,412),(1100,440),(1100,-1100),(520,-1100),(565,-490),(525,-460),(520,-355),(545,-350),(590,-330),(600,-290),(585,-230),(575,-190),(590,-160),(590,-120),(605,-100),(630,-80),(640,-40),(625,0),(600,45),(560,75),(500,100),(470,120),(450,160),(420,185),(405,230),(410,270),(395,315)],
    [(200,300),(215,390),(260,400),(310,340),(290,300),(230,290)],   # birzs starp ciemu un upi
    [(-375,-180),(-315,-185),(-305,-225),(-340,-240),(-378,-225)],    # krūmu puduri dienvidrietumos
    [(-432,-268),(-370,-272),(-368,-318),(-405,-330),(-436,-312)],
    [(-470,-315),(-415,-330),(-420,-368),(-470,-372)],
    [(-1100,1100),(-140,1100),(-140,800),(-440,560),(-900,600),(-1100,700)], # mežs ziemeļrietumos (ārpus spēles laukuma, fonam)
    [(-1100,180),(-700,150),(-640,-250),(-760,-700),(-1100,-700)],           # mežs rietumos (ārpus laukuma)
]

def forest_rings():
    return [{'arejais':[list(p) for p in ring]} for ring in FORESTS]

# LKS-92 (EPSG:3059) koordinātas shēmas izcelsmes punktam (56.9864 N, 25.3524 E) un vietējo asu vektori tajās
# (režģa ziemeļi šeit novirzīti par 1,13° no īstajiem ziemeļiem); aprēķināts ar pyproj.
LKS_ORIGIN = (582182.2976, 316685.4025)
LKS_EAST = (0.99948800, 0.01978636)
LKS_NORTH = (-0.01978732, 0.99948695)

def relief():
    # LĢIA digitālais reljefa modelis (zemes virsma bez kokiem un ēkām, lāzerskenēšana), 20 m režģis LKS-92.
    pts = np.loadtxt(DTM)
    es = np.unique(pts[:,0]); ns = np.unique(pts[:,1])
    grid = np.full((len(ns),len(es)),np.nan)
    grid[np.searchsorted(ns,pts[:,1]),np.searchsorted(es,pts[:,0])] = pts[:,2]
    assert not np.isnan(grid).any(), 'reljefa modeļa izgriezumā trūkst punktu'
    dtm = RegularGridInterpolator((ns,es),grid,method='cubic')
    step = 10
    gx = np.arange(-480,840+0.1,step); gy = np.arange(-500,520+0.1,step)
    X,Y = np.meshgrid(gx,gy)
    E = LKS_ORIGIN[0]+X*LKS_EAST[0]+Y*LKS_NORTH[0]
    N = LKS_ORIGIN[1]+X*LKS_EAST[1]+Y*LKS_NORTH[1]
    Z = dtm(np.stack([N.ravel(),E.ravel()],1)).reshape(len(gy),len(gx))
    notes = []
    for x,y,h in SPOTS: # salīdzinājumam: PSRS kartes augstuma atzīme pret mūsdienu modeli (netiek labots)
        near = Z[(np.abs(Y-y)<=60)&(np.abs(X-x)<=60)].max()
        notes.append('kartes atzīme %.1f m pie (%d; %d): modelī augstākā vieta 60 m apkārtnē %.1f m' % (h,x,y,near))
    return {'avots':'LĢIA digitālais reljefa modelis, 20 m režģis (atvērtie dati, CC BY 4.0), https://www.lgia.gov.lv/lv/Digit%C4%81lais%20reljefa%20modelis ; izgriezums assets/history/plans/kligene_dtm20.txt, pārrēķināts vietējā 10 m režģī (kubiskā interpolācija). '+'; '.join(notes),
            'sakums':{'lat':56.9864,'lon':25.3524},'x0_m':int(gx[0]),'y0_m':int(gy[0]),'solis_m':step,'kolonnas':len(gx),'rindas':len(gy),
            'augstumi_m':[round(float(v),2) for v in Z.ravel()]}

def lines(items): return [{'punkti':[list(p) for p in line]} for line in items]

def main():
    plan = json.load(open(PLAN))
    plan['shemas'][0]['apvidus_vesturiskais'] = {
        'avots':'PSRS Ģenerālštāba karte 1:25 000 (shēmas pamatne): ēkas, ceļi, upe, grāvji un nosaukumi un meža robežas nolasīti ar roku. Kļūda ap 10–20 m; ēku virziens un izmēri kartē nav nolasāmi (pieņemti gar tuvāko ceļu).',
        'main':lines([MAIN]),'road':lines(ROADS),'track':lines(TRACKS),'river':lines([RIVER,MILL_STREAM]),'ditch':lines(DITCHES),
        'forest':forest_rings(),'ekas':buildings(),
        'vietas':[{'nosaukums':n,'x_m':x,'y_m':y} for n,x,y in NAMES],
        'augstuma_atzimes':[{'x_m':x,'y_m':y,'augstums_m':h} for x,y,h in SPOTS],
    }
    json.dump(plan,open(PLAN,'w'),ensure_ascii=False,separators=(',',':'))
    json.dump(relief(),open(RELIEF,'w'),ensure_ascii=False,separators=(',',':'))
    layer = plan['shemas'][0]['apvidus_vesturiskais']
    print('ēkas',len(layer['ekas']),'meža kontūras',len(layer['forest']))

if __name__ == '__main__': main()

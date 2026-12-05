#!/usr/bin/env python3
"""Kabiles apvidus slānis no PSRS Ģenerālštāba 1:25 000 kartes (assets/history/schemes/kabile.jpg, 1,3818 m/px).

Ēkas, ceļi, dīķis, ezers, strauti un meža robežas nolasīti ar roku no shēmas pamatnes (pikseļos, pārrēķināti shēmas metros:
x = −820 + px·1,3818, y = 820 − py·1,3818; kļūda ap 10–20 m). Kuru ēku kartē apzīmē kā pagastmāju, avotos nav teikts —
pieņemta ēka pie dīķa ziemeļaustrumu stūra, kur shēmā ir mērķa zīme (OBJ). Reljefs — LĢIA digitālais reljefa modelis
(lāzerskenēšana, 20 m, CC BY 4.0), pārrēķināts vietējā 10 m režģī.
Palaist no projekta saknes: python3 tests/kabile_vesture.py
"""
import json, math
import numpy as np
from scipy.interpolate import RegularGridInterpolator

PLAN = 'assets/history/plans/kabile.json'
RELIEF = 'assets/history/plans/kabile_reljefs.json'
DTM = 'assets/history/plans/kabile_dtm20.txt'
PX = 1.3818

def m(px, py):
    return (round(-820+px*PX,1), round(820-py*PX,1))

def path(points):
    return [m(*p) for p in points]

# Ceļš Kuldīga–Kabile (rietumi) — pa to pēc tumsas atbrauc auto (shēmā sarkans).
KULDIGA = path([(-120,530),(0,540),(100,560),(200,578),(300,592),(420,590),(500,578),(557,573)])
# Lielais ceļš caur ciemu: no ziemeļaustrumiem (Rendas puse) pāri ciemam uz dienvidaustrumiem (Sabiles puse).
MAIN = path([(860,40),(737,60),(641,86),(511,138),(402,190),(424,277),(437,347),(450,408),(470,460),(490,507),(523,547),(557,573),
             (590,593),(613,610),(623,627),(627,660),(630,740),(633,777),(706,847),(811,925),(889,951),(976,934),(1100,925),(1250,915)])
ROADS = [path([(633,777),(624,890),(611,995),(585,1080),(560,1200)])]  # uz dienvidiem
TRACKS = [
    path([(505,612),(420,680),(330,722),(202,703),(60,760)]),           # lauku ceļš uz Godiņiem
    path([(770,780),(770,925)]),                                       # uz Paukleasiem
    path([(608,487),(654,395),(680,330),(711,295),(688,210)]),           # caur Ebnisiem uz Kaupiniem
]
STREAM = path([(300,250),(340,330),(380,420),(420,480),(470,540),(540,610),(560,630)])
STREAM_OUT = path([(560,650),(524,664),(472,747),(420,769),(330,800)])
POND = (567,634,30,24)                     # centrs px, pusasis px
LAKE = [(637,515),(700,505),(800,502),(900,470),(1000,452),(1100,442),(1180,440),(1180,478),(1100,482),(1000,492),(900,507),(800,537),(700,540),(640,533)]
# veids: pagastmaja — divstāvu bij. pagastmāja (izpildkomiteja, milicija, iznīcinātāju vads); izpildkomiteja — ēka ar karoga zīmi
# shēmā; eka — ciema ēka; seta — viensēta ar pagalmu (saimniecības ēkas pēc tests/kligene_vesture.py parauga).
SITES = [
    ('pagastmaja',637,590,''),('eka',672,577,''),('eka',600,567,''),('eka',577,553,''),('eka',552,545,''),('eka',503,517,''),
    ('eka',535,447,''),('eka',563,445,''),('eka',558,487,''),('eka',606,487,''),('eka',654,395,''),('eka',676,360,''),
    ('eka',505,612,''),('skola',590,700,''),('muris',676,669,''),('eka',724,677,''),('eka',728,721,''),('eka',707,803,''),
    ('seta',485,382,'Kuplis'),('seta',680,243,'Kaupiņi'),('eka',711,295,''),('seta',798,369,'Taurini'),('seta',580,173,'Auziņi'),
    ('seta',782,73,'Dukati'),('seta',1015,208,'Skaras'),('eka',415,190,''),('seta',1028,717,''),('eka',937,747,''),
    ('seta',202,703,'Godiņi'),('seta',865,917,'Paukleas'),('eka',905,973,''),('seta',911,1025,'Lauri'),
]
NAMES = [('Kabile',380,670),('Kuplis',470,320),('Kaupiņi',700,230),('Taurini',800,320),('Auziņi',600,100),('Godiņi',240,700),
         ('Paukleas',900,880),('Lauri',900,1080),('Skaras',1000,190),('Dukati',880,90)]
SPOTS = [(330,230,88.0),(800,450,86.5),(640,790,92.9)]
SIZES = {'pagastmaja':(18.0,11.0),'eka':(10.0,6.5),'muris':(16.0,9.0),'skola':(15.0,8.0),'seta':(11.0,6.5)}
# Meža un parka robežas — ar roku pēc kartes zaļā krāsojuma un koku zīmēm (aptuveni).
FORESTS = [
    [(700,600),(760,580),(800,610),(790,700),(740,760),(690,760),(690,700)],          # parks / koku grupas ap muižas ēkām
    [(760,420),(840,330),(1000,300),(1180,290),(1180,438),(1000,450),(900,468),(800,500),(760,480)],  # koki ziemeļos no ezera
    [(1050,540),(1180,540),(1180,820),(1060,800)],                                  # austrumos
    [(1040,140),(1180,140),(1180,280),(1060,280)],                                  # ziemeļaustrumos
    [(250,350),(320,350),(330,470),(260,480)],                                       # krūmi ziemeļrietumos
    [(-200,-200),(300,-200),(300,40),(160,60),(-200,120)],                           # mežs ziemeļrietumos (atiešanas virzienā, ārpus shēmas)
]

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
    lines = [MAIN, KULDIGA]+ROADS+TRACKS
    out = []
    for kind,px,py,name in SITES:
        x,y = m(px,py)
        angle = nearest_angle(x,y,lines)
        length,width = SIZES[kind]
        out.append({'x':x,'y':y,'garums':length,'platums':width,'lenkis':round(angle,3),'veids':kind,'nosaukums':name})
        if kind == 'seta':
            for extra,along,across,length,width,turn in [('kuts',6.0,24.0,15.0,7.0,math.pi/2),('klets',-17.0,9.0,7.0,5.0,math.pi/2),('skunis',21.0,7.0,12.0,7.5,0.35)]:
                bx = x+math.cos(angle)*along+math.cos(angle+math.pi/2)*across
                by = y+math.sin(angle)*along+math.sin(angle+math.pi/2)*across
                out.append({'x':round(bx,1),'y':round(by,1),'garums':length,'platums':width,'lenkis':round(angle+turn,3),'veids':extra,'nosaukums':''})
    return out

def ring(points):
    return {'arejais':[list(m(*p)) for p in points+[points[0]]]}

def water():
    cx,cy,rx,ry = POND
    pond = [(cx+rx*math.cos(a),cy+ry*math.sin(a)) for a in np.linspace(0,2*math.pi,16,endpoint=False)]
    return [dict(ring(pond),veids='dikis'),dict(ring(LAKE),veids='ezers')]

# LKS-92 (EPSG:3059) koordinātas shēmas izcelsmes punktam (56.9503 N, 22.3985 E) un vietējo asu vektori (pyproj).
def lks_axes():
    from pyproj import Transformer
    t = Transformer.from_crs(4326,3059,always_xy=True)
    o = t.transform(22.3985,56.9503)
    lat = math.radians(56.9503)
    de = 1.0/(111320*math.cos(lat)); dn = 1.0/110574
    e = t.transform(22.3985+100*de,56.9503); n = t.transform(22.3985,56.9503+100*dn)
    east = ((e[0]-o[0])/100,(e[1]-o[1])/100); north = ((n[0]-o[0])/100,(n[1]-o[1])/100)
    return o,east,north

def relief():
    origin,east,north = lks_axes()
    pts = np.loadtxt(DTM)
    es = np.unique(pts[:,0]); ns = np.unique(pts[:,1])
    grid = np.full((len(ns),len(es)),np.nan)
    grid[np.searchsorted(ns,pts[:,1]),np.searchsorted(es,pts[:,0])] = pts[:,2]
    assert not np.isnan(grid).any(), 'reljefa modeļa izgriezumā trūkst punktu'
    dtm = RegularGridInterpolator((ns,es),grid,method='cubic')
    step = 10
    gx = np.arange(-900,900+0.1,step); gy = np.arange(-860,880+0.1,step)
    X,Y = np.meshgrid(gx,gy)
    E = origin[0]+X*east[0]+Y*north[0]
    N = origin[1]+X*east[1]+Y*north[1]
    Z = dtm(np.stack([N.ravel(),E.ravel()],1)).reshape(len(gy),len(gx))
    notes = []
    for px,py,h in SPOTS:
        x,y = m(px,py)
        near = Z[(np.abs(Y-y)<=60)&(np.abs(X-x)<=60)].max()
        notes.append('kartes atzīme %.1f m pie (%d; %d): modelī augstākā vieta 60 m apkārtnē %.1f m' % (h,x,y,near))
    return {'avots':'LĢIA digitālais reljefa modelis, 20 m režģis (atvērtie dati, CC BY 4.0), https://www.lgia.gov.lv/lv/Digit%C4%81lais%20reljefa%20modelis ; izgriezums assets/history/plans/kabile_dtm20.txt, pārrēķināts vietējā 10 m režģī (kubiskā interpolācija). '+'; '.join(notes),
            'sakums':{'lat':56.9503,'lon':22.3985},'x0_m':int(gx[0]),'y0_m':int(gy[0]),'solis_m':step,'kolonnas':len(gx),'rindas':len(gy),
            'augstumi_m':[round(float(v),2) for v in Z.ravel()]}

def lines(items): return [{'punkti':[list(p) for p in line]} for line in items]

# --- Mūsdienu OpenStreetMap (© OpenStreetMap līdzstrādnieki, ODbL; https://api.openstreetmap.org/api/0.6/map, 2026-11-18) ---
# No OSM ņem tikai to, kas sakrīt ar 1945. g. karti: ēku kontūras tām ēkām, kuras kartē jau ir (līdz 30 m; sētās — visas
# ēkas 40 m ap kartes sētu), ceļu precīzo gaitu tiem ceļiem, kas iet 30 m robežās no kartes ceļa, un dīķa/ezera krastus.
# Tas, kas uzbūvēts vēlāk (padomju daudzdzīvokļu mājas, garāžas, siltumnīcas), netiek ņemts. Mūsdienu ēka tās pašas
# vecās ēkas vietā ir pieņēmums: ēka varēja būt pārbūvēta.
OSM = 'assets/history/plans/kabile_osm.json'
PLAQUE = ((22.3981136-22.3985)*111320*math.cos(math.radians(56.9503)),(56.9505562-56.9503)*110574) # „Vītoli” Google Maps vieta
LATER = {'apartments','garages','garage','greenhouse','transformer_tower','service','roof','ruins','shed'}

def obb(q):
    best = None
    for i in range(len(q)):
        a = q[i]; c = q[(i+1)%len(q)]
        ang = math.atan2(c[1]-a[1],c[0]-a[0])
        ca,sa = math.cos(-ang),math.sin(-ang)
        rx = [x*ca-y*sa for x,y in q]; ry = [x*sa+y*ca for x,y in q]
        L = max(rx)-min(rx); W = max(ry)-min(ry)
        if best is None or L*W<best[0]: best = (L*W,L,W,ang)
    _,L,W,ang = best
    if W>L: L,W,ang = W,L,ang+math.pi/2
    return L,W,ang

def osm_extract(path):
    """No OSM XML izgriezuma uz vienkāršu JSON (spēles metri no izcelsmes 56,9503; 22,3985)."""
    import xml.etree.ElementTree as ET
    root = ET.parse(path).getroot()
    nodes = {n.get('id'):(float(n.get('lat')),float(n.get('lon'))) for n in root.iter('node')}
    lat0,lon0 = 56.9503,22.3985
    def xy(ll): return (round((ll[1]-lon0)*111320*math.cos(math.radians(lat0)),1),round((ll[0]-lat0)*110574,1))
    ways = {}
    out = {'avots':'© OpenStreetMap līdzstrādnieki, ODbL 1.0 (https://www.openstreetmap.org/copyright); izgriezums 2026-11-18','ekas':[],'celi':[],'udens':[]}
    for w in root.iter('way'):
        tags = {t.get('k'):t.get('v') for t in w.iter('tag')}
        pts = [xy(nodes[n.get('ref')]) for n in w.iter('nd') if n.get('ref') in nodes]
        ways[w.get('id')] = pts
        if 'building' in tags and len(pts)>3:
            q = pts[:-1] if pts[0]==pts[-1] else pts
            cx = sum(p[0] for p in q)/len(q); cy = sum(p[1] for p in q)/len(q)
            L,W,ang = obb(q)
            out['ekas'].append({'x':round(cx,1),'y':round(cy,1),'garums':round(L,1),'platums':round(W,1),'lenkis':round(ang,3),'veids':tags['building'],'nosaukums':tags.get('name',tags.get('addr:housename','')),'stavi':tags.get('building:levels','')})
        elif tags.get('highway') in ('primary','secondary','tertiary','unclassified','residential','track'):
            out['celi'].append({'veids':tags['highway'],'nosaukums':tags.get('name',''),'punkti':[list(p) for p in pts]})
        elif tags.get('natural')=='water' and len(pts)>3:
            out['udens'].append({'nosaukums':tags.get('name',''),'arejais':[list(p) for p in pts]})
    for rel in root.iter('relation'):
        tags = {t.get('k'):t.get('v') for t in rel.iter('tag')}
        if tags.get('natural')!='water': continue
        chain = [ways[m.get('ref')] for m in rel.iter('member') if m.get('type')=='way' and m.get('role')=='outer' and m.get('ref') in ways]
        ring = list(chain[0]) if chain else []
        rest = chain[1:]
        while rest: # ārējo loku saliek no posmiem
            for k,seg in enumerate(rest):
                if seg[0]==ring[-1]: ring += seg[1:]; rest.pop(k); break
                if seg[-1]==ring[-1]: ring += seg[::-1][1:]; rest.pop(k); break
            else: break
        if len(ring)>3: out['udens'].append({'nosaukums':tags.get('name',''),'arejais':[list(p) for p in ring]})
    json.dump(out,open(OSM,'w'),ensure_ascii=False,separators=(',',':'))
    return out

def seg_dist(x,y,line):
    best = 1e9
    for (ax,ay),(bx,by) in zip(line,line[1:]):
        dx,dy = bx-ax,by-ay
        t = 0.0 if dx==dy==0 else max(0.0,min(1.0,((x-ax)*dx+(y-ay)*dy)/(dx*dx+dy*dy)))
        best = min(best,math.hypot(x-ax-t*dx,y-ay-t*dy))
    return best

def dense(line,step=8.0):
    out = [line[0]]
    for a,b in zip(line,line[1:]):
        n = max(1,int(math.hypot(b[0]-a[0],b[1]-a[1])/step))
        for k in range(1,n+1): out.append((a[0]+(b[0]-a[0])*k/n,a[1]+(b[1]-a[1])*k/n))
    return out

def matched_roads(osm, old_lines):
    """OSM ceļi, kas lielākoties (≥60 % punktu) iet 30 m robežās no 1945. g. kartes ceļa; un kartes ceļu atlikums bez tiem."""
    kinds = {'primary':'main','secondary':'main','tertiary':'road','unclassified':'road','residential':'road','track':'track'}
    kept = {'main':[],'road':[],'track':[]}
    for road in osm['celi']:
        pts = dense([tuple(p) for p in road['punkti']])
        near = sum(1 for x,y in pts if min(seg_dist(x,y,l) for l in old_lines)<30.0)
        if near>=0.6*len(pts): kept[kinds[road['veids']]].append([tuple(p) for p in road['punkti']])
    all_kept = [l for v in kept.values() for l in v]
    def remainder(line):
        pieces,cur = [],[]
        for p in dense(line,10.0):
            if all_kept and min(seg_dist(p[0],p[1],l) for l in all_kept)<30.0:
                if len(cur)>1: pieces.append(cur)
                cur = []
            else: cur.append((round(p[0],1),round(p[1],1)))
        if len(cur)>1: pieces.append(cur)
        return pieces
    return kept,remainder

# Izskats pēc Google Street View (2025) un Zudusī Latvija 1930. gadu foto (muiža). (x, y — OSM kontūras centrs, m):
# stāvi, jumts (gable/hip), jumta krāsa, sienu krāsa, jumta logi. Mūsdienu jumta segums var būt vēlāks — ņemts, kas redzams.
STYLES = [
    ((38.8,8.6),{'stavi':1,'jumts':'gable','jumta_krasa':'#5e5c58','apdare':'#c8b99a'}),            # „Vidiņi”: augsts cokols, veranda
    ((8.1,22.7),{'stavi':1,'jumts':'gable','jumta_krasa':'#5f5f5c','apdare':'#dcdcd4','jumta_logi':2}),  # „Dārzi”: balts, divi zelmiņu logi
    ((-19.6,50.6),{'stavi':1,'jumts':'gable','jumta_krasa':'#8e3b2c','apdare':'#d6c79a'}),
    ((-52.0,38.6),{'stavi':1,'jumts':'gable','jumta_krasa':'#9a4030','apdare':'#d2c8b0'}),           # gara apmesta ēka (36 m)
    ((17.5,102.5),{'stavi':1,'jumts':'gable','jumta_krasa':'#5c5b57','apdare':'#d8d6cc','jumta_logi':2}),  # „Pienotava”
    ((71.8,274.5),{'stavi':1,'jumts':'gable','jumta_krasa':'#5c5b57','apdare':'#d7d3c3','jumta_logi':1}),
    ((114.3,341.3),{'stavi':1,'jumts':'gable','jumta_krasa':'#6b655c','apdare':'#7b7468'}),          # pelēks koka šķūnis
    ((-173.7,305.5),{'stavi':1,'jumts':'gable','jumta_krasa':'#5c5b57','apdare':'#7d2e22'}),         # sarkani krāsota koka māja
    ((348.5,-459.0),{'stavi':1,'jumts':'gable','jumta_krasa':'#5c5b57','apdare':'#a9a69c'}),
    ((127.9,-15.2),{'stavi':2,'jumts':'hip','jumta_krasa':'#4a4440','apdare':'#e2ddd0','jumta_logi':5}),  # muiža (1930. g. foto)
]
# Mūsdienu ēkas kartes ēku vietā, kas pēc izskata celtas vēlāk — to vietā paliek kartes zīme (vecā ēka nav zināma).
DROP = [((-133.5,-27.4),'„Sakari” — divstāvu ēka ar lēzenu jumtu, pēc izskata pēckara'),
        ((-12.5,-148.0),'„Dzelmes” — silikātķieģeļu ēka, pēc izskata pēckara')]
# Muižas apbūves ansamblis (17.–19. gs.; Zudusī Latvija: klēts, stallis, pārvaldnieka, virtuves, dzīvojamā māja) — visas
# OSM ēkas 130 m ap muižu, kas nav vēlāka tipa, ir no tā laika.
MANOR_REACH = 130.0

def style_for(e):
    for (sx,sy),st in STYLES:
        if math.hypot(e['x']-sx,e['y']-sy)<6.0: return dict(st)
    return {}

def dropped(e):
    return any(math.hypot(e['x']-dx,e['y']-dy)<6.0 for (dx,dy),why in DROP)

def rect_dist(e,x,y):
    """Attālums no punkta līdz ēkas kontūras taisnstūrim (0 — iekšā); lielai ēkai kartes zīme var būt tālu no centra."""
    c,sn = math.cos(-e['lenkis']),math.sin(-e['lenkis'])
    lx = (x-e['x'])*c-(y-e['y'])*sn; ly = (x-e['x'])*sn+(y-e['y'])*c
    return math.hypot(max(abs(lx)-e['garums']*0.5,0.0),max(abs(ly)-e['platums']*0.5,0.0))

def buildings_osm(osm):
    """1945. g. ēkas: kartes apzīmējuma vietā mūsdienu kontūra, ja tāda ir; sētās — visas sētas ēkas."""
    pool = [e for e in osm['ekas'] if e['veids'] not in LATER and e['garums']>=4.0]
    used = set()
    out = []
    lines = [MAIN, KULDIGA]+ROADS+TRACKS
    # Izpildkomitejas ēka: tajā ir piemiņas plāksne par 24.12.1945. (Google Street View, 2025. g. augusts; veikals „Vītoli”,
    # 56,9505562 N, 22,3981136 E). OSM kontūra „Graviņas”, 21,2 × 12,3 m.
    i = min(range(len(pool)),key=lambda k: rect_dist(pool[k],*PLAQUE))
    e = pool[i]; used.add(i)
    out.append({'x':e['x'],'y':e['y'],'garums':e['garums'],'platums':e['platums'],'lenkis':e['lenkis'],'veids':'pagastmaja','nosaukums':'izpildkomiteja','avots':'osm, piemiņas plāksne'})
    for kind,px,py,name in SITES:
        x,y = m(px,py)
        near = sorted((rect_dist(e,x,y),i) for i,e in enumerate(pool) if i not in used)
        if kind=='pagastmaja': kind = 'eka' # kartes mērķa zīme bija pieņēmums; īstā ēka — PLAQUE (sk. augstāk)
        if kind=='seta':
            yard = [i for d,i in near if d<40.0]
            if yard:
                yard.sort(key=lambda i: -pool[i]['garums']*pool[i]['platums'])
                for k,i in enumerate(yard):
                    e = pool[i]; used.add(i)
                    sub = 'seta' if k==0 else ('kuts' if e['garums']>=13 else 'skunis' if e['garums']>=9 else 'klets')
                    out.append(dict({'x':e['x'],'y':e['y'],'garums':e['garums'],'platums':e['platums'],'lenkis':e['lenkis'],'veids':sub,'nosaukums':name if k==0 else '','avots':'osm'},**style_for(e)))
                continue
        if near and near[0][0]<30.0 and not dropped(pool[near[0][1]]):
            d,i = near[0]; e = pool[i]; used.add(i)
            sub = 'muiza' if e['veids']=='manor' else kind
            out.append(dict({'x':e['x'],'y':e['y'],'garums':e['garums'],'platums':e['platums'],'lenkis':e['lenkis'],'veids':sub,'nosaukums':e['nosaukums'] if sub=='muiza' else name,'avots':'osm'},**style_for(e)))
            continue
        # Mūsdienās ēkas vietā nekā nav (vai tā ir vēlāka) — paliek kartes apzīmējums.
        angle = nearest_angle(x,y,lines)
        length,width = SIZES[kind]
        out.append({'x':x,'y':y,'garums':length,'platums':width,'lenkis':round(angle,3),'veids':kind,'nosaukums':name,'avots':'karte'})
        if kind == 'seta':
            for extra,along,across,length,width,turn in [('kuts',6.0,24.0,15.0,7.0,math.pi/2),('klets',-17.0,9.0,7.0,5.0,math.pi/2),('skunis',21.0,7.0,12.0,7.5,0.35)]:
                bx = x+math.cos(angle)*along+math.cos(angle+math.pi/2)*across
                by = y+math.sin(angle)*along+math.sin(angle+math.pi/2)*across
                out.append({'x':round(bx,1),'y':round(by,1),'garums':length,'platums':width,'lenkis':round(angle+turn,3),'veids':extra,'nosaukums':'','avots':'karte'})
    manor = next((o for o in out if o['veids']=='muiza'),None)
    if manor:
        for i,e in enumerate(pool):
            if i in used or e['garums']<6.0 or dropped(e): continue
            if math.hypot(e['x']-manor['x'],e['y']-manor['y'])<MANOR_REACH:
                used.add(i)
                out.append(dict({'x':e['x'],'y':e['y'],'garums':e['garums'],'platums':e['platums'],'lenkis':e['lenkis'],'veids':'muizas_eka','nosaukums':e['nosaukums'],'avots':'osm, muižas ansamblis'},**style_for(e)))
    return out

def main():
    import os, sys
    plan = json.load(open(PLAN))
    osm = osm_extract(sys.argv[1]) if len(sys.argv)>1 else json.load(open(OSM))
    kept,remainder = matched_roads(osm,[MAIN,KULDIGA]+ROADS+TRACKS)
    old_main = [p for l in [MAIN,KULDIGA] for p in remainder(l)]
    old_road = [p for l in ROADS for p in remainder(l)]
    old_track = [p for l in TRACKS for p in remainder(l)]
    lake = next((w['arejais'] for w in osm['udens'] if w['nosaukums']=='Desa'),None)
    pond = next((w['arejais'] for w in osm['udens'] if w['nosaukums']=='Moderes dīķis'),None)
    waters = [{'arejais':pond,'veids':'dikis'} if pond else water()[0],{'arejais':lake,'veids':'ezers'} if lake else water()[1]]
    plan['shemas'][0]['apvidus_vesturiskais'] = {
        'avots':'PSRS Ģenerālštāba karte 1:25 000 (shēmas pamatne): ēkas, ceļi, dīķis, ezers, strauti, nosaukumi un meža robežas nolasīti ar roku. Kļūda ap 10–20 m; ēku virziens un izmēri kartē nav nolasāmi (pieņemti gar tuvāko ceļu). Pagastmājas ēka — pieņēmums.',
        'main':lines(kept['main']+old_main),'road':lines(kept['road']+old_road),'track':lines(kept['track']+old_track),'river':lines([STREAM,STREAM_OUT]),'ditch':[],
        'water':waters,'forest':[ring(f) for f in FORESTS],'ekas':buildings_osm(osm),
        'osm':'Ēku kontūras, ceļu gaita, dīķa un ezera krasti — no OpenStreetMap (© OpenStreetMap līdzstrādnieki, ODbL), tikai tur, kur sakrīt ar 1945. g. karti (tests/kabile_vesture.py buildings_osm(), matched_roads()).',
        'vietas':[{'nosaukums':n,'x_m':m(px,py)[0],'y_m':m(px,py)[1]} for n,px,py in NAMES],
        'augstuma_atzimes':[{'x_m':m(px,py)[0],'y_m':m(px,py)[1],'augstums_m':h} for px,py,h in SPOTS],
    }
    json.dump(plan,open(PLAN,'w'),ensure_ascii=False,separators=(',',':'))
    json.dump(relief(),open(RELIEF,'w'),ensure_ascii=False,separators=(',',':'))
    layer = plan['shemas'][0]['apvidus_vesturiskais']
    from collections import Counter
    print('ēkas',len(layer['ekas']),Counter(e['avots'] for e in layer['ekas']),Counter(e['veids'] for e in layer['ekas']))
    print('pagastmāja',[e for e in layer['ekas'] if e['veids']=='pagastmaja'])
    print('ceļi OSM',{k:len(v) for k,v in kept.items()},'kartes atlikums',len(old_main),len(old_road),len(old_track),'ūdeņi',[len(w['arejais']) for w in waters])
    print(json.load(open(RELIEF))['avots'][-300:])

if __name__ == '__main__': main()

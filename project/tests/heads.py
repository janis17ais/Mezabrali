# Sejas formas no MakeHuman (CC0): pamattīkls base.obj un sejas „target” faili (deguns, zods, vaigi, galvas forma ...).
# Spēles galvas tīkls ir cits (smalkāks), tāpēc pārbīdes pārnes telpiski: MakeHuman galvu savieto ar spēles galvu pēc acīm,
# katrai spēles virsotnei ņem četru tuvāko MakeHuman virsotņu pārbīdes vidējo. Rezultāts: assets/models/heads/<vārds>.f32
# (pārbīde metros katrai galvas daļu virsotnei, daļu secība kā wardrobe.gd HEAD_PARTS) un heads.json (virsotņu skaits, cepures labojums).
# Avots: https://github.com/makehumancommunity/makehuman (makehuman/data/3dobjs/base.obj, makehuman/data/targets/), licence CC0.
# Lietošana: python3 tests/heads.py <makehuman/data> <mape ar spēles galvas virsotnēm (.f32, parts.json)> <project/assets/models/heads> [cekists]
# Ar „cekists”: čekista modeļa galvas virsotnes un mērķa mape project/assets/models/heads/cekists.
import sys, json, os
import numpy as np
from scipy.spatial import cKDTree

PARTS = ["FaceMesh","Eyeball13_l","Eyeball13_r","Iris13_l","Iris13_r","Pupil13_l","Pupil13_r","helper-lower-teeth","helper-upper-teeth"]
RIGID = {"Eyeball13_l":"helper-l-eye","Iris13_l":"helper-l-eye","Pupil13_l":"helper-l-eye","Eyeball13_r":"helper-r-eye","Iris13_r":"helper-r-eye","Pupil13_r":"helper-r-eye",
         "helper-lower-teeth":"helper-lower-teeth","helper-upper-teeth":"helper-upper-teeth"}
def pair(name, weight):  # kreisā un labā puse kopā
    return {"l-"+name: weight, "r-"+name: weight}
LOOKS = {
 "maurins": {"head/head-square":0.8,"chin/chin-width-incr":0.6,"nose/nose-hump-incr":0.8,"nose/nose-scale-vert-incr":0.4,**{"cheek/"+k:v for k,v in pair("cheek-bones-incr",0.5).items()}},
 "dzerve":  {"head/head-scale-vert-incr":0.6,"head/head-scale-horiz-decr":0.6,"nose/nose-scale-depth-incr":0.7,"nose/nose-point-down":0.6,"chin/chin-height-incr":0.7,**{"cheek/"+k:v for k,v in pair("cheek-volume-decr",0.7).items()}},
 "gulbis":  {"head/head-round":0.8,"head/head-fat-incr":0.6,"nose/nose-width2-incr":0.7,"nose/nose-flaring-incr":0.5,"chin/chin-width-incr":0.6,"neck/neck-scale-horiz-incr":0.5,**{"cheek/"+k:v for k,v in pair("cheek-volume-incr",0.7).items()}},
 "lidaka":  {"head/head-diamond":0.5,"nose/nose-curve-concave":0.5},
 "asaris":  {"head/head-triangular":0.7,"nose/nose-scale-vert-decr":0.6,"nose/nose-point-up":0.7,"chin/chin-triangle":0.7,"mouth/mouth-scale-horiz-decr":0.4,**{"ears/"+k:v for k,v in pair("ear-wing-incr",0.7).items()}},
 "rubenis": {"head/head-rectangular":0.8,"head/head-age-incr":0.6,"nose/nose-volume-incr":0.8,"nose/nose-width3-incr":0.6,"chin/chin-jaw-drop-incr":0.6,"mouth/mouth-angles-down":0.6,**{"cheek/"+k:v for k,v in pair("cheek-volume-incr",0.4).items()}},
 "mednis":  {"head/head-invertedtriangular":0.7,"chin/chin-prominent-incr":0.8,"nose/nose-greek-incr":0.8,"forehead/forehead-scale-vert-incr":0.5,**{"cheek/"+k:v for k,v in pair("cheek-bones-incr",0.7).items()}},
 "irbe":    {"head/head-oval":0.8,"nose/nose-scale-horiz-decr":0.6,"nose/nose-hump-incr":0.4,"chin/chin-cleft-incr":0.7,"chin/chin-bones-decr":0.5,"mouth/mouth-scale-horiz-incr":0.5},
 "ciems1":  {"head/head-round":0.7,"head/head-age-incr":0.8,"nose/nose-scale-depth-decr":0.6,**{"cheek/"+k:v for k,v in pair("cheek-volume-incr",0.8).items()}},
 "ciems2":  {"head/head-square":0.6,"nose/nose-hump-incr":0.9,"nose/nose-scale-vert-incr":0.6,"chin/chin-height-decr":0.5},
 "ciems3":  {"head/head-triangular":0.6,"chin/chin-height-incr":0.8,"nose/nose-point-width-incr":0.6,**{"cheek/"+k:v for k,v in pair("cheek-volume-decr",0.8).items()}},
}

# Čekistu sejas (cits galvas tīkls nekā partizāniem, tāpēc sava datu mape assets/models/heads/cekists): tikai sejas vaibsti,
# galvaskausa platums un augstums gandrīz nemainās, lai formas cepure paliktu vietā.
LOOKS_CEKISTS = {
 "c1": {"nose/nose-hump-incr":0.8,"chin/chin-width-incr":0.7,**{"cheek/"+k:v for k,v in pair("cheek-bones-incr",0.6).items()}},
 "c2": {"nose/nose-scale-vert-decr":0.6,"nose/nose-point-up":0.6,"chin/chin-height-decr":0.5,**{"cheek/"+k:v for k,v in pair("cheek-volume-incr",0.7).items()}},
 "c3": {"nose/nose-width2-incr":1.0,"nose/nose-flaring-incr":0.9,"chin/chin-jaw-drop-incr":1.0,"mouth/mouth-scale-horiz-incr":0.8,"chin/chin-width-incr":0.6},
 "c4": {"nose/nose-scale-depth-incr":0.7,"nose/nose-point-down":0.5,"chin/chin-height-incr":0.6,**{"cheek/"+k:v for k,v in pair("cheek-volume-decr",0.7).items()}},
 "c5": {"nose/nose-greek-incr":0.8,"chin/chin-prominent-incr":0.7,"mouth/mouth-angles-down":0.5},
 "c6": {"nose/nose-volume-incr":0.7,"chin/chin-cleft-incr":0.7,"head/head-age-incr":0.5,**{"ears/"+k:v for k,v in pair("ear-wing-incr",0.6).items()}},
}

def read_base(path):
    verts=[]; groups={}; current=None
    for line in open(path):
        if line.startswith("v "): verts.append([float(x) for x in line.split()[1:4]])
        elif line.startswith("g "): current=line.split()[1]; groups.setdefault(current,set())
        elif line.startswith("f ") and current: groups[current].update(int(t.split("/")[0])-1 for t in line.split()[1:])
    return np.array(verts), {k:np.array(sorted(v)) for k,v in groups.items()}

def read_target(path, count):
    out=np.zeros((count,3))
    for line in open(path):
        if line.startswith("#") or not line.strip(): continue
        t=line.split(); out[int(t[0])]=[float(t[1]),float(t[2]),float(t[3])]
    return out

def main(data, game, dest, which="partizans"):
    looks = LOOKS_CEKISTS if which=="cekists" else LOOKS
    base, groups = read_base(os.path.join(data,"3dobjs","base.obj"))
    parts = json.load(open(os.path.join(game,"parts.json")))
    pts = {p: np.fromfile(os.path.join(game,p+".f32"),dtype=np.float32).reshape(-1,3).astype(np.float64) for p in PARTS}
    # Savietošana pēc acīm: mērogs = attālums starp acu centriem, pārbīde = punkts starp acīm.
    mh_l = base[groups["helper-l-eye"]].mean(axis=0); mh_r = base[groups["helper-r-eye"]].mean(axis=0)
    g_l = (pts["Eyeball13_l"].min(axis=0)+pts["Eyeball13_l"].max(axis=0))/2; g_r = (pts["Eyeball13_r"].min(axis=0)+pts["Eyeball13_r"].max(axis=0))/2
    scale = np.linalg.norm(g_l-g_r)/np.linalg.norm(mh_l-mh_r)
    mh_mid = (mh_l+mh_r)/2; g_mid = (g_l+g_r)/2
    to_game = lambda p: (p-mh_mid)*scale+g_mid
    body = groups["body"]
    head = body[to_game(base[body])[:,1] > g_mid[1]-0.26]  # galva un kakls
    tree = cKDTree(to_game(base[head]))
    dist, near = tree.query(pts["FaceMesh"], k=4)
    weight = 1.0/np.maximum(dist,1e-5)**2; weight /= weight.sum(axis=1,keepdims=True)
    print("savietošana: mērogs %.4f, vidējais attālums līdz MakeHuman galvai %.1f mm (90%%: %.1f mm)" % (scale, np.median(dist[:,0])*1000, np.percentile(dist[:,0],90)*1000))
    # Kakla apakša paliek vietā, lai sakristu ar apkakli.
    v = (pts["FaceMesh"][:,1]-g_mid[1])/np.linalg.norm(g_l-g_r)
    t = np.clip((v+3.0)/0.8,0,1); fade = (t*t*(3-2*t))[:,None]
    top = head[np.argsort(base[head][:,1])[-40:]]                      # galvvidus
    os.makedirs(dest,exist_ok=True)
    meta = {"parts":{p:int(len(pts[p])) for p in PARTS},"avots":"MakeHuman (CC0), https://github.com/makehumancommunity/makehuman","looks":{}}
    for name, recipe in looks.items():
        shift = np.zeros_like(base)
        for target, amount in recipe.items(): shift += amount*read_target(os.path.join(data,"targets",target+".target"),len(base))
        shift *= scale
        chunks=[]
        for p in PARTS:
            if p in RIGID: off = np.repeat(shift[groups[RIGID[p]]].mean(axis=0)[None,:],len(pts[p]),axis=0)
            else: off = (shift[head][near]*weight[:,:,None]).sum(axis=1)*fade
            chunks.append(off)
        np.concatenate(chunks).astype(np.float32).tofile(os.path.join(dest,name+".f32"))
        face = chunks[0]
        wide = pts["FaceMesh"][:,0]+face[:,0]
        meta["looks"][name] = {"crown":round(float(shift[top][:,1].mean()),4),"width":round(float((wide.max()-wide.min())/(pts["FaceMesh"][:,0].max()-pts["FaceMesh"][:,0].min())),4),
                               "max_mm":round(float(np.linalg.norm(face,axis=1).max()*1000),1),"recipe":recipe}
        print("%-8s lielākā pārbīde %.1f mm, galvvidus %+.1f mm, platums ×%.3f" % (name, meta["looks"][name]["max_mm"], meta["looks"][name]["crown"]*1000, meta["looks"][name]["width"]))
    json.dump(meta,open(os.path.join(dest,"heads.json"),"w"),ensure_ascii=False,indent=1)

if __name__=="__main__": main(*sys.argv[1:5])

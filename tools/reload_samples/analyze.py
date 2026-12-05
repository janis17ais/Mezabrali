import json, math, sys
def d(a,b): return math.dist(a[:3],b[:3])
def phases(series, thr):
    out=[];on=None
    for t,v in series:
        if v>thr and on is None: on=t
        if v<=thr and on is not None: out.append((on,t)); on=None
    if on is not None: out.append((on,series[-1][0]))
    return out
spec={'akm':('mag1|Reload','L_Hand','R_Hand','mag1','bolt','weapon'),
 'fn':('Armature|FN_ReloadFull','Hand_L','Hand_R','Mag','Slide','Main'),
 'rifle':('CINEMA_4D_Main','L_wrist','R_wrist','N:mag','N:bolt','N:base'),
 'sniper':('CINEMA_4D_Main','L_wrist','R_wrist','N:mag','N:bolt','N:base'),
 'heavy':('CINEMA_4D_Main','L_wrist','R_wrist','N:mag','N:bolt','N:base')}
for name,(anim,lh,rh,mag,bolt,base) in spec.items():
    data=json.load(open(f'/home/claude/dl/anim_tools/{name}.json'))
    info=list(data.values())[0]
    a=info['anims'].get(anim) or list(info['anims'].values())[0]
    S=a['samples']; L=a['length']
    keys=S[0].keys()
    def get(f,k):
        return f.get(k)
    base_k = base if base in keys else None
    def rel(f,k):
        p=f.get(k)
        if p is None: return None
        if base_k and f.get(base_k): b=f[base_k]; return [p[i]-b[i] for i in range(3)]
        return p
    s0=S[0]
    scale=1.0
    # scale: hand separation at start (to express in "arm lengths" independent units)
    sep=d(s0[lh],s0[rh]) if lh in s0 and rh in s0 else 1
    res={}
    for label,k in (('L',lh),('R',rh),('mag',mag),('bolt',bolt)):
        if k not in keys: res[label]='-'; continue
        r0=rel(s0,k)
        ser=[(f['t'],d(rel(f,k),r0)/sep) for f in S]
        mx=max(v for _,v in ser)
        thr=0.08 if label=='bolt' else 0.15
        res[label]=(round(mx,2),[(round(x/L,2),round(y/L,2)) for x,y in phases(ser,thr*max(mx,0.01) if label=='bolt' else thr)])
    print(name,anim,'len %.2fs'%L,'handsep %.3f'%sep)
    for k,v in res.items(): print('   ',k,v)

import json, math, sys
name, anim, keys, base = sys.argv[1], sys.argv[2], sys.argv[3].split(','), sys.argv[4]
data=json.load(open(f'/home/claude/dl/anim_tools/{name}.json'))
info=list(data.values())[0]
a=info['anims'][anim]; S=a['samples']
def rel(f,k):
    p=f[k]; b=f.get(base) if base!='-' else None
    return [p[i]-(b[i] if b else 0) for i in range(3)]
s0=S[0]
step=int(sys.argv[5]) if len(sys.argv)>5 else 2
print('t   '+'  '.join('%8s'%k[-8:] for k in keys))
for f in S[::step]:
    print('%5.2f '%f['t']+'  '.join('%8.3f'%math.dist(rel(f,k),rel(s0,k)) for k in keys))

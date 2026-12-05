# Galva no nekustīgas cilvēka figūras (skenējums bez skeleta) spēles ķermenim: figūru pagriež ar seju uz priekšu (yaw, grādi),
# mērogo līdz 1,80 m augumam, nogriež zem kakla, galvu novieto spēles galvas vietā (galvvidus, viduslīnija, deguna gals),
# vienkāršo un tekstūru apgriež līdz galvas UV laukumam (ne lielāku par 1024 px).
# Lietošana: python3 scan_head.py <figūra.glb> <mērķis.glb> <partizans|cekists> <yaw> [trijstūri]
import bpy, sys, math, bmesh
import numpy as np
from mathutils import Vector
from PIL import Image
src, out, cast = sys.argv[1], sys.argv[2], sys.argv[3]
auto = sys.argv[4]=='auto' # auto — sejas virzienu atrod pats (deguns un zods izvirzīti uz priekšu)
yaw = 0.0 if auto else math.radians(float(sys.argv[4]))
target = int(sys.argv[5]) if len(sys.argv)>5 else 4000
GAME = {"partizans":{"top":1.975,"nose":0.118,"mid":-0.001,"cut":1.660,"eye":1.860,"neck_z":-0.012},
        "cekists":{"top":1.655,"nose":0.050,"mid":-0.0045,"cut":1.375,"eye":1.549,"neck_z":-0.063}}[cast]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
objs = [o for o in bpy.data.objects if o.type=='MESH']
bpy.ops.object.select_all(action='DESELECT')
for o in objs: o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
if len(objs)>1: bpy.ops.object.join()
o = bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bm = bmesh.new(); bm.from_mesh(o.data)
zs = [v.co.z for v in bm.verts]
low, high = min(zs), max(zs)
scale = 1.80/(high-low)
# Pagrieziena precizēšana: deguna gals ir tālākais punkts no galvas ass deguna augstumā (meklē ±50° ap doto leņķi).
pts = [(Vector((v.co.x, v.co.z-low, -v.co.y))*scale) for v in bm.verts if (v.co.z-low)*scale>1.80-0.30]
hi_y = max(p.y for p in pts)
skull0 = [p for p in pts if p.y>hi_y-0.13]
cx = sum(p.x for p in skull0)/len(skull0); cz = sum(p.z for p in skull0)/len(skull0)
if auto:
    bins = {}
    for p in pts:
        band = 0 if hi_y-0.165<p.y<hi_y-0.105 else 1 if hi_y-0.235<p.y<hi_y-0.195 else -1
        if band<0: continue
        key = int(round(math.degrees(math.atan2(p.x-cx,p.z-cz))/10.0))%36
        slot = bins.setdefault(key,[0.0,0.0])
        slot[band] = max(slot[band],math.hypot(p.x-cx,p.z-cz))
    face = max(bins,key=lambda k: bins[k][0]+bins[k][1]+0.5*(bins.get((k+1)%36,[0,0])[1]+bins.get((k-1)%36,[0,0])[1]))
    yaw = -math.radians(face*10.0)
    print("SCAN auto face at",face*10,"deg")
best = None
for p in pts:
    if not (hi_y-0.165<p.y<hi_y-0.105): continue
    ang = math.atan2(p.x-cx,p.z-cz) # leņķis no +z uz +x
    turned = (ang+yaw+math.pi)%(2*math.pi)-math.pi # kur šis punkts nonāktu pēc dotā pagrieziena
    if abs(turned)>math.radians(50): continue
    r = math.hypot(p.x-cx,p.z-cz)
    if best is None or r>best[0]: best = (r,ang)
if best is not None:
    print("SCAN yaw hint",round(math.degrees(yaw),1),"refined",round(math.degrees(-best[1]),1),"radius",round(best[0],3))
    yaw = -best[1]
c, s = math.cos(yaw), math.sin(yaw)
for v in bm.verts: # spēles asis: x pa labi, y augšup, z uz priekšu (Blender: x, z, -y)
    g = Vector((v.co.x, v.co.z-low, -v.co.y))*scale
    v.co = Vector((g.x*c+g.z*s, g.y, -g.x*s+g.z*c))
top = max(v.co.y for v in bm.verts)
bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.y<top-0.34],context='VERTS')
skull = [v.co for v in bm.verts if v.co.y>top-0.16]
mid = sum((p.x for p in skull))/len(skull)
back = min(p.z for p in skull); front_skull = max(p.z for p in skull)
nose = max(v.co.z for v in bm.verts if top-0.17<v.co.y<top-0.09 and abs(v.co.x-mid)<0.03)
shift = Vector((GAME["mid"]-mid, GAME["top"]-top, GAME["nose"]-nose))
chin = GAME["eye"]-0.135
for v in bm.verts: v.co += shift
axis_z = (back+front_skull)/2+shift.z-0.02
bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.y<GAME["cut"] or (v.co.y<chin and (Vector((v.co.x-GAME["mid"],v.co.z-axis_z))).length>0.066+max(0.0,v.co.y-(chin-0.03))*1.2)],context='VERTS')
# atpakaļ Blender asīs, lai GLB (Y augšup) koordinātas būtu spēles koordinātas
for v in bm.verts: v.co = Vector((v.co.x,-v.co.z,v.co.y))
bm.to_mesh(o.data); bm.free()
n = len(o.data.polygons)
if n>target:
    md = o.modifiers.new('d','DECIMATE'); md.ratio = target/n; bpy.ops.object.modifier_apply(modifier='d')
# Tekstūra: figūras atlants paliek (galvas trijstūri tajā ir izkaisīti), samazināts līdz 1024 px; spēlē — 512 px (import_tree.gd).
mat = o.material_slots[0].material
nt = mat.node_tree
texs = [nd for nd in nt.nodes if nd.type=='TEX_IMAGE' and nd.image is not None]
tex = next((nd for nd in texs if nd.outputs['Color'].links and any(l.to_socket.name=='Base Color' for l in nd.outputs['Color'].links)),texs[0])
img = tex.image
w,h = img.size
px = (np.array(img.pixels[:],dtype=np.float32).reshape(h,w,4)[::-1,:,:3]*255).clip(0,255).astype(np.uint8)
small = Image.fromarray(px).resize((1024,1024),Image.LANCZOS)
small.save(out.replace('.glb','.png'))
nt.nodes.clear()
b = nt.nodes.new('ShaderNodeBsdfPrincipled'); t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(out.replace('.glb','.png')); u = nt.nodes.new('ShaderNodeOutputMaterial')
nt.links.new(t.outputs['Color'],b.inputs['Base Color']); nt.links.new(b.outputs['BSDF'],u.inputs['Surface'])
b.inputs['Roughness'].default_value = 1.0
o.data.calc_loop_triangles()
print("SCAN",src.split('/')[-1],"tris",len(o.data.loop_triangles),"nose-back",round(nose-back,3))
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=out,use_selection=True,export_format='GLB',export_apply=True,export_yup=True)

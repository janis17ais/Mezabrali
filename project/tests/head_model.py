# Atsūtītas galvas (GLB) pielāgošana spēles ķermenim: galvu pagriež, mērogo un novieto spēles galvas miera telpā pēc acīm
# (acu viduspunkts un attālums starp acīm sakrīt ar spēles modeļa acīm), nogriež zem kakla, vienkāršo un saglabā GLB.
# Lietošana: python3 head_model.py <avots.glb> <mērķis.glb> <partizans|cekists> <trijstūri> [eyes=<vārda daļa>,...] [drop=<materiāls>,...] [cut=<augstums m>] [sep=<koef.>]
import bpy, sys, math
from mathutils import Vector
src, out, cast, target = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
opts = dict(a.split('=',1) for a in sys.argv[5:])
GAME = {"partizans":{"mid":Vector((-0.001,1.860,0.073)),"sep":0.064,"cut":1.660},"cekists":{"mid":Vector((-0.0045,1.549,0.022)),"sep":0.059,"cut":1.375}}[cast]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
objs = [o for o in bpy.data.objects if o.type=='MESH']
bpy.ops.object.select_all(action='DESELECT')
for o in objs: o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
def mat(o): return o.material_slots[0].material.name if o.material_slots and o.material_slots[0].material else ''
for o in list(objs):
    if any(d and d in mat(o) for d in opts.get('drop','').split(',')) or any(d and d in o.name for d in opts.get('dropname','').split(',')):
        bpy.data.objects.remove(o); objs.remove(o)
eyes = [o for o in objs if any(k and (k in o.name or k in mat(o)) for k in opts.get('eyes','').split(','))]
main = max([o for o in objs if o not in eyes], key=lambda o: len(o.data.vertices))
pts = [v.co.copy() for o in eyes for v in o.data.vertices]
centre = sum((v.co for v in main.data.vertices),Vector())/len(main.data.vertices)
mid = sum(pts,Vector())/len(pts)
up = Vector((0,0,1))
fwd = (mid-centre); fwd.z = 0; fwd.normalize()
left = up.cross(fwd)
side = [p for p in pts if (p-mid).dot(left)>0]; other = [p for p in pts if (p-mid).dot(left)<=0]
sep = (sum(side,Vector())/len(side)-sum(other,Vector())/len(other)).length if side and other else 0.0
scale = GAME["sep"]/sep*float(opts.get('sep','1.0'))
print("HEAD eyes",len(eyes),"mid",[round(x,3) for x in mid],"sep",round(sep,4),"fwd",[round(x,2) for x in fwd],"scale",round(scale,4))
cut = float(opts.get('cut',GAME["cut"]))
import bmesh
for o in objs:
    bm = bmesh.new(); bm.from_mesh(o.data)
    for v in bm.verts:
        q = v.co-mid
        g = Vector((q.dot(left),q.dot(up),q.dot(fwd)))*scale+GAME["mid"]
        v.co = Vector((g.x,-g.z,g.y)) # Blender telpā tā, lai GLB (Y augšup) koordinātas būtu spēles koordinātas
    # Zem zoda atstāj tikai kaklu: plecu un krūšu daļu nogriež (viss, kas tālāk par NECK no kakla ass).
    chin = GAME["mid"].y-0.135
    axis = Vector((GAME["mid"].x,GAME["mid"].z-0.085))
    radius = float(opts.get('neck','0.066'))
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z<cut or (v.co.z<chin and (Vector((v.co.x,-v.co.y))-axis).length>radius+max(0.0,v.co.z-(chin-0.03))*1.2)],context='VERTS')
    bm.to_mesh(o.data); bm.free()
keep = [o for o in objs if len(o.data.polygons)>0]
total = sum(len(o.data.polygons) for o in keep)
for o in keep:
    share = max(60,int(target*len(o.data.polygons)/total))
    if len(o.data.polygons)>share:
        bpy.context.view_layer.objects.active = o
        md = o.modifiers.new('d','DECIMATE'); md.ratio = share/len(o.data.polygons); bpy.ops.object.modifier_apply(modifier='d')
bpy.ops.object.select_all(action='DESELECT')
for o in keep: o.select_set(True)
lo = min((o.matrix_world@v.co).z for o in keep for v in o.data.vertices); hi = max((o.matrix_world@v.co).z for o in keep for v in o.data.vertices)
wide = max(abs((o.matrix_world@v.co).x) for o in keep for v in o.data.vertices)
print("HEAD parts",[(o.name,len(o.data.polygons),mat(o)) for o in keep],"y",round(lo,3),round(hi,3),"half width",round(wide,3))
bpy.ops.export_scene.gltf(filepath=out,use_selection=True,export_format='GLB',export_apply=True,export_yup=True)

import bpy, sys, bmesh, random, math
from mathutils import Vector, Matrix
src,out,keep_green,keep_dry,grow,branch_ratio=sys.argv[1],sys.argv[2],float(sys.argv[3]),float(sys.argv[4]),float(sys.argv[5]),float(sys.argv[6])
bpy.ops.wm.open_mainfile(filepath=src)
o=bpy.data.objects["NTP4 Pine V1 10 LOD1"]
bpy.context.view_layer.objects.active=o; o.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
m=o.data
names=[x.name for x in m.materials]
CONE,DRY,TRUNK,BRANCH,GREEN=0,1,2,3,4
random.seed(1949)
bm=bmesh.new(); bm.from_mesh(m)
bm.faces.ensure_lookup_table()
seen=set(); kill=[]; grown=0
for f in list(bm.faces):
    if f.index in seen: continue
    st=[f]; seen.add(f.index); isl=[]
    while st:
        g=st.pop(); isl.append(g)
        for e in g.edges:
            for h in e.link_faces:
                if h.index not in seen: seen.add(h.index); st.append(h)
    mi=f.material_index
    if mi==CONE: kill+=isl; continue
    if mi in (DRY,GREEN):
        if random.random()>(keep_green if mi==GREEN else keep_dry): kill+=isl; continue
        vs={v for g in isl for v in g.verts}
        c=sum((v.co for v in vs),Vector())/len(vs)
        for v in vs: v.co=c+(v.co-c)*grow
        grown+=1
    if mi==BRANCH and len(isl)<8 and random.random()<0.6: kill+=isl
bmesh.ops.delete(bm,geom=kill,context='FACES')
bm.to_mesh(m); bm.free()
print("PINE twig islands kept",grown)
# zaru vienkāršošana
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='DESELECT'); bpy.ops.object.mode_set(mode='OBJECT')
for p in m.polygons: p.select = p.material_index==BRANCH
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.decimate(ratio=branch_ratio); bpy.ops.object.mode_set(mode='OBJECT')
# tekstūras
import os
d=os.path.dirname(src)
def tex(mat,path):
    mat.use_nodes=True; nt=mat.node_tree; nt.nodes.clear()
    b=nt.nodes.new('ShaderNodeBsdfPrincipled'); t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(path); u=nt.nodes.new('ShaderNodeOutputMaterial')
    nt.links.new(t.outputs['Color'],b.inputs['Base Color']); nt.links.new(b.outputs['BSDF'],u.inputs['Surface'])
    if path.endswith('.png'):
        nt.links.new(t.outputs['Alpha'],b.inputs['Alpha']); mat.blend_method='CLIP'
tex(m.materials[GREEN],d+'/needlesGreen.png'); tex(m.materials[DRY],d+'/needlesDry.png')
tex(m.materials[TRUNK],d+'/Maps/NTP4-matPineBarkUp-C.jpg'); tex(m.materials[BRANCH],d+'/Maps/NTP4-matPineBarkUp-C.jpg')
# Stumbra miza kā Latvijas priedei: lejā pelēka, plākšņaina (no atsūtītā old-pine.glb skenējuma), augšā oranža; pa vidu pāreja.
top=max(v.co.z for v in m.vertices)
for name,path in (('BarkLow',d+'/barkLow.jpg'),('BarkMid',d+'/barkMid.jpg')):
    mat=bpy.data.materials.new(name); tex(mat,path); m.materials.append(mat)
LOW,MID=len(m.materials)-2,len(m.materials)-1
for p in m.polygons:
    if p.material_index==TRUNK:
        if p.center.z<0.30*top: p.material_index=LOW
        elif p.center.z<0.44*top: p.material_index=MID
names+=['BarkLow','BarkMid']
# Apakšējai mizai — cilindriskas UV: viens tekstūras platums ap stumbru, augstumā 3,2 apkārtmēri (kā skenējumā).
import math
uv=m.uv_layers.active.data
for p in m.polygons:
    if p.material_index in (LOW,MID):
        us=[]
        for li in p.loop_indices:
            co=m.vertices[m.loops[li].vertex_index].co
            us.append((math.atan2(co.y,co.x)/(2*math.pi)+0.5,co.z/2.6,li))
        wrap=max(u for u,_,_ in us)-min(u for u,_,_ in us)>0.5
        for u,v,li in us: uv[li].uv=((u+1.0 if wrap and u<0.5 else u),v)
m.calc_loop_triangles()
from collections import Counter
c=Counter(m.polygons[t.polygon_index].material_index for t in m.loop_triangles)
print("PINE tris",len(m.loop_triangles),{names[k]:v for k,v in c.items()})
bpy.ops.export_scene.gltf(filepath=out,use_selection=True,export_format='GLB',export_apply=True,export_yup=True)

import bpy, sys, math
from mathutils import Vector, Matrix
d,out,ratio=sys.argv[1],sys.argv[2],float(sys.argv[3])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=d+'/tree.obj')
objs=[o for o in bpy.data.objects if o.type=='MESH']
bark=[o for o in objs if 'Cube' in o.name][0]; leaves=[o for o in objs if o is not bark]
def tris(o):
    o.data.calc_loop_triangles(); return len(o.data.loop_triangles)
print("ALD bark",tris(bark),"leaf objs",len(leaves),"leaf tris",sum(tris(o) for o in leaves))
bpy.ops.object.select_all(action='DESELECT')
for o in leaves: o.select_set(True)
bpy.context.view_layer.objects.active=leaves[0]; bpy.ops.object.join(); leaf=bpy.context.view_layer.objects.active
for o,r in ((leaf,ratio),(bark,0.045)):
    md=o.modifiers.new('d','DECIMATE'); md.ratio=r
    bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier='d')
def tex(mat,path,alpha):
    mat.use_nodes=True; nt=mat.node_tree; nt.nodes.clear()
    b=nt.nodes.new('ShaderNodeBsdfPrincipled'); t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(path); u=nt.nodes.new('ShaderNodeOutputMaterial')
    nt.links.new(t.outputs['Color'],b.inputs['Base Color']); nt.links.new(b.outputs['BSDF'],u.inputs['Surface'])
    if alpha: nt.links.new(t.outputs['Alpha'],b.inputs['Alpha']); mat.blend_method='CLIP'
tex(bark.data.materials[0],d+'/BARK.jpg',False); tex(leaf.data.materials[0],d+'/Tree Branch.png',True)
# koks ir plakans: otra kopija pagriezta ap stumbru par 90°, nedaudz mazāka
pts=[bark.matrix_world@v.co for v in bark.data.vertices]
up=max(range(3),key=lambda k:max(p[k] for p in pts)-min(p[k] for p in pts))
low=min(p[up] for p in pts); base=[p for p in pts if p[up]<low+0.3]
c=sum(base,Vector())/len(base)
axis=Vector((0,0,0)); axis[up]=1
print("ALD up axis",up,"base",[round(x,2) for x in c])
for o in (bark,leaf):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.object.duplicate(); n=bpy.context.view_layer.objects.active
    n.matrix_world=Matrix.Translation(c)@Matrix.Rotation(math.radians(97),4,axis)@Matrix.Scale(0.88,4)@Matrix.Translation(-c)@n.matrix_world
bpy.ops.object.select_all(action='SELECT')
print("ALD total tris",sum(tris(o) for o in bpy.data.objects if o.type=='MESH'))
bpy.ops.export_scene.gltf(filepath=out,use_selection=True,export_format='GLB',export_apply=True,export_yup=True)

import bpy,sys,math
src,out,target=sys.argv[1],sys.argv[2],int(sys.argv[3])
drop=[a[5:] for a in sys.argv[4:] if a.startswith('drop=')]
size=[float(a[5:]) for a in sys.argv[4:] if a.startswith('size=')]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
objs=[o for o in bpy.data.objects if o.type=='MESH']
for o in list(objs):
    if any(d in (o.material_slots[0].material.name if o.material_slots and o.material_slots[0].material else '') for d in drop) or len(o.data.polygons)<20:
        bpy.data.objects.remove(o); objs.remove(o)
bpy.ops.object.select_all(action='DESELECT')
for o in objs: o.select_set(True)
bpy.context.view_layer.objects.active=objs[0]
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
if len(objs)>1: bpy.ops.object.join()
o=bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=1e-5); bpy.ops.object.mode_set(mode='OBJECT')
n=len(o.data.polygons); print("DEC faces",n,"dim",[round(x,2) for x in o.dimensions])
if n>target:
    md=o.modifiers.new('d','DECIMATE'); md.ratio=target/n; bpy.ops.object.modifier_apply(modifier='d')
if size:
    s=size[0]/max(o.dimensions); o.scale=(s,s,s); bpy.ops.object.transform_apply(scale=True)
o.data.calc_loop_triangles(); print("DEC tris",len(o.data.loop_triangles),"dim",[round(x,2) for x in o.dimensions],"mats",[m.name for m in o.data.materials],"colors",[a.name for a in o.data.color_attributes])
bpy.ops.export_scene.gltf(filepath=out,use_selection=True,export_format='GLB',export_apply=True,export_yup=True,export_vertex_color='ACTIVE',export_all_vertex_colors=True)

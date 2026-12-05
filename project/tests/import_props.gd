extends SceneTree
# 0.99.35: lietotāja atsūtīto modeļu ievešana (Sketchfab lejupielādes, zip ar source/ un textures/):
#   godot --headless --path project -s res://tests/import_props.gd -- --dir=<mape, kurā izpakoti zip>
# <dir>/hospital-bed, <dir>/telephone-pole-scene, <dir>/bolt-cutter-rigged.
# Saglabā res://assets/models/props/: iron_bed.res (dzelzs gulta), telephone_pole.res (koka stabs ar traversu un
# stikla izolatoriem), bolt_cutter.scn (vadu griezējs ar kauliem un atvēršanas animāciju).
# Ar --leaders (izpildkomitejas kabinetam): <dir>/stalin (joseph-stalin.zip) — stalin_bust.res (krūšutēls ~0,5 m),
# <dir>/lenin (vladimir-ilyich-lenin.zip) — lenin_portrait.res (Ļeņina portrets rāmī ~0,9 m, priekšpuse +z).
const LIMIT := 1024

func world(node: Node3D) -> Transform3D:
	var total := node.transform
	var up := node.get_parent()
	while up is Node3D:
		total = up.transform*total
		up = up.get_parent()
	return total

func texture(path: String, limit: int = LIMIT, normal: bool = false) -> Texture2D:
	var image := Image.load_from_file(path)
	if image==null: return null
	if image.is_compressed(): image.decompress()
	image.convert(Image.FORMAT_RGBA8 if not normal else Image.FORMAT_RGB8)
	var ratio := minf(1.0,float(limit)/float(maxi(image.get_width(),image.get_height())))
	if ratio<1.0: image.resize(int(image.get_width()*ratio),int(image.get_height()*ratio),Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps(normal)
	return ImageTexture.create_from_image(image)

func load_scene(src: String) -> Node3D:
	var fbx := src.to_lower().ends_with(".fbx")
	var doc: GLTFDocument = FBXDocument.new() if fbx else GLTFDocument.new()
	var state: GLTFState = FBXState.new() if fbx else GLTFState.new()
	if doc.append_from_file(src,state)!=OK: return null
	return doc.generate_scene(state)

# Visas daļas (vai tikai nosauktās) vienā ArrayMesh; mērogs scale, pamatne y=0, vidus x=z=0.
func bake(scene: Node3D, only: Array, scale: Vector3, materials: Callable, skip_surface: Callable = func(_p,_s): return false) -> ArrayMesh:
	var parts: Array = []
	for part in scene.find_children("*","MeshInstance3D",true,false):
		if only.is_empty() or only.has(str(part.name)): parts.append(part)
	var box := AABB(); var first := true
	for part in parts:
		for surface in range(part.mesh.get_surface_count()):
			if skip_surface.call(part,surface): continue
			for p in part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var at: Vector3 = (world(part)*p)*scale
				if first: box = AABB(at,Vector3.ZERO); first = false
				else: box = box.expand(at)
	var shift := Vector3(box.get_center().x,box.position.y,box.get_center().z)
	var mesh := ArrayMesh.new()
	for part in parts:
		for surface in range(part.mesh.get_surface_count()):
			if skip_surface.call(part,surface): continue
			var arrays: Array = part.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var tangents = arrays[Mesh.ARRAY_TANGENT]
			var w := world(part)
			var nb := (Basis.from_scale(scale)*w.basis).inverse().transposed()
			for i in range(points.size()):
				points[i] = (w*points[i])*scale-shift
				normals[i] = (nb*normals[i]).normalized()
			var kept := []
			kept.resize(Mesh.ARRAY_MAX)
			kept[Mesh.ARRAY_VERTEX] = points
			kept[Mesh.ARRAY_NORMAL] = normals
			kept[Mesh.ARRAY_TEX_UV] = arrays[Mesh.ARRAY_TEX_UV]
			kept[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
			var tool := SurfaceTool.new()
			tool.create_from_arrays(kept)
			if kept[Mesh.ARRAY_TEX_UV]!=null: tool.generate_tangents()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,tool.commit_to_arrays())
			var source: Material = part.mesh.surface_get_material(surface)
			mesh.surface_set_material(mesh.get_surface_count()-1,materials.call(part,surface,source))
			mesh.surface_set_name(mesh.get_surface_count()-1,str(source.resource_name) if source!=null else str(part.name))
	return mesh

func leaders(dir: String) -> void:
	var bust_scene := load_scene(dir+"/stalin/source/Joseph Stalin.glb")
	var box := AABB(); var first := true
	for part in bust_scene.find_children("*","MeshInstance3D",true,false):
		var b: AABB = world(part)*part.mesh.get_aabb()
		box = b if first else box.merge(b); first = false
	var bust := bake(bust_scene,[],Vector3.ONE*(0.5/box.size.y),func(_p,_s,m):
		var paint := StandardMaterial3D.new()
		if m is BaseMaterial3D and m.albedo_texture!=null:
			var image: Image = m.albedo_texture.get_image()
			if image.is_compressed(): image.decompress()
			image.resize(1024,1024,Image.INTERPOLATE_LANCZOS); image.generate_mipmaps()
			paint.albedo_texture = ImageTexture.create_from_image(image)
		paint.roughness = 0.6
		return paint)
	print("PROP bust ",ResourceSaver.save(bust,"res://assets/models/props/stalin_bust.res",ResourceSaver.FLAG_COMPRESS)," aabb ",bust.get_aabb())
	var portrait_scene := load_scene(dir+"/lenin/source/portret.fbx")
	var lt := dir+"/lenin/textures/"
	var canvas := StandardMaterial3D.new()
	canvas.albedo_texture = texture(lt+"polotno_Base_color.png",1024)
	canvas.roughness = 0.85
	var frame := StandardMaterial3D.new()
	frame.albedo_texture = texture(lt+"rama_Base_color.png",512)
	frame.normal_enabled = true; frame.normal_texture = texture(lt+"rama_Normal_OpenGL.png",512,true)
	frame.roughness_texture = texture(lt+"rama_Roughness.png",256); frame.roughness = 1.0
	frame.metallic_texture = texture(lt+"rama_Metallic.png",256); frame.metallic = 1.0
	var portrait := bake(portrait_scene,[],Vector3.ONE*0.008,func(part,_s,_m): return canvas if str(part.name)=="Plane001" else frame)
	print("PROP portrait ",ResourceSaver.save(portrait,"res://assets/models/props/lenin_portrait.res",ResourceSaver.FLAG_COMPRESS)," aabb ",portrait.get_aabb())

func _init() -> void:
	var dir := ""
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--dir="): dir = value.trim_prefix("--dir=")
	if "--leaders" in OS.get_cmdline_user_args():
		leaders(dir)
		quit()
		return
	# --- Gulta: dzelzs rāmis, matracis, palags, spilvens. Viena tekstūru kopa visām daļām. ---
	var bed_scene := load_scene(dir+"/hospital-bed/source/bedwhole.fbx.fbx")
	var bed_tex := dir+"/hospital-bed/textures/"
	var bed_mat := StandardMaterial3D.new()
	bed_mat.albedo_texture = texture(bed_tex+"BaseMaterial_Albedo.png")
	bed_mat.normal_enabled = true
	bed_mat.normal_texture = texture(bed_tex+"BaseMaterial_Normal.png",LIMIT,true)
	bed_mat.ao_enabled = true
	bed_mat.ao_texture = texture(bed_tex+"BaseMaterial_AO.png",512)
	bed_mat.metallic_texture = texture(bed_tex+"BaseMaterial_Metallic.png",512)
	bed_mat.metallic = 1.0
	bed_mat.roughness = 0.8
	# Gulta modelī 1,25 m plata — šaurina līdz ~1 m (kazarmas/slimnīcas gultas platums), garums un augstums paliek.
	var bed := bake(bed_scene,[],Vector3(0.8,1.0,1.0),func(_p,_s,_m): return bed_mat)
	print("PROP bed ",ResourceSaver.save(bed,"res://assets/models/props/iron_bed.res",ResourceSaver.FLAG_COMPRESS)," aabb ",bed.get_aabb())
	# --- Telefona stabs: no ainas ņem vienu stabu (Circle) ar traversu un izolatoriem; vadi tiek veidoti spēlē. ---
	var pole_scene := load_scene(dir+"/telephone-pole-scene/source/telephonepole_scene.glb")
	var pole_box: AABB
	for part in pole_scene.find_children("Circle","MeshInstance3D",true,false): pole_box = world(part)*part.mesh.get_aabb()
	var pole_scale := 7.0/pole_box.size.y # modelī 23 m augsts; lauku telefona stabs ~7 m
	var pole := bake(pole_scene,["Circle"],Vector3.ONE*pole_scale,func(_p,_s,m):
		var paint := StandardMaterial3D.new()
		if m is BaseMaterial3D:
			paint.albedo_color = m.albedo_color
			if m.albedo_texture!=null:
				var image: Image = m.albedo_texture.get_image()
				if image.is_compressed(): image.decompress()
				image.resize(512,512,Image.INTERPOLATE_LANCZOS); image.generate_mipmaps()
				paint.albedo_texture = ImageTexture.create_from_image(image)
			if m.normal_texture!=null:
				var n: Image = m.normal_texture.get_image()
				if n.is_compressed(): n.decompress()
				n.resize(512,512,Image.INTERPOLATE_LANCZOS); n.generate_mipmaps(true)
				paint.normal_enabled = true; paint.normal_texture = ImageTexture.create_from_image(n)
		if paint.albedo_color.v>0.8 and paint.albedo_texture==null: # izolatori — zaļgani bāls stikls
			paint.albedo_color = Color(0.72,0.82,0.78); paint.roughness = 0.15; paint.metallic_specular = 0.8
		else: paint.roughness = 0.95
		return paint)
	print("PROP pole ",ResourceSaver.save(pole,"res://assets/models/props/telephone_pole.res",ResourceSaver.FLAG_COMPRESS)," aabb ",pole.get_aabb()," scale ",pole_scale)
	for s in range(pole.get_surface_count()): print("  pole surface ",s," ",pole.surface_get_name(s)," color ",pole.surface_get_material(s).albedo_color)
	# --- Vadu griezējs: ar kauliem un animāciju; modelī 0,3 m — palielina līdz ~0,7 m (24–30 collu griezējs). ---
	var cutter := load_scene(dir+"/bolt-cutter-rigged/source/BoltCutter_Animation.fbx")
	var ct := dir+"/bolt-cutter-rigged/textures/"
	var steel := StandardMaterial3D.new()
	steel.albedo_texture = texture(ct+"BoltCutter_Boltcutter_mat_BaseColor.png",512)
	steel.normal_enabled = true; steel.normal_texture = texture(ct+"Boltcutter_mat_normal.png",512,true)
	steel.roughness_texture = texture(ct+"Boltcutter_mat_roughness.jpg",512); steel.roughness = 1.0
	steel.metallic_texture = texture(ct+"Boltcutter_mat_metallic.jpg",512); steel.metallic = 1.0
	steel.ao_enabled = true; steel.ao_texture = texture(ct+"Boltcutter_mat_occlusion.jpg",512)
	for part in cutter.find_children("*","MeshInstance3D",true,false):
		part.material_override = steel
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cutter.scale = Vector3.ONE*2.3
	cutter.name = "BoltCutter"
	for node in cutter.find_children("*","",true,false): node.owner = cutter
	var packed := PackedScene.new()
	packed.pack(cutter)
	print("PROP cutter ",ResourceSaver.save(packed,"res://assets/models/props/bolt_cutter.scn",ResourceSaver.FLAG_COMPRESS))
	for player in cutter.find_children("*","AnimationPlayer",true,false):
		for a in player.get_animation_list(): print("  anim ",a," length ",player.get_animation(a).length)
	quit()

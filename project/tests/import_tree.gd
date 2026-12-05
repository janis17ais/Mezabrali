extends SceneTree
# Koka vai krūma ievešana no FBX vai GLB:
#   godot --headless --path project -s res://tests/import_tree.gd -- --src=<fails.fbx vai .glb> [--name=<nosaukums>]
# Saglabā res://assets/models/trees/<nosaukums>.res (noklusēti leafy) — viens ArrayMesh, pamatne pie y = 0.
# Virsmas, kuru tekstūrai ir caurspīdība, kļūst par lapotni (izgriezta pēc alfa, redzama no abām pusēm).
var LIMIT := 512 # tekstūru lielākā mala (--limit=<px>)

func world(node: Node3D) -> Transform3D:
	var total := node.transform
	var up := node.get_parent()
	while up is Node3D:
		total = up.transform*total
		up = up.get_parent()
	return total

func leafy_surface(part: MeshInstance3D, surface: int) -> bool:
	if str(part.name).to_lower().contains("leaf"): return true
	var source: BaseMaterial3D = part.mesh.surface_get_material(surface)
	if source==null or source.albedo_texture==null: return false
	var image: Image = source.albedo_texture.get_image()
	if image.is_compressed(): image.decompress()
	return image.detect_alpha()!=Image.ALPHA_NONE

func _init() -> void:
	var src := ""
	var title := "leafy"
	var raw := false
	var folder := "trees"
	var only := ""
	var rescale := 1.0
	var leaf_hue := -1.0
	var bark_gain := 1.0
	var alpha_file := ""
	var keep := {} # --keep=<daļa>:<daļa no trijstūriem>,… — vienkāršo (meshoptimizer, ImporterMesh.generate_lods())
	var alpha_from := "l"
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--src="): src = value.get_slice("=",1)
		if value.begins_with("--name="): title = value.get_slice("=",1)
		if value.begins_with("--limit="): LIMIT = int(value.get_slice("=",1))
		if value=="--raw": raw = true # koordinātas atstāj, kā ir (galvas: jau spēles galvas telpā)
		if value.begins_with("--dir="): folder = value.get_slice("=",1)
		if value.begins_with("--node="): only = value.get_slice("=",1) # no komplekta ņem tikai šo mezglu ar bērniem (piem., AppleTree_0)
		if value.begins_with("--scale="): rescale = float(value.get_slice("=",1))
		if value.begins_with("--keep="):
			for pair in value.trim_prefix("--keep=").split(","): keep[pair.get_slice(":",0)] = float(pair.get_slice(":",1))
		if value.begins_with("--alpha="): # caurspīdība no atsevišķa attēla: --alpha=<fails>[:a|:l] (alfa kanāls vai gaišums); tad visa virsma ir lapotne
			alpha_file = value.trim_prefix("--alpha=")
			if alpha_file.ends_with(":a") or alpha_file.ends_with(":l"):
				alpha_from = alpha_file.right(1); alpha_file = alpha_file.left(-2)
		if value.begins_with("--bark-gain="): bark_gain = float(value.get_slice("=",1)) # mizas tekstūras gaišuma reizinātājs (bērzam: komplekta miza ir pelēka)
		if value.begins_with("--leaf-hue="): leaf_hue = float(value.get_slice("=",1)) # lapu tekstūras toni uzliek šādu (0–1; 0,27 — zaļš), ja tas ir tālu no tā
	var doc: GLTFDocument = FBXDocument.new() if src.to_lower().ends_with(".fbx") else GLTFDocument.new()
	var state: GLTFState = FBXState.new() if src.to_lower().ends_with(".fbx") else GLTFState.new()
	if doc.append_from_file(src,state)!=OK:
		print("TREE ERROR")
		quit(1)
		return
	var scene: Node3D = doc.generate_scene(state)
	if not only.is_empty():
		var branch: Node = scene.find_child(only,true,false)
		if branch==null:
			print("TREE ERROR no node ",only)
			quit(1)
			return
		for part in scene.find_children("*","MeshInstance3D",true,false):
			if part!=branch and not branch.is_ancestor_of(part): part.free()
	if rescale!=1.0: scene.scale *= rescale
	var mesh := ArrayMesh.new()
	var low := INF
	var parts: Array = scene.find_children("*","MeshInstance3D",true,false)
	for part in parts:
		for surface in range(part.mesh.get_surface_count()):
			for point in part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]: low = minf(low,(world(part)*point).y)
	# Stumbra pamatnes vidus kļūst par modeļa sākumpunktu.
	var foot := Vector3.ZERO
	var count := 0
	for part in parts:
		for surface in range(part.mesh.get_surface_count()):
			if leafy_surface(part,surface): continue
			for point in part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var at: Vector3 = world(part)*point
				if at.y<low+0.4:
					foot += at
					count += 1
	foot = Vector3(foot.x/maxf(1.0,count),low,foot.z/maxf(1.0,count))
	if raw: foot = Vector3.ZERO
	for part in parts:
		for surface in range(part.mesh.get_surface_count()):
			var arrays: Array = part.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if arrays[Mesh.ARRAY_NORMAL]==null: # avotā nav normāļu: aprēķina
				var tool := SurfaceTool.new()
				tool.create_from_arrays(arrays)
				tool.generate_normals()
				arrays = tool.commit_to_arrays()
				points = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for index in range(points.size()):
				points[index] = world(part)*points[index]-foot
				normals[index] = (world(part).basis*normals[index]).normalized()
			var kept := []
			kept.resize(Mesh.ARRAY_MAX)
			kept[Mesh.ARRAY_VERTEX] = points
			kept[Mesh.ARRAY_NORMAL] = normals
			kept[Mesh.ARRAY_TEX_UV] = arrays[Mesh.ARRAY_TEX_UV]
			kept[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
			if keep.has(str(part.name)):
				# Vienkāršošana: Godot meshoptimizer veido LOD līmeņus, saglabājot UV šuves; ņem to, kas tuvāk vajadzīgajam skaitam.
				var heavy := ImporterMesh.new()
				heavy.add_surface(Mesh.PRIMITIVE_TRIANGLES,kept)
				heavy.generate_lods(60.0,25.0,[])
				var want: int = int(kept[Mesh.ARRAY_INDEX].size()*float(keep[str(part.name)]))
				var best: PackedInt32Array = kept[Mesh.ARRAY_INDEX]
				for lod in range(heavy.get_surface_lod_count(0)):
					var lighter: PackedInt32Array = heavy.get_surface_lod_indices(0,lod)
					if lighter.size()>=want and lighter.size()<best.size(): best = lighter # mazākais līmenis, kas nav zem vajadzīgā
				print("TREE ",part.name," simplified ",kept[Mesh.ARRAY_INDEX].size()/3," -> ",best.size()/3," (wanted ",want/3,", lods ",heavy.get_surface_lod_count(0),")")
				kept[Mesh.ARRAY_INDEX] = best
			if arrays[Mesh.ARRAY_COLOR]!=null: kept[Mesh.ARRAY_COLOR] = arrays[Mesh.ARRAY_COLOR] # virsotņu krāsas (skenējumi bez tekstūras)
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,kept)
			var source: BaseMaterial3D = part.mesh.surface_get_material(surface)
			var paint := StandardMaterial3D.new()
			var leaf := leafy_surface(part,surface) or not alpha_file.is_empty()
			if source==null or source.albedo_texture==null:
				if source!=null: paint.albedo_color = source.albedo_color
				if arrays[Mesh.ARRAY_COLOR]!=null:
					paint.albedo_color = Color.WHITE
					paint.vertex_color_use_as_albedo = true
				paint.roughness = 1.0
				mesh.surface_set_material(mesh.get_surface_count()-1,paint)
				continue
			var image: Image = source.albedo_texture.get_image()
			if image.is_compressed(): image.decompress()
			var ratio := minf(1.0,float(LIMIT)/float(maxi(image.get_width(),image.get_height())))
			image.resize(int(image.get_width()*ratio),int(image.get_height()*ratio),Image.INTERPOLATE_LANCZOS)
			if not alpha_file.is_empty():
				var mask := Image.load_from_file(alpha_file)
				mask.resize(image.get_width(),image.get_height(),Image.INTERPOLATE_BILINEAR)
				image.convert(Image.FORMAT_RGBA8); mask.convert(Image.FORMAT_RGBA8)
				for y in range(image.get_height()):
					for x in range(image.get_width()):
						var c := image.get_pixel(x,y); var m := mask.get_pixel(x,y)
						c.a = m.a if alpha_from=="a" else m.get_luminance()
						if c.a<0.5: c = Color(0.22,0.36,0.13,c.a) # izgrieztā daļa: balta fona vietā lapu zaļš, lai malas nav bālganas
						image.set_pixel(x,y,c)
			print("TREE ",part.name," tex ",image.get_size()," alpha ",image.detect_alpha()," transparency ",source.transparency," tris ",arrays[Mesh.ARRAY_INDEX].size()/3)
			if not leaf and bark_gain!=1.0:
				image.convert(Image.FORMAT_RGBA8)
				for y in range(image.get_height()):
					for x in range(image.get_width()):
						var c := image.get_pixel(x,y)
						image.set_pixel(x,y,Color(minf(1.0,c.r*bark_gain),minf(1.0,c.g*bark_gain),minf(1.0,c.b*bark_gain*0.97),c.a))
			if leaf and leaf_hue>=0.0:
				# Purpursarkanas lapas (dekoratīvā plūme) pārkrāso zaļas; augļu un zaru pikseļi (tonis tuvu zilam/brūnam, maz piesātināti) paliek.
				image.convert(Image.FORMAT_RGBA8)
				for y in range(image.get_height()):
					for x in range(image.get_width()):
						var c := image.get_pixel(x,y)
						if c.a<0.05 or c.s<0.18: continue
						if c.h>0.78 or c.h<0.05: image.set_pixel(x,y,Color.from_hsv(leaf_hue+(c.h-0.9 if c.h>0.5 else c.h+0.1)*0.3,minf(1.0,c.s*1.05),c.v*1.15,c.a))
			image.generate_mipmaps()
			paint.albedo_texture = ImageTexture.create_from_image(image)
			paint.roughness = 1.0
			if leaf:
				paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				paint.alpha_scissor_threshold = 0.4
				paint.cull_mode = BaseMaterial3D.CULL_DISABLED
			mesh.surface_set_material(mesh.get_surface_count()-1,paint)
			mesh.surface_set_name(mesh.get_surface_count()-1,str(part.name))
	print("TREE saved ",title," ",ResourceSaver.save(mesh,"res://assets/models/%s/%s.res" % [folder,title],ResourceSaver.FLAG_COMPRESS)," aabb ",mesh.get_aabb()," surfaces ",mesh.get_surface_count())
	quit()

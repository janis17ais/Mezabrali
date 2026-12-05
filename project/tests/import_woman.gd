extends SceneTree
# Sievietes modelis ciema iedzīvotājām: no rigota GLB (Mixamo skelets) uz assets/models/woman.scn.
#   godot --headless --path project -s res://tests/import_woman.gd -- --src=<fuse_woman_1.glb> [--name=woman] [--drop=<materiāla vārda daļa>,...]
# --name=woman2 --drop=...: otrs modelis („Lily”, patromes, CC BY 4.0): mati, radzenes un acu ēnu kārtas izmestas.
# Avots: „.Fuse Woman 1”, Leonardo Carvalho, CC BY 4.0 (ASSETU-LICENCES.md). Modelis pagriezts ar seju uz -Z, augstums 1,00
# (augumu dod scripts/woman.gd), tekstūras samazinātas līdz LIMIT, animācija izmesta (pozas liek woman.gd).
# FBX (piem., Renderpeople) lasa ar FBXDocument; --limit=<px> — tekstūras lielākā mala (noklusēti 512), --nonormal — bez reljefa tekstūras.
var LIMIT := 512

func chain(node: Node3D) -> Transform3D:
	var total := node.transform
	var up := node.get_parent()
	while up is Node3D:
		total = up.transform*total
		up = up.get_parent()
	return total

func own(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
		own(child,root)

# Virs acu āboliem modelī ir radzenes kārta, kurai eksportā pazudusi caurspīdība (tekstūrā — divi ādas krāsas apļi):
# tās trijstūrus izmet, lai būtu redzama varavīksnene.
const CORNEA := [Vector2(0.569,0.725),Vector2(0.531,0.7625)]
const CORNEA_RADIUS := 0.04
func uncover_eyes(mesh: MeshInstance3D) -> void:
	var source: ArrayMesh = mesh.mesh
	var arrays := source.surface_get_arrays(0)
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	var dropped := 0
	for start in range(0,indices.size(),3):
		var inside := 0
		for corner in range(3):
			for centre in CORNEA:
				if uvs[indices[start+corner]].distance_to(centre)<CORNEA_RADIUS: inside += 1
		if inside>=3:
			dropped += 1
			continue
		for corner in range(3): kept.append(indices[start+corner])
	arrays[Mesh.ARRAY_INDEX] = kept
	var rebuilt := ArrayMesh.new()
	rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},source.surface_get_format(0))
	rebuilt.surface_set_material(0,source.surface_get_material(0))
	rebuilt.surface_set_name(0,source.surface_get_name(0))
	mesh.mesh = rebuilt
	# Acu āboli modelī ir pagriezti tā, ka varavīksnene nav redzama: priekšā pieliek varavīksnenes un zīlītes ripiņas pie galvas kaula.
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var rig: Skeleton3D = mesh.get_parent()
	var head := -1
	for index in range(rig.get_bone_count()):
		if rig.get_bone_name(index).contains("_Head_"): head = index
	var holder := BoneAttachment3D.new()
	holder.name = "Eyes"
	holder.bone_name = rig.get_bone_name(head)
	rig.add_child(holder)
	var rest := rig.get_bone_global_rest(head)
	for side in [-1.0,1.0]:
		var sum := Vector3.ZERO
		var count := 0
		var front := -INF
		for start in range(0,kept.size(),3):
			var middle: Vector3 = (points[kept[start]]+points[kept[start+1]]+points[kept[start+2]])/3.0
			var uv: Vector2 = (uvs[kept[start]]+uvs[kept[start+1]]+uvs[kept[start+2]])/3.0
			if uv.x>0.49 and uv.x<0.61 and uv.y>0.79 and middle.x*side>0.0:
				sum += middle
				count += 1
				front = maxf(front,middle.z)
		if count==0: continue
		var centre := sum/float(count)
		for ring in [[0.56,Color("5f6f78"),0.03],[0.24,Color("0b0b0c"),0.05]]:
			var disc := MeshInstance3D.new()
			var shape := CylinderMesh.new()
			shape.top_radius = ring[0]
			shape.bottom_radius = ring[0]
			shape.height = 0.02
			shape.radial_segments = 12
			shape.rings = 1
			disc.mesh = shape
			var paint := StandardMaterial3D.new()
			paint.albedo_color = ring[1]
			paint.roughness = 0.3
			disc.material_override = paint
			disc.transform = rest.affine_inverse()*Transform3D(Basis(Vector3.RIGHT,PI*0.5),Vector3(centre.x,centre.y,front+float(ring[2])))
			holder.add_child(disc)
		print("WOMAN eye ",side," centre ",centre," front ",front," triangles ",count)
	print("WOMAN cornea triangles dropped ",dropped," of ",indices.size()/3)

# Materiālu sakārtošana vienam tīklam: caurspīdība matiem/skropstām, tikai krāsas (un reljefa) tekstūra, izmērs līdz LIMIT.
func tidy(mesh: MeshInstance3D, title: String, plain_only: bool, textures: String) -> void:
	for surface in range(mesh.mesh.get_surface_count()):
		var source: BaseMaterial3D = mesh.mesh.surface_get_material(surface)
		if source==null: continue
		if source.albedo_texture==null and textures!="": # FBX tekstūru neatrada: meklē <materiāls>_Diffuse.* norādītajā mapē
			for ending in ["_Diffuse.png","_Diffuse.jpeg","_Diffuse.jpg","_diffuse.jpg","_diffuse.png"]:
				var file := textures.path_join(source.resource_name+ending)
				if FileAccess.file_exists(file):
					source.albedo_texture = ImageTexture.create_from_image(Image.load_from_file(file))
					source.albedo_color = Color.WHITE
					break
		var hair := str(mesh.name).to_lower().contains("hair") or source.resource_name.contains("Eyelash") or source.resource_name.contains("Brow")
		# Ķermeņa tīklā ir caurspīdīga radzenes kārta virs acs ābola: to izgriež pēc alfa, citādi acis ir baltas.
		var skin := source.resource_name=="Body" and title=="woman"
		source.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if hair or skin else BaseMaterial3D.TRANSPARENCY_DISABLED
		if hair or skin: source.alpha_scissor_threshold = 0.35 if hair else 0.5
		if hair: source.cull_mode = BaseMaterial3D.CULL_DISABLED
		source.roughness = 1.0
		source.metallic = 0.0
		# Paliek tikai krāsas un reljefa tekstūra: pārējās (ēnojuma, spīduma, zemādas u. c.) spēlei nav vajadzīgas un ir lielas.
		for entry in source.get_property_list():
			var slot_name := str(entry.name)
			if slot_name.ends_with("_texture") and not slot_name in ["albedo_texture","normal_texture"] and source.get(slot_name) is Texture2D: source.set(slot_name,null)
		source.ao_enabled = false
		source.emission_enabled = false
		source.subsurf_scatter_enabled = false
		if plain_only:
			source.normal_texture = null
			source.normal_enabled = false
		for slot in ["albedo_texture","normal_texture"]:
			var texture: Texture2D = source.get(slot)
			if texture==null: continue
			var image := texture.get_image()
			if image.is_compressed(): image.decompress()
			var ratio := minf(1.0,float(LIMIT)/float(maxi(image.get_width(),image.get_height())))
			image.resize(int(image.get_width()*ratio),int(image.get_height()*ratio),Image.INTERPOLATE_LANCZOS)
			if skin and slot=="albedo_texture":
				# Acu ābolu laukums tekstūrā ir puscaurspīdīgs (domāts jaukšanai): padara necaurspīdīgu, citādi acis izgriež.
				image.convert(Image.FORMAT_RGBA8)
				for y in range(int(image.get_height()*0.79),image.get_height()):
					for x in range(int(image.get_width()*0.49),int(image.get_width()*0.61)):
						var texel := image.get_pixel(x,y)
						image.set_pixel(x,y,Color(texel.r,texel.g,texel.b,1.0))
			image.generate_mipmaps()
			source.set(slot,ImageTexture.create_from_image(image))
		print("WOMAN ",mesh.name," surface ",surface," ",source.resource_name)
		if skin: uncover_eyes(mesh)

func _init() -> void:
	var src := ""
	var title := "woman"
	var drop := PackedStringArray()
	var plain_only := false
	var textures := "" # mape ar <materiāls>_Diffuse.png/.jpeg, ja FBX tekstūras neatrod pats
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--src="): src = value.get_slice("=",1)
		if value.begins_with("--name="): title = value.get_slice("=",1)
		if value.begins_with("--drop="): drop = value.get_slice("=",1).split(",")
		if value.begins_with("--limit="): LIMIT = int(value.get_slice("=",1))
		if value=="--nonormal": plain_only = true
		if value.begins_with("--tex="): textures = value.get_slice("=",1)
	var fbx := src.to_lower().ends_with(".fbx")
	var doc: GLTFDocument = FBXDocument.new() if fbx else GLTFDocument.new()
	var state: GLTFState = FBXState.new() if fbx else GLTFState.new()
	if doc.append_from_file(src,state)!=OK:
		print("WOMAN ERROR")
		quit(1)
		return
	var scene: Node3D = doc.generate_scene(state)
	for player in scene.find_children("*","AnimationPlayer",true,false):
		player.get_parent().remove_child(player)
		player.free()
	var box := AABB()
	var first := true
	var skinned := false
	for mesh in scene.find_children("*","MeshInstance3D",true,false):
		if mesh.skin!=null: skinned = true
	for mesh in scene.find_children("*","MeshInstance3D",true,false):
		if skinned and mesh.skin==null: # palīgobjekti (gaismas, paliktņi) bez skeleta
			mesh.get_parent().remove_child(mesh)
			mesh.free()
			continue
		# --drop attiecas uz katru virsmu atsevišķi (CC modeļiem vienā tīklā ir vairāki materiāli: acs + radzene u. tml.).
		var kept: Array[int] = []
		for surface in range(mesh.mesh.get_surface_count()):
			var label: String = mesh.mesh.surface_get_material(surface).resource_name if mesh.mesh.surface_get_material(surface)!=null else ""
			var unwanted := false
			for key in drop:
				if key!="" and label.contains(key): unwanted = true
			if not unwanted: kept.append(surface)
		if kept.is_empty():
			mesh.get_parent().remove_child(mesh)
			mesh.free()
			continue
		if kept.size()<mesh.mesh.get_surface_count() or mesh.mesh.get_blend_shape_count()>0: # arī sejas izteiksmju formas (desmitiem MB) spēlē netiek lietotas
			var plain := ArrayMesh.new()
			for surface in kept:
				plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,mesh.mesh.surface_get_arrays(surface),[],{},mesh.mesh.surface_get_format(surface))
				plain.surface_set_material(plain.get_surface_count()-1,mesh.mesh.surface_get_material(surface))
			print("WOMAN ",mesh.name," surfaces kept ",kept.size()," of ",mesh.mesh.get_surface_count(),", blend shapes dropped: ",mesh.mesh.get_blend_shape_count())
			mesh.mesh = plain
		var split: Array[MeshInstance3D] = []
		# Vairāku materiālu tīklu sadala pa vienam materiālam katrā (woman.gd katru tīklu krāso vai slēpj atsevišķi).
		while mesh.mesh.get_surface_count()>1:
			var last: int = mesh.mesh.get_surface_count()-1
			var single := ArrayMesh.new()
			single.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,mesh.mesh.surface_get_arrays(last),[],{},mesh.mesh.surface_get_format(last))
			single.surface_set_material(0,mesh.mesh.surface_get_material(last))
			var twin := MeshInstance3D.new()
			twin.name = "%s_%d" % [mesh.name,last]
			twin.mesh = single
			twin.skin = mesh.skin
			twin.transform = mesh.transform
			mesh.get_parent().add_child(twin)
			twin.skeleton = mesh.skeleton
			split.append(twin)
			var rest := ArrayMesh.new()
			for surface in range(last):
				rest.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,mesh.mesh.surface_get_arrays(surface),[],{},mesh.mesh.surface_get_format(surface))
				rest.surface_set_material(surface,mesh.mesh.surface_get_material(surface))
			mesh.mesh = rest
		var part: AABB = chain(mesh)*mesh.get_aabb()
		for twin in split: part = part.merge(chain(twin)*twin.get_aabb()) # ar visu vecāku mērogu (dažiem modeļiem skelets ir 0,01 mērogā)
		box = part if first else box.merge(part)
		first = false
		tidy(mesh,title,plain_only,textures)
		for twin in split: tidy(twin,title,plain_only,textures)
	for rig in scene.find_children("*","Skeleton3D",true,false): # skeleti bez tīkla (ainas gaismas, paliktņi) nav vajadzīgi
		if rig.find_children("*","MeshInstance3D",true,false).is_empty():
			rig.get_parent().remove_child(rig)
			rig.free()
	var root := Node3D.new()
	root.name = "Woman"
	root.add_child(scene)
	scene.name = "Figure"
	# Dažiem FBX tīkls ir ar Z uz augšu (stāvus to nostāda skeleta sakņu kauls): augstumu tad ņem pa Z.
	var z_up := box.size.z>box.size.y*1.5
	var tall := box.size.z if z_up else box.size.y
	scene.scale *= 1.0/tall
	scene.rotation.y = PI
	scene.position = Vector3(0,-(box.position.z if z_up else box.position.y)/tall,0)
	print("WOMAN height ",tall," z_up ",z_up)
	own(root,root)
	var packed := PackedScene.new()
	print("WOMAN box ",box," pack ",packed.pack(root)," save ",ResourceSaver.save(packed,"res://assets/models/%s.scn" % title,ResourceSaver.FLAG_COMPRESS))
	quit()

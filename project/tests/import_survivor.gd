extends SceneTree
# „Military Survivalist” (FBX ar UE skeletu, 61 kauls) → assets/models/survivalist.scn: ķermenis pa daļām + AnimationPlayer ar klipiem.
#   godot --headless --path project -s res://tests/import_survivor.gd -- --dir=<mape ar SK.fbx, Textures/, Idle.fbx, Walk.FBX …>
# Daļas (tīkli): Head1, Male_Arms1, Shirt3, Pants2, Boots3, Cap1 — redzamas; Vest1, Backpack1, Male_Arms1_Gloves1 — paslēptas
# (ieslēdz scripts/survivor.gd build() ar gear). Pirmās personas rokas un dublētās vestes izmestas. Tekstūras: tikai krāsa, līdz LIMIT.
const LIMIT := 1024
const KEEP := {"SK_Military_Head1":true,"SK_Military_Male_Arms1":true,"SK_Military_Shirt3":true,"SK_Military_Pants2":true,"SK_Military_Boots3":true,"SK_Military_Cap1":true,
	"SK_Military_Vest1":false,"SK_Military_Backpack1":false,"SK_Military_Male_Arms1_Gloves1":false}
const TEXTURES := {"Mat_Military_Head_1":"Body/T_Military_Head1_color.png","Mat_Military_Eyes_1":"Body/T_Military_Eyes1_albedo.png","Mat_Military_Hands_1":"Body/T_Military_Hands1_color_skin1.png",
	"Mat_Military_Shirt_3":"Top/T_Military_Shirt3_Skin1_color.png","Mat_Military_Pants_2":"Bottom/T_Military_Pants2_color_skin2.png","Mat_Military_Boots_3":"Bottom/T_Military_Boots3_Skin1_color.png",
	"Mat_Military_Cap_1":"Top/T_Military_Cap1_skin1_color.png","Mat_Military_Vest_1":"Equip/T_Military_Vest1_Skin1_color.png","Mat_Military_Backpack_1":"Equip/T_Military_Backpack1_color_skin1.png",
	"Mat_Military_Gloves_1":"Equip/T_Military_Gloves1_color_skin1.png","Mat_Military_Pouches_1":"Equip/T_Military_Pouches1_Skin1_color.png"}
const CLIPS := {"Idle":["Idle.fbx",true],"Walk":["Walk.FBX",true],"Run":["Run.FBX",true],"CrouchWalk":["Crouch_Walk.FBX",true],"Jump":["Jump.FBX",false],"Talk":["Talk.FBX",true],"Death":["Death.fbx",false],"RiflePose":["Rifle_Pose.FBX",false]}

func load_fbx(path: String) -> Node3D:
	var doc := FBXDocument.new()
	var state := FBXState.new()
	if doc.append_from_file(path,state)!=OK: return null
	return doc.generate_scene(state)

func own(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
		own(child,root)

func _init() -> void:
	var dir := ""
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--dir="): dir = value.get_slice("=",1)
	var scene := load_fbx(dir.path_join("SK.fbx"))
	if scene==null:
		print("SURVIVOR ERROR")
		quit(1)
		return
	for player in scene.find_children("*","AnimationPlayer",true,false):
		player.get_parent().remove_child(player)
		player.free()
	var cache := {}
	for mesh in scene.find_children("*","MeshInstance3D",true,false):
		if not KEEP.has(str(mesh.name)):
			mesh.get_parent().remove_child(mesh)
			mesh.free()
			continue
		mesh.visible = KEEP[str(mesh.name)]
		for surface in range(mesh.mesh.get_surface_count()):
			var old: BaseMaterial3D = mesh.mesh.surface_get_material(surface)
			var paint := StandardMaterial3D.new()
			paint.resource_name = old.resource_name
			paint.roughness = 1.0
			var file := dir.path_join("Textures").path_join(str(TEXTURES.get(old.resource_name,"")))
			if TEXTURES.has(old.resource_name) and FileAccess.file_exists(file):
				if not cache.has(file):
					var image := Image.load_from_file(file)
					image.convert(Image.FORMAT_RGB8)
					var ratio := minf(1.0,float(LIMIT)/float(maxi(image.get_width(),image.get_height())))
					image.resize(int(image.get_width()*ratio),int(image.get_height()*ratio),Image.INTERPOLATE_LANCZOS)
					image.generate_mipmaps()
					cache[file] = ImageTexture.create_from_image(image)
				paint.albedo_texture = cache[file]
			else: print("SURVIVOR no texture for ",old.resource_name)
			mesh.mesh.surface_set_material(surface,paint)
	var rig: Skeleton3D = scene.find_children("*","Skeleton3D",true,false)[0]
	var player := AnimationPlayer.new()
	player.name = "Animations"
	scene.add_child(player)
	var library := AnimationLibrary.new()
	for title in CLIPS:
		var source := load_fbx(dir.path_join(CLIPS[title][0]))
		if source==null:
			print("SURVIVOR clip missing ",title)
			continue
		var from: AnimationPlayer = source.find_children("*","AnimationPlayer",true,false)[0]
		var clip: Animation = from.get_animation(from.get_animation_list()[0]).duplicate()
		var kept := 0
		for track in range(clip.get_track_count()-1,-1,-1):
			var bone := str(clip.track_get_path(track)).get_slice(":",1)
			if rig.find_bone(bone)<0 or bone=="root": clip.remove_track(track) # IK palīgkauli; sakne paliek uz vietas (kustību dod spēle)
			else:
				clip.track_set_path(track,NodePath(str(scene.get_path_to(rig))+":"+bone))
				kept += 1
		clip.loop_mode = Animation.LOOP_LINEAR if CLIPS[title][1] else Animation.LOOP_NONE
		library.add_animation(title,clip)
		print("SURVIVOR clip ",title," length ",clip.length," tracks ",kept)
		source.free()
	player.add_animation_library("",library)
	scene.name = "Survivalist"
	own(scene,scene)
	var packed := PackedScene.new()
	print("SURVIVOR pack ",packed.pack(scene)," save ",ResourceSaver.save(packed,"res://assets/models/survivalist.scn",ResourceSaver.FLAG_COMPRESS))
	quit()

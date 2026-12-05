extends RefCounted
const ShaderLibrary = preload("res://scripts/shader_library.gd")
# Original articulated models, vegetation geometry and PBR material setup.
var game: Node3D
var cache := {}
var aimed_pose=preload("res://scripts/aim_pose.gd").new()
var poses = preload("res://scripts/character_pose.gd").new()
const Gait := preload("res://scripts/gait.gd")
var pistols = preload("res://scripts/pistol_model.gd").new()
var finish = preload("res://scripts/character_finish.gd").new()
var model_fixes = preload("res://scripts/model_fixes.gd").new()

func pbr(asset: String, scale_value: float = 1.0) -> StandardMaterial3D:
	var key := asset + str(scale_value)
	if cache.has(key):
		return cache[key]
	var mat := StandardMaterial3D.new()
	for suffix in ["diff", "nor_gl", "rough"]:
		var path = "res://assets/textures/" + asset + "_" + suffix + ".jpg"
		if FileAccess.file_exists(path):
			var img := Image.new()
			img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))
			img.generate_mipmaps()
			var tex := ImageTexture.create_from_image(img)
			if suffix == "diff": mat.albedo_texture = tex
			elif suffix == "nor_gl":
				mat.normal_enabled = true
				mat.normal_texture = tex
				mat.normal_scale = 0.65
			else: mat.roughness_texture = tex
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * scale_value
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	cache[key] = mat
	return mat

func ellipsoid(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 16
	sphere.rings = 10
	mesh.mesh = sphere
	mesh.scale = size
	mesh.position = pos
	mesh.material_override = game.material(color)
	parent.add_child(mesh)
	return mesh

func joint(parent: Node3D, title: String, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = title
	node.position = pos
	parent.add_child(node)
	return node

var wardrobe = preload("res://scripts/wardrobe.gd").new()
const ReloadMotion := preload("res://scripts/reload_motion.gd")
func _init() -> void:
	wardrobe.art = self # wardrobe.gd militia(): auduma faktūra no fabric_normal()

func person(parent: Node3D, color: Color) -> Node3D:
	var root := joint(parent,"Character",Vector3.ZERO)
	var soldier := color==Color("575b4b")
	var kind := "istrebikelis" if soldier and game.guards.size()==0 else "cekists" if soldier else "partizans"
	if soldier and not str(game.get("guard_cast")).is_empty() and game.get("guard_cast")!=null: kind = str(game.guard_cast) # Kabile: sargu modeļi pēc lomas (game.gd)
	root.set_meta("cast",kind)
	var body: Node3D = load("res://assets/models/"+kind+".scn").instantiate()
	body.name = "Body"
	body.rotation.y = PI
	root.add_child(body)
	model_fixes.apply(body,kind)
	for mesh in body.find_children("*","MeshInstance3D",true,false):
		if str(mesh.name).begins_with("SleeveFP"): mesh.hide()
		for surface in range(mesh.mesh.get_surface_count()):
			var material: Material = mesh.mesh.surface_get_material(surface)
			if material is StandardMaterial3D:
				var finish: StandardMaterial3D = material.duplicate()
				finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				if material.resource_name.begins_with("Skin"):
					finish.roughness = 0.72
					finish.metallic_specular = 0.28
					finish.normal_scale = 0.35
				elif material.resource_name.begins_with("Eye"):
					finish.albedo_color = Color("c5bfb0")
					finish.roughness = 0.16
				elif material.resource_name.begins_with("Iris"):
					finish.albedo_color = Color("52645b") if kind=="partizans" else Color("574a36")
					finish.roughness = 0.22
				elif material.resource_name.contains("Wool"):
					finish.normal_scale = 0.42
					finish.metallic_specular = 0.12
				mesh.set_surface_override_material(surface,finish)
			if material is StandardMaterial3D and material.resource_name=="CapGrey":
				var cloth: StandardMaterial3D = material.duplicate()
				cloth.albedo_color = Color("626657")
				cloth.normal_enabled = true
				cloth.normal_texture = fabric_normal()
				cloth.normal_scale = 0.22
				cloth.uv1_triplanar = true
				cloth.uv1_scale = Vector3.ONE*18
				cloth.metallic_specular = 0.12
				mesh.set_surface_override_material(surface,cloth)
	finish_cloth(body)
	finish_face(body)
	stitch_cap(body)
	finish.apply(body,kind)
	far_details(body)
	var anim: AnimationPlayer = body.find_child("AnimationPlayer",true,false)
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for name in anim.get_animation_list():
		if name.ends_with("Idle") or name.ends_with("Carry") or name.ends_with("Crawl"): anim.get_animation(name).loop_mode = Animation.LOOP_LINEAR
	anim.play("CharacterArmature|Idle")
	anim.advance(0)
	root.set_meta("animation",anim)
	root.set_meta("skeleton",body.find_child("Skeleton3D",true,false))
	var torso := joint(root,"Torso",Vector3(0,0.98,0))
	var weapon := joint(torso,"Weapon",Vector3(0.10,0.24,-0.02))
	weapon.set_meta("weapon_kind", "ppsh" if kind=="cekists" else "mosin" if kind=="istrebikelis" else "kar98")
	weapon_model(weapon,false)
	var knife := joint(root,"Knife",Vector3.ZERO)
	knife_model(knife)
	knife.hide()
	animate(root,0,0,false,false,0,0,false,0)
	return root

# 0.99.33: katram tēlam ~30 atsevišķu tīklu (pogas, āķi, acis, zobi, aproce), katrs — savs zīmēšanas izsaukums un ēnu kartē
# vēl viens. Tālāk par DETAIL_RANGE m tie ir pikseļa lielumā, tāpēc tos nezīmē; ēnu tie nemet nekad.
const DETAIL_RANGE := 30.0
const DETAIL_PARTS := ["CoatButton","CoatHook","Eyeball","Iris","Pupil","helper-","Cockade","Armband","Holster","MapCase","ShoulderStrap"]
# 0.99.36 (lietotājs: „kāpēc sāk bremzēt”): sīkās daļas ar vienādu materiālu (6 pogas, 3 āķi, abas varavīksnenes, abas
# zīlītes) — katra bija atsevišķs tīkls ar savu skeleta apstrādi un zīmēšanas izsaukumu. Tās apvieno vienā tīklā katrā grupā:
# tās pašas virsotnes, tie paši kauli un svari, tas pats materiāls — izskats un kustība nemainās. Apvieno pēc tam, kad tēls
# ir apģērbts (wardrobe.gd dress() slēpj daļas pēc nosaukuma) — pirmajā pozā spēlē (pose_due()); apslēptās daļas nepievieno.
# Jaunais tīkls saglabā nosaukuma sākumu (Coat…, Iris…, Pupil…), lai meklēšana pēc nosaukuma strādā kā līdz šim.
const MERGE_PARTS := ["CoatButton","CoatHook","Iris","Pupil"]
func merge_parts(root: Node3D) -> void:
	root.set_meta("parts_merged",true)
	var groups := {}
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		var title := str(mesh.name)
		if not MERGE_PARTS.any(func(part): return title.begins_with(part)): continue
		if mesh.skin==null or not mesh.visible or not (mesh.mesh is ArrayMesh) or mesh.mesh.get_surface_count()!=1 or mesh.mesh.get_blend_shape_count()>0: continue
		var key := [mesh.get_parent(),mesh.skin,mesh.skeleton,mesh.get_active_material(0),mesh.mesh.surface_get_format(0),mesh.visibility_range_end,mesh.cast_shadow,mesh.transform,mesh.layers]
		if not groups.has(key): groups[key] = []
		groups[key].append(mesh)
	for key in groups:
		var parts: Array = groups[key]
		if parts.size()<2: continue
		var joined: Array = []
		joined.resize(Mesh.ARRAY_MAX)
		var used := 0
		var ok := true
		for part in parts:
			var arrays: Array = part.mesh.surface_get_arrays(0)
			for slot in range(Mesh.ARRAY_MAX):
				var value: Variant = arrays[slot]
				if value==null: continue
				if slot==Mesh.ARRAY_INDEX:
					var shifted := PackedInt32Array(value)
					for i in range(shifted.size()): shifted[i] += used
					value = shifted
				if joined[slot]==null: joined[slot] = value.duplicate()
				else: joined[slot].append_array(value)
			if arrays[Mesh.ARRAY_INDEX]==null: ok = false
			used += (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if not ok: continue
		var first: MeshInstance3D = parts[0]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,joined,[],{},first.mesh.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		mesh.surface_set_material(0,first.get_active_material(0))
		var node := MeshInstance3D.new()
		node.name = str(first.name)+"_kopa"
		node.mesh = mesh
		node.skin = first.skin
		node.transform = first.transform
		node.cast_shadow = first.cast_shadow
		node.visibility_range_end = first.visibility_range_end
		node.visibility_range_end_margin = first.visibility_range_end_margin
		node.layers = first.layers
		first.get_parent().add_child(node)
		node.skeleton = node.get_path_to(first.get_node(first.skeleton))
		for part in parts:
			part.get_parent().remove_child(part)
			part.queue_free()

func far_details(body: Node3D) -> void:
	for mesh in body.find_children("*","MeshInstance3D",true,false):
		var name := str(mesh.name)
		if not DETAIL_PARTS.any(func(part): return name.begins_with(part)): continue
		mesh.visibility_range_end = DETAIL_RANGE
		mesh.visibility_range_end_margin = 2.0
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

const AIM_POINTS := {
	"kar98":[Vector3(-0.013,0.029,-0.25),Vector3(-0.013,0.0139,-0.707),Vector3(-0.012,-0.07,0.372)],
	"kar98s":[Vector3(-0.013,0.029,-0.25),Vector3(-0.013,0.0139,-0.707),Vector3(-0.012,-0.07,0.372)], # tā pati šautene ar optiku, novietota kā kar98
	"mosin":[Vector3(0.018,0.004,-0.05),Vector3(0.018,-0.017,-0.665),Vector3(0.018,-0.09,0.565)],
	"ppsh":[Vector3(0.006,0.043,-0.105),Vector3(0.006,0.004,-0.52),Vector3(0.006,-0.05,0.305)],
	"mp40":[Vector3(0,0.014,-0.03),Vector3(0,0.021,-0.385),Vector3(0,-0.07,0.42)],
	# StG 44 (0.99.15, pārmērīts modelī): tēmēkļa iegriezums 0,079–0,083 pie z −0,155, grauda virsotne 0,082 pie z −0,575 (aploka
	# augša 0,091). Līdz tam bija (0,054; −0,13) un (0,085; −0,565): līnija gāja 2,5° uz augšu, un grauds rādīja virs trāpījuma vietas.
	"stg44":[Vector3(0,0.069,-0.155),Vector3(0,0.082,-0.575),Vector3(0,-0.05,0.33)],
	# DP-27: modeļa ass ir pie x = 0,03; tēmēklis 0,038 pie z 0,13, grauds 0,036 pie z −0,52 (mērīts modelī).
	"dp27":[Vector3(0.03,0.026,0.13),Vector3(0.03,0.036,-0.52),Vector3(0.03,-0.02,0.48)],
	"mg34":[Vector3(0,0.05,-0.01),Vector3(0,0.055,-0.68),Vector3(0,-0.05,0.43)]}
# Pirmās personas rokas: tas pats kurjera modelis, redzamas tikai plaukstas un piedurknes. Pistoli tur viena roka.
func add_first_person_hands(root: Node3D, one_handed: bool) -> void:
	var hands: Node3D = load("res://assets/models/partizans.scn").instantiate()
	hands.name = "FirstPersonHands"
	hands.rotation.y = PI
	hands.position = Vector3(0,-1.64,0.46)
	root.add_child(hands)
	for m in hands.find_children("*","MeshInstance3D",true,false):
		var title := str(m.name)
		m.visible = (title.begins_with("Hand_") or title.begins_with("SleeveFP")) and not (one_handed and (title=="Hand_l" or title=="SleeveFP_L"))
		# 0.99.23: rokas ir ādas (skinned) modelis, kura robežkaste ir miera pozā — pie kameras tā ir aiz skata, un Godot rokas
		# nogrieza (skatā no acīm plaukstas uz ieroča lielākoties nebija redzamas). Robežkaste — ap visu ieroci un rokām.
		m.custom_aabb = AABB(Vector3(-1.5,-2.5,-1.5),Vector3(3,4,3))
	finish_cloth(hands)
	model_fixes.apply_first_person(hands)
	finish.apply(hands,"partizans")
	# Vēsturiskajā misijā spēlētāja piedurknes ir viņa tēla krekla krāsās.
	if game.player!=null and is_instance_valid(game.player.model) and game.player.model.has_meta("look"): wardrobe.sleeves(hands,game.player.model.get_meta("look"))
	root.set_meta("fp_rig",hands.find_child("Skeleton3D",true,false))

func weapon_model(root: Node3D, pistol: bool) -> void:
	root.set_meta("pistol",pistol)
	for key in ["reload_mag","reload_dirty"]: root.remove_meta(key) # pārlādēšanas daļas pieder vecajam modelim
	root.set_meta("aim_basis",Basis.IDENTITY)
	if pistol:
		root.set_meta("front_sight",Vector3(0,0.053,-0.19))
		root.set_meta("rear_sight",Vector3(0,0.053,0))
	for child in root.get_children():
		child.free()
	if not pistol:
		var kind: String = root.get_meta("weapon_kind","kar98")
		var held: Node3D = load("res://assets/models/"+kind+".scn").instantiate()
		root.add_child(held)
		finish.weapon(held,kind)
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/"+kind+".json"))
		for key in ["grip_r","grip_l","muzzle","front_sight"]:
			var values: Array = info[key]
			root.set_meta(key,Vector3(values[0],values[1],values[2]))
		root.set_meta("grip_r",Vector3(0,-0.04,0.06))
		if kind in ["kar98","kar98s"]: root.set_meta("grip_l",root.get_meta("grip_l")+Vector3(0,0,0.03))
		# Mosina modelis ir garāks (laides gals pie z = 0,565): laides kakls un priekšloža vieta mērīti modelī.
		if kind=="mosin":
			root.set_meta("grip_r",Vector3(0.018,-0.055,0.28))
			root.set_meta("grip_l",Vector3(0.018,-0.052,-0.12))
		if kind=="ppsh": root.set_meta("grip_l",Vector3(0.006,-0.04,-0.29))
		# Tēmēkļa iegriezums, grauda virsotne un laides gala vidus, mērīti modeļos (ieroča telpa, metri).
		if AIM_POINTS.has(kind):
			root.set_meta("rear_sight",AIM_POINTS[kind][0])
			root.set_meta("front_sight",AIM_POINTS[kind][1])
			root.set_meta("butt",AIM_POINTS[kind][2])
		if root.name=="SightWeapon":
			var front := Vector3(-0.013,0.007,-0.707)
			var rear := Vector3(-0.013,0.041,-0.30)
			# Citiem ieročiem tēmēkļi ir citur nekā Kar98k: ņem modelī mērītās vietas.
			if kind!="kar98" and AIM_POINTS.has(kind):
				rear = AIM_POINTS[kind][0]+Vector3(0,0.012,0)
				front = AIM_POINTS[kind][1]
			root.set_meta("front_sight",front)
			root.set_meta("rear_sight",rear)
			root.set_meta("aim_basis",Basis(Quaternion((front-rear).normalized(),Vector3.FORWARD)))
			var steel: StandardMaterial3D = game.material(Color("202522"))
			steel.roughness = 0.85
			steel.metallic = 0.4
			game.box(root,front-Vector3(0,0.005,0),Vector3(0.0035,0.01,0.007),Color("202522"),false).material_override = steel
			var notch := SurfaceTool.new()
			notch.begin(Mesh.PRIMITIVE_TRIANGLES)
			for side in [-1,1]:
				var polygon := [Vector3(side*0.023,0,0),Vector3(side*0.006,0,0),Vector3(0,-0.009,0),Vector3(side*0.023,-0.018,0)]
				for depth in [-0.004,0.004]:
					for vertex in [0,1,2,0,2,3]: notch.add_vertex(rear+polygon[vertex]+Vector3(0,0,depth))
			notch.generate_normals()
			var blade := MeshInstance3D.new()
			blade.name = "RearNotch"
			blade.mesh = notch.commit()
			steel.cull_mode = BaseMaterial3D.CULL_DISABLED
			blade.material_override = steel
			root.add_child(blade)
			game.box(root,rear-Vector3(0,0.019,0),Vector3(0.046,0.004,0.016),Color("202522"),false).material_override = steel
			add_first_person_hands(root,false)
		return
	var metal := Color("343a39")
	var wood := Color("61472f")
	if pistol:
		# Kurjeram (vācu bruņojums) Walther P38, pārējiem TT-33; modeļi pēc īsto pistoļu izmēriem.
		pistols.build(root,"p38" if root.get_meta("weapon_kind","kar98")=="kar98" else "tt33")
		if root.name=="SightWeapon": add_first_person_hands(root,true)
		return
	else:
		game.box(root, Vector3(0, 0, -0.02 if root.name=="SightWeapon" else 0.14), Vector3(0.065, 0.11, 0.30 if root.name=="SightWeapon" else 0.56), wood, false)
		game.box(root, Vector3(0, 0.025, -0.13), Vector3(0.058, 0.07, 0.45), metal, false)
		var barrel = game.cylinder(root, Vector3(0, 0.025, -0.48), 0.018, 0.018, 0.5, metal)
		barrel.rotation.x = PI / 2
		game.box(root, Vector3(0.05, 0.025, -0.05), Vector3(0.08, 0.02, 0.025), metal, false)
		game.box(root, Vector3(0, -0.07, -0.1), Vector3(0.045, 0.09, 0.09), metal, false)
		game.box(root, Vector3(0, 0.065, -0.68), Vector3(0.02, 0.055, 0.03), metal, false)
	var sight_y := 0.083 if not pistol else 0.044
	var sight_z := 0.025 if not pistol else 0.0
	for side in [-1,1]:
		game.box(root,Vector3(side*0.021,sight_y,sight_z),Vector3(0.018,0.019,0.022),metal,false)
	if pistol:
		game.box(root,Vector3(0,0.045,-0.19),Vector3(0.009,0.016,0.014),metal,false)
	else:
		game.box(root,Vector3(0,-0.105,0.08),Vector3(0.018,0.018,0.12),metal,false)
		game.box(root,Vector3(0,-0.08,0.14),Vector3(0.018,0.06,0.018),metal,false)
		for z in [-0.32,-0.48]:
			game.box(root,Vector3(0,0.0,z),Vector3(0.075,0.08,0.018),metal,false)
		var sling = game.box(root,Vector3(0.045,-0.20,-0.12),Vector3(0.018,0.026,0.7),Color("342a1d"),false)
		sling.rotation.x = 0.12
	for child in root.get_children():
		if child is MeshInstance3D and child.material_override.albedo_color == metal:
			child.material_override.metallic = 0.75
			child.material_override.roughness = 0.32
		elif child is MeshInstance3D and child.material_override.albedo_color==wood:
			var grain := ShaderMaterial.new()
			grain.shader = ShaderLibrary.fetch("gunwood")
			child.material_override = grain

	if root.name=="SightWeapon":
		for side in [-1,1]:
			var grip := Vector3(0,-0.065,0.11) if side==1 else Vector3(-0.035,-0.04,-0.30 if not pistol else 0.025)
			var elbow := Vector3(side*0.18,-0.35,0.03)
			var sleeve = game.cylinder(root,(grip+elbow)/2,0.065,0.045,grip.distance_to(elbow),Color("525b3a"))
			sleeve.basis = Basis(Quaternion(Vector3.UP,(grip-elbow).normalized()))
			ellipsoid(root,grip,Vector3(0.085,0.07,0.12),Color("ae947a"))
			for finger in range(4):
				ellipsoid(root,grip+Vector3(0.032,0.024,-0.035+finger*0.022),Vector3(0.022,0.06,0.018),Color("bca48c"))

# Guļus šāvēja (savējā) poza: ķermeņa slīpums pret stobra asi, ieroča vieta tēla telpā (x — pa labi, y — galvas virzienā,
# z — mīnus ir uz augšu no zemes), krūšu pacēlums uz elkoņiem. Skaitļi piemeklēti pēc kadriem un fotogrāfijām — autora izvēle.
const PRONE_SKEW := 0.22
const PRONE_GUN := Vector3(0.20,0.80,-0.10)
const PRONE_BORE := 0.29 # stobra ass augstums virs zemes uz divkājas, m
const PRONE_STOCK := Vector3(0,-0.03,0.30) # kreisās plaukstas vieta uz laides (ieroča telpa)
# 0.99.30 pozu biežums pēc attāluma (lietotājs: „spēle ļoti bremzē”). Mērīts Kabilē naktī: tēlu skriptu fizikas daļa ~11 ms
# no 16,7 ms kadra, no tā biedri ~8 ms; viens animate() ~0,2–0,3 ms (skelets, IK GDScript valodā). Tāpēc tēla pozu katrā fizikas
# solī rēķina tikai tuvu kamerai; tālāk — retāk (intervāli — spēles iecere): līdz 6 m katru soli (60/s), līdz 20 m ik 2. (30/s),
# līdz 50 m ik 3. (20/s), tālāk ik 6., ārpus redzesloka (tālāk par 8 m) ik 8. Vienā animate() ~0,20 ms ejot (pirksti 0,05, gaita
# 0,04, siksna 0,04, kājas 0,03, tvēriens 0,03), tēmējot ~0,49 ms (aim_pose.gd 0,24) — mērīts konteinerā. Kustība, redze un šaušana — katru soli kā līdz šim.
# pose_due() izsauc tēla _physics_process sākumā (ally.gd, guard.gd); ja šajā solī poza izlaižama, animate(), sit() un fit_arm()
# šim tēlam šajā solī neko nedara, un izlaistais laiks pieskaitās nākamajai reizei. Spēlētāja tēls, testi un kadru uzņemšana — vienmēr.
# 0.99.33 (lietotājs: Kabilē bremzē; mērīts lietotāja klēpjdatorā i7-8650U + MX130, 43 tēli pie pagastmājas): tēlu pozas
# joprojām bija lielākā laika daļa. Tāpēc: (1) vienam tēlam pozu rēķina ne biežāk kā reizi zīmētajā kadrā — lēnā datorā pie
# 30 kadriem/s fizika iet 2 soļus kadrā, un pirmā poza netika parādīta nemaz; (2) attāluma pakāpes biežākas (15/30/60 m);
# (3) tālāk par SHADOW_FAR tēls nemet ēnu (ēnu karte ir zemas izšķirtspējas, un tālu tēla ēna nav saskatāma).
# Kā līdz šim: kustība, redze un šaušana — katru soli; spēlētāja tēls, testi un kadru uzņemšana — vienmēr pilni.
const POSE_STEPS := [[6.0,1],[15.0,2],[30.0,3],[60.0,4]]
const POSE_FAR := 6
const POSE_HIDDEN := 10
const DETAIL_FAR := 12.0
const SHADOW_FAR := 38.0 # m; zemajā kvalitātē. Augstajā (Forward+) — SHADOW_FAR_HIGH
const SHADOW_FAR_HIGH := 70.0
const SHADOW_HYSTERESIS := 4.0
func pose_due(root: Node3D, delta: float) -> void:
	if game==null or game.test_mode or not game.active() or root.get_meta("controlled",false): return
	if not root.has_meta("parts_merged"): merge_parts(root)
	var camera: Camera3D = game.get_viewport().get_camera_3d()
	if camera==null: return
	var gap := camera.global_position.distance_to(root.global_position)
	root.set_meta("pose_gap",gap)
	shadow_lod(root,gap)
	var every := POSE_FAR
	for step in POSE_STEPS:
		if gap<=float(step[0]): every = int(step[1]); break
	if gap>8.0 and not camera.is_position_in_frustum(root.global_position+Vector3.UP): every = POSE_HIDDEN
	var frame := Engine.get_process_frames()
	var again: bool = int(root.get_meta("pose_frame",-1))==frame # šajā zīmētajā kadrā poza jau rēķināta
	if not again and (every<=1 or (Engine.get_physics_frames()+root.get_instance_id())%every==0):
		root.set_meta("pose_frame",frame)
		return
	root.set_meta("pose_skip_tick",Engine.get_physics_frames())
	root.set_meta("pose_wait",float(root.get_meta("pose_wait",0.0))+delta)
	var rig: Variant = root.get_meta("skeleton") if root.has_meta("skeleton") else null # get_meta(…,null) bez šīs meta izdrukā kļūdu katrā solī (0.99.33)
	if rig is Node: rig.set_meta("pose_skip_tick",Engine.get_physics_frames())

# Ēnu LOD: tālu tēla virsmas ēnu nemet. Virsmu sarakstu atjauno, kad stāvoklis mainās (ierocis var būt nomainīts).
func shadow_lod(root: Node3D, gap: float) -> void:
	var far_at: float = SHADOW_FAR_HIGH if RenderingServer.get_current_rendering_method()=="forward_plus" else SHADOW_FAR
	var was_far: bool = root.get_meta("shadow_far",false)
	var far: bool = gap>far_at+SHADOW_HYSTERESIS if not was_far else gap>far_at-SHADOW_HYSTERESIS
	if far==was_far: return
	root.set_meta("shadow_far",far)
	for node in root.find_children("*","GeometryInstance3D",true,false):
		var item := node as GeometryInstance3D
		if far:
			if item.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: continue
			item.set_meta("shadow_was",item.cast_shadow)
			item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif item.has_meta("shadow_was"):
			item.cast_shadow = int(item.get_meta("shadow_was"))
			item.remove_meta("shadow_was")

# 0.99.33 domāšanas LOD: tēls, kas ir tālāk par THINK_NEAR gan no kameras, gan no spēlētāja, savu loģiku (redze, mērķi,
# šaušana, ceļš) rēķina ik otro fizikas soli ar uzkrāto laiku; starp tiem tikai turpina kustību ar to pašu ātrumu
# (think_glide()). Testos un kadru uzņemšanā — katru soli. Lietotāja klēpjdatorā Kabilē pie ēkas 43 tēli ar AI ~60 ms kadrā.
const THINK_NEAR := 25.0
const THINK_EVERY := 2
func think_skip(body: Node3D) -> bool:
	if game==null or game.test_mode or not game.active() or THINK_EVERY<=1: return false
	if (Engine.get_physics_frames()+body.get_instance_id())%THINK_EVERY==0: return false
	var camera: Camera3D = game.get_viewport().get_camera_3d()
	var near: float = body.global_position.distance_to(game.player.global_position)
	if camera!=null: near = minf(near,camera.global_position.distance_to(body.global_position))
	return near>THINK_NEAR

func think_glide(body: CharacterBody3D, delta: float) -> void:
	if Vector2(body.velocity.x,body.velocity.z).length_squared()<0.0001 and body.is_on_floor(): return
	body.velocity.y -= 20.0*delta
	body.move_and_slide()

func pose_skipped(node: Node) -> bool:
	return int(node.get_meta("pose_skip_tick",-1))==Engine.get_physics_frames()

# 0.99.34: tēla virziens bez guļus slīpuma (animate() guļošam pieskaita PRONE_SKEW). Plūstošam pagriezienam (guard.gd, ally.gd)
# jāsāk no šī — ja sāktu no rotation.y ar slīpumu, slīpums katrā solī krātos un guļošais grieztos.
func facing_yaw(root: Node3D) -> float:
	if root.has_meta("skew_yaw") and is_equal_approx(root.rotation.y,float(root.get_meta("skew_yaw"))): return float(root.get_meta("skew_base"))
	return root.rotation.y

func animate(root: Node3D, phase: float, movement: float, crouch: bool, aim: bool, recoil: float, reload_progress: float, dead: bool, delta: float) -> void:
	if pose_skipped(root): return
	if root.has_meta("pose_wait"):
		delta += float(root.get_meta("pose_wait"))
		root.remove_meta("pose_wait")
	if dead:aim=false;reload_progress=0;recoil=0
	root.set_meta("recoil_now",recoil)
	var grapple: bool = root.get_meta("grapple",false)
	var prone: bool = root.get_meta("prone",false)
	var clock: float = float(root.get_meta("pose_clock",0.0))+delta
	root.set_meta("pose_clock",clock)
	# 0.99.34 (lietotāja atsūtītie tēlu uzlabojumi): pagrieziena ātrums (rad/s, nogludināts) — krūšu un galvas inercei
	# un pēdu pārlikšanai, griežoties uz vietas (character_pose.gd). Ar pozu LOD delta ietver izlaistos soļus (pose_wait).
	var last_yaw: float = float(root.get_meta("prev_yaw",root.rotation.y))
	var turn_now := clampf(wrapf(root.rotation.y-last_yaw,-PI,PI)/maxf(delta,0.001),-6.0,6.0)
	var turn_vel: float = lerpf(float(root.get_meta("turn_vel",0.0)),turn_now,minf(1.0,delta*11.0))
	root.set_meta("prev_yaw",root.rotation.y)
	root.set_meta("turn_vel",turn_vel)
	# 0.99.34: lēciens — kājas pievelk pakāpeniski (air_weight); piezemējoties ceļi īsi ieliecas (landing_dip).
	var airborne: bool = root.get_meta("airborne",false) and not dead and not prone
	var air_weight: float = move_toward(float(root.get_meta("air_weight",0.0)),1.0 if airborne else 0.0,delta*10.0)
	root.set_meta("air_weight",air_weight)
	var landing_dip: float = float(root.get_meta("landing_dip",0.0))
	if root.get_meta("was_airborne",false) and not airborne: landing_dip = 1.0
	landing_dip = move_toward(landing_dip,0.0,delta*4.2)
	root.set_meta("was_airborne",airborne)
	root.set_meta("landing_dip",landing_dip)
	# 0.99.34: trāpījuma satrūkšanās — hit_flinch uzliek 1.0 trāpījumā (guard.gd, ally.gd, combat.gd hurt()), te tā izdziest.
	var hit_flinch: float = move_toward(float(root.get_meta("hit_flinch",0.0)),0.0,delta*4.5)
	if hit_flinch>0.0 or root.has_meta("hit_flinch"): root.set_meta("hit_flinch",hit_flinch)
	crouch = crouch or grapple
	var crouch_weight: float = move_toward(float(root.get_meta("crouch_weight",0.0)),1.0 if crouch else 0.0,delta*6.5)
	root.set_meta("crouch_weight",crouch_weight)
	var prone_weight: float = move_toward(float(root.get_meta("prone_weight",1.0 if prone and not root.get_meta("controlled",false) else 0.0)),1.0 if prone else 0.0,delta*2.8)
	root.set_meta("prone_weight",prone_weight)
	var own: bool = root.get_meta("controlled",false)
	var dip := -0.11*sin(landing_dip*PI)*(1.0-prone_weight)*(1.0-crouch_weight*0.6)
	root.position.y = lerpf(-0.45*crouch_weight+dip,0.32 if own else 0.2,prone_weight) # savējais guļ zemāk: viņu redz no malas; 0.99.34 pietupiens 0,45 m (bija 0,58)
	# Guļus tēlu nogulda uz vēdera. Līdz 0.99.2 to darīja tikai spēlētāja tēlam — savējie (ložmetējnieks slēpnī) palika
	# stāvus pacelti gaisā ar stobru pret debesīm. "lying" atceras, ka tēls bija noguldīts, lai pieceļoties to iztaisnotu.
	if root.get_meta("controlled",false) or prone_weight>0.0 or root.get_meta("lying",false):
		# Savējais aiz ieroča guļ ieslīpi (PRONE_SKEW): ķermenis pa kreisi no stobra ass, laide pie labā pleca — kā ložmetējnieks fotogrāfijās.
		# Slīpumu pieskaita virzienam, ko devis tēla saimnieks. Ja saimnieks virzienu šajā kadrā nav uzlicis no jauna (kritušais),
		# ņem iepriekš doto — citādi slīpums krātos un guļošais grieztos pa riņķi (kļūda 0.99.4).
		if not own:
			var given: float = root.rotation.y
			if root.has_meta("skew_yaw") and is_equal_approx(given,float(root.get_meta("skew_yaw"))): given = float(root.get_meta("skew_base"))
			root.rotation.y = given+PRONE_SKEW*smoothstep(0,1,prone_weight)
			root.set_meta("skew_base",given); root.set_meta("skew_yaw",root.rotation.y)
		root.rotation.x = -PI/2*smoothstep(0,1,prone_weight)
		root.position.x = sin(root.rotation.y)*0.55*prone_weight
		root.position.z = cos(root.rotation.y)*0.55*prone_weight
		root.set_meta("lying",prone_weight>0.0)
	var anim: AnimationPlayer = root.get_meta("animation")
	var skeleton: Skeleton3D = root.get_meta("skeleton")
	skeleton.reset_bone_poses()
	var clip := "Idle"
	if movement > 0.1: clip = "Run_Carry" if movement > 1.1 else "Walk_Carry"
	if aim: clip = "Walk_Carry"
	if root.get_meta("prone",false): clip = "Crawl"
	# 0.99.34: pārlādējot paliek stāvēšanas/iešanas pamats (agrāk "PickUp" noliecā visu ķermeni); rokas liek reload_hands().
	if root.get_meta("knife_mode",false): clip = "MeleeStrike"+["A","B","C"][int(root.get_meta("knife_variant",0))%3]
	# Guļus kritušais paliek guļot (savējais slēpnī), nevis pieceļas, lai kristu.
	var still_down: bool = prone and not own and (dead or movement<0.1)
	if dead and not (prone and not own): clip = "Death"
	clip = "CharacterArmature|" + clip
	if anim.assigned_animation != clip: anim.play(clip, 0.0 if root.get_meta("knife_mode",false) else 0.18)
	anim.advance(delta * (0.75 if crouch else 1.0))
	if aim and movement<0.1 and not dead and reload_progress<=0 and recoil<0.5: anim.seek(0.25,true)
	if still_down: anim.seek(0.0,true) # guļ mierīgi, nevis rāpo uz vietas
	if root.get_meta("knife_mode",false) and not dead: anim.seek(float(root.get_meta("knife_progress",0.0)),true)
	skeleton.set_bone_pose_scale(skeleton.find_bone("Head"),Vector3.ONE)
	# 0.99.32 (lietotājs: „kakli ir neproporcionāli gari”): aizstāvju modeļiem kakls garš (to sedza mēteļa apkakle). Bez mēteļa
	# (wardrobe.gd undress(), meta neck_drop) kakla kaulu nolaiž — galva, seja un kakls nolaižas kopā; miera poza nemainās, tāpēc
	# acs vietas aprēķini (get_bone_global_rest(Head)) paliek pareizi.
	if root.has_meta("neck_drop"):
		var neck := skeleton.find_bone("Neck")
		if neck>=0 and skeleton.get_bone_parent(neck)>=0:
			var down: Vector3 = skeleton.get_bone_global_rest(skeleton.get_bone_parent(neck)).basis.inverse()*Vector3(0,-float(root.get_meta("neck_drop")),0)
			skeleton.set_bone_pose_position(neck,skeleton.get_bone_rest(neck).origin+down)
	var held_gun: Node3D = root.get_node("Torso/Weapon")
	var equipment: int=root.get_meta("equipment",0)
	held_gun.visible = not dead and equipment<2
	if root.has_node("BackRifle"):root.get_node("BackRifle").visible=root.get_meta("back_primary",equipment!=0)

	# Carry across the chest; shoulder the stock only while aiming.
	var aim_target := 1.0 if aim and reload_progress<=0 and not grapple else 0.0
	var aim_weight: float = move_toward(float(root.get_meta("aim_weight",0.0)),aim_target,delta*6.0)
	root.set_meta("aim_weight",aim_weight)
	var pose_weight := smoothstep(0,1,aim_weight)
	# Gaita: faktiskais ātrums (m/s) nosaka iegurņa kustību un rumpja noliekumu; ierocis un brīvās rokas seko krūtīm.
	var pace_target: float = 0.0 if dead or grapple else float(root.get_meta("gait_speed",4.5 if movement>1.1 else movement*1.5))
	# 0.99.34: bremzē lēnāk nekā ieskrienas, lai apstājoties pēdas neslīd atpakaļ kā uz ledus.
	var pace_was: float = float(root.get_meta("gait_now",pace_target))
	var pace: float = move_toward(pace_was,pace_target,delta*(12.0 if pace_target>pace_was else 7.5))
	root.set_meta("gait_now",pace)
	var gait_amount := clampf(pace/0.8,0,1)*(1.0-prone_weight)
	var chest_shift := Vector3.ZERO if dead else gait_body(root,skeleton,phase,pace,crouch,gait_amount,1.0-pose_weight)
	var swing_l: Vector3 = chest_shift+Gait.arm_swing(pace,fposmod(phase/TAU,1.0),true)*gait_amount
	var swing_r: Vector3 = chest_shift+Gait.arm_swing(pace,fposmod(phase/TAU,1.0),false)*gait_amount
	# 0.99.34 dzīvīgums: elpošana, galvas apskatīšanās, pagrieziena inerce. Pozu LOD: tikai tuvu kamerai (DETAIL_FAR, kā pirksti
	# un seja) — tālumā nav saskatāms, bet katrs kaula pagrieziens maksā laiku (Kabile, 0.99.33).
	var detail: bool = own or float(root.get_meta("pose_gap",0.0))<=DETAIL_FAR
	var breath: Vector2 = Gait.breath(clock,pace,aim) if detail and not dead else Vector2.ZERO
	var idle_blend := (1.0-gait_amount)*(1.0-prone_weight)
	var carry_pos := Vector3(0.05,0.25,-0.25)
	var shoulder_pos := Vector3(0.19,0.74 if root.get_meta("cast")=="partizans" else 0.54,-0.27)
	var carry_rotation := Quaternion.from_euler(Vector3(0,PI/2,-0.12))
	var shoulder_rotation := Quaternion.from_euler(Vector3(recoil*0.09,0,0)) # 0.99.34: atsitiens jūtamāks (bija 0,05)
	if held_gun.get_meta("pistol",false):
		carry_pos = Vector3(0.16,0.10,-0.24)
		shoulder_pos = Vector3(0.05,0.39,-0.48)
		carry_rotation = Quaternion.from_euler(Vector3(-0.65,0,0))
	held_gun.position = carry_pos.lerp(shoulder_pos,pose_weight)
	held_gun.quaternion = carry_rotation.slerp(shoulder_rotation,pose_weight)
	held_gun.position.z += recoil*0.045*pose_weight
	held_gun.position.y += breath.x*0.25*idle_blend # 0.99.34: ierocis viegli šūpojas līdz ar elpu
	# Pārlādējot ierocis nāk krūšu priekšā, stobrs uz priekšu un augšup, sasvērts pret to roku, kas strādā (reload_motion.gd).
	var reload_plan := {}
	if reload_progress>0.0 and not dead and prone_weight<0.5:
		reload_plan = reload_pose(held_gun,1.0-clampf(reload_progress,0,1))
		var lift: float = reload_plan.weight
		var hold := Vector3(0.05,0.22,-0.36) if held_gun.get_meta("pistol",false) else Vector3(0.06,0.30,-0.30)
		held_gun.position = held_gun.position.lerp(hold,lift)
		held_gun.quaternion = held_gun.quaternion.slerp(Quaternion.from_euler(Vector3(0.22+float(reload_plan.pitch),0,float(reload_plan.roll))),lift)
	held_gun.position += chest_shift
	# Guļus: spēlētājs ieroci nes sāņus (rāpošanai); savējais slēpnī tur to taisni uz priekšu pie labā pleca.
	held_gun.position = held_gun.position.lerp(Vector3(0.29,0.52,-0.12) if own else PRONE_GUN,prone_weight)
	held_gun.quaternion = held_gun.quaternion.slerp(Quaternion.from_euler(Vector3(PI/2,0,0.45 if own else -PRONE_SKEW)),prone_weight)
	# Savējais guļ uz elkoņiem: mugura un krūtis paceltas, galva pie tēmēkļa; kritušais guļ plakaniski.
	var propped := 0.0 if own or dead else prone_weight
	turn_bone(root,skeleton,"Spine",Vector3.RIGHT,0.14*propped)
	turn_bone(root,skeleton,"Head",Vector3.RIGHT,(0.0 if dead else lerpf(1.35,0.60,propped))*prone_weight)
	turn_bone(root,skeleton,"Chest",Vector3.RIGHT,lerpf(0.12,0.22,propped)*prone_weight)
	skeleton.set_meta("elbows_down",propped) # character_pose.gd arm(): elkoņi balstās uz zemes
	if propped>0.0:
		# Ierocis nolikts pēc pleca: laides gals pie labā pleca, stobrs līmenī uz divkājas skata virzienā.
		var carrier := root.get_parent() as Node3D
		var ahead: Vector3 = (carrier.global_basis*Basis(Vector3.UP,root.rotation.y-PRONE_SKEW*smoothstep(0,1,prone_weight))*Vector3.FORWARD).normalized()
		var across := ahead.cross(Vector3.UP).normalized()
		var shoulder_at: Vector3 = skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone("UpperArm.R")).origin
		var butt: Vector3 = held_gun.get_meta("butt",Vector3(0,-0.05,0.40))
		var laid := Transform3D(Basis.looking_at(ahead,Vector3.UP),Vector3.ZERO)
		var butt_at := Vector3(shoulder_at.x,carrier.global_position.y+PRONE_BORE+butt.y,shoulder_at.z)+ahead*0.04-across*0.10
		laid.origin = butt_at-laid.basis*butt
		held_gun.global_transform = held_gun.global_transform.interpolate_with(laid,propped)
	bipod(held_gun,propped>0.5)

	if not dead:
		# 0.99.34: elpošana (krūtis, pleci), miera stāvoklī galva lēni apskatās; pagriežoties krūtis un galva atpaliek un sasveras.
		if detail:
			turn_bone(root,skeleton,"Chest",Vector3.RIGHT,breath.x*(1.0-prone_weight))
			if idle_blend>0.05:
				turn_bone(root,skeleton,"Shoulder.L",Vector3.FORWARD,breath.y*idle_blend)
				turn_bone(root,skeleton,"Shoulder.R",Vector3.FORWARD,-breath.y*idle_blend)
				if not aim and not grapple:
					var scan := sin(clock*0.47)*0.07+sin(clock*1.13)*0.025
					turn_bone(root,skeleton,"Head",Vector3.UP,scan*idle_blend)
					turn_bone(root,skeleton,"Head",Vector3.RIGHT,-breath.x*0.5*idle_blend)
			var lag := clampf(turn_vel*0.055,-0.24,0.24)*(1.0-prone_weight)
			if absf(lag)>0.002:
				turn_bone(root,skeleton,"Spine",Vector3.UP,-lag*0.45)
				turn_bone(root,skeleton,"Chest",Vector3.UP,-lag*0.55)
				turn_bone(root,skeleton,"Head",Vector3.UP,lag*0.65)
				turn_bone(root,skeleton,"Chest",Vector3.FORWARD,clampf(turn_vel*0.032,-0.14,0.14)*gait_amount)
		# 0.99.34: atsitiens pleciem un galvai, trāpījuma satrūkšanās, pārlādējot skatās uz ieroci.
		if recoil>0.01:
			var kick := clampf(recoil,0.0,1.0)
			turn_bone(root,skeleton,"Chest",Vector3.RIGHT,-0.07*kick*pose_weight)
			turn_bone(root,skeleton,"Head",Vector3.RIGHT,0.04*kick*pose_weight)
		if hit_flinch>0.01:
			var flinch := sin(hit_flinch*PI)*0.24
			turn_bone(root,skeleton,"Spine",Vector3.RIGHT,-flinch*0.6)
			turn_bone(root,skeleton,"Chest",Vector3.UP,flinch*0.45)
			turn_bone(root,skeleton,"Head",Vector3.RIGHT,flinch*0.4)
		if not reload_plan.is_empty():
			var looking := float(reload_plan.get("weight",0.0))
			turn_bone(root,skeleton,"Chest",Vector3.RIGHT,0.08*looking)
			turn_bone(root,skeleton,"Head",Vector3.RIGHT,0.22*looking)
		if crouch and not prone:
			turn_bone(root,skeleton,"Spine",Vector3.RIGHT,-0.10*crouch_weight)
			turn_bone(root,skeleton,"Chest",Vector3.RIGHT,-0.14*crouch_weight)
			turn_bone(root,skeleton,"Head",Vector3.RIGHT,0.14*crouch_weight)
		turn_bone(root,skeleton,"Spine",Vector3.UP,-0.65*pose_weight*(1-prone_weight))
		turn_bone(root,skeleton,"Head",Vector3.UP,0.65*pose_weight*(1-prone_weight))
		if root.get_meta("knife_mode",false):
			var strike: float = sin(float(root.get_meta("knife_progress",0.0))*PI)
			turn_bone(root,skeleton,"Chest",Vector3.UP,strike*(0.14 if int(root.get_meta("knife_variant",0))%2==0 else -0.14))
		if root.get_meta("cast")=="partizans":
			var shoulder_bone := skeleton.find_bone("Shoulder.R")
			var shoulder_pose := skeleton.get_bone_global_pose(shoulder_bone)
			shoulder_pose.origin.y += 0.15*pose_weight*(1-prone_weight)
			skeleton.set_bone_global_pose(shoulder_bone,shoulder_pose)
		# Nesot ierocis karājas siksnā: labā plauksta guļ uz laides kakla no augšas, kreisā balsta priekšložu.
		var slung: bool = not held_gun.get_meta("pistol",false) and pose_weight<0.5 and prone_weight<0.5
		if held_gun.get_meta("pistol",false):
			hold_pistol(skeleton,held_gun)
			# Brīvā kreisā roka nolaista gar sānu.
			fit_arm(skeleton,"L",root.to_global(Vector3(-0.25,0.80,0.02)+swing_l))
		else:
			hold_grip(skeleton,"R",held_gun,held_gun.get_meta("grip_r"),slung)
			# Guļus pie ložmetēja kreisā plauksta tur laidi pie pleca, nevis stobra apvalku.
			hold_grip(skeleton,"L",held_gun,PRONE_STOCK if prone and not own and not dead and prone_weight>0.5 else held_gun.get_meta("grip_l"))
		# Pārlādēšana: plaukstas uz magazīnu, kabatu, aizslēgu (reload_motion.gd); otra paliek uz tvēriena.
		if not reload_plan.is_empty(): reload_hands(skeleton,held_gun,reload_plan)
		else: reload_parts(held_gun,{})
	if not dead:align_aim_eye(root,skeleton,held_gun,pose_weight*(1-prone_weight))
	var knife: Node3D = root.get_node("Knife")
	if grapple and not dead:
		held_gun.hide()
		fit_arm(skeleton,"L",game.dog.visual.mouth_position())
		fit_arm(skeleton,"R",root.to_global(Vector3(0.25,1.10,-0.15)))
	knife.visible = (root.get_meta("knife_mode",false) or equipment==2) and not dead
	if knife.visible:
		held_gun.hide()
		var progress: float = root.get_meta("knife_progress",0.0)
		var ready := Vector3(0.24,1.10,-0.15)
		var raised := Vector3(0.29,1.34,-0.08)
		var impact := Vector3(-0.06,0.93,-0.42)
		if grapple:
			impact = root.to_local(game.dog.visual.mouth_position()+Vector3(0.18,0.25,-0.10).rotated(Vector3.UP,game.player.yaw))
			raised = impact+Vector3(0.18,0.36,0.22)
			if prone:
				raised = root.to_local(root.to_global(impact)+Vector3(0.08,0.22,0.08).rotated(Vector3.UP,game.player.yaw))
				ready = root.to_local(root.to_global(impact)+Vector3(0.20,0.06,0.18).rotated(Vector3.UP,game.player.yaw))
		if progress<0.28: knife.position = ready.lerp(raised,smoothstep(0,0.28,progress))
		elif progress<0.5: knife.position = raised.lerp(impact,smoothstep(0.28,0.5,progress))
		else: knife.position = impact.lerp(ready,smoothstep(0.5,1.0,progress))
		knife.rotation = Vector3(-0.15,0,-0.18)
		if prone: knife.basis = root.global_basis.inverse()*Basis(Vector3.UP,game.player.yaw)*Basis.from_euler(Vector3(-0.15,0,-0.18))
		fit_arm(skeleton,"R",knife.to_global(Vector3(0,0.095,0)))
		var fist := skeleton.find_bone("Fist.R")
		var fist_pose := skeleton.get_bone_global_pose(fist)
		fist_pose.basis = (skeleton.global_basis.inverse()*knife.global_basis).orthonormalized()*Basis(Vector3.RIGHT,PI)
		skeleton.set_bone_global_pose(fist,fist_pose)
		var support := root.to_global(Vector3(-0.28,0.95,-0.30))
		var dog: Node = game.combat.gripper() if game.combat!=null else null
		if dog!=null and dog.visual!=null: support = dog.visual.mouth_position()
		fit_arm(skeleton,"L",support)
	if equipment>=2 and not grapple and not root.get_meta("knife_mode",false):
		fit_arm(skeleton,"L",root.to_global(Vector3(-0.28,0.88,-0.03)+swing_l))
		if equipment==3:fit_arm(skeleton,"R",root.to_global(Vector3(0.28,0.88,-0.03)+swing_r))
		else:
			knife.position=Vector3(0.3,0.95,-0.18);knife.rotation=Vector3(-0.2,0,-0.2)
			fit_arm(skeleton,"R",knife.to_global(Vector3(0,0.09,0)))
	if root.has_meta("uniform_segments"):
		for segment in root.get_meta("uniform_segments"):
			var a: Vector3 = root.to_local(skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone(segment.a)).origin)
			var b: Vector3 = root.to_local(skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone(segment.b)).origin)
			var direction := (b-a).normalized()
			segment.mesh.position = (a+b)/2
			segment.mesh.basis = Basis(Quaternion(Vector3.UP,direction)).scaled(Vector3(segment.radius,a.distance_to(b)+0.16,segment.radius))
	if root.has_node("FaceDetails"):
		var face_anchor := skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone("Head")).origin
		root.get_node("FaceDetails").global_position = face_anchor
	if root.has_node("PeriodCap"):
		var head_world := skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone("Head")).origin
		root.get_node("PeriodCap").global_position = head_world+Vector3.UP*0.235
	if not dead:
		poses.legs(root,skeleton,phase,movement,crouch,prone)
	# 0.99.30: pirkstu kauli, zobi, seja un sejas formu indeksi — kešoti tēla metadatos (agrāk katrā izsaukumā 30 find_bone ar
	# teksta formatēšanu, divi find_child pa visu ķermeni un sejas formu nosaukumu salīdzināšana). Tālāk par DETAIL_FAR m no
	# kameras pirkstus un sejas izteiksmi nerēķina (nav redzami) — paliek iepriekšējie.
	if not root.has_meta("finger_bones"):
		var found := []
		for side in ["l","r"]:
			for digit in range(1,6):
				for segment in range(1,4):
					var bone := skeleton.find_bone("finger%d_%d.%s" % [digit,segment,side])
					if bone>=0: found.append([bone,side,digit,segment])
		root.set_meta("finger_bones",found)
	for entry in (root.get_meta("finger_bones") if detail else []):
		var finger: int = entry[0]
		var side: String = entry[1]
		var digit: int = entry[2]
		var segment: int = entry[3]
		var curl := 0.45 if digit==1 else 0.9
		# Garo ieroci tur ciešā tvērienā: pirksti apliecas ap laidi, īkšķis pārliecas pāri. Mēlītes pirksts iztaisnots tikai tēmējot.
		var bend := [0.8,1.0,1.0]
		var one_handed: bool = held_gun.get_meta("pistol",false) and held_gun.visible
		var trigger: bool = side=="r" and digit==2 and (aim or one_handed)
		if one_handed and side=="l": curl = 0.25 if digit==1 else 0.35
		if trigger: curl = lerpf(0.28,1.0,clampf(recoil*2,0,1))
		if knife.visible: curl = 0.5 if digit==1 else 1.08
		elif grapple and side=="l": curl = 0.35+sin(clock*7)*0.08
		elif reload_progress>0: curl *= 0.5+0.5*absf(sin(reload_progress*PI*2))
		elif not trigger: bend = [1.0,2.0,2.0] if digit==1 else [1.1,1.5,1.2]
		curl_finger(skeleton,finger,side,curl*bend[segment-1])
	if not root.has_meta("face_parts"):
		var body_node: Node = root.get_node("Body")
		var teeth_found := []
		for teeth_name in ["helper-upper-teeth","helper-lower-teeth"]:
			var teeth = body_node.find_child(teeth_name,true,false)
			if teeth!=null: teeth_found.append(teeth)
		var face_found: MeshInstance3D = body_node.find_child("FaceMesh",true,false)
		var shapes := []
		if face_found!=null:
			for index in range(face_found.get_blend_shape_count()):
				var label := str(face_found.mesh.get_blend_shape_name(index))
				if label.begins_with("blink") or label in ["frown","squint","jaw_open"]: shapes.append([index,"blink" if label.begins_with("blink") else label])
		root.set_meta("face_parts",{"teeth":teeth_found,"face":face_found,"shapes":shapes})
	var parts: Dictionary = root.get_meta("face_parts")
	for teeth in parts.teeth:
		if is_instance_valid(teeth): teeth.visible = grapple
	var face: MeshInstance3D = parts.face
	if detail and face!=null and is_instance_valid(face):
		for shape in parts.shapes:
			var index: int = shape[0]
			var label: String = shape[1]
			if label=="blink": face.set_blend_shape_value(index,maxf(0,1.0-absf(fposmod(clock,4.3)-4.16)/0.09))
			elif label=="frown": face.set_blend_shape_value(index,0.55 if aim or grapple else 0.08)
			elif label=="squint": face.set_blend_shape_value(index,0.35 if aim else 0.12)
			elif label=="jaw_open": face.set_blend_shape_value(index,(0.12+0.08*sin(clock*8)) if grapple else 0.025)

	if not dead and not prone and not grapple and equipment<2 and reload_progress<=0 and pose_weight>0:
		aimed_pose.apply(root,self,pose_weight)
	update_sling(root,skeleton,held_gun,pose_weight<0.5 and prone_weight<0.5)
	if dead and not (prone and not own): fallen_pose(root,skeleton,delta) # guļus kritušais paliek, kā gulējis
	elif root.has_meta("fallen_time"): root.remove_meta("fallen_time")

# Ložmetēja divkāja: guļus šāvējam atlocīta līdz zemei, citādi nav redzama (modelī divkājas nav).
func bipod(gun: Node3D, down: bool) -> void:
	var legs: Node3D = gun.get_node_or_null("Bipod")
	if legs==null:
		if not down or not (gun.get_meta("weapon_kind","") in ["mg34","dp27"]): return
		legs = Node3D.new(); legs.name = "Bipod"; gun.add_child(legs)
		legs.position = Vector3(0,-0.02,-0.52)
		for side in [-1.0,1.0]:
			var leg := MeshInstance3D.new()
			var rod := CylinderMesh.new(); rod.top_radius = 0.007; rod.bottom_radius = 0.007; rod.height = BIPOD_LEG; rod.radial_segments = 6
			leg.mesh = rod; leg.material_override = game.material(Color("1d201e"))
			leg.rotation = Vector3(0.12,0,side*0.38) # kājas izplestas uz sāniem un mazliet uz priekšu
			leg.position = leg.basis*Vector3(0,-BIPOD_LEG*0.5,0)
			legs.add_child(leg)
			var foot := MeshInstance3D.new()
			var shoe := BoxMesh.new(); shoe.size = Vector3(0.035,0.006,0.03)
			foot.mesh = shoe; foot.material_override = leg.material_override
			foot.position = leg.basis*Vector3(0,-BIPOD_LEG,0)
			legs.add_child(foot)
	legs.visible = down
const BIPOD_LEG := 0.33

# Kritušā poza: krišanas animācija visiem ir viena (uz vēdera), tāpēc pēc tās ķermeni pagriež un locekļus saliec dažādi.
# Veidu (0–4) dod tēla numurs: 0 — uz vēdera; 1 — uz muguras ar izplestām rokām; 2 — uz sāna ar pievilktiem ceļiem;
# 3 — uz vēdera, viena roka un kāja sāņus; 4 — uz muguras, viens celis saliekts, roka pāri krūtīm.
const FALLEN_KINDS := 5
func fallen_kind(root: Node3D) -> int:
	return int(root.get_meta("fallen_kind",root.get_parent().get_instance_id()%FALLEN_KINDS if root.get_parent()!=null else 0))

func fallen_pose(root: Node3D, rig: Skeleton3D, delta: float) -> void:
	var kind := fallen_kind(root)
	var time: float = float(root.get_meta("fallen_time",0.0))+delta
	root.set_meta("fallen_time",time)
	var weight := smoothstep(0.55,1.25,time) # sāk griezties krišanas beigās
	if weight<=0.0: return
	if kind==0:
		settle(root,rig,weight,time)
		return
	# Ķermeņa garenass (no gurniem uz galvu) tēla telpā: ap to veļ uz muguras vai sāna.
	var hips := rig.get_bone_global_pose(rig.find_bone("Hips"))
	var head := rig.get_bone_global_pose(rig.find_bone("Head"))
	var along: Vector3 = root.global_basis.inverse()*(rig.global_basis*(head.origin-hips.origin))
	along.y = 0
	if along.length()<0.05: return
	along = along.normalized()
	var across := Vector3.UP.cross(along)
	var roll: float = [0.0,PI,PI*0.5,0.0,PI][kind]
	if roll!=0.0:
		turn_bone(root,rig,"Hips",along,roll*weight)
		if kind==2: # uz sāna: gurni paceļas par pusi plecu platuma, lai plecs neiegrimtu zemē
			var lifted := rig.get_bone_global_pose(rig.find_bone("Hips"))
			lifted.origin += rig.global_basis.inverse()*root.global_basis*Vector3(0,0.12*weight,0)
			rig.set_bone_global_pose(rig.find_bone("Hips"),lifted)
	var bends: Array = [[],
		[["UpperArm.L",Vector3.UP,0.9],["UpperArm.R",Vector3.UP,-0.9],["UpperLeg.L",Vector3.UP,0.25],["Head",along,0.5]],
		[["UpperLeg.L",across,1.0],["UpperLeg.R",across,0.7],["LowerLeg.L",across,-1.3],["LowerLeg.R",across,-1.0],["Chest",across,0.35],["UpperArm.R",across,0.8]],
		[["UpperArm.L",Vector3.UP,1.2],["UpperLeg.R",Vector3.UP,-0.8],["LowerLeg.R",Vector3.UP,1.2],["Spine",Vector3.UP,0.35],["Head",Vector3.UP,-0.6]],
		[["UpperLeg.R",across,-0.9],["LowerLeg.R",across,1.5],["UpperArm.L",Vector3.UP,0.4],["LowerArm.R",Vector3.UP,1.3],["Head",along,-0.6]]][kind]
	for bend in bends: turn_bone(root,rig,str(bend[0]),bend[1],float(bend[2])*weight)
	settle(root,rig,weight,time)

# Kritušā rokas un kājas guļ uz zemes: katram locekļa posmam (augšdelms, apakšdelms, augšstilbs, apakšstilbs) galu
# noliek LIMB_REST virs virsmas zem tā — zemes vai kastes/akmens (līdz LIMB_STEP augstam), ja loceklis krīt uz tā.
# Virsmu meklē ar staru lejup (1. slānis); pēc krišanas tā vairs nemainās, tāpēc to iegaumē (fallen_ground).
const LIMB_CHAINS := [["UpperArm.L","LowerArm.L"],["LowerArm.L","Fist.L"],["UpperArm.R","LowerArm.R"],["LowerArm.R","Fist.R"],
	["UpperLeg.L","LowerLeg.L"],["LowerLeg.L","LowerLeg.L_end"],["UpperLeg.R","LowerLeg.R"],["LowerLeg.R","LowerLeg.R_end"]]
const LIMB_REST := 0.06
const LIMB_STEP := 0.9
func settle(root: Node3D, rig: Skeleton3D, weight: float, time: float) -> void:
	var base := root.global_position
	var cache: Dictionary = root.get_meta("fallen_ground",{})
	if cache.get("at",Vector3.INF).distance_to(base)>0.2: cache = {"at":base}
	for number in range(LIMB_CHAINS.size()):
		var from_bone := rig.find_bone(LIMB_CHAINS[number][0])
		var to_bone := rig.find_bone(LIMB_CHAINS[number][1])
		if from_bone<0 or to_bone<0: continue
		var pose := rig.get_bone_global_pose(from_bone)
		var from: Vector3 = rig.global_transform*pose.origin
		var to: Vector3 = rig.global_transform*rig.get_bone_global_pose(to_bone).origin
		var length := from.distance_to(to)
		if length<0.02: continue
		var surface := base.y
		if cache.has(number): surface = float(cache[number])
		elif game!=null and game.combat!=null and root.is_inside_tree():
			var hit: Dictionary = game.combat.ray(to+Vector3.UP*1.2,to-Vector3.UP*1.5,1)
			if not hit.is_empty() and absf(float(hit.position.y)-base.y)<=LIMB_STEP: surface = float(hit.position.y)
			if time>1.4: cache[number] = surface
		var drop := clampf(surface+LIMB_REST-from.y,-length*0.98,length*0.98)
		var flat := Vector3(to.x-from.x,0,to.z-from.z)
		if flat.length()<0.01: flat = root.global_basis.z
		var wanted := flat.normalized()*sqrt(maxf(0.0,length*length-drop*drop))+Vector3.UP*drop
		var now_local := (rig.global_basis.inverse()*(to-from)).normalized()
		var want_local := (rig.global_basis.inverse()*wanted).normalized()
		if now_local.dot(want_local)>0.9999 or now_local.dot(want_local)<-0.999: continue
		var turn := Quaternion(now_local,want_local)
		pose.basis = Basis(Quaternion.IDENTITY.slerp(turn,weight))*pose.basis
		rig.set_bone_global_pose(from_bone,pose)
	root.set_meta("fallen_ground",cache)

# Pirksta saliekšana uz plaukstas pusi. Kaulu miera stāvokļa pagriezieni pirkstiem atšķiras,
# tāpēc ass tiek aprēķināta no plaukstas ģeometrijas un miera pagrieziens tiek saglabāts.
func curl_finger(skeleton: Skeleton3D, bone: int, side: String, angle: float) -> void:
	var axes: Dictionary = skeleton.get_meta("finger_axes",{})
	if not axes.has(bone):
		var fist := skeleton.get_bone_global_rest(skeleton.find_bone("Fist."+side.to_upper())).origin
		var index := skeleton.get_bone_global_rest(skeleton.find_bone("finger2_1."+side)).origin-fist
		var little := skeleton.get_bone_global_rest(skeleton.find_bone("finger5_1."+side)).origin-fist
		var palm := index.cross(little).normalized()*(-1.0 if side=="l" else 1.0)
		var rest := skeleton.get_bone_global_rest(bone)
		var axis := rest.basis.y.normalized().cross(palm)
		var local := (rest.basis.orthonormalized().inverse()*axis).normalized() if axis.length()>0.01 else Vector3.RIGHT
		axes[bone] = [skeleton.get_bone_rest(bone).basis.get_rotation_quaternion(),local]
		skeleton.set_meta("finger_axes",axes)
	skeleton.set_bone_pose_rotation(bone,axes[bone][0]*Quaternion(axes[bone][1],angle))

# Plaukstas kaula orientācija skeleta telpā: pirksti vērsti virzienā along, delna — virzienā palm.
# Īstais delnas virziens kaula koordinātēs katram modelim atšķiras, tāpēc to nolasa no pirkstu pamatnēm.
func hand_basis(skeleton: Skeleton3D, side: String, along: Vector3, palm: Vector3) -> Basis:
	var key := "hand_frame_"+side
	if not skeleton.has_meta(key):
		var rest := skeleton.get_bone_global_rest(skeleton.find_bone("Fist."+side.to_upper()))
		var index := skeleton.get_bone_global_rest(skeleton.find_bone("finger2_1."+side)).origin-rest.origin
		var little := skeleton.get_bone_global_rest(skeleton.find_bone("finger5_1."+side)).origin-rest.origin
		var middle := skeleton.get_bone_global_rest(skeleton.find_bone("finger3_1."+side)).origin-rest.origin
		var inverse := rest.basis.orthonormalized().inverse()
		var local_along := (inverse*middle).normalized()
		var local_palm := inverse*(index.cross(little).normalized()*(-1.0 if side=="l" else 1.0))
		local_palm = (local_palm-local_along*local_palm.dot(local_along)).normalized()
		skeleton.set_meta(key,Basis(local_along,local_palm,local_along.cross(local_palm)).inverse())
	var a := along.normalized()
	var p := (palm-a*palm.dot(a)).normalized()
	var frame: Basis = skeleton.get_meta(key)
	return Basis(a,p,a.cross(p))*frame

# Gaitas ķermeņa kustība (skaitļi — gait.gd): iegurnis šūpojas un griežas līdzi soļiem, krūtis griežas pretī,
# rumpis noliecas uz priekšu atbilstoši ātrumam. Atgriež krūšu nobīdi tēla telpā.
func gait_body(root: Node3D, rig: Skeleton3D, phase: float, pace: float, crouch: bool, amount: float, upright: float) -> Vector3:
	if amount<=0.0: return Vector3.ZERO
	var chest := rig.find_bone("Chest")
	var before := root.to_local(rig.global_transform*rig.get_bone_global_pose(chest).origin)
	var turn := fposmod(phase/TAU,1.0)
	var direction: Vector3 = root.get_meta("move_local",Vector3.FORWARD)
	var forward := clampf(-direction.normalized().z,0,1) if direction.length()>0.01 else 1.0
	var tilt := Gait.lean(pace)*forward*upright*amount
	var hips := rig.find_bone("Hips")
	var pose := rig.get_bone_global_pose(hips)
	pose.origin += rig.global_basis.inverse()*root.global_basis*(Gait.pelvis_shift(pace,crouch,turn)*amount+Vector3(0,0,0.15*tilt))
	rig.set_bone_global_pose(hips,pose)
	var swing := Gait.pelvis_turn(pace,crouch,turn)*amount*forward
	turn_bone(root,rig,"Hips",Vector3.UP,swing.x)
	turn_bone(root,rig,"Hips",Vector3.FORWARD,swing.y)
	turn_bone(root,rig,"Hips",Vector3.RIGHT,-0.40*tilt)
	turn_bone(root,rig,"Spine",Vector3.RIGHT,-0.30*tilt)
	turn_bone(root,rig,"Chest",Vector3.RIGHT,-0.30*tilt)
	# Pleci griežas pretī iegurnim: ejot tikai izlīdzina, skrienot — pāri pretējā pusē (paraugā pleci ±0,25 rad, iegurnis ∓0,17).
	turn_bone(root,rig,"Chest",Vector3.UP,-swing.x*lerpf(0.85,2.4,Gait.run_share(pace)))
	turn_bone(root,rig,"Chest",Vector3.FORWARD,-swing.y*0.8)
	turn_bone(root,rig,"Head",Vector3.RIGHT,0.55*tilt)
	# Ja kāda kāja savu soli neaizsniedz, iegurnis nolaižas tik, cik trūkst (ne vairāk par 15 cm).
	var lower := minf(poses.pelvis_drop(root,rig,phase,pace,crouch),0.15)
	if lower>0.0:
		pose = rig.get_bone_global_pose(hips)
		pose.origin += rig.global_basis.inverse()*root.global_basis*Vector3(0,-lower,0)
		rig.set_bone_global_pose(hips,pose)
	return root.to_local(rig.global_transform*rig.get_bone_global_pose(chest).origin)-before

# Sēdus poza mašīnā (vehicle.gd): augšstilbi uz priekšu, apakšstilbi lejup. Saucama pēc animate().
# Ja dots stūres centrs (pasaules koordinātēs), plaukstas ir uz stūres un ierocis nav rokās.
func sit(root: Node3D, wheel: Vector3 = Vector3.INF) -> void:
	if pose_skipped(root): return
	var rig: Skeleton3D = root.get_meta("skeleton")
	for side in ["L","R"]:
		turn_bone(root,rig,"UpperLeg."+side,Vector3.RIGHT,SIT_THIGH)
		turn_bone(root,rig,"LowerLeg."+side,Vector3.RIGHT,SIT_SHIN)
	if wheel!=Vector3.INF:
		root.get_node("Torso/Weapon").hide()
		fit_arm(rig,"L",wheel+root.global_basis*Vector3(-0.16,0.02,0))
		fit_arm(rig,"R",wheel+root.global_basis*Vector3(0.16,0.02,0))
const SIT_THIGH := 1.4
const SIT_SHIN := -1.3

func turn_bone(root: Node3D, rig: Skeleton3D, title: String, axis: Vector3, angle: float) -> void:
	var bone := rig.find_bone(title)
	var pose := rig.get_bone_global_pose(bone)
	var local_axis := (rig.global_basis.inverse()*root.global_basis*axis).normalized()
	pose.basis = Basis(local_axis,angle)*pose.basis
	rig.set_bone_global_pose(bone,pose)

# Pistoles tvēriens ar labo roku: plauksta gar stobru, delna no labās puses pret spalu, locītava aiz spala.
const PISTOL_WRIST := Vector3(0.016,0.017,0.066)
func hold_pistol(skeleton: Skeleton3D, gun: Node3D) -> void:
	var frame := gun.global_basis.orthonormalized()
	var direction := frame*Vector3.FORWARD
	var palm := frame*Vector3.LEFT
	var grip: Vector3 = gun.get_meta("grip_r",Vector3(0,-0.06,0.045))
	fit_arm(skeleton,"R",gun.to_global(grip+PISTOL_WRIST))
	var index := skeleton.find_bone("Fist.R")
	var pose := skeleton.get_bone_global_pose(index)
	pose.basis = hand_basis(skeleton,"r",(skeleton.global_basis.inverse()*direction).normalized(),(skeleton.global_basis.inverse()*palm).normalized())
	skeleton.set_bone_global_pose(index,pose)
	skeleton.set_meta("palm_R",gun.to_global(grip))
	skeleton.set_meta("grip_slide_R",Vector3.ZERO)

func hold_grip(skeleton: Skeleton3D, side: String, gun: Node3D, grip: Vector3, over: bool=false) -> void:
	var direction := gun.global_basis*Vector3(1,0,-0.25).normalized()
	var palm := gun.global_basis*Vector3.UP
	var along_offset := 0.065
	var palm_offset := 0.015
	if side=="R":
		# Labā roka tur laides kaklu no apakšas: pirksti iet zem laides prom no pleca un liecas augšup ap otru pusi,
		# delna balsta laidi no apakšas. Virzienu nosaka pleca vieta pret ieroci, tāpēc tas der gan nešanai, gan tēmēšanai.
		var shoulder: Vector3 = skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone("UpperArm.R")).origin
		var reach: Vector3 = gun.global_basis.orthonormalized().inverse()*(gun.to_global(grip)-shoulder)
		var across := Vector3(reach.x,0,reach.z)
		across = across.normalized() if across.length()>0.01 else Vector3.FORWARD
		across = Vector3(clampf(across.x,-0.75,0.75),0,minf(across.z,-0.45)).normalized()
		direction = gun.global_basis.orthonormalized()*across
		palm = gun.global_basis.orthonormalized()*Vector3(across.x*0.6,1,0).normalized()
		along_offset = 0.07
		palm_offset = 0.022
		if over:
			# Roka pāri laidei: delna uz leju, pirksti pārliecas pāri laides kaklam prom no ķermeņa.
			palm = gun.global_basis.orthonormalized()*Vector3(across.x*0.35,-1,0).normalized()
			grip += Vector3(0,OVER_STOCK,0)
	var target := gun.to_global(grip)-direction*along_offset-palm*palm_offset
	target = reach_grip(skeleton,side,target,gun)
	fit_arm(skeleton,side,target)
	var index := skeleton.find_bone("Fist."+side)
	var pose := skeleton.get_bone_global_pose(index)
	var y := (skeleton.global_basis.inverse()*direction).normalized()
	var z := (skeleton.global_basis.inverse()*palm).normalized()
	z = (z-y*z.dot(y)).normalized()
	pose.basis = hand_basis(skeleton,side.to_lower(),y,z)
	skeleton.set_bone_global_pose(index,pose)
	skeleton.set_meta("palm_"+side,skeleton.global_transform*pose.origin+direction*along_offset+(skeleton.global_basis*z).normalized()*palm_offset)

# Ieroča siksna. Nesot tā iet no laides gala pāri labajam plecam, aiz kakla un pāri kreisajam plecam uz priekšložu —
# ierocis karājas siksnā krūšu priekšā. Tēmējot un guļus siksna brīvi nokarājas zem ieroča.
const OVER_STOCK := 0.04
const SLING_POINTS := {"kar98":[Vector3(0,-0.085,0.26),Vector3(0,-0.036,-0.52)],"kar98s":[Vector3(0,-0.085,0.26),Vector3(0,-0.036,-0.52)],"mosin":[Vector3(0.017,-0.10,0.42),Vector3(0.017,-0.05,-0.62)],"ppsh":[Vector3(0,-0.105,0.24),Vector3(0,-0.045,-0.42)],"mp40":[Vector3(0,-0.06,0.38),Vector3(0,-0.04,-0.30)],"stg44":[Vector3(0,-0.08,0.28),Vector3(0,-0.03,-0.42)],"mg34":[Vector3(0,-0.10,0.36),Vector3(0,-0.04,-0.60)]}
func update_sling(root: Node3D, rig: Skeleton3D, gun: Node3D, carried: bool) -> void:
	var sling: MeshInstance3D = root.get_node_or_null("Sling")
	var kind: String = gun.get_meta("weapon_kind","kar98")
	if not gun.visible or gun.get_meta("pistol",false) or not SLING_POINTS.has(kind):
		if sling!=null: sling.hide()
		return
	if sling==null:
		sling = MeshInstance3D.new()
		sling.name = "Sling"
		sling.mesh = ImmediateMesh.new()
		if not cache.has("sling_material"):
			var leather := StandardMaterial3D.new()
			leather.albedo_color = Color("4b3826")
			leather.roughness = 0.82
			leather.cull_mode = BaseMaterial3D.CULL_DISABLED
			cache["sling_material"] = leather
		sling.material_override = cache["sling_material"]
		root.add_child(sling)
	sling.show()
	var rear: Vector3 = root.to_local(gun.to_global(SLING_POINTS[kind][0]))
	var front: Vector3 = root.to_local(gun.to_global(SLING_POINTS[kind][1]))
	var path: Array[Vector3] = [rear]
	if carried:
		var joints: Array[Vector3] = []
		for title in ["UpperArm.R","Neck","UpperArm.L"]:
			joints.append(root.to_local(rig.global_transform*rig.get_bone_global_pose(rig.find_bone(title)).origin))
		var up := Vector3.UP
		var ahead := Vector3.FORWARD
		path.append(joints[0].lerp(joints[1],0.40)+ahead*0.10-up*0.04)
		path.append(joints[0].lerp(joints[1],0.48)+ahead*0.02+up*0.08)
		path.append(joints[1]-ahead*0.125+up*0.04)
		path.append(joints[2].lerp(joints[1],0.48)+ahead*0.02+up*0.08)
		path.append(joints[2].lerp(joints[1],0.40)+ahead*0.10-up*0.04)
	else:
		path.append(rear.lerp(front,0.5)-root.to_local(gun.global_position+gun.global_basis.y.normalized()*0.11)+root.to_local(gun.global_position))
	path.append(front)
	var mesh: ImmediateMesh = sling.mesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var steps := 8
	var count := path.size()
	for segment in range(count-1):
		var before := path[maxi(segment-1,0)]
		var after := path[mini(segment+2,count-1)]
		for step in range(steps+(1 if segment==count-2 else 0)):
			var t := float(step)/steps
			var point: Vector3 = path[segment].cubic_interpolate(path[segment+1],before,after,t)
			var ahead_point: Vector3 = path[segment].cubic_interpolate(path[segment+1],before,after,t+0.05)
			var tangent := (ahead_point-point).normalized()
			var outward := Vector3(point.x,0,point.z+0.02)
			outward = outward.normalized() if outward.length()>0.02 else Vector3.FORWARD
			var across := tangent.cross(outward)
			across = across.normalized() if across.length()>0.05 else tangent.cross(Vector3.UP).normalized()
			var normal := across.cross(tangent).normalized()
			mesh.surface_set_normal(normal)
			mesh.surface_add_vertex(point+across*0.014)
			mesh.surface_set_normal(normal)
			mesh.surface_add_vertex(point-across*0.014)
	mesh.surface_end()

# Atbalsta roka tur priekšložu tur, kur tā aizsniedzas: īsākām rokām tvēriens slīd pa ieroci tuvāk aizslēgam.
# Nobīdi pasaules telpā glabā meta "grip_slide_L"/"grip_slide_R" (labajai rokai tā vienmēr ir nulle).
func reach_grip(skeleton: Skeleton3D, side: String, target: Vector3, gun: Node3D) -> Vector3:
	var slide := 0.0
	var back := gun.global_basis.z.normalized()
	if side=="L":
		var upper := skeleton.find_bone("UpperArm.L")
		var elbow := skeleton.find_bone("LowerArm.L")
		var wrist := skeleton.find_bone("Fist.L")
		var reach := (skeleton.get_bone_global_rest(upper).origin.distance_to(skeleton.get_bone_global_rest(elbow).origin)+skeleton.get_bone_global_rest(elbow).origin.distance_to(skeleton.get_bone_global_rest(wrist).origin))*skeleton.global_basis.get_scale().x*0.985
		var shoulder := skeleton.global_transform*skeleton.get_bone_global_pose(upper).origin
		while slide<0.12 and (target+back*slide).distance_to(shoulder)>reach: slide += 0.004
	skeleton.set_meta("grip_slide_"+side,back*slide)
	return target+back*slide

func fit_arm(skeleton: Skeleton3D, side: String, target_world: Vector3) -> void:
	if pose_skipped(skeleton): return
	poses.arm(skeleton,side,target_world)

func fit_chain(skeleton: Skeleton3D, end: int, chain: Array, target_world: Vector3) -> void:
	var target := skeleton.to_local(target_world)
	# CCD updates real skeletal arms, keeping wrists on separate rifle grips.
	for iteration in range(12):
		for bone in chain:
			var pose := skeleton.get_bone_global_pose(bone)
			var from := skeleton.get_bone_global_pose(end).origin-pose.origin
			var to := target-pose.origin
			if from.length()<0.001 or to.length()<0.001: continue
			pose.basis = Basis(Quaternion(from.normalized(),to.normalized()))*pose.basis
			skeleton.set_bone_global_pose(bone,pose)

func tree_mesh() -> ArrayMesh:
	if cache.has("spruce_mesh"): return cache.spruce_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1948
	for layer in range(10):
		var height := 1.2+layer*0.60
		var length := (1.0-layer/11.0)*2.5
		for branch in range(6):
			var angle := branch*TAU/6+layer*1.7+rng.randf_range(-0.2,0.2)
			var direction := Vector3(sin(angle),-0.18,cos(angle))
			var across := Vector3(cos(angle),0,-sin(angle))*length*0.42
			var center := Vector3(0,height,0)
			var tip := center+direction*length
			# Short crossed needle sprays along a branching bough, photographic atlas UVs.
			for twig in range(3):
				var t := (twig+1)/3.0
				var mid := center.lerp(tip,t)
				var reach := length*(0.52-t*0.30)
				for sign_value in [-1,1]:
					var end: Vector3 = mid+across.normalized()*sign_value*reach+direction.normalized()*reach*0.35
					var width := Vector3.UP*reach*0.32+direction.normalized()*reach*0.22
					var vertices := [mid-width,end-width,end+width,mid+width]
					# Atlanta laukuma malas atstāj ārā: stūros iesniedzas blakus zariņu necaurspīdīgie laukumi (tie bija melnie trijstūri eglēs).
					var uvs := [Vector2(0.04,0.37),Vector2(0.04,0.02),Vector2(0.2,0.02),Vector2(0.2,0.37)]
					for index in [0,1,2,0,2,3]:
						st.set_uv(uvs[index])
						st.add_vertex(vertices[index])
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = ShaderLibrary.fetch("needles")
	for suffix in ["diff","alpha","nor_gl","rough"]:
		var img := Image.new()
		img.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://assets/textures/pine_twig_"+suffix+".jpg"))
		img.generate_mipmaps()
		mat.set_shader_parameter(suffix,ImageTexture.create_from_image(img))
	st.set_material(mat)
	cache.spruce_mesh = st.commit()
	return cache.spruce_mesh

func pine_mesh() -> ArrayMesh:
	if cache.has("pine_mesh"): return cache.pine_mesh
	var arrays := tree_mesh().surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in range(vertices.size()):
		vertices[i] = Vector3(vertices[i].x*1.1,4.2+(vertices[i].y-1.2)*0.55,vertices[i].z*1.1)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	result.surface_set_material(0,tree_mesh().surface_get_material(0))
	cache.pine_mesh = result
	return result

# Tālo koku bildes: vainaga vietā divi krustoti četrstūri ar iepriekš izceptu attēlu (tests/bake_impostors.gd).
# centre — bildes viduspunkta augstums vainaga tīkla telpā, side — kvadrāta mala metros (skaitļi no cepšanas izvades).
const IMPOSTORS := {"spruce":{"centre":3.594,"side":6.065},"pine":{"centre":5.517,"side":6.296}}
func impostor_mesh(kind: String) -> ArrayMesh:
	var key := "impostor_"+kind
	if cache.has(key): return cache[key]
	var spec: Dictionary = IMPOSTORS[kind]
	var half: float = spec.side/2.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn in [0.0,PI/2]:
		var across := Vector3(cos(turn),0,sin(turn))*half
		var corners := [[-1,-1],[1,-1],[1,1],[-1,-1],[1,1],[-1,1]]
		for corner in corners:
			# Normāles vērstas uz augšu un nedaudz uz āru: plakne saņem gaismu kā vainaga virspuse.
			st.set_normal((Vector3.UP+across.normalized()*0.4*corner[0]).normalized())
			st.set_uv(Vector2(0.5+0.5*corner[0],0.5-0.5*corner[1]))
			st.add_vertex(Vector3(0,spec.centre,0)+across*corner[0]+Vector3.UP*half*corner[1])
	var mat := StandardMaterial3D.new()
	var image := Image.new()
	image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/textures/impostors/%s.png" % kind))
	image.generate_mipmaps()
	mat.albedo_texture = ImageTexture.create_from_image(image)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	st.set_material(mat)
	cache[key] = st.commit()
	return cache[key]

func shrub(parent: Node3D, p: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = tree_mesh()
	node.position = p
	node.scale = Vector3(0.55,0.22,0.55)
	node.rotation.y = p.x*2.3
	node.visibility_range_end = 90
	parent.add_child(node)

func stone(parent: Node3D, p: Vector3, size: Vector3) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 18
	sphere.rings = 10
	sphere.radius = 0.5
	sphere.height = 1
	var arrays := sphere.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in range(vertices.size()):
		var v := vertices[i]
		var rough := 1.0+0.13*sin(v.x*25+v.y*11)*cos(v.z*19)+0.09*cos(v.y*31+v.x*8)
		vertices[i] = v*rough
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = p
	node.scale = size
	var mat := ShaderMaterial.new()
	mat.shader = ShaderLibrary.fetch("stone")
	node.material_override = mat
	parent.add_child(node)
	return node

func forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1948
	var transforms: Array[Transform3D] = []
	for i in range(2600):
		var p := Vector3(rng.randf_range(-515, 62), 0, rng.randf_range(-55, 450))
		if i < 200:
			p = Vector3(rng.randf_range(-48, 48), 0, rng.randf_range(-45, 45))
		if p.distance_to(game.FARM) < 18 or p.distance_to(game.BUNKER) < 18 or p.distance_to(game.START) < 5:
			continue
		if p.x > -22 and p.x < 12 and p.z > -32 and p.z < 42: continue
		if p.x > 34 and p.x < 46 and p.z > 20 and p.z < 45: continue
		var nearest: Vector3 = Geometry3D.get_closest_point_to_segment(p, Vector3(-14, 0, 12), game.BUNKER + Vector3(0, 0, 5))
		if nearest.distance_to(p) < 3: continue
		var scale_value := rng.randf_range(0.8, 1.5)
		var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * scale_value)
		transforms.append(Transform3D(basis, p))
		var trunk = game.cylinder(game, p + Vector3.UP * 3.2 * scale_value, 0.23 * scale_value, 0.08, 6.4 * scale_value, Color.WHITE, true)
		trunk.material_override = pbr("bark_brown_01", 0.65)
		trunk.visibility_range_end = 140
	# Chunked MultiMeshes allow visibility culling across the extended map.
	var chunks := {}
	for transform in transforms:
		var key := Vector2i(floori(transform.origin.x / 60), floori(transform.origin.z / 60))
		if not chunks.has(key): chunks[key] = []
		chunks[key].append(transform)
	var mesh := tree_mesh()
	for key in chunks:
		var node := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = chunks[key].size()
		for i in range(mm.instance_count): mm.set_instance_transform(i, chunks[key][i])
		node.multimesh = mm
		game.add_child(node)
	# Understory: many grass tufts in one draw call, gently wind animated.
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for angle in [0.0, 1.1, 2.2]:
		for v in [Vector3(-0.025, 0, 0), Vector3(0.08, 0.45, 0), Vector3(0.025, 0, 0)]:
			blade.add_vertex(v.rotated(Vector3.UP, angle))
	blade.generate_normals()
	var grass_mat := ShaderMaterial.new()
	grass_mat.shader = ShaderLibrary.fetch("grass")
	blade.set_material(grass_mat)
	var grass := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = blade.commit()
	mm.instance_count = 18000
	for i in range(mm.instance_count):
		var p := Vector3(rng.randf_range(-50, 50), 0.01, rng.randf_range(-46, 46))
		if i > 8000: p = Vector3(rng.randf_range(-505, 35), 0.01, rng.randf_range(-30, 440))
		if p.distance_to(game.FARM) < 9 or p.distance_to(game.BUNKER) < 5 or absf(p.x) < 4:
			p.y = -3
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.35, 1)), p))
	grass.multimesh = mm
	game.add_child(grass)

func details() -> void:
	var gables := SurfaceTool.new()
	gables.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [-15.48,-24.52]:
		for vertex in [Vector3(16.95,3.18,z),Vector3(27.05,3.18,z),Vector3(22,5.0,z)]:
			gables.add_vertex(vertex)
	gables.generate_normals()
	var gable := MeshInstance3D.new()
	gable.mesh = gables.commit()
	var boards: StandardMaterial3D = pbr("weathered_brown_planks",0.7).duplicate()
	boards.cull_mode = BaseMaterial3D.CULL_DISABLED
	gable.material_override = boards
	game.add_child(gable)
	for x in [20.45,23.55]:
		game.box(game,Vector3(x,1.35,-15.27),Vector3(0.13,2.7,0.18),Color("796c52"),false).material_override = boards
	game.box(game,Vector3(22,2.66,-15.27),Vector3(3.22,0.16,0.18),Color.WHITE,false).material_override = boards
	var wood := pbr("weathered_brown_planks", 0.65)
	for i in range(10):
		for x in [-2.55, 2.55]:
			var log_mesh = game.cylinder(game, game.BUNKER + Vector3(x, 0.12 + i * 0.20, -1), 0.14, 0.14, 5.2, Color.WHITE)
			log_mesh.rotation.x = PI / 2
			log_mesh.material_override = pbr("bark_brown_01", 0.8)
	var lamp := OmniLight3D.new()
	lamp.position = game.BUNKER + Vector3(0, 1.5, -1)
	lamp.light_color = Color("ffe4bf")
	lamp.light_energy = 0.35
	lamp.shadow_enabled = true
	lamp.omni_range = 5
	game.add_child(lamp)
	game.box(game, game.BUNKER + Vector3(-1.4, 0.35, 0.0), Vector3(0.9, 0.7, 0.8), Color("67563c"))
	for i in range(3):
		game.box(game, Vector3(29 + i * 0.7, 0.35, -12), Vector3(0.65, 0.7, 0.65), Color("756346")).material_override = wood


func cloth(tint: Color) -> ShaderMaterial:
	var key := "cloth"+tint.to_html()
	if cache.has(key): return cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = ShaderLibrary.fetch("fabric")
	mat.set_shader_parameter("tint",ShaderLibrary.rgba(tint))
	cache[key] = mat
	return mat

func sleeve_mesh() -> ArrayMesh:
	if cache.has("sleeve"): return cache.sleeve
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for row in range(12):
		for side in range(24):
			for p in [Vector2i(row,side),Vector2i(row,side+1),Vector2i(row+1,side),Vector2i(row,side+1),Vector2i(row+1,side+1),Vector2i(row+1,side)]:
				var y: float = p.x/12.0-0.5
				var a: float = p.y*TAU/24.0
				var radius := 0.88+0.09*cos(y*PI)+0.035*sin(y*47+a*3)+0.025*sin(y*83-a*2)
				st.set_uv(Vector2(p.y/24.0,p.x/12.0))
				st.add_vertex(Vector3(cos(a)*radius,y,sin(a)*radius))
	st.generate_normals()
	cache.sleeve = st.commit()
	return cache.sleeve

func knife_model(root: Node3D) -> void:
	var steel: StandardMaterial3D = game.material(Color("929b9a"))
	steel.metallic = 0.9
	steel.roughness = 0.24
	var handle = game.cylinder(root,Vector3(0,0.045,0),0.023,0.021,0.12,Color("3c3024"))
	handle.mesh.radial_segments = 16
	game.box(root,Vector3(0,-0.02,0),Vector3(0.09,0.012,0.035),Color("4c5554"),false).material_override = steel
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left := Vector3(-0.024,-0.03,0)
	var right := Vector3(0.024,-0.03,0)
	var tip := Vector3(-0.012,-0.26,0)
	for depth in [-0.004,0.004]:
		var ridge := Vector3(0,-0.10,depth)
		for v in [left,ridge,tip,right,tip,ridge,left,right,ridge]: st.add_vertex(v)
	st.generate_normals()
	var blade := MeshInstance3D.new()
	blade.mesh = st.commit()
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	blade.material_override = steel
	root.add_child(blade)



# Rest-space facial coordinates survive skeleton and facial morph animation.
func finish_face(body: Node3D) -> void:
	var face: MeshInstance3D = body.find_child("FaceMesh",true,false)
	if face==null: return
	for surface in range(face.mesh.get_surface_count()):
		var original: StandardMaterial3D = face.mesh.surface_get_material(surface)
		var skin: StandardMaterial3D = original.duplicate()
		skin.roughness = 0.62
		skin.metallic_specular = 0.32
		skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		face.set_surface_override_material(surface,skin)

# Pārlādēšanas stāvoklis ieročim (reload_motion.gd) un tā daļas: īstā magazīna (MP 40, MG 34 kārba) seko plaukstai un
# „ārā” laikā nav redzama; jaunā magazīna vai aptvere ir vienkāršs rekvizīts plaukstā.
func reload_kind(gun: Node3D) -> String:
	return "pistol" if gun.get_meta("pistol",false) else str(gun.get_meta("weapon_kind","kar98"))

func reload_pose(gun: Node3D, t: float) -> Dictionary:
	var kind := reload_kind(gun)
	var plan: Dictionary = ReloadMotion.pose(kind,t,gun.get_meta("grip_l",Vector3(0,-0.03,-0.3)),gun.get_meta("grip_r",Vector3(0,-0.04,0.06)) if kind!="pistol" else gun.get_meta("grip_r",Vector3(0,-0.06,0.045)))
	plan["kind"] = kind
	plan["t"] = t
	reload_parts(gun,plan)
	return plan

const MAG_MESHES := {"mp40":"Object_11","mg34":"mg_34_mag_0"}
func reload_parts(gun: Node3D, plan: Dictionary) -> void:
	var kind: String = plan.get("kind","")
	var active: bool = float(plan.get("t",0.0))>0.0 and float(plan.get("t",1.0))<1.0
	if not active and not gun.get_meta("reload_dirty",false): return
	gun.set_meta("reload_dirty",active)
	if not active: kind = reload_kind(gun)
	if MAG_MESHES.has(kind):
		if not gun.has_meta("reload_mag"): gun.set_meta("reload_mag",gun.find_child(MAG_MESHES[kind],true,false))
		var mag: MeshInstance3D = gun.get_meta("reload_mag")
		if mag!=null:
			if not mag.has_meta("rest"): mag.set_meta("rest",mag.transform)
			mag.transform = mag.get_meta("rest")
			mag.visible = not (active and plan.get("mag_gone",false))
			if active and plan.get("mag")!=null:
				var home: Vector3 = ReloadMotion.SPOTS[kind].mag
				var shift: Vector3 = gun.global_basis*(Vector3(plan.mag)-home)
				mag.global_position += shift
	var prop: Node3D = gun.get_node_or_null("ReloadProp")
	if prop==null and active and plan.get("prop",false):
		prop = Node3D.new(); prop.name = "ReloadProp"; gun.add_child(prop)
		var steel := Color("2a2d2b")
		match ReloadMotion.family(kind):
			"clip": game.box(prop,Vector3.ZERO,Vector3(0.012,0.012,0.055),Color("8a7a4a"),false) # 5 patronu aptvere
			"belt": game.box(prop,Vector3.ZERO,Vector3(0.10,0.10,0.11),steel,false)
			"pistol": game.box(prop,Vector3.ZERO,Vector3(0.022,0.11,0.03),steel,false)
			_:
				if kind=="ppsh":
					var drum = game.cylinder(prop,Vector3.ZERO,0.10,0.10,0.065,steel)
					drum.rotation.z = PI/2
				else: game.box(prop,Vector3.ZERO,Vector3(0.022,0.22,0.035),steel,false)
	if prop!=null:
		prop.visible = active and plan.get("prop",false)
		if prop.visible:
			var hand: Variant = plan.get("R") if ReloadMotion.family(kind)=="clip" else plan.get("L")
			if hand!=null: prop.position = Vector3(hand)+Vector3(0,0.05 if ReloadMotion.family(kind)!="clip" else 0.02,0)

# Ieroča pagrieziens skatā no acīm pārlādējot: sasvērums ap stobru un pacēlums, nedaudz uz vidu un tuvāk.
func reload_view(gun: Node3D, t: float) -> Transform3D:
	var plan: Dictionary = ReloadMotion.pose(reload_kind(gun),t,Vector3.ZERO,Vector3.ZERO)
	var w: float = plan.weight
	return Transform3D(Basis.from_euler(Vector3(float(plan.pitch)*0.8,0.22*w,float(plan.roll))),Vector3(-0.10*w,0.10*w,0.08*w))

func reload_hands(rig: Skeleton3D, gun: Node3D, plan: Dictionary) -> void:
	for side in ["L","R"]:
		var target: Variant = plan.get(side)
		if target==null: continue
		var home: Vector3 = gun.get_meta("grip_l" if side=="L" else "grip_r",Vector3.ZERO)
		if Vector3(target).distance_to(home)<0.005: continue
		fit_arm(rig,side,gun.to_global(Vector3(target)))
		var fist := rig.find_bone("Fist."+side)
		if fist<0: continue
		var pose := rig.get_bone_global_pose(fist)
		# Plauksta pret ieroci: delna uz ieroča pusi, pirksti uz priekšu (pie magazīnas — uz augšu).
		var ahead := (rig.global_basis.inverse()*(gun.global_basis*Vector3(0,0.4,-1))).normalized()
		var palm := (rig.global_basis.inverse()*(gun.global_basis*Vector3(1 if side=="L" else -1,0.2,0))).normalized()
		palm = (palm-ahead*palm.dot(ahead)).normalized()
		pose.basis = hand_basis(rig,side.to_lower(),ahead,palm)
		rig.set_bone_global_pose(fist,pose)

func pose_first_person_hands(gun: Node3D, recoil: float, reload_t: float = 0.0) -> void:
	if not gun.has_node("FirstPersonHands"): return
	var rig: Skeleton3D = gun.get_meta("fp_rig")
	rig.reset_bone_poses()
	var plan := reload_pose(gun,reload_t) if reload_t>0.0 and reload_t<1.0 else {}
	if plan.is_empty(): reload_parts(gun,{})
	if gun.get_meta("pistol",false):
		hold_pistol(rig,gun)
		if not plan.is_empty(): reload_hands(rig,gun,plan)
		for digit in range(1,6):
			for segment in range(1,4):
				var bone := rig.find_bone("finger%d_%d.r" % [digit,segment])
				var curl: float = 1.2 if digit==1 else [1.0,1.35,1.1][segment-1]
				if digit==2: curl = lerpf(0.30,0.75,clampf(recoil*2,0,1))
				curl_finger(rig,bone,"r",curl)
		return
	for side in ["L","R"]:
		hold_grip(rig,side,gun,gun.get_meta("grip_l" if side=="L" else "grip_r")+Vector3(0,-0.045,0))
	if not plan.is_empty(): reload_hands(rig,gun,plan)
	for side in ["L","R"]:
		var busy: bool = not plan.is_empty() and plan.get(side)!=null
		for digit in range(1,6):
			for segment in range(1,4):
				var bone := rig.find_bone("finger%d_%d.%s" % [digit,segment,side.to_lower()])
				var curl := 0.45 if digit==1 else 0.9
				if side=="R" and digit==2: curl = 0.2 if not plan.is_empty() else lerpf(0.28,1.0,clampf(recoil*2,0,1)) # pārlādējot pirksts no mēlītes nost
				if busy: curl = 0.35 if digit==1 else 0.55 # satver magazīnu vai rokturi
				curl_finger(rig,bone,side.to_lower(),curl)

func fabric_normal() -> Texture2D:
	if cache.has("fabric_normal"): return cache.fabric_normal
	var noise := FastNoiseLite.new()
	noise.seed = 1948
	noise.frequency = 0.12
	var tex := NoiseTexture2D.new()
	tex.width = 128; tex.height = 128
	tex.noise = noise; tex.seamless = true
	tex.as_normal_map = true; tex.bump_strength = 0.25
	cache.fabric_normal = tex
	return tex

func stitch_cap(body: Node3D) -> void:
	var crown: MeshInstance3D = body.find_child("CapCrown",true,false)
	var rig: Skeleton3D = body.find_child("Skeleton3D",true,false)
	if crown==null: return
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = "Head"
	rig.add_child(attachment)
	var detail := MultiMeshInstance3D.new()
	detail.name = "CapStitching"
	attachment.add_child(detail)
	detail.transform = rig.get_bone_global_rest(rig.find_bone("Head")).affine_inverse()
	var mesh := BoxMesh.new(); mesh.size = Vector3(0.003,0.0012,0.0015)
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color("8b8b75"); mat.roughness = 1.0
	mesh.material = mat
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = 64
	detail.multimesh = mm
	var bounds := crown.get_aabb()
	for i in range(64):
		var angle := float(i)*TAU/64
		var point := bounds.get_center()+Vector3(cos(angle)*bounds.size.x*0.49,-bounds.size.y*0.30,sin(angle)*bounds.size.z*0.49)
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,-angle+PI/2),point))

func finish_cloth(body: Node3D) -> void:
	for mesh in body.find_children("*","MeshInstance3D",true,false):
		for i in range(mesh.mesh.get_surface_count()):
			var old: Material = mesh.mesh.surface_get_material(i)
			if old is StandardMaterial3D and (old.resource_name.contains("Wool") or old.resource_name=="CapGrey"):
				var cloth := ShaderMaterial.new()
				cloth.shader = ShaderLibrary.fetch("cloth")
				cloth.set_shader_parameter("textured",old.albedo_texture!=null)
				if old.albedo_texture!=null: cloth.set_shader_parameter("base_texture",old.albedo_texture)
				cloth.set_shader_parameter("tint",ShaderLibrary.rgba(Color("626657") if old.resource_name=="CapGrey" else old.albedo_color))
				mesh.set_surface_override_material(i,cloth)

func align_aim_eye(root: Node3D, rig: Skeleton3D, gun: Node3D, weight: float) -> void:
	if weight<=0 or gun.get_meta("pistol",false):return
	var eye: MeshInstance3D = root.find_child("Eyeball13_r",true,false)
	if eye==null:return
	var head := rig.find_bone("Head")
	var bind_point: Vector3 = eye.transform*eye.mesh.get_aabb().get_center() # Skinned eye vertices are in skeleton bind space.
	if not root.has_meta("eye_bind15"): root.set_meta("eye_bind15",bind_point)
	bind_point = root.get_meta("eye_bind15")
	var eye_offset := rig.get_bone_global_rest(head).affine_inverse()*bind_point
	var pose := rig.get_bone_global_pose(head)
	pose.basis = Basis(Vector3.FORWARD,0.12*weight)*pose.basis
	var current := pose*eye_offset
	var sight: Vector3 = gun.get_meta("front_sight",Vector3(0,0.02,-0.7))
	var target := rig.to_local(gun.to_global(Vector3(sight.x,sight.y,0.25)))
	var correction := target-current
	var axis := (rig.global_basis.inverse()*gun.global_basis.z).normalized()
	correction -= axis*correction.dot(axis) # Keep the neck attached: eye relief is not a head translation.
	root.set_meta("neck_correction22",correction)
	var head_shift := correction.limit_length(0.035)*weight
	pose.origin += head_shift
	gun.global_position -= rig.global_basis*(correction*weight-head_shift)
	var clavicle := rig.find_bone("Shoulder.R")
	var shoulder := rig.find_bone("UpperArm.R")
	var butt := rig.to_local(gun.to_global(Vector3(0,-0.03,0.36)))
	var shoulder_pose := rig.get_bone_global_pose(clavicle)
	shoulder_pose.origin += (butt-rig.get_bone_global_pose(shoulder).origin).limit_length(0.12)*weight
	rig.set_bone_global_pose(clavicle,shoulder_pose)
	hold_grip(rig,"R",gun,gun.get_meta("grip_r"))
	hold_grip(rig,"L",gun,gun.get_meta("grip_l"))
	rig.set_bone_global_pose(head,pose)
	root.set_meta("aim_eye",rig.global_transform*(pose*eye_offset))

func ensure_back_rifle(root: Node3D) -> void:
	if root.has_node("BackRifle"):return
	var back:=Node3D.new();back.name="BackRifle";root.add_child(back)
	back.add_child(load("res://assets/models/kar98.scn").instantiate())
	back.position=Vector3(0.07,1.08,0.22);back.rotation=Vector3(PI/2,0,0.25);back.hide()
func sidearm_holster(root: Node3D) -> void:
	var holster:=Node3D.new();holster.name="RightHolster";root.add_child(holster);holster.position=Vector3(0.20,1.18,0.10)
	ellipsoid(holster,Vector3(0,-0.07,0),Vector3(0.085,0.25,0.14),Color("392d21"))
	game.box(holster,Vector3(0.04,0.025,0),Vector3(0.012,0.075,0.125),Color("463426"),false)
	var grip=game.box(holster,Vector3(0,0.07,0.025),Vector3(0.045,0.12,0.06),Color("252a27"),false);grip.rotation.x=-0.25
	game.box(holster,Vector3(0.042,0.02,0),Vector3(0.015,0.08,0.12),Color("53402c"),false)

func head_direction(root: Node3D) -> Vector3:
	var rig: Skeleton3D=root.get_meta("skeleton")
	var head:=rig.find_bone("Head")
	var rest_forward: Vector3=rig.global_basis.inverse()*(root.global_basis*Vector3.FORWARD)
	return (rig.global_basis*rig.get_bone_global_pose(head).basis*rig.get_bone_global_rest(head).basis.inverse()*rest_forward).normalized()
func head_position(root: Node3D) -> Vector3:
	var rig: Skeleton3D=root.get_meta("skeleton")
	return rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Head")).origin

extends RefCounted
# Ciema sieviete: atsevišķs modelis (assets/models/woman.scn — „.Fuse Woman 1”, Leonardo Carvalho, CC BY 4.0) ar Mixamo skeletu.
# Drēbes 1949. gada laukiem: gaiša blūze, gari tumši svārki līdz apakšstilbiem, priekšauts, lakats; mati zem lakata.
# Svārki, priekšauts un lakats ir pielikti (stingras formas pie gurnu un galvas kauliem); blūze ir modeļa kleitas augšdaļa,
# pārkrāsota. Pozas liek šis skripts (kauli vērsti skeleta telpā): rokas gar sāniem, soļi, karodziņa vicināšana.
# Modeļi (MODELS; vēl "woman5" un "man1" — Renderpeople, sk. RP_KEYS): "woman" — Fuse (Mixamo skelets, T poza), "woman2" — „Lily” (patromes, CC BY 4.0; CC skelets, miera poza
# ar roku uz gurna — to iztaisno animate()), "woman4" — jungle_jim, CC BY 4.0 (CC skelets). keys — kaulu vārdu daļas;
# units — auguma garums skeleta vienībās (cm). "woman2" un "woman4" ir modeļi apakšveļā/peldkostīmā: tiem blūze ar garām
# piedurknēm, zeķes un apavi ir „uzkrāsoti” uz ķermeņa tīkla (paint, dress(), dress.gdshader), krūtis saspiestas (flatten).
const MODELS := {
	"woman":{"scene":"res://assets/models/woman.scn","units":180.2235,
		"keys":{"Hips":"_Hips_","Head":"_Head_","LeftUpLeg":"_LeftUpLeg_","RightUpLeg":"_RightUpLeg_","LeftLeg":"_LeftLeg_","RightLeg":"_RightLeg_","LeftArm":"_LeftArm_","RightArm":"_RightArm_","LeftForeArm":"_LeftForeArm_","RightForeArm":"_RightForeArm_","LeftHand":"_LeftHand_","RightHand":"_RightHand_"},
		"upright":[],"blouse":["material"],"hide":["Hair"],"boots":["Shoes"],"scarf":Vector3(0,11.2,4.6)},
	"woman2":{"scene":"res://assets/models/woman2.scn","units":179.2907,
		"keys":{"Hips":"CC_Base_Hip_","Head":"CC_Base_Head_","LeftUpLeg":"_L_Thigh_","RightUpLeg":"_R_Thigh_","LeftLeg":"_L_Calf_","RightLeg":"_R_Calf_","LeftArm":"_L_Upperarm_","RightArm":"_R_Upperarm_","LeftForeArm":"_L_Forearm_","RightForeArm":"_R_Forearm_","LeftHand":"_L_Hand_","RightHand":"_R_Hand_",
			"Waist":"CC_Base_Waist_","Spine1":"CC_Base_Spine01_","Spine2":"CC_Base_Spine02_","Neck":"CC_Base_NeckTwist01_","Neck2":"CC_Base_NeckTwist02_","LeftFoot":"_L_Foot_","RightFoot":"_R_Foot_"},
		"upright":["Hips","Waist","Spine1","Spine2","Neck","Neck2","Head"],"blouse":[],"hide":["material","Underwear_Bottoms"],"boots":[],"scarf":Vector3(0,10.5,3.0),
		"paint":["Std_Skin_Body","Std_Skin_Arm","Std_Skin_Leg","Std_Nails"],"grow":0.01,"flatten":true,"skirt":1.1},
	"woman4":{"scene":"res://assets/models/woman4.scn","units":182.9953,
		"keys":{"Hips":"CC_Base_Hip_","Head":"CC_Base_Head_","LeftUpLeg":"_L_Thigh_","RightUpLeg":"_R_Thigh_","LeftLeg":"_L_Calf_","RightLeg":"_R_Calf_","LeftArm":"_L_Upperarm_","RightArm":"_R_Upperarm_","LeftForeArm":"_L_Forearm_","RightForeArm":"_R_Forearm_","LeftHand":"_L_Hand_","RightHand":"_R_Hand_",
			"Waist":"CC_Base_Waist_","Spine1":"CC_Base_Spine01_","Spine2":"CC_Base_Spine02_","Neck":"CC_Base_NeckTwist01_","Neck2":"CC_Base_NeckTwist02_","LeftFoot":"_L_Foot_","RightFoot":"_R_Foot_"},
		"upright":["Hips","Waist","Spine1","Spine2","Neck","Neck2","Head"],"blouse":[],"hide":["material","Panty","Straps","Straps_0"],"boots":[],"scarf":Vector3(0,10.5,3.0),
		"paint":["Std_Skin_Body","Std_Skin_Arm","Std_Skin_Leg","Std_Nails"],"grow":1.0,"flatten":true,"skirt":1.15},
	"woman5":{"scene":"res://assets/models/woman5.scn","units":1.699449,"cm":0.01,"keys":RP_KEYS,"child":RP_CHILD,"upright":RP_UPRIGHT,
		"blouse":[],"hide":[],"boots":[],"scarf":Vector3(0,9.5,2.0),"scarf_scale":1.17,"paint":["rp_sophia_animated_003_mat"],"paint_bones":["upperarm","lowerarm","upperleg","lowerleg","foot","ball_"],"grow":0.006,"skirt":1.08},
	"man1":{"scene":"res://assets/models/man1.scn","units":1.869131,"cm":0.01,"keys":RP_KEYS,"child":RP_CHILD,"upright":[],
		"blouse":[],"hide":[],"boots":[],"scarf":Vector3.ZERO,"paint":["rp_nathan_animated_003_mat"],"grow":0.006},
	# Character Creator modelis no FBX (kaulu vārdi bez numuriem): sieviete kreklā ar uzrotītām piedurknēm (svārki un
	# augstpapēžu kurpes izmestas importā; apakšdelmi, zeķes un apavi uzkrāsoti).
	"woman6":{"scene":"res://assets/models/woman6.scn","units":1.901215,"cm":0.01,"keys":CC_KEYS,"child":CC_CHILD,"upright":[],
		"blouse":[],"hide":[],"boots":[],"scarf":Vector3(0,10.5,3.0),"paint":["Std_Skin_Arm","Std_Skin_Leg","Std_Nails"],"grow":0.006,"skirt":1.08,"sink":0.05},
	# Vīrieša pamatķermenis bez drēbēm (Blender.zip; skelets ar Z uz augšu → "frame"): krekls un bikses ir atsevišķa čaula,
	# ko uztaisa clothe() no paša ķermeņa tīkla (nogludināta un atbīdīta no ādas); galvā žokejcepure ("cap").
	"man2":{"scene":"res://assets/models/man2.scn","units":1.841733,"cm":0.01,"keys":CC_KEYS,"child":CC_CHILD,"upright":[],"frame":Basis(Vector3(1,0,0),Vector3(0,0,1),Vector3(0,-1,0)),
		"blouse":[],"hide":[],"boots":[],"scarf":Vector3.ZERO,"paint":["Std_Skin_Body","Std_Skin_Arm","Std_Skin_Leg","Std_Nails"],"grow":0.006,"clothes":true,"cap":Vector3(0,11.5,1.5)}}
const CC_KEYS := {"Hips":"CC_Base_Hip","Head":"CC_Base_Head","Waist":"CC_Base_Waist","Spine1":"CC_Base_Spine01","Spine2":"CC_Base_Spine02","Neck":"CC_Base_NeckTwist01","Neck2":"CC_Base_NeckTwist02",
	"LeftUpLeg":"CC_Base_L_Thigh","RightUpLeg":"CC_Base_R_Thigh","LeftLeg":"CC_Base_L_Calf","RightLeg":"CC_Base_R_Calf","LeftFoot":"CC_Base_L_Foot","RightFoot":"CC_Base_R_Foot","LeftToe":"CC_Base_L_ToeBase","RightToe":"CC_Base_R_ToeBase",
	"LeftArm":"CC_Base_L_Upperarm","RightArm":"CC_Base_R_Upperarm","LeftForeArm":"CC_Base_L_Forearm","RightForeArm":"CC_Base_R_Forearm","LeftHand":"CC_Base_L_Hand","RightHand":"CC_Base_R_Hand"}
const CC_CHILD := {"Hips":"Waist","Waist":"Spine1","Spine1":"Spine2","Spine2":"Neck","Neck":"Neck2","Neck2":"Head",
	"LeftUpLeg":"LeftLeg","RightUpLeg":"RightLeg","LeftLeg":"LeftFoot","RightLeg":"RightFoot","LeftFoot":"LeftToe","RightFoot":"RightToe",
	"LeftArm":"LeftForeArm","RightArm":"RightForeArm","LeftForeArm":"LeftHand","RightForeArm":"RightHand"}
# Renderpeople skelets (FBX): kaula garenass nav Y, tāpēc virzienu ņem no kaula uz tā „bērnu” (RP_CHILD); izmēri metros (cm 0.01).
const RP_KEYS := {"Hips":"_hip","Head":"_head","HeadEnd":"_head_end","Spine1":"_spine_01","Spine2":"_spine_02","Spine3":"_spine_03","Neck":"_neck",
			"LeftUpLeg":"_upperleg_l","RightUpLeg":"_upperleg_r","LeftLeg":"_lowerleg_l","RightLeg":"_lowerleg_r","LeftFoot":"_foot_l","RightFoot":"_foot_r","LeftToe":"_ball_l","RightToe":"_ball_r",
			"LeftArm":"_upperarm_l","RightArm":"_upperarm_r","LeftForeArm":"_lowerarm_l","RightForeArm":"_lowerarm_r","LeftHand":"_hand_l","RightHand":"_hand_r"}
const RP_CHILD := {"Hips":"Spine1","Spine1":"Spine2","Spine2":"Spine3","Spine3":"Neck","Neck":"Head","Head":"HeadEnd",
	"LeftUpLeg":"LeftLeg","RightUpLeg":"RightLeg","LeftLeg":"LeftFoot","RightLeg":"RightFoot","LeftFoot":"LeftToe","RightFoot":"RightToe",
	"LeftArm":"LeftForeArm","RightArm":"RightForeArm","LeftForeArm":"LeftHand","RightForeArm":"RightHand"}
const RP_UPRIGHT := ["Hips","Spine1","Spine2","Spine3","Neck","Head"]
# Vīrieši ar savu modeli (numuri 1000+): krekls ar garām piedurknēm un bikses uzkrāsotas uz T krekla un džinsiem.
const MEN := [
	{"model":"man1","height":1.78,"blouse":Color("b9b3a1"),"trousers":Color("4a463f"),"man":true},
	{"model":"man2","height":1.72,"blouse":Color("a39c8c"),"trousers":Color("3f3b36"),"man":true},
	{"model":"man1","height":1.74,"blouse":Color("8d9186"),"trousers":Color("3a3933"),"man":true}]
const MAN_FROM := 1000
const STOCKING := Color("5b5349") # vilnas zeķes
const SHOE := Color("3a3029")
const Dress := preload("res://scripts/dress.gdshader")
const LOOKS := [
	{"model":"woman","height":1.63,"blouse":Color("e6e0d0"),"skirt":Color("3d3b44"),"apron":Color("cfc9b6"),"scarf":Color("e9e4d6")},
	{"model":"woman2","height":1.60,"blouse":Color("b9c3cc"),"skirt":Color("51463c"),"apron":Color("ddd8ca"),"scarf":Color("7d3f38")},
	{"model":"woman","height":1.67,"blouse":Color("d9cfb8"),"skirt":Color("2f3a33"),"apron":Color("bfc4c8"),"scarf":Color("3f5a6b")},
	{"model":"woman2","height":1.65,"blouse":Color("dcd6c6"),"skirt":Color("3a3f4c"),"apron":Color("c8c2ae"),"scarf":Color("d9d3c2")},
	{"model":"woman4","height":1.66,"blouse":Color("c9d0d4"),"skirt":Color("33373f"),"apron":Color("d8d2c0"),"scarf":Color("5a3b3b")},
	{"model":"woman5","height":1.64,"blouse":Color("e6e4dd"),"skirt":Color("4a3f37"),"apron":Color("c9cdbf"),"scarf":Color("6b7a5a")},
	{"model":"woman6","height":1.68,"blouse":Color("a9c0e4"),"skirt":Color("38342f"),"apron":Color("b9bfc4"),"scarf":Color("c9c2a8")}]
const UNITS := 180.2235 # (vecais nosaukums) Fuse modeļa augstums skeleta vienībās

static func units(root_or_look) -> float:
	var look: Dictionary = root_or_look if root_or_look is Dictionary else root_or_look.get_meta("look")
	return float(MODELS[look.model].units)

static func bone(rig: Skeleton3D, key: String) -> int:
	var keys: Dictionary = rig.get_meta("keys",{})
	var part := str(keys.get(key,"_"+key+"_"))
	if not keys.is_empty() and not keys.has(key): return -1
	if rig.find_bone(part)>=0: return rig.find_bone(part) # precīzs vārds (FBX modeļiem)
	for index in range(rig.get_bone_count()):
		if rig.get_bone_name(index).contains(part): return index
	return -1

# Kaulu pagriež tā, lai tā garenass (Y) skatītos virzienā dir (skeleta telpā: +Y augšup, +Z uz priekšu, +X pa kreisi).
static func aim(rig: Skeleton3D, key: String, dir: Vector3) -> void:
	var index := bone(rig,key)
	if index<0: return
	dir = rig.get_meta("frame",Basis.IDENTITY)*dir # skeletiem ar citu asu izkārtojumu (Z uz augšu)
	var pose := rig.get_bone_global_pose(index)
	var now := pose.basis.y.normalized()
	var child: Dictionary = rig.get_meta("child",{})
	if child.has(key) and bone(rig,child[key])>=0: now = (rig.get_bone_global_pose(bone(rig,child[key])).origin-pose.origin).normalized()
	if now.dot(dir.normalized())<-0.999: return
	var want := dir.normalized()
	if now.is_equal_approx(want): return
	pose.basis = Basis(Quaternion(now,want))*pose.basis
	rig.set_bone_global_pose(index,pose)

static func cone(levels: Array, sides: int, arc: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for level in range(levels.size()-1):
		for side in range(sides):
			var from := TAU*float(side)/float(sides)
			var to := TAU*float(side+1)/float(sides)
			if absf(wrapf((from+to)*0.5,-PI,PI))>arc: continue
			var corners := []
			for pair in [[level,from],[level+1,from],[level+1,to],[level,from],[level+1,to],[level,to]]:
				var ring: Array = levels[pair[0]]
				corners.append(Vector3(sin(pair[1])*ring[1],ring[0],cos(pair[1])*ring[2]))
			for corner in corners: st.add_vertex(corner)
	st.generate_normals()
	return st.commit()

static func cloth(colour: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = 1.0
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint

static func attach(rig: Skeleton3D, key: String, mesh: Mesh, colour: Color, title: String) -> void:
	var holder := BoneAttachment3D.new()
	holder.bone_name = rig.get_bone_name(bone(rig,key))
	rig.add_child(holder)
	var part := MeshInstance3D.new()
	part.name = title
	part.mesh = mesh
	part.material_override = cloth(colour)
	# Forma dota skeleta telpā attiecībā pret kaula sākumu; kaula miera pagrieziens tiek atcelts.
	# (build() pirms tam iztaisno stāju: kaula pozas pagrieziens te jau ir tāds, kāds būs spēlē.) Izmēri cm → skeleta vienības.
	part.transform = Transform3D(rig.get_bone_global_pose(bone(rig,key)).basis.orthonormalized().inverse()*rig.get_meta("frame",Basis.IDENTITY)*float(rig.get_meta("cm",1.0)),Vector3.ZERO)
	holder.add_child(part)

# Lakats ap galvu: seja vaļā, mezgls zem zoda, stūris uz muguras. Izmēri skeleta vienībās (cm) no galvas kaula sākuma.
static func scarf_mesh(centre: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radius := Vector3(9.6,13.4,12.2)
	var rings := 10
	var sides := 18
	var grid: Array = []
	for ring in range(rings+1):
		var row: Array = []
		var lat := PI*float(ring)/float(rings)
		for side in range(sides):
			var turn := TAU*float(side)/float(sides)
			row.append(centre+Vector3(sin(lat)*sin(turn)*radius.x,cos(lat)*radius.y,sin(lat)*cos(turn)*radius.z))
		grid.append(row)
	for ring in range(rings):
		for side in range(sides):
			var next := (side+1)%sides
			var middle: Vector3 = (grid[ring][side]+grid[ring+1][next])*0.5
			if middle.z>centre.z+4.2 and middle.y<centre.y+6.5 and middle.y>centre.y-11.5: continue # sejas atvere
			if middle.y<centre.y-11.5 and middle.z<centre.z+2.0: continue # kakls aizmugurē vaļā zem stūra
			for corner in [grid[ring][side],grid[ring][next],grid[ring+1][next],grid[ring][side],grid[ring+1][next],grid[ring+1][side]]: st.add_vertex(corner)
	for corner in [Vector3(-9.5,centre.y-8.2,centre.z-9.6),Vector3(9.5,centre.y-8.2,centre.z-9.6),Vector3(0,centre.y-26.2,centre.z-13.6)]: st.add_vertex(corner)
	st.generate_normals()
	return st.commit()

static func look_of(number: int) -> Dictionary:
	return MEN[(number-MAN_FROM)%MEN.size()] if number>=MAN_FROM else LOOKS[number%LOOKS.size()]

# Mezgls pie labās plaukstas, kura Y ass turpina apakšdelmu un 1 vienība = 1 m pasaulē (karodziņa kātam).
static func grip(root: Node3D) -> Node3D:
	var rig: Skeleton3D = root.get_meta("rig")
	var look: Dictionary = root.get_meta("look")
	var hand := bone(rig,"RightHand")
	var holder := BoneAttachment3D.new()
	holder.bone_name = rig.get_bone_name(hand)
	rig.add_child(holder)
	var rest := rig.get_bone_global_rest(hand)
	var along := (rest.origin-rig.get_bone_global_rest(bone(rig,"RightForeArm")).origin).normalized()
	var local := (rest.basis.orthonormalized().inverse()*along).normalized()
	var node := Node3D.new()
	node.name = "Grip"
	var turn := Basis.IDENTITY if local.is_equal_approx(Vector3.UP) or local.dot(Vector3.UP)<-0.999 else Basis(Quaternion(Vector3.UP,local))
	node.transform = Transform3D(turn*(units(look)/float(look.height)),Vector3.ZERO)
	holder.add_child(node)
	return node

static func build(parent: Node3D, number: int) -> Node3D:
	var look: Dictionary = look_of(number)
	var model: Dictionary = MODELS[look.model]
	var root := Node3D.new()
	root.name = "Character"
	parent.add_child(root)
	var body: Node3D = load(model.scene).instantiate()
	body.name = "Body"
	body.scale = Vector3.ONE*float(look.height)
	root.add_child(body)
	var rig: Skeleton3D = body.find_children("*","Skeleton3D",true,false)[0]
	rig.set_meta("keys",model.keys)
	rig.set_meta("upright",model.upright)
	rig.set_meta("child",model.get("child",{}))
	rig.set_meta("cm",float(model.get("cm",1.0)))
	rig.set_meta("frame",model.get("frame",Basis.IDENTITY))
	body.position.y = -float(model.get("sink",0.0)) # modelis stāvēja uz papēžiem
	rig.reset_bone_poses()
	for key in model.upright: aim(rig,key,Vector3.UP)
	var painted: Array[MeshInstance3D] = []
	for mesh in body.find_children("*","MeshInstance3D",true,false):
		if mesh.mesh.get_surface_count()==0: continue
		var source: BaseMaterial3D = mesh.mesh.surface_get_material(0)
		if source==null: continue
		var title := source.resource_name
		if title in model.hide: mesh.hide() # vaļēji mati zem lakata nav redzami (un 1949. gada laukos tādus nenēsāja)
		if title in model.blouse:
			var paint: BaseMaterial3D = source.duplicate()
			paint.albedo_color = look.blouse
			# Kleitas krāsu nomaina: pelēktoņu raksts × blūzes krāsa; kailam rumpim („woman2”) — vienkrāsains audums.
			paint.albedo_texture = grey(paint.albedo_texture) if look.model=="woman" else null
			paint.normal_enabled = look.model=="woman"
			if model.has("paint"): # virs „uzkrāsotās” blūzes: tikpat biezs audums
				paint.grow = true
				paint.grow_amount = float(model.get("grow",1.0))*1.3
			mesh.set_surface_override_material(0,paint)
		if title in model.get("paint",[]):
			mesh.mesh = dress(str(model.scene)+"/"+str(mesh.name),mesh,rig,bool(model.get("flatten",false)),model.get("paint_bones",[]))
			var cover := ShaderMaterial.new()
			cover.shader = Dress
			cover.set_shader_parameter("skin",source.albedo_texture)
			cover.set_shader_parameter("blouse",look.blouse)
			cover.set_shader_parameter("stocking",look.get("trousers",STOCKING))
			cover.set_shader_parameter("tuck",0.0 if look.has("man") else 3.5)
			cover.set_shader_parameter("shoe",SHOE)
			cover.set_shader_parameter("grow",float(model.get("grow",1.0)))
			if model.has("clothes"): cover.set_shader_parameter("sink",SHELL_SINK) # āda zem čaulas ievilkta, lai nespiežas cauri
			mesh.set_surface_override_material(0,cover)
			painted.append(mesh)
		if title in model.get("stockings",[]):
			var hose: BaseMaterial3D = source.duplicate()
			hose.albedo_color = STOCKING
			hose.albedo_texture = null
			mesh.set_surface_override_material(0,hose)
		if title in model.boots:
			var boots: BaseMaterial3D = source.duplicate()
			boots.albedo_color = Color("6a5a4a")
			mesh.set_surface_override_material(0,boots)
	# Svārki līdz apakšstilbiem un priekšauts — pie gurnu kaula (izmēri cm: augstums, pusplatums, pusdziļums).
	root.set_meta("woman",true)
	root.set_meta("rig",rig)
	root.set_meta("look",look)
	if model.has("clothes"): clothe(str(model.scene),painted,look)
	if model.has("cap"): attach(rig,"Head",cap_mesh(model.cap),CAP,"Cap")
	if look.has("man"): return root
	var wide := float(model.get("skirt",1.0))
	attach(rig,"Hips",cone([[9.0,15.0*wide,12.0*wide],[-8.0,19.5*wide,15.5*wide],[-40.0,25.0*wide,22.0*wide],[-72.0,30.0*wide,28.0*wide]],16,PI),look.skirt,"Skirt")
	attach(rig,"Hips",cone([[10.0,15.7*wide,12.7*wide],[-8.0,20.2*wide,16.2*wide],[-40.0,25.7*wide,22.7*wide],[-60.0,28.6*wide,26.3*wide]],16,0.95),look.apron,"Apron")
	attach_scarf(rig,model.scarf,look.scarf)
	if model.has("scarf_scale"): rig.find_child("Scarf",true,false).scale *= float(model.scarf_scale) # kupli mati zem lakata
	root.set_meta("woman",true)
	root.set_meta("rig",rig)
	root.set_meta("look",look)
	return root

# Kura apģērba gabala kauls: 0 — blūze (rumpis, rokas līdz plaukstai), 1 — zeķes (kājas), 2 — apavi (pēdas), 3 — gurni, -1 — āda.
static func garment(bone_name: String) -> int:
	var text := bone_name.to_lower()
	for word in ["toe","foot","ball_"]:
		if text.contains(word): return 2
	for word in ["thigh","upleg","upperleg","pelvis","hip"]:
		if text.contains(word): return 3 # zem svārkiem: zeķu krāsa, tīkls ievilkts, lai nespiežas cauri svārkiem
	for word in ["calf","leg","knee"]:
		if text.contains(word): return 1
	if text.contains("necktwist01"): return 0 # apkakle līdz kakla vidum
	for word in ["hand","head","neck"]:
		if text.contains(word): return -1
	for word in ["arm","clavicle","shoulder","spine","waist","ribs","breast","elbow"]:
		if text.contains(word): return 0
	return -1

# Ķermeņa tīkls ar virsotņu krāsu = apģērba daļa pēc kaulu svariem (drēbes „uzkrāso” dress.gdshader). Katram tīklam vienreiz.
static var dressed := {}
# Kaula sākums tīkla telpā (tīkla vienībās), -INF ja kaula nav.
static func mesh_point(mesh: MeshInstance3D, rig: Skeleton3D, key: String) -> Vector3:
	var index := bone(rig,key)
	if index<0 or mesh.skin==null: return Vector3(-INF,-INF,-INF)
	var title := rig.get_bone_name(index)
	for bind in range(mesh.skin.get_bind_count()):
		if str(mesh.skin.get_bind_name(bind))==title or (str(mesh.skin.get_bind_name(bind))=="" and mesh.skin.get_bind_bone(bind)==index):
			return mesh.skin.get_bind_pose(bind).affine_inverse().origin
	return Vector3(-INF,-INF,-INF)

# Peldkostīma modeļa krūtis zem brīvas blūzes: rumpja priekšpusi starp vidukli un kaklu piespiež pie taisnes
# „vēders – kakla pamatne” (+ FLAT_ROOM cm izliekums vidū); kas izvirzās tālāk, tiek saspiests FLAT_KEEP reizes.
const FLAT_ROOM := 3.5
const FLAT_KEEP := 0.04
static func flatten(points: PackedVector3Array, mesh: MeshInstance3D, rig: Skeleton3D) -> PackedVector3Array:
	var low := mesh_point(mesh,rig,"Waist")
	var high := mesh_point(mesh,rig,"Neck")
	if low.y==-INF or high.y==-INF: return points
	var unit := (high.y-low.y)/46.0 # ≈ 1 cm tīkla vienībās (vidukļa kauls – kakla pamatne šiem modeļiem ≈ 46 cm)
	var half := 17.0*unit # rumpja pusplatums: rokas neaiztiek
	var bottom := -INF
	var top := -INF
	for point in points:
		if absf(point.x)>half: continue
		if absf(point.y-low.y)<2.0*unit: bottom = maxf(bottom,point.z)
		if point.y>high.y-7.0*unit and point.y<high.y-3.0*unit: top = maxf(top,point.z)
	if bottom==-INF or top==-INF: return points # šajā tīklā rumpja nav (rokas, kājas)
	var result := points.duplicate()
	for index in range(points.size()):
		var point := points[index]
		if absf(point.x)>half or point.y<=low.y or point.y>=high.y-3.0*unit: continue
		var along := (point.y-low.y)/(high.y-3.0*unit-low.y)
		var limit := lerpf(bottom,top,along)+FLAT_ROOM*unit*sin(PI*along)
		if point.z>limit: result[index].z = limit+(point.z-limit)*FLAT_KEEP
	return result

# Pēc saspiešanas ēnojumam vajag jaunas normāles (citādi gaisma joprojām zīmē veco formu): pārrēķina tām virsotnēm,
# kuras pakustējās, un to kaimiņiem; virsotnes ar vienādu vietu (šuves) saņem kopīgu normāli.
static func renormal(before: PackedVector3Array, after: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array) -> PackedVector3Array:
	var sums := {}
	var touched := {}
	for start in range(0,indices.size(),3):
		var a := after[indices[start]]
		var b := after[indices[start+1]]
		var c := after[indices[start+2]]
		var face := (c-a).cross(b-a) # Godot: pulksteņrādītāja virziens ir priekšpuse
		var moved := false
		for corner in range(3):
			if not before[indices[start+corner]].is_equal_approx(after[indices[start+corner]]): moved = true
		for corner in range(3):
			var spot := after[indices[start+corner]].snappedf(0.00001)
			sums[spot] = sums.get(spot,Vector3.ZERO)+face
			if moved: touched[spot] = true
	var result := normals.duplicate()
	for index in range(after.size()):
		var spot := after[index].snappedf(0.00001)
		if touched.has(spot) and sums.has(spot) and sums[spot].length()>0.0: result[index] = sums[spot].normalized()
	return result

static func dress(key: String, mesh: MeshInstance3D, rig: Skeleton3D, flat: bool = false, only: Array = []) -> ArrayMesh:
	if dressed.has(key): return dressed[key]
	var source: ArrayMesh = mesh.mesh
	var arrays := source.surface_get_arrays(0)
	var format := source.surface_get_format(0)
	var per := 8 if format&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 4
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var kinds := {}
	var colours := PackedColorArray()
	var count: int = arrays[Mesh.ARRAY_VERTEX].size()
	colours.resize(count)
	for vertex in range(count):
		var share := [0.0,0.0,0.0]
		var hips := 0.0
		for slot in range(per):
			var weight := weights[vertex*per+slot]
			if weight<=0.0: continue
			var bind := bones[vertex*per+slot]
			if not kinds.has(bind):
				var title := ""
				if mesh.skin!=null:
					title = str(mesh.skin.get_bind_name(bind))
					if title=="" and mesh.skin.get_bind_bone(bind)>=0: title = rig.get_bone_name(mesh.skin.get_bind_bone(bind))
				else: title = rig.get_bone_name(bind)
				kinds[bind] = garment(title)
				if not only.is_empty(): # krāso tikai šos kaulus (piedurknes, kājas): pārējais apģērbs jau ir modeļa tekstūrā
					var allowed := false
					for word in only:
						if title.to_lower().contains(word): allowed = true
					if not allowed: kinds[bind] = -1
			if kinds[bind]>=0 and kinds[bind]<3: share[kinds[bind]] += weight
			if kinds[bind]==3:
				share[1] += weight
				hips += weight
		colours[vertex] = Color(share[0],share[1],share[2],1.0-hips)
	arrays[Mesh.ARRAY_COLOR] = colours
	if flat:
		var before: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var after := flatten(before,mesh,rig)
		arrays[Mesh.ARRAY_VERTEX] = after
		arrays[Mesh.ARRAY_NORMAL] = renormal(before,after,arrays[Mesh.ARRAY_NORMAL],arrays[Mesh.ARRAY_INDEX])
	for extra in [Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1,Mesh.ARRAY_CUSTOM2,Mesh.ARRAY_CUSTOM3]: arrays[extra] = null
	var rebuilt := ArrayMesh.new()
	rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},format&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	rebuilt.surface_set_material(0,source.surface_get_material(0))
	dressed[key] = rebuilt
	return rebuilt

# Drēbju čaula kailam modelim: ķermeņa tīkla apģērba daļu (krekls, bikses pēc dress() krāsām) nogludina — muskuļu reljefs
# pazūd — un atbīda no ādas (krekls SHELL_SHIRT, bikses SHELL_TROUSERS metri). Tīkli tiek apstrādāti kopā (šuves starp
# rumpja, roku un kāju tīkliem paliek ciet); čaula ir atsevišķi tīkli ar to pašu skeletu. Katram modelim vienreiz.
const SHELL_SMOOTH := 8
const SHELL_HIPS := 14 # papildu gludināšana gurniem
const SHELL_SHIRT := 0.024
const SHELL_TROUSERS := 0.03
const SHELL_SINK := 0.012
const CAP := Color("3b3a36")
static var shells := {}
static func clothe(key: String, meshes: Array[MeshInstance3D], look: Dictionary) -> void:
	if not shells.has(key): shells[key] = shell(meshes)
	var made: Array = shells[key]
	for index in range(meshes.size()):
		if made[index]==null: continue
		var layer := MeshInstance3D.new()
		layer.name = "Clothes%d" % index
		layer.mesh = made[index]
		layer.skin = meshes[index].skin
		meshes[index].get_parent().add_child(layer)
		layer.transform = meshes[index].transform
		layer.skeleton = meshes[index].skeleton
		var cover := ShaderMaterial.new()
		cover.shader = Dress
		cover.set_shader_parameter("blouse",look.blouse)
		cover.set_shader_parameter("stocking",look.get("trousers",STOCKING))
		cover.set_shader_parameter("grow",0.0)
		cover.set_shader_parameter("tuck",0.0)
		layer.material_override = cover

static func shell(meshes: Array[MeshInstance3D]) -> Array:
	var ids := {}           # vieta → mezgla numurs (virsotnes ar vienādu vietu ir viens mezgls)
	var place: Array[Vector3] = []
	var mask: Array[float] = []
	var hips: Array[float] = []
	var shirt: Array[bool] = []
	var links: Array = []
	var sets: Array = []    # katram tīklam: [arrays, virsotne → mezgls]
	for mesh in meshes:
		var arrays := (mesh.mesh as ArrayMesh).surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var node := PackedInt32Array()
		node.resize(points.size())
		for vertex in range(points.size()):
			var spot := points[vertex].snappedf(0.0002)
			if not ids.has(spot):
				ids[spot] = place.size()
				place.append(points[vertex]); mask.append(0.0); hips.append(0.0); shirt.append(true); links.append({})
			var id: int = ids[spot]
			node[vertex] = id
			var colour := colours[vertex]
			if maxf(colour.r,colour.g)>mask[id]:
				mask[id] = maxf(colour.r,colour.g)
				shirt[id] = colour.r>=colour.g
			hips[id] = maxf(hips[id],1.0-colour.a)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for start in range(0,indices.size(),3):
			for corner in range(3):
				var a := node[indices[start+corner]]
				var b := node[indices[start+(corner+1)%3]]
				links[a][b] = true
				links[b][a] = true
		sets.append([arrays,node])
	for round in range(SHELL_SMOOTH+SHELL_HIPS):
		var next := place.duplicate()
		for id in range(place.size()):
			if mask[id]<=0.5 or links[id].is_empty() or (round>=SHELL_SMOOTH and hips[id]<0.3): continue
			var sum := Vector3.ZERO
			for other in links[id]: sum += place[other]
			next[id] = place[id].lerp(sum/float(links[id].size()),0.5)
		place = next
	var normal: Array[Vector3] = []
	normal.resize(place.size())
	for pass_number in range(2): # normāles → atbīdīšana → normāles ēnojumam
		normal.fill(Vector3.ZERO)
		for entry in sets:
			var indices: PackedInt32Array = entry[0][Mesh.ARRAY_INDEX]
			var node: PackedInt32Array = entry[1]
			for start in range(0,indices.size(),3):
				var a := place[node[indices[start]]]
				var face := (place[node[indices[start+2]]]-a).cross(place[node[indices[start+1]]]-a)
				for corner in range(3): normal[node[indices[start+corner]]] += face
		if pass_number==0:
			for id in range(place.size()):
				if mask[id]>0.5 and normal[id].length()>0.0: place[id] += normal[id].normalized()*(SHELL_SHIRT if shirt[id] else SHELL_TROUSERS)*smoothstep(0.5,0.85,mask[id])
	var result: Array = []
	for entry in sets:
		var arrays: Array = entry[0].duplicate()
		var node: PackedInt32Array = entry[1]
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		points.resize(node.size()); normals.resize(node.size())
		for vertex in range(node.size()):
			points[vertex] = place[node[vertex]]
			normals[vertex] = normal[node[vertex]].normalized() if normal[node[vertex]].length()>0.0 else Vector3.UP
		var kept := PackedInt32Array()
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for start in range(0,indices.size(),3):
			if mask[node[indices[start]]]>0.5 and mask[node[indices[start+1]]]>0.5 and mask[node[indices[start+2]]]>0.5:
				for corner in range(3): kept.append(indices[start+corner])
		if kept.is_empty():
			result.append(null)
			continue
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TANGENT] = null
		arrays[Mesh.ARRAY_INDEX] = kept
		var built := ArrayMesh.new()
		built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},(meshes[result.size()].mesh as ArrayMesh).surface_get_format(0)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		result.append(built)
	return result

# Žokejcepure: saplacināts kupols ar nagu priekšā (izmēri cm no galvas kaula sākuma; centre — kupola apakšas vidus).
static func cap_mesh(centre: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radius := Vector3(10.6,9.5,12.4)
	var rings := 5
	var sides := 18
	var grid: Array = []
	for ring in range(rings+1):
		var row: Array = []
		var lat := PI*0.5*float(ring)/float(rings)
		for side in range(sides):
			var turn := TAU*float(side)/float(sides)
			row.append(centre+Vector3(sin(lat)*sin(turn)*radius.x,cos(lat)*radius.y,sin(lat)*cos(turn)*radius.z+1.2*cos(lat)))
		grid.append(row)
	for ring in range(rings):
		for side in range(sides):
			var next := (side+1)%sides
			for corner in [grid[ring][side],grid[ring][next],grid[ring+1][next],grid[ring][side],grid[ring+1][next],grid[ring+1][side]]: st.add_vertex(corner)
	for side in range(-3,3): # nags
		var from := float(side)/3.0
		var to := float(side+1)/3.0
		var inner_a := centre+Vector3(sin(from*0.9)*radius.x,0.2,cos(from*0.9)*radius.z-0.5)
		var inner_b := centre+Vector3(sin(to*0.9)*radius.x,0.2,cos(to*0.9)*radius.z-0.5)
		var outer_a := centre+Vector3(sin(from*0.9)*radius.x*0.92,-1.4,cos(from*0.9)*radius.z+5.5)
		var outer_b := centre+Vector3(sin(to*0.9)*radius.x*0.92,-1.4,cos(to*0.9)*radius.z+5.5)
		for corner in [inner_a,inner_b,outer_b,inner_a,outer_b,outer_a]: st.add_vertex(corner)
	st.generate_normals()
	return st.commit()

static func attach_scarf(rig: Skeleton3D, centre: Vector3, colour: Color) -> void:
	attach(rig,"Head",scarf_mesh(centre),colour,"Scarf")

static var greys := {}
static func grey(texture: Texture2D) -> Texture2D:
	if texture==null: return null
	var key := texture.get_rid().get_id()
	if not greys.has(key):
		var image := texture.get_image()
		if image.is_compressed(): image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				var c := image.get_pixel(x,y)
				var v := clampf(c.get_luminance()*1.9,0.0,1.0)
				image.set_pixel(x,y,Color(v,v,v,c.a))
		image.generate_mipmaps()
		greys[key] = ImageTexture.create_from_image(image)
	return greys[key]

# Poza: phase — soļa fāze (TAU = divi soļi), speed — ātrums m/s, wave — vicina karodziņu, dead — guļ.
static func animate(root: Node3D, phase: float, speed: float, wave: bool, dead: bool, time: float) -> void:
	var rig: Skeleton3D = root.get_meta("rig")
	rig.reset_bone_poses()
	var look: Dictionary = root.get_meta("look")
	for key in MODELS[look.model].upright: aim(rig,key,Vector3.UP) # miera poza ar sasvērtiem gurniem — iztaisno
	# 0.99.34 (lietotāja atsūtītie tēlu uzlabojumi): krītot apgāžas pusotras sekundes laikā, nevis vienā kadrā. time — tēla pulkstenis;
	# ja tas nekustas (kritušais), solis ir 1/60 s.
	var step := clampf(time-float(root.get_meta("anim_time",time)),0.0,0.1)
	if step<=0.0: step = 1.0/60.0
	root.set_meta("anim_time",time)
	var fall := move_toward(float(root.get_meta("fall_weight",1.0 if dead and time==0.0 else 0.0)),1.0 if dead else 0.0,step*2.1)
	root.set_meta("fall_weight",fall)
	var down := smoothstep(0.0,1.0,fall)
	root.rotation.z = PI*0.5*down
	root.position.y = 0.2*down
	var walk := 0.0 if dead else clampf(speed/1.2,0.0,1.0)
	var swing := sin(phase)*(0.50 if look.has("man") else 0.30)*walk # sievietēm īss solis: svārki ir stingra forma
	var metre := float(MODELS[look.model].units)/float(look.get("height",1.7)) # skeleta vienības metrā
	# 0.99.34: gurni nolaižas, kad kājas izvērstas (citādi balsta pēda pacēlās virs zemes), griežas līdzi priekšējai kājai un
	# nedaudz sasveras; krūtis griežas pretī, rumpis elpo; miera stāvoklī galva lēni apskatās.
	if not dead:
		var hips := bone(rig,"Hips")
		if hips>=0:
			var pose := rig.get_bone_global_pose(hips)
			pose.origin += rig.get_meta("frame",Basis.IDENTITY)*Vector3(0,-0.85*(1.0-cos(swing))*metre,0)
			rig.set_bone_global_pose(hips,pose)
			turn(rig,"Hips",Vector3(0.04*walk,-sin(phase)*0.07*walk,cos(phase)*0.03*walk))
		var breath := sin(time*1.7)*0.018*(1.0-walk*0.5)
		turn(rig,"Spine1",Vector3(breath+(-0.06 if wave else 0.0),sin(phase)*0.12*walk,0))
		turn(rig,"Head",Vector3(-breath*0.8,sin(time*0.55)*0.09*(1.0-walk*0.7),0))
	if down>0.05:
		# Kritušais: ceļi saliekti, rokas atslābušas (nevis stīvs stabs).
		for side in [1.0,-1.0]:
			var prefix := "Left" if side>0.0 else "Right"
			var bend := 0.65 if side>0.0 else 0.30
			aim(rig,prefix+"UpLeg",Vector3(0.08*side,-cos(bend),sin(bend)))
			aim(rig,prefix+"Leg",Vector3(0.04*side,-cos(bend-1.15),sin(bend-1.15)))
			aim(rig,prefix+"Arm",Vector3(0.45*side,-0.85,0.20))
			aim(rig,prefix+"ForeArm",Vector3(0.25*side,-0.75,0.55))
		return
	for side in [1.0,-1.0]:
		var prefix := "Left" if side>0.0 else "Right"
		var leg: float = swing*side
		aim(rig,prefix+"UpLeg",Vector3(0.02*side,-cos(leg),sin(leg)))
		var knee: float = leg-0.55*walk*maxf(0.0,cos(phase)*side)
		aim(rig,prefix+"Leg",Vector3(0,-cos(knee),sin(knee)))
		# 0.99.34: pēda veļas no papēža uz purngalu.
		aim(rig,prefix+"Foot",Vector3(0.05*side,-0.32-cos(phase)*side*0.28*walk,0.95))
		var arm: float = -swing*side*0.7
		var idle := sin(time*1.7+(0.0 if side>0.0 else 0.4))*0.02*(1.0-walk)
		aim(rig,prefix+"Arm",Vector3((0.27+idle)*side,-1.0,0.04+sin(arm)))
		aim(rig,prefix+"ForeArm",Vector3(0.16*side,-1.0,0.22+sin(arm)*1.2))
	if wave and not dead: # labā roka ar karodziņu augšā
		var sway := sin(time*5.0)*0.25
		aim(rig,"RightArm",Vector3(-0.55,0.55,0.55))
		aim(rig,"RightForeArm",Vector3(-0.15+sway,1.0,0.25))

# 0.99.34: pagriež kaulu ap savu vietu par Eilera leņķiem skeleta telpā (+X pa kreisi, +Y augšup, +Z uz priekšu; skeletiem ar citu
# asu izkārtojumu — caur "frame"). Kaula, kura modelim nav (piem., Spine1 Fuse modelim), nepagriež.
static func turn(rig: Skeleton3D, key: String, angles: Vector3) -> void:
	var index := bone(rig,key)
	if index<0 or angles.is_zero_approx(): return
	var frame: Basis = rig.get_meta("frame",Basis.IDENTITY)
	var pose := rig.get_bone_global_pose(index)
	pose.basis = (frame*Basis.from_euler(angles)*frame.inverse())*pose.basis
	rig.set_bone_global_pose(index,pose)

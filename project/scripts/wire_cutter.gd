extends RefCounted
# 0.99.35 (lietotājs: „vadu griezējiem ir griezēji, un tie ir arī ekipējumā”): vadu griezējs (lietotāja atsūtītais
# „bolt-cutter-rigged”, Sketchfab; assets/models/props/bolt_cutter.scn, ar kauliem un atvēršanas animāciju).
# Nesot — pie kreisā sāna; griežot — abās rokās krūšu priekšā, žokļi pret novilktajiem vadiem, kāti veras un veras ciet
# (modeļa animācija „Take 001”, 0–3,1 s viens griezums). Ierocis griežot — uz muguras.
# 0.99.37 (lietotājs: „šķēres ne tuvu nav tik milzīgas, max 1 m”): modelis bija 0,74 m un pie sāna kāti slējās virs pleca.
# Tagad SIZE — ~0,55 m kopā (kā īstas 22 collu knaibles), un pie sāna tās karājas aiz jostas ar kātiem uz leju gar augšstilbu.
const SCENE := "res://assets/models/props/bolt_cutter.scn"
const CUT_CYCLE := 3.1
const HIP := Vector3(-0.25,0.98,0.06)
const SIZE := 0.75
const FRONT := Vector3(0.0,1.22,-0.40)

static func attach(model: Node3D) -> Node3D:
	if model.has_node("WireCutter"): return model.get_node("WireCutter")
	var holder := Node3D.new()
	holder.name = "WireCutter"
	model.add_child(holder)
	var tool: Node3D = load(SCENE).instantiate()
	tool.name = "Tool"
	tool.scale *= SIZE
	holder.add_child(tool)
	var player: AnimationPlayer = tool.find_children("*","AnimationPlayer",true,false)[0]
	player.play("Take 001")
	player.pause()
	player.seek(0.0,true)
	carry(model)
	return holder

static func detach(model: Node3D) -> void:
	if model.has_node("WireCutter"): model.get_node("WireCutter").free()
	if model.has_node("BackGun"): model.get_node("BackGun").free()

# Pie sāna: žokļi aiz jostas uz augšu, kāti uz leju gar augšstilbu.
static func carry(model: Node3D) -> void:
	if not model.has_node("WireCutter"): return
	var holder: Node3D = model.get_node("WireCutter")
	holder.position = HIP
	holder.basis = Basis(Vector3(0.05,-1,0.12).normalized(),Vector3.FORWARD,Vector3.RIGHT).orthonormalized()
	holder.set_meta("cutting",false)
	if model.has_node("BackGun"): model.get_node("BackGun").hide()

# Griež: rīks rokās, ierocis uz muguras. clock — sekundes kopš sākuma; aim — punkts (pasaulē), kur ir vadi.
static func cut_pose(game: Node3D, model: Node3D, clock: float, aim: Vector3) -> void:
	var holder: Node3D = attach(model)
	holder.set_meta("cutting",true)
	model.set_meta("equipment",3) # art.gd animate(): rokas brīvas, ierocis paslēpts
	model.set_meta("back_primary",false)
	back_gun(model)
	var jaw: Vector3 = model.global_basis.inverse()*(aim-model.to_global(FRONT))
	jaw = jaw.normalized() if jaw.length()>0.05 else Vector3(0,0.6,-0.8).normalized()
	var x := -jaw
	var y := Vector3.RIGHT
	var z := x.cross(y).normalized()
	y = z.cross(x).normalized()
	holder.basis = Basis(x,y,z)
	holder.position = FRONT
	var tool: Node3D = holder.get_node("Tool")
	var anim: AnimationPlayer = tool.find_children("*","AnimationPlayer",true,false)[0]
	anim.seek(fmod(clock,CUT_CYCLE),true)
	var rig: Skeleton3D = model.get_meta("skeleton") if model.has_meta("skeleton") else null
	if rig==null: return
	game.art.fit_arm(rig,"R",grip(tool,"right"))
	game.art.fit_arm(rig,"L",grip(tool,"left"))

# Ierocis uz muguras griešanas laikā (tā paša ieroča kopija, ko tēls tur rokās).
static func has(model: Node3D) -> bool:
	return model!=null and is_instance_valid(model) and model.has_node("WireCutter")

static func back_gun(model: Node3D) -> void:
	if not model.has_node("BackGun"):
		var held: Node3D = model.get_node_or_null("Torso/Weapon")
		if held==null: return
		var back := Node3D.new()
		back.name = "BackGun"
		model.add_child(back)
		var copy: Node3D = held.duplicate()
		copy.visible = true
		copy.transform = Transform3D.IDENTITY
		back.add_child(copy)
		back.position = Vector3(0.07,1.08,0.22)
		back.rotation = Vector3(PI/2,0,0.25)
	model.get_node("BackGun").show()

static func done(model: Node3D) -> void:
	carry(model)
	model.set_meta("equipment",0)
	model.remove_meta("back_primary")

# Kāta gals (kur tur plauksta) pēc kaula pašreizējās pozas: „right” — kāts +y pusē (handle_02), „left” — −y (handle_01).
static func grip(tool: Node3D, side: String) -> Vector3:
	var rig: Skeleton3D = tool.find_children("*","Skeleton3D",true,false)[0]
	var key := "grip_"+side
	if not tool.has_meta(key):
		var part: MeshInstance3D = tool.find_child("handle_02" if side=="right" else "handle_01",true,false)
		var box := part.get_aabb()
		var tip := Vector3(box.end.x-0.02,box.end.y-0.025 if side=="right" else box.position.y+0.025,box.get_center().z)
		var bone := rig.find_bone("right_cutter_01" if side=="right" else "left_cutter_01")
		var at_rest: Vector3 = (rig.global_transform.affine_inverse()*part.global_transform)*tip
		tool.set_meta(key,[bone,rig.get_bone_global_rest(bone).affine_inverse()*at_rest])
	var data: Array = tool.get_meta(key)
	return rig.global_transform*(rig.get_bone_global_pose(int(data[0]))*Vector3(data[1]))

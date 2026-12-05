extends Node3D
var game: Node3D
var actor: Node3D
var skeleton: Skeleton3D
var animation: AnimationPlayer
var reaction := 0.0

func _ready() -> void:
	actor = load("res://assets/models/shepherd.scn").instantiate()
	actor.rotation.y = PI
	add_child(actor)
	skeleton = actor.find_child("Skeleton3D",true,false)
	animation = actor.find_child("AnimationPlayer",true,false)
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in animation.get_animation_list(): animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	animation.play("Idle")
	animation.advance(0)

func animate(phase: float, movement: float, latched: bool, _barking: bool, mood: String = "", mood_time: float = 0.0) -> void:
	skeleton.reset_bone_poses()
	var low: bool = latched and game.player.prone
	var clip := "Idle" if low else "Grip" if latched else "Run" if movement>1.1 else "Walk" if movement>0.1 else "Idle"
	if animation.assigned_animation!=clip: animation.play(clip)
	animation.seek(fposmod(phase/TAU,1.0),true)
	if low:
		var target := mouth_position()
		target.y = game.player.global_position.y+0.34
		var local_target := skeleton.to_local(target)
		for iteration in range(10):
			for name in ["DEF-head","DEF-neck.02","DEF-neck.01"]:
				var bone := skeleton.find_bone(name)
				var pose := skeleton.get_bone_global_pose(bone)
				var from := skeleton.to_local(mouth_position())-pose.origin
				var to := local_target-pose.origin
				if from.length()>0.001 and to.length()>0.001:
					pose.basis = Basis(Quaternion(from.normalized(),to.normalized()))*pose.basis
					skeleton.set_bone_global_pose(bone,pose)
	if not mood.is_empty() and not latched: grieve(mood,mood_time)
	if reaction>0:
		var head := skeleton.find_bone("DEF-neck.02")
		skeleton.set_bone_pose_rotation(head,skeleton.get_bone_pose_rotation(head)*Quaternion(Vector3.RIGHT,0.18*reaction))
		reaction = maxf(0,reaction-0.12)

func mouth_position() -> Vector3:
	var bone := skeleton.find_bone("DEF-head")
	return skeleton.global_transform*(skeleton.get_bone_global_pose(bone)*Vector3(0,0.13,0))

# --- Sēras pie kritušā saimnieka (dog.gd mourning()) ---
# Modelim ir tikai klipi Idle/Walk/Run/Grip/Recoil, tāpēc sēdēšana, laizīšana un kaukšana ir pozas, kas uzliktas kauliem
# virs Idle. Leņķi ir autora izvēle pēc skata.
const SIT_TILT := 0.62 # rad: par tik sēžot paceļas priekšgals

func turn(bone_name: String, axis: Vector3, angle: float) -> void:
	var bone := skeleton.find_bone(bone_name)
	if bone<0: return
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(axis,angle)*pose.basis
	skeleton.set_bone_global_pose(bone,pose)

func bone_at(bone_name: String) -> Vector3:
	return skeleton.get_bone_global_pose(skeleton.find_bone(bone_name)).origin

func grieve(mood: String, time: float) -> void:
	var up: Vector3 = (skeleton.global_transform.basis.inverse()*Vector3.UP).normalized()
	var forward: Vector3 = bone_at("DEF-head")-bone_at("DEF-pelvis")
	forward = (forward-up*forward.dot(up)).normalized()
	var side: Vector3 = up.cross(forward).normalized() # pagrieziens ap side ar negatīvu leņķi ceļ purnu augšup
	if mood in ["sit","howl"]:
		var chest_before: float = bone_at("DEF-chest").dot(up)
		var paw_before: float = bone_at("DEF-hind_paw.L").dot(up)
		turn("DEF-pelvis",side,-SIT_TILT)
		# Nolaiž gurnus tik, lai priekšķepas paliek uz zemes.
		var root := skeleton.find_bone("DEF-pelvis")
		var pose := skeleton.get_bone_global_pose(root)
		pose.origin -= up*(bone_at("DEF-chest").dot(up)-chest_before)
		skeleton.set_bone_global_pose(root,pose)
		for part in ["DEF-scapula.L","DEF-scapula.R"]: turn(part,side,SIT_TILT) # priekškājas atkal stāvus
		# Pakaļkājas saloka, līdz ķepas ir zemes līmenī.
		var legs := ["DEF-hind_thigh.L","DEF-hind_shin.L","DEF-hind_hock.L","DEF-hind_thigh.R","DEF-hind_shin.R","DEF-hind_hock.R"]
		var rest := legs.map(func(part): return skeleton.get_bone_pose_rotation(skeleton.find_bone(part)))
		for step in range(1,14):
			for index in range(legs.size()): skeleton.set_bone_pose_rotation(skeleton.find_bone(legs[index]),rest[index])
			var fold: float = 0.11*step
			for suffix in ["L","R"]:
				turn("DEF-hind_thigh."+suffix,side,-fold)
				turn("DEF-hind_shin."+suffix,side,fold*2.0)
				turn("DEF-hind_hock."+suffix,side,-fold)
			if bone_at("DEF-hind_paw.L").dot(up)>=paw_before-0.01: break
		turn("DEF-tail.01",side,-0.5)
		if mood=="howl":
			var sway: float = sin(time*0.9)*0.06
			turn("DEF-neck.01",side,-0.25-sway)
			turn("DEF-head",side,-0.55-sway)
		else:
			turn("DEF-neck.01",side,SIT_TILT*0.75) # galva nokārta
			turn("DEF-head",side,0.25+sin(time*1.3)*0.05)
	elif mood=="lick":
		var lap: float = sin(time*6.0)*0.07
		turn("DEF-chest",side,0.18)
		turn("DEF-neck.01",side,0.75)
		turn("DEF-neck.02",side,0.4)
		turn("DEF-head",side,0.3+lap)
	elif mood=="whine":
		turn("DEF-neck.01",side,0.3)
		turn("DEF-head",side,0.15+sin(time*2.2)*0.06)
		turn("DEF-tail.01",side,0.5) # aste nolaista

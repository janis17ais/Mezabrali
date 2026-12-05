extends RefCounted
const Gait := preload("res://scripts/gait.gd")
const TOE_SIGN := -1.0
# Analytic limb IK: a stable pole determines the anatomical elbow/knee direction.
func limb(rig: Skeleton3D, upper: int, lower: int, end: int, target_world: Vector3, pole_world: Vector3) -> float:
	var target := rig.to_local(target_world)
	var a := rig.get_bone_global_pose(upper).origin
	var b := rig.get_bone_global_pose(lower).origin
	var c := rig.get_bone_global_pose(end).origin
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(c)
	var delta := target-a
	var distance := clampf(delta.length(),absf(l1-l2)+0.001,l1+l2-0.001)
	var axis := delta.normalized()
	var pole := rig.to_local(pole_world)-a
	pole = pole-axis*pole.dot(axis)
	if pole.length_squared()<0.00001: pole = axis.cross(Vector3.RIGHT)
	if pole.length_squared()<0.00001: pole = axis.cross(Vector3.UP)
	pole = pole.normalized()
	var along := (l1*l1+distance*distance-l2*l2)/(2*distance)
	var bend := sqrt(maxf(0,l1*l1-along*along))
	var elbow := a+axis*along+pole*bend
	var pose := rig.get_bone_global_pose(upper)
	pose.basis = Basis(Quaternion((b-a).normalized(),(elbow-a).normalized()))*pose.basis
	rig.set_bone_global_pose(upper,pose)
	b = rig.get_bone_global_pose(lower).origin
	c = rig.get_bone_global_pose(end).origin
	pose = rig.get_bone_global_pose(lower)
	var reachable := a+axis*distance
	pose.basis = Basis(Quaternion((c-b).normalized(),(reachable-b).normalized()))*pose.basis
	rig.set_bone_global_pose(lower,pose)
	return rig.get_bone_global_pose(end).origin.distance_to(target)

func arm(rig: Skeleton3D, side: String, target: Vector3) -> void:
	var shoulder := rig.find_bone("UpperArm."+side)
	var elbow := rig.find_bone("LowerArm."+side)
	var wrist := rig.find_bone("Fist."+side)
	var sign_value := 1.0 if side=="L" else -1.0
	var upper_origin := rig.global_transform*rig.get_bone_global_pose(shoulder).origin
	var pole := upper_origin+rig.global_basis*Vector3(sign_value*0.45,-0.35,-0.18)
	# Guļus pie ieroča (art.gd, "elbows_down") elkonis iet uz leju un uz sāniem — balstās uz zemes zem pleca.
	var down: float = rig.get_meta("elbows_down",0.0)
	if down>0.0: pole = pole.lerp(upper_origin+Vector3.DOWN*0.45+rig.global_basis.x.normalized()*sign_value*0.22,down)
	# A small clavicle rotation allows reaching across the chest without dislocating the elbow.
	var reach := rig.get_bone_global_pose(shoulder).origin.distance_to(rig.get_bone_global_pose(elbow).origin)+rig.get_bone_global_pose(elbow).origin.distance_to(rig.get_bone_global_pose(wrist).origin)
	if upper_origin.distance_to(target)>reach:
		var clavicle := rig.find_bone("Shoulder."+side)
		var p := rig.get_bone_global_pose(clavicle)
		var from := rig.get_bone_global_pose(wrist).origin-p.origin
		var to := rig.to_local(target)-p.origin
		var turn := Quaternion(from.normalized(),to.normalized())
		p.basis = Basis(Quaternion.IDENTITY.slerp(turn,0.28))*p.basis
		rig.set_bone_global_pose(clavicle,p)
	limb(rig,shoulder,elbow,wrist,target,pole)

# Kustības virziens tēla telpā (uz priekšu ir -Z).
func heading(root: Node3D) -> Vector3:
	var direction: Vector3 = root.get_meta("move_local",Vector3.FORWARD)
	return Vector3.FORWARD if direction.length()<0.01 else direction.normalized()

# Zemes līmeņa punkts zem tēla pasaules telpā.
func ground_origin(root: Node3D) -> Vector3:
	var parent: Node3D = root.get_parent()
	var origin := root.global_position-parent.global_basis*Vector3(0,root.position.y,0)
	if root.get_meta("controlled",false) or root.get_meta("lying",false): origin -= Basis(Vector3.UP,root.rotation.y)*Vector3(0,0,0.55*float(root.get_meta("prone_weight",0.0)))
	return origin

# Potītes mērķis pasaules telpā stāvot un ejot; pēdas ceļu nosaka gaita (gait.gd): atbalsts, papēža pacelšana, pārnešana.
func foot_target(root: Node3D, side: String, phase: float, pace: float, crouch: bool) -> Vector3:
	var sign_value := -1.0 if side=="L" else 1.0
	var direction := heading(root)
	var speed_blend := clampf(pace/0.8,0,1)
	var stride: Vector3 = Gait.foot(pace,crouch,fposmod(phase/TAU+(0 if side=="L" else 0.5),1.0))
	var travel := stride.x*(0.45 if absf(direction.x)>0.5 else 1.0)
	# Miera stāvoklī potīte ir tur, kur tā ir modeļa pamatpozā (modeļiem gurni nav vienādi tālu no tēla ass).
	if not root.has_meta("ankle_rest"):
		var rig: Skeleton3D = root.get_meta("skeleton")
		root.set_meta("ankle_rest",(root.global_transform.affine_inverse()*rig.global_transform*rig.get_bone_global_rest(rig.find_bone("LowerLeg.L_end")).origin).z)
	var local := Vector3(sign_value*lerpf(0.17,0.12,speed_blend),0.105,float(root.get_meta("ankle_rest")))+direction*travel*speed_blend
	local.y += stride.y*speed_blend
	# 0.99.34: stāvot uz vietas un tēmējot vai pietupienā — nedaudz izvērsta kaujas stāja (Gait.stance_offset()).
	var aiming := float(root.get_meta("aim_weight",0.0))>0.25
	var stance := (1.0-speed_blend)*(1.0-float(root.get_meta("prone_weight",0.0)))
	if stance>0.01 and (crouch or aiming): local += Gait.stance_offset(side,crouch,aiming)*stance
	# 0.99.34: pagriežoties uz vietas (art.gd turn_vel) pēdas pārmaiņus paceļas un pārliek — tēls neslīd apkārt kā uz ripas.
	var turning := absf(float(root.get_meta("turn_vel",0.0)))
	if turning>0.35 and speed_blend<0.3:
		var pivot := float(root.get_meta("pose_clock",0.0))*7.5+(0.0 if side=="L" else PI)
		var share := minf(1.0,turning/3.0)*(1.0-speed_blend)
		local.y += 0.055*maxf(0.0,sin(pivot))*share
		local.z += 0.04*cos(pivot)*share
	# Lēcienā kājas pievilktas; 0.99.34 — pakāpeniski (art.gd air_weight), nevis vienā kadrā.
	var air := float(root.get_meta("air_weight",1.0 if root.get_meta("airborne",false) else 0.0))
	if air>0.001: local += Vector3(0,0.22,-0.10 if side=="L" else 0.12)*air
	return ground_origin(root)+Basis(Vector3.UP,root.rotation.y)*local

# Par cik metriem jānolaiž iegurnis, lai abas kājas aizsniegtu savus mērķus neizstiepjoties (STRETCH no pilna garuma).
const STRETCH := 0.975
func pelvis_drop(root: Node3D, rig: Skeleton3D, phase: float, pace: float, crouch: bool) -> float:
	var up := (root.get_parent() as Node3D).global_basis.y.normalized()
	var drop := 0.0
	for side in ["L","R"]:
		var joint := rig.find_bone("UpperLeg."+side)
		var knee := rig.find_bone("LowerLeg."+side)
		var hip := rig.global_transform*rig.get_bone_global_pose(joint).origin
		var length := (rig.global_transform*rig.get_bone_global_rest(joint).origin).distance_to(rig.global_transform*rig.get_bone_global_rest(knee).origin)+(rig.global_transform*rig.get_bone_global_rest(knee).origin).distance_to(rig.global_transform*rig.get_bone_global_rest(rig.find_bone("LowerLeg."+side+"_end")).origin)
		var offset := hip-foot_target(root,side,phase,pace,crouch)
		var height := offset.dot(up)
		var across := (offset-up*height).length()
		var reach := length*STRETCH
		if across<reach: drop = maxf(drop,height-sqrt(reach*reach-across*across))
	return drop

func legs(root: Node3D, rig: Skeleton3D, phase: float, movement: float, crouch: bool, prone: bool) -> void:
	var direction := heading(root)
	var yaw_basis := Basis(Vector3.UP,root.rotation.y)
	var pace: float = root.get_meta("gait_now",movement*1.5)
	var speed_blend := clampf(pace/0.8,0,1)
	var base_origin := ground_origin(root)
	for side in ["L","R"]:
		var sign_value := -1.0 if side=="L" else 1.0
		var stride: Vector3 = Gait.foot(pace,crouch,fposmod(phase/TAU+(0 if side=="L" else 0.5),1.0))
		var target := foot_target(root,side,phase,pace,crouch)
		var hip := rig.global_transform*rig.get_bone_global_pose(rig.find_bone("UpperLeg."+side)).origin
		# 0.99.34: pietupienā ceļi nedaudz uz āru, lai dabīgi apietu rumpi.
		var pole := hip+root.global_basis*Vector3(sign_value*lerpf(0.12,0.26,float(root.get_meta("crouch_weight",1.0 if crouch else 0.0))),0,-0.8)
		var prone_blend: float = root.get_meta("prone_weight",1.0 if prone else 0.0)
		if prone_blend>0.0:
			var prone_target := base_origin+yaw_basis*Vector3(sign_value*(0.25+0.06*sin(phase)),0.12,0.65+sin(phase+(0 if side=="L" else PI))*0.18*speed_blend)
			target = target.lerp(prone_target,prone_blend)
			pole = pole.lerp(hip+yaw_basis*Vector3(sign_value*0.7,0.18,0),prone_blend)
		limb(rig,rig.find_bone("UpperLeg."+side),rig.find_bone("LowerLeg."+side),rig.find_bone("LowerLeg."+side+"_end"),target,pole)
		var ankle := rig.find_bone("LowerLeg."+side+"_end")
		var ankle_pose := rig.get_bone_global_pose(ankle)
		ankle_pose.basis = rig.get_bone_global_rest(ankle).basis
		ankle_pose.basis = Basis(Vector3.RIGHT,TOE_SIGN*stride.z*speed_blend*maxf(0,-direction.z)*(1.0-prone_blend))*ankle_pose.basis
		ankle_pose.basis = Basis(Vector3.RIGHT,-0.6*prone_blend)*ankle_pose.basis
		rig.set_bone_global_pose(ankle,ankle_pose)

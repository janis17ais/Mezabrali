extends RefCounted
# Tēmēšanas stāja. Laides gals atspiežas pret plecu (pleca iedobi locītavas priekšā), ierocis pagriezts tā,
# lai tēmēkļa un grauda līnija rāda uz priekšu; kakls un galva noliecas tieši tik daudz, lai labā acs būtu uz šīs līnijas.
const SPINE_LEAN := -0.12
const CHEST_LEAN := -0.15
const CHEST_TURN := -0.6
# Kreisais plecs padots uz priekšu pretī priekšložai.
const REACH_FORWARD := -0.30
const NECK_LEAN := -0.30
const NECK_ROLL := 0.22
const HEAD_LIFT := 0.36
const HEAD_ROLL := 0.08
const SHRUG_MAX := -0.45
const LEAN_RANGE := Vector2(-0.70,0.10)
const ROLL_RANGE := Vector2(0.14,0.50)
# Laides gala vieta sāniski pret pleca locītavu (uz iekšu ir mīnuss): no kakla pamatnes līdz deltveida muskuļa priekšpusei.
const POCKET_SIDE := Vector2(-0.10,-0.025)
# Pleca iedobe pret pleca locītavu tēla telpā (pa labi, augšup, uz priekšu ir -Z) un laides gala saskares punkts pret gala vidu.
const POCKET := Vector3(-0.07,0.03,-0.075)
# Laides gals var atbalstīties augstāk vai zemāk: saskares punkts slīd pa gala plāksni šajās robežās ap tās vidu (m).
const BUTT_SLIDE := Vector2(-0.045,0.02)
const BUTT_REST := -0.015
func turn(rig: Skeleton3D,name: String,axis: Vector3,angle: float) -> void:
	var index:=rig.find_bone(name)
	if index<0:return
	var pose:=rig.get_bone_global_pose(index)
	pose.basis=Basis((rig.global_basis.inverse()*axis).normalized(),angle)*pose.basis
	rig.set_bone_global_pose(index,pose)
# Noliec kaklu par lean (uz priekšu) un roll (pa labi), galva daļēji izlīdzina slīpumu; atgriež labās acs vietu tēla telpā.
func head_to(actor: Node3D,rig: Skeleton3D,neck: int,head: int,neck_start: Transform3D,offset: Vector3,lean: float,roll: float) -> Vector3:
	rig.set_bone_global_pose(neck,neck_start)
	turn(rig,"Neck",actor.global_basis*Vector3.RIGHT,lean)
	turn(rig,"Neck",actor.global_basis*Vector3.FORWARD,roll)
	rig.reset_bone_pose(head)
	turn(rig,"Head",actor.global_basis*Vector3.RIGHT,HEAD_LIFT-0.5*(lean-NECK_LEAN))
	turn(rig,"Head",actor.global_basis*Vector3.UP,-CHEST_TURN)
	turn(rig,"Head",actor.global_basis*Vector3.FORWARD,HEAD_ROLL)
	return actor.to_local(rig.global_transform*(rig.get_bone_global_pose(head)*offset))
# Pistole: viena roka izstiepta mērķa virzienā, ķermenis ar labo plecu uz priekšu, pistole acu līmenī —
# līnija tēmēklis–grauds iet caur labo aci. Kreisā roka paliek brīva (to vada pamata animācija).
const PISTOL_TURN := 0.55
const PISTOL_REACH := 0.97
func apply_pistol(actor: Node3D,art: RefCounted,weight: float) -> void:
	var rig: Skeleton3D=actor.get_meta("skeleton")
	var previous: Dictionary={}
	for i in range(rig.get_bone_count()):
		var name:=rig.get_bone_name(i)
		if name in ["Spine","Spine1","Chest","Neck","Head","Shoulder.R","UpperArm.R","LowerArm.R","Fist.R"] or (name.begins_with("finger") and name.ends_with(".r")):
			previous[i]=rig.get_bone_pose(i);rig.reset_bone_pose(i)
	var gun: Node3D=actor.get_node("Torso/Weapon")
	var old_weapon:=gun.transform
	for title in ["Spine","Spine1","Chest"]:turn(rig,title,actor.global_basis*Vector3.UP,PISTOL_TURN/3.0)
	turn(rig,"Shoulder.R",actor.global_basis*Vector3.FORWARD,SHRUG_MAX*0.5)
	turn(rig,"Neck",actor.global_basis*Vector3.FORWARD,0.06)
	turn(rig,"Head",actor.global_basis*Vector3.UP,-PISTOL_TURN)
	var head:=rig.find_bone("Head")
	var eye: MeshInstance3D=actor.find_child("Eyeball13_r",true,false)
	var offset:=rig.get_bone_global_rest(head).affine_inverse()*(eye.transform*eye.mesh.get_aabb().get_center())
	var eye_world:=rig.global_transform*(rig.get_bone_global_pose(head)*offset)
	var eye_local:=actor.to_local(eye_world)
	var rear: Vector3=gun.get_meta("rear_sight")
	var front: Vector3=gun.get_meta("front_sight")
	var aim:=Basis(Quaternion((front-rear).normalized(),Vector3.FORWARD))
	gun.global_basis=actor.global_basis.orthonormalized()*aim
	# Roka gandrīz taisna: attālumu līdz pistolei nosaka rokas garums no pleca līdz locītavai aiz spala.
	var shoulder: Vector3=actor.to_local(rig.global_transform*rig.get_bone_global_pose(rig.find_bone("UpperArm.R")).origin)
	var reach: float=(rig.get_bone_global_rest(rig.find_bone("UpperArm.R")).origin.distance_to(rig.get_bone_global_rest(rig.find_bone("LowerArm.R")).origin)+rig.get_bone_global_rest(rig.find_bone("LowerArm.R")).origin.distance_to(rig.get_bone_global_rest(rig.find_bone("Fist.R")).origin))*rig.global_basis.get_scale().x*PISTOL_REACH
	var wrist: Vector3=aim*(gun.get_meta("grip_r")+art.PISTOL_WRIST-rear)
	var across:=Vector2(eye_local.x+wrist.x-shoulder.x,eye_local.y+wrist.y-shoulder.y)
	var ahead: float=sqrt(maxf(reach*reach-across.length_squared(),0.04))
	gun.global_position=actor.to_global(Vector3(eye_local.x,eye_local.y,shoulder.z-ahead-wrist.z)-aim*rear)
	art.hold_pistol(rig,gun)
	for digit in range(1,6):
		for segment in range(1,4):
			var finger:=rig.find_bone("finger%d_%d.r"%[digit,segment])
			if finger<0:continue
			var curl: float=1.2 if digit==1 else [1.0,1.35,1.1][segment-1]
			if digit==2:curl=lerpf(0.30,0.75,clampf(float(actor.get_meta("recoil_now",0.0))*2,0,1))
			art.curl_finger(rig,finger,"r",curl)
	actor.set_meta("aim_eye",eye_world)
	for i in previous:
		var current:=rig.get_bone_pose(i)
		var blended: Transform3D=previous[i].interpolate_with(current,weight)
		rig.set_bone_pose_position(i,blended.origin);rig.set_bone_pose_rotation(i,blended.basis.get_rotation_quaternion());rig.set_bone_pose_scale(i,blended.basis.get_scale())
	gun.transform=old_weapon.interpolate_with(gun.transform,weight)
	if weight>0.999:return
	# Pārejas laikā roka seko interpolētajai pistolei.
	art.hold_pistol(rig,gun)

func apply(actor: Node3D,art: RefCounted,weight: float) -> void:
	if actor.get_node("Torso/Weapon").get_meta("pistol",false):
		apply_pistol(actor,art,weight)
		return
	var rig: Skeleton3D=actor.get_meta("skeleton")
	var previous: Dictionary={}
	for i in range(rig.get_bone_count()):
		var name:=rig.get_bone_name(i)
		if name in ["Spine","Spine1","Chest","Neck","Head"] or name.begins_with("Shoulder.") or name.begins_with("UpperArm.") or name.begins_with("LowerArm.") or name.begins_with("Fist.") or name.begins_with("finger"):
			previous[i]=rig.get_bone_pose(i);rig.reset_bone_pose(i)
	var held: Node3D=actor.get_node("Torso/Weapon")
	var old_weapon:=held.transform
	# Vispirms pagrieziens ap vertikāli (kreisais plecs uz priekšu), tad noliekšanās mērķa virzienā — citādi noliektais rumpis aizsviež galvu sānis.
	# Pagriezienu sadala pa trim mugurkaula posmiem, lai mētelis un siksnas pie jostas nesavērptos vienā vietā.
	turn(rig,"Spine",actor.global_basis*Vector3.UP,CHEST_TURN/3.0)
	turn(rig,"Spine",actor.global_basis*Vector3.RIGHT,SPINE_LEAN)
	turn(rig,"Spine1",actor.global_basis*Vector3.UP,CHEST_TURN/3.0)
	turn(rig,"Chest",actor.global_basis*Vector3.UP,CHEST_TURN/3.0)
	turn(rig,"Chest",actor.global_basis*Vector3.RIGHT,CHEST_LEAN)
	turn(rig,"Shoulder.L",actor.global_basis*Vector3.UP,REACH_FORWARD)
	var gun: Node3D=actor.get_node("Torso/Weapon")
	var rear: Vector3=gun.get_meta("rear_sight",gun.get_meta("front_sight")+Vector3(0,0,0.4))
	var front: Vector3=gun.get_meta("front_sight")
	var butt: Vector3=gun.get_meta("butt",Vector3(0,-0.07,0.36))
	var frame:=actor.global_basis.orthonormalized()
	var aim:=Basis(Quaternion((front-rear).normalized(),Vector3.FORWARD))
	gun.global_basis=frame*aim
	var neck:=rig.find_bone("Neck")
	var head:=rig.find_bone("Head")
	var eye: MeshInstance3D=actor.find_child("Eyeball13_r",true,false)
	var offset:=rig.get_bone_global_rest(head).affine_inverse()*(eye.transform*eye.mesh.get_aabb().get_center())
	var neck_start:=rig.get_bone_global_pose(neck)
	var lean:=NECK_LEAN
	var roll:=NECK_ROLL
	var eye_local:=head_to(actor,rig,neck,head,neck_start,offset,lean,roll)
	# Augstuma starpību starp aci un tēmēšanas līniju vispirms izlīdzina laides gala vieta uz pleca, tad pleca pacelšana;
	# kas paliek pāri, to dara kakls.
	var clavicle:=rig.find_bone("Shoulder.R")
	var shoulder_joint:=rig.find_bone("UpperArm.R")
	var clavicle_start:=rig.get_bone_global_pose(clavicle)
	var joint: Vector3=actor.to_local(rig.global_transform*rig.get_bone_global_pose(shoulder_joint).origin)
	var contact:=BUTT_REST
	var sight_height: float=(aim*(rear-butt)).y
	var gap: float=joint.y+POCKET.y+sight_height-contact-eye_local.y
	contact=clampf(contact+gap,BUTT_SLIDE.x,BUTT_SLIDE.y)
	gap=joint.y+POCKET.y+sight_height-contact-eye_local.y
	if gap<-0.001:
		turn(rig,"Shoulder.R",actor.global_basis*Vector3.FORWARD,SHRUG_MAX)
		var raised: float=actor.to_local(rig.global_transform*rig.get_bone_global_pose(shoulder_joint).origin).y-joint.y
		rig.set_bone_global_pose(clavicle,clavicle_start)
		if raised>0.001:turn(rig,"Shoulder.R",actor.global_basis*Vector3.FORWARD,SHRUG_MAX*clampf(-gap/raised,0,1))
		joint=actor.to_local(rig.global_transform*rig.get_bone_global_pose(shoulder_joint).origin)
	# Laides gals pleca iedobē nosaka ieroča vietu.
	var gun_at: Vector3=joint+POCKET-aim*(butt+Vector3(0,contact,0))
	var line: Vector3=gun_at+aim*rear
	# Sāniski laides gals nostājas tā, lai acs ar vaigu pie laides (galva sasvērta par NECK_ROLL) trāpa uz līnijas.
	var sideways: float=clampf(POCKET.x+eye_local.x-line.x,POCKET_SIDE.x,POCKET_SIDE.y)-POCKET.x
	gun_at.x+=sideways
	line.x+=sideways
	# Kakls noliec galvu, līdz labā acs ir uz tēmēšanas līnijas (divi leņķi, Ņūtona soļi ar skaitlisku atvasinājumu).
	for step in range(6):
		var miss:=Vector2(line.x-eye_local.x,line.y-eye_local.y)
		if miss.length()<0.0005:break
		var by_lean:=head_to(actor,rig,neck,head,neck_start,offset,lean+0.03,roll)-eye_local
		var by_roll:=head_to(actor,rig,neck,head,neck_start,offset,lean,roll+0.03)-eye_local
		var det:=by_lean.x*by_roll.y-by_lean.y*by_roll.x
		if absf(det)<0.0000001:break
		lean=clampf(lean+0.03*(miss.x*by_roll.y-miss.y*by_roll.x)/det,LEAN_RANGE.x,LEAN_RANGE.y)
		roll=clampf(roll+0.03*(by_lean.x*miss.y-by_lean.y*miss.x)/det,ROLL_RANGE.x,ROLL_RANGE.y)
		eye_local=head_to(actor,rig,neck,head,neck_start,offset,lean,roll)
	# Ja kakla kustības robežas nepietiek, ierocis nostājas pret aci (laides gals nedaudz noslīd no iedobes).
	var rest:=Vector3(eye_local.x-line.x,eye_local.y-line.y,0)
	gun_at+=rest
	gun.global_position=actor.to_global(gun_at)
	var eye_world:=rig.global_transform*(rig.get_bone_global_pose(head)*offset)
	for side in ["R","L"]:
		var grip: Vector3=gun.get_meta("grip_"+side.to_lower())
		var direction:=Vector3(0,0,-1) if side=="R" else Vector3(1,0,0)
		var palm:=Vector3.LEFT if side=="R" else Vector3.UP
		direction=actor.global_basis*direction;palm=actor.global_basis*palm
		var target:=gun.to_global(grip)-direction*0.065-palm*0.015
		if side=="L":target-=actor.global_basis*Vector3.UP*0.025
		if side=="R":target=gun.to_global(grip)+actor.global_basis*Vector3(0.025,-0.04,0.07)
		target=art.reach_grip(rig,side,target,gun)
		var upper:=rig.find_bone("UpperArm."+side);var lower:=rig.find_bone("LowerArm."+side);var end:=rig.find_bone("Fist."+side)
		var pole:=actor.to_global(Vector3(0.38 if side=="R" else -0.22,1.10,-0.12 if side=="R" else -0.4))
		art.poses.limb(rig,upper,lower,end,target,pole)
		var pose:=rig.get_bone_global_pose(end)
		var y: Vector3=(rig.global_basis.inverse()*direction).normalized();var z: Vector3=(rig.global_basis.inverse()*palm).normalized()
		pose.basis=art.hand_basis(rig,side.to_lower(),y,z);rig.set_bone_global_pose(end,pose)
		rig.set_meta("palm_"+side,rig.global_transform*pose.origin+direction*0.065+palm*0.015)
		for digit in range(1,6):
			for segment in range(1,4):
				var finger:=rig.find_bone("finger%d_%d.%s"%[digit,segment,side.to_lower()])
				if finger>=0:art.curl_finger(rig,finger,side.to_lower(),(0.45 if segment==1 else 0.9) if digit==1 else 1.15)
	actor.set_meta("aim_eye",eye_world)

	for i in previous:
		var current:=rig.get_bone_pose(i)
		var blended: Transform3D=previous[i].interpolate_with(current,weight)
		rig.set_bone_pose_position(i,blended.origin);rig.set_bone_pose_rotation(i,blended.basis.get_rotation_quaternion());rig.set_bone_pose_scale(i,blended.basis.get_scale())
	held.transform=old_weapon.interpolate_with(held.transform,weight)

	# Re-solve contacts after the transition blend, so the hands follow the interpolated weapon.
	for side in ["R","L"]:
		var direction: Vector3=held.global_basis*(Vector3.FORWARD if side=="R" else Vector3.RIGHT)
		var palm: Vector3=held.global_basis*(Vector3.LEFT if side=="R" else Vector3.UP)
		var grip: Vector3=held.get_meta("grip_"+side.to_lower())
		var target:=held.to_global(grip)-direction*0.065-palm*0.015
		target=art.reach_grip(rig,side,target,held)
		var wrist:=rig.find_bone("Fist."+side)
		art.poses.limb(rig,rig.find_bone("UpperArm."+side),rig.find_bone("LowerArm."+side),wrist,target,actor.to_global(Vector3(0.38 if side=="R" else -0.22,1.10,-0.12 if side=="R" else -0.4)))
		var pose:=rig.get_bone_global_pose(wrist)
		var y: Vector3=(rig.global_basis.inverse()*direction).normalized();var z: Vector3=(rig.global_basis.inverse()*palm).normalized()
		pose.basis=art.hand_basis(rig,side.to_lower(),y,z);rig.set_bone_global_pose(wrist,pose)
		rig.set_meta("palm_"+side,rig.global_transform*pose.origin+direction*0.065+palm*0.015)

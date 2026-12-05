extends RefCounted
func turn(rig: Skeleton3D,name: String,axis: Vector3,angle: float) -> void:
	var index:=rig.find_bone(name)
	if index<0:return
	var pose:=rig.get_bone_global_pose(index)
	pose.basis=Basis(rig.global_basis.inverse()*axis,angle)*pose.basis
	rig.set_bone_global_pose(index,pose)
func apply(actor: Node3D,art: RefCounted) -> void:
	var rig: Skeleton3D=actor.get_meta("skeleton")
	rig.reset_bone_poses()
	turn(rig,"Spine",Vector3.RIGHT,-0.18)
	turn(rig,"Chest",Vector3.RIGHT,-0.22)
	turn(rig,"Chest",Vector3.UP,-0.25)
	turn(rig,"Head",Vector3.RIGHT,0.22)
	turn(rig,"Head",Vector3.UP,0.25)
	turn(rig,"Head",Vector3.FORWARD,-0.15)
	var head_index:=rig.find_bone("Head")
	var head_pose:=rig.get_bone_global_pose(head_index)
	head_pose.origin+=rig.global_basis.inverse()*Vector3(0.07,-0.12,0.02)
	rig.set_bone_global_pose(head_index,head_pose)
	var gun: Node3D=actor.get_node("Torso/Weapon")
	gun.rotation=Vector3.ZERO
	var eye: MeshInstance3D=actor.find_child("Eyeball13_r",true,false)
	var head:=rig.find_bone("Head")
	var offset:=rig.get_bone_global_rest(head).affine_inverse()*(eye.transform*eye.mesh.get_aabb().get_center())
	var eye_world:=rig.global_transform*(rig.get_bone_global_pose(head)*offset)
	var sight: Vector3=gun.get_meta("front_sight")
	gun.global_position=Vector3(eye_world.x-sight.x,eye_world.y-sight.y,-0.38)
	for side in ["R","L"]:
		var grip: Vector3=gun.get_meta("grip_"+side.to_lower())
		if side=="L":grip.z+=0.12
		var direction:=Vector3(0,0,-1) if side=="R" else Vector3(1,0,0)
		var palm:=Vector3.LEFT if side=="R" else Vector3.DOWN
		var target:=gun.to_global(grip)-direction*0.065-palm*0.015
		if side=="L":target.y-=0.04
		if side=="R":target=gun.to_global(grip)+Vector3(0.025,-0.04,0.07)
		var upper:=rig.find_bone("UpperArm."+side);var lower:=rig.find_bone("LowerArm."+side);var end:=rig.find_bone("Fist."+side)
		var pole:=actor.to_global(Vector3(0.38 if side=="R" else -0.22,1.10,-0.12 if side=="R" else -0.4))
		art.poses.limb(rig,upper,lower,end,target,pole)
		var pose:=rig.get_bone_global_pose(end)
		var y: Vector3=rig.global_basis.inverse()*direction;var z: Vector3=rig.global_basis.inverse()*palm;var x:=y.cross(z).normalized()
		pose.basis=Basis(x,y,z);rig.set_bone_global_pose(end,pose)
		for digit in range(1,6):
			for segment in range(1,4):
				var finger:=rig.find_bone("finger%d_%d.%s"%[digit,segment,side.to_lower()])
				if finger>=0:rig.set_bone_pose_rotation(finger,Quaternion(Vector3.RIGHT,(0.45 if digit==1 else 1.15)*(1 if side=="R" else -1)))
	actor.set_meta("aim_eye",eye_world)

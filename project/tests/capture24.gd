extends SceneTree
func _initialize() -> void:call_deferred("run")
func shot(name: String) -> void:
	for i in range(8):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../../art24/"+name+".png")
func run() -> void:
	root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../../art24"))
	var host:=Node3D.new();root.add_child(host)
	var game=load("res://scripts/game.gd").new();game.art.game=game
	var environment:=WorldEnvironment.new();environment.environment=Environment.new();environment.environment.background_mode=Environment.BG_COLOR;environment.environment.background_color=Color("202829");environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;environment.environment.ambient_light_color=Color.WHITE;environment.environment.ambient_light_energy=0.7;host.add_child(environment)
	var sun:=DirectionalLight3D.new();host.add_child(sun);sun.rotation_degrees=Vector3(-35,145,0);sun.light_energy=1.1
	game.box(host,Vector3(0,-0.12,0),Vector3(30,0.2,30),Color("424742"),false)
	var guard=load("res://scripts/guard.gd").new();guard.game=game;host.add_child(guard);guard.set_physics_process(false)
	var camera:=Camera3D.new();host.add_child(camera);camera.position=Vector3(2,2,-2);camera.look_at(Vector3(0,0.35,-0.6));camera.fov=52
	guard.cone.hide()
	game.guards.append(guard)
	var second=load("res://scripts/guard.gd").new();second.game=game;host.add_child(second);second.set_physics_process(false);second.cone.hide()
	var player=game.art.person(host,Color("69745b"))
	for actor in [guard.model,second.model,player]:
		guard.model.hide();second.model.hide();player.hide();actor.show()
		for i in range(30):game.art.animate(actor,0,0,false,true,0,0,false,0.016)
		camera.position=Vector3(1.7,1.9,-2.2);camera.look_at(Vector3(0,1.45,0));camera.fov=35
		await shot(str(actor.get_meta("cast")))
		camera.position=Vector3(2.5,1.6,0);camera.look_at(Vector3(0,1.4,-0.25));await shot(str(actor.get_meta("cast"))+"-side")
		var rig: Skeleton3D=actor.get_meta("skeleton")
		var gun: Node3D=actor.get_node("Torso/Weapon")
		var gap: float=gun.to_global(Vector3(0,-0.03,0.36)).distance_to(rig.global_transform*rig.get_bone_global_pose(rig.find_bone("UpperArm.R")).origin)
		print("SHOULDER22 ",actor.get_meta("cast")," ",gap)
		print("POSE24 gap ",gap)
	for actor in [guard.model,second.model,player]:
		for yaw in [0.0,1.2]:
			actor.rotation.y=yaw
			for crouch in [false,true]:
				for frame in range(30):game.art.animate(actor,0,0,crouch,true,0,0,false,0.016)
				var rig: Skeleton3D=actor.get_meta("skeleton")
				var gun: Node3D=actor.get_node("Torso/Weapon")
				var eye: Vector3=actor.get_meta("aim_eye")
				assert((eye-gun.to_global(gun.get_meta("front_sight"))).cross(gun.global_basis.z).length()<0.005)
				for side in ["R","L"]:
					var upper:=rig.find_bone("UpperArm."+side);var lower:=rig.find_bone("LowerArm."+side);var wrist:=rig.find_bone("Fist."+side)
					assert(absf(rig.get_bone_global_pose(upper).origin.distance_to(rig.get_bone_global_pose(lower).origin)-rig.get_bone_global_rest(upper).origin.distance_to(rig.get_bone_global_rest(lower).origin))<0.005)
					assert(absf(rig.get_bone_global_pose(lower).origin.distance_to(rig.get_bone_global_pose(wrist).origin)-rig.get_bone_global_rest(lower).origin.distance_to(rig.get_bone_global_rest(wrist).origin))<0.005)
		print("AIM24_OK ",actor.get_meta("cast")," standing crouch rotated eye alignment and arm lengths")
	print("CAPTURE24_OK")
	host.free();game.free();quit()

extends SceneTree
# Tēlu modeļu apskate no vairākām pusēm. --out=<mape> [--kind=cekists]
var host: Node3D
class NoFix:
	extends RefCounted
	func apply(_body: Node3D, _kind: String) -> void: pass
func _initialize() -> void: call_deferred("run")
func arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"+name+"="): return a.get_slice("=",1)
	return fallback
func run() -> void:
	var out := arg("out","res://")
	host = Node3D.new(); root.add_child(host)
	var game = load("res://scripts/game.gd").new()
	game.art.game = game
	if "--nofix" in OS.get_cmdline_user_args(): game.art.model_fixes = NoFix.new()
	var env := WorldEnvironment.new(); var e := Environment.new(); env.environment = e
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("6b787a")
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c8d0d2"); e.ambient_light_energy = 0.9
	host.add_child(env)
	var sun := DirectionalLight3D.new(); host.add_child(sun)
	sun.rotation_degrees = Vector3(-35,150,0); sun.light_energy = 0.5
	var camera := Camera3D.new(); host.add_child(camera)
	var actors := []
	for i in range(3):
		var actor = game.art.person(host,Color("69745b") if i==0 else Color("575b4b"))
		actor.position.x = (i-1)*3.0
		actors.append(actor)
		if i>0: game.guards.append(actor)
	var aimed: bool = "--aim" in OS.get_cmdline_user_args()
	if "--pistol" in OS.get_cmdline_user_args():
		for actor in actors:
			game.art.weapon_model(actor.get_node("Torso/Weapon"),true)
			actor.set_meta("equipment",1)
			game.art.ensure_back_rifle(actor)
	for i in range(60 if aimed else 20):
		for actor in actors: game.art.animate(actor,0.1,0,false,aimed,0,0,false,0.016)
		await process_frame
	for actor in actors:
		for other in actors: other.visible = other==actor
		var kind: String = actor.get_meta("cast")
		var head: Vector3 = game.art.head_position(actor)
		var views := {"front":Vector3(0,0.0,-1),"side":Vector3(-1,0,0),"quarter":Vector3(-0.7,0.15,-0.7),"back":Vector3(0.3,0.1,1),"top":Vector3(-0.3,1,-0.5)}
		for view in views:
			camera.fov = 24
			camera.position = head+Vector3(0,0.0,0)+views[view].normalized()*1.15
			camera.look_at(head+Vector3(0,0.0,0))
			for f in range(3): await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s-head-%s.png" % [kind,view]))
		for view in ["front","side","back"]:
			camera.fov = 30
			var chest: Vector3 = Vector3(actor.position.x,head.y-0.42,0)
			camera.position = chest+views[view].normalized()*2.1
			camera.look_at(chest)
			for f in range(3): await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s-torso-%s.png" % [kind,view]))
			var centre: Vector3 = actor.position+Vector3(0,1.0,0)
			camera.position = centre+views[view].normalized()*4.0
			camera.look_at(centre)
			for f in range(3): await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s-body-%s.png" % [kind,view]))
	if "--details" in OS.get_cmdline_user_args():
		for actor in actors:
			for other in actors: other.visible = other==actor
			var kind: String = actor.get_meta("cast")
			var rig: Skeleton3D = actor.get_meta("skeleton")
			var head: Vector3 = game.art.head_position(actor)
			var spots := {"hand-l":[rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Fist.L")).origin,Vector3(-0.3,0.5,-1),0.45],
				"hand-l-low":[rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Fist.L")).origin,Vector3(-0.2,-0.8,-0.6),0.4],
				"hand-l-right":[rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Fist.L")).origin,Vector3(1,0.3,-0.2),0.4],
				"waist-side":[Vector3(actor.position.x,head.y-0.62,0.05),Vector3(-1,0.1,0.25),1.1],
				"waist-back":[Vector3(actor.position.x,head.y-0.62,0.05),Vector3(0.35,0.15,1),1.1],
				"pistol":[actor.get_node("Torso/Weapon").global_position,Vector3(1,0.15,-0.35),0.45],
				"pistol-left":[actor.get_node("Torso/Weapon").global_position,Vector3(-1,0.15,-0.2),0.45],
				"hand-r":[rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Fist.R")).origin,Vector3(0.6,0.4,-1),0.45],
				"hand-r-low":[rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Fist.R")).origin,Vector3(0.5,-0.7,-1),0.45],
				"hand-r-back":[rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Fist.R")).origin,Vector3(0.9,0.5,0.6),0.45],
				"nape":[head+Vector3(0,-0.10,0.08),Vector3(0.0,0.1,1),0.40],
				"throat":[head+Vector3(0,-0.16,-0.05),Vector3(0,-0.1,-1),0.40],
				"chest":[head+Vector3(0,-0.38,0),Vector3(0,0.1,-1),0.9],
				"shoulder":[head+Vector3(-0.2,-0.25,0),Vector3(-1,0.4,-0.6),0.7]}
			for spot in spots:
				camera.fov = 30
				camera.position = spots[spot][0]+spots[spot][1].normalized()*spots[spot][2]
				camera.look_at(spots[spot][0])
				for f in range(3): await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out.path_join("%s-detail-%s.png" % [kind,spot]))
	print("MODEL_VIEWS_OK")
	game.free(); quit()

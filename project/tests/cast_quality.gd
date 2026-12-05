extends SceneTree
# Tēlu kvalitātes attēli: katram tēlam sejas tuvplāns un pilns augums.
# Lietošana: godot --path project -s res://tests/cast_quality.gd -- --out=<mape> [--light=overcast|studio]
var host: Node3D
func _initialize() -> void:
	call_deferred("run")
func arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"+name+"="): return a.get_slice("=",1)
	return fallback
func run() -> void:
	var out := arg("out","res://")
	var light := arg("light","overcast")
	host = Node3D.new()
	root.add_child(host)
	var game = load("res://scripts/game.gd").new()
	game.art.game = game
	var env := WorldEnvironment.new()
	var e := Environment.new()
	env.environment = e
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("59676a")
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("b8c8cc")
	e.ambient_light_energy = 0.48 if light=="overcast" else 0.35
	var quality = root.get_node_or_null("Quality")
	if quality!=null and quality.has_method("apply_environment"): quality.apply_environment(e)
	host.add_child(env)
	var sun := DirectionalLight3D.new()
	host.add_child(sun)
	sun.rotation_degrees = Vector3(-38,150,0)
	sun.light_color = Color("ffe9cf")
	sun.light_energy = 0.25 if light=="overcast" else 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 9.0
	if quality!=null: quality.apply_sun(sun)
	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new(); plane.size = Vector2(12,12)
	floor.mesh = plane
	var floor_mat := StandardMaterial3D.new(); floor_mat.albedo_color = Color("3b3f33"); floor_mat.roughness = 1.0
	floor.material_override = floor_mat
	host.add_child(floor)
	var camera := Camera3D.new()
	host.add_child(camera)
	var actors := []
	for i in range(3):
		var actor = game.art.person(host,Color("69745b") if i==0 else Color("575b4b"))
		actor.position.x = (i-1)*1.6
		actors.append(actor)
		if i>0: game.guards.append(actor)
	for i in range(20):
		for actor in actors: game.art.animate(actor,0.1,0,false,false,0,0,false,0.016)
		await process_frame
	for i in range(3):
		var actor: Node3D = actors[i]
		for other in actors: other.visible = other==actor
		var kind: String = actor.get_meta("cast")
		var head: Vector3 = game.art.head_position(actor)
		var x := actor.position.x
		camera.fov = 30
		camera.position = Vector3(x-0.14,head.y+0.03,head.z-0.60)
		camera.look_at(Vector3(x,head.y+0.0,head.z))
		for f in range(4): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(kind+"-face.png"))
		camera.fov = 34
		camera.position = Vector3(x-0.6,1.25,-3.6)
		camera.look_at(Vector3(x,0.95,0))
		for f in range(4): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(kind+"-body.png"))
	print("CAST_QUALITY_OK ",RenderingServer.get_current_rendering_method())
	game.free()
	quit()

extends SceneTree
var host: Node3D
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	host = Node3D.new()
	root.add_child(host)
	var game = load("res://scripts/game.gd").new()
	game.art.game = game
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("283333")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.7
	host.add_child(env)
	var sun := DirectionalLight3D.new()
	host.add_child(sun)
	sun.rotation_degrees = Vector3(-35,145,0)
	sun.light_energy = 1.4
	var camera := Camera3D.new()
	host.add_child(camera)
	camera.position = Vector3(-1.5,1.86,-0.65)
	camera.look_at(Vector3(-1.6,1.79,0))
	camera.fov = 36
	var actors := []
	for i in range(3):
		var actor = game.art.person(host,Color("69745b") if i==0 else Color("575b4b"))
		actor.position.x = (i-1)*1.6
		actors.append(actor)
		if i>0: game.guards.append(actor)
		print("CAST ",actor.get_meta("cast"))
	for actor in actors:
		actor.visible = actor==actors[0]
	for i in range(15):
		for actor in actors: game.art.animate(actor,0.1,0,false,false,0,0,false,0.016)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://face-preview.png")
	print("CAST_CAPTURE_OK")
	game.free()
	quit()

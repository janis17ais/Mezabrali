extends SceneTree
# Izcep tālo koku bildes (assets/textures/impostors/<suga>.png): vainags no sāna, caurspīdīgs fons.
# Bilde ir kvadrāts ar malu `side` metros ap vainaga viduspunktu augstumā `centre` (skaitļi jāieraksta art.gd, IMPOSTORS).
# Palaišana ar logu (ne --headless): godot --path project --rendering-driver opengl3 -s res://tests/bake_impostors.gd
const TILT := 0.45
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/game.gd").new()
	game.art.game = game
	var view := SubViewport.new()
	view.size = Vector2i(512,512)
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := WorldEnvironment.new(); var e := Environment.new(); env.environment = e
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0,0,0,0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 1.0
	view.add_child(env)
	var camera := Camera3D.new(); view.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var holder := MeshInstance3D.new(); view.add_child(holder)
	var report := {}
	for kind in ["spruce","pine"]:
		var mesh: ArrayMesh = game.art.tree_mesh() if kind=="spruce" else game.art.pine_mesh()
		holder.mesh = mesh
		var box := mesh.get_aabb()
		var half := maxf(maxf(absf(box.position.x),absf(box.end.x)),maxf(absf(box.position.z),absf(box.end.z)))
		var side := maxf(box.size.y,half*2.0)
		camera.size = side
		# Skats nedaudz no augšas (TILT), lai zaru vēdekļi nebūtu redzami tikai no sāna kā plānas svītras.
		var centre := Vector3(0,box.position.y+box.size.y/2,0)
		camera.position = centre+Vector3(0,sin(TILT),cos(TILT))*20.0
		camera.look_at(centre)
		for f in range(4): await process_frame
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		image.save_png("res://assets/textures/impostors/%s.png" % kind)
		report[kind] = {"centre":box.position.y+box.size.y/2,"side":side,"triangles":mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()/3}
	print("IMPOSTORS ",JSON.stringify(report))
	quit()

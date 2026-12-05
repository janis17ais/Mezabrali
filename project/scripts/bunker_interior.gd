extends Node3D
var game: Node3D
var greeted := false
var replied := false
var reply_left := 0.0
var greeting_count := 0
var reply_count := 0

func build() -> void:
	name = "BunkerInterior"
	position = game.BUNKER
	var cloth := Node3D.new()
	cloth.name = "LatvianFlag"
	add_child(cloth)
	# A portrait-hung flag: vertical carmine/white/carmine stripes, ratio 2:1:2.
	for part in range(3):
		var width := 0.17 if part==1 else 0.34
		var left: float = -1.55+[0.0,0.34,0.51][part]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ix in range(8):
			for iy in range(16):
				for corner in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
					var x: float = left+(ix+corner.x)*width/8
					var y: float = 0.16+(iy+corner.y)*1.7/16
					st.add_vertex(Vector3(x,y,-2.61+0.022*sin(x*48)+0.006*sin(y*9)))
		st.generate_normals()
		var mesh := MeshInstance3D.new()
		mesh.mesh = st.commit()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("8c2030") if part!=1 else Color("e8e2d4")
		mat.roughness = 1
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = mat
		cloth.add_child(mesh)
	game.box(self,Vector3(-1.125,1.9,-2.58),Vector3(0.94,0.035,0.035),Color("756344"),false)
	var portrait := MeshInstance3D.new()
	portrait.name = "KalpaksPortrait"
	var quad := QuadMesh.new()
	quad.size = Vector2(0.64,0.68)
	portrait.mesh = quad
	portrait.position = Vector3(0.72,1.35,-2.63)
	var image := Image.new()
	image.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://assets/textures/kalpaks.jpg"))
	image.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(image)
	mat.roughness = 0.95
	portrait.material_override = mat
	add_child(portrait)
	for x in [0.36,1.08]: game.box(self,Vector3(x,1.35,-2.62),Vector3(0.06,0.8,0.05),Color("4b3424"),false)
	for y in [0.98,1.72]: game.box(self,Vector3(0.72,y,-2.62),Vector3(0.72,0.06,0.05),Color("4b3424"),false)
	var lamp := OmniLight3D.new()
	lamp.name = "LanternLight"
	lamp.position = Vector3(0,1.65,-1)
	lamp.light_color = Color("ffe4bf")
	lamp.light_energy = 0.10
	lamp.omni_range = 4.2
	add_child(lamp)

func inside(p: Vector3) -> bool:
	var local: Vector3 = p-game.BUNKER
	return absf(local.x)<1.8 and local.z<1.1 and local.z> -2.65 and local.y<2.0

func advance(delta: float) -> void:
	if not game.active(): return
	if not greeted and inside(game.player.position):
		greeted = true
		greeting_count += 1
		reply_left = 2.1
		game.message("Mežabrālis: Cīņai sveiks!")
		game.sound.play_at("greeting",game.BUNKER+Vector3(1,1.5,-0.8),3)
	elif greeted and not replied:
		reply_left = maxf(0,reply_left-delta)
		if reply_left<=0:
			replied = true
			reply_count += 1
			game.message("Tu: Cīņai sveiks!")
			game.sound.play_at("greeting_reply",game.player.position+Vector3.UP,3)

func _process(delta: float) -> void:
	advance(delta)


extends RefCounted
# 0.99.35 pārbaudes kadri Kabilē (ar īstu ekrānu): uzdevuma josla, telefona stabi un vadi (veseli, novilkti, pārgriezti),
# griezējs ar knaiblēm, gultas un zem tām paslēpušies, citu cilvēku pēdas, ziemas krūmi.
# Runtime\Godot_v4.7.2-stable_win64_console.exe --path project --resolution 1600x900 -- --capture --no-shots --site=kabile --capture-script=res://tests/capture35.gd --perf-out=<mape>/x
var game: Node3D
var out := "user://"

func run(g: Node3D) -> void:
	game = g
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--perf-out="): out = value.get_slice("=",1).get_base_dir()+"/"
	var sc = game.scenario
	var role := ""
	for item in sc.selectable_roles():
		if item.grupa=="Vadu griezēji" and role.is_empty(): role = str(item.iesauka)
	if not sc.start(role):
		print("CAP_FAIL start"); game.get_tree().quit(2); return
	game.start_or_resume()
	game.player.set_physics_process(false)
	await settle(90)
	print("CAP role ",role," group ",sc.role_group," extra ",game.kit.extra_items)
	await snap("01_sakums_uzdevums")
	# Stabi pie ēkas un līnija prom.
	var poles: Array = sc.phones.pole_positions("kuldiga")
	print("CAP poles kuldiga ",poles.size()," sabile ",sc.phones.pole_positions("sabile").size())
	var hall: Node3D = sc.hall.holder
	var p1: Vector3 = poles[1]
	var p2: Vector3 = poles[2]
	look_from(p1+(p1-p2).normalized()*6.0+(p1-p2).normalized().cross(Vector3.UP)*9.0,(p1+p2)*0.5+Vector3.UP*4.0,0.12)
	await settle(30)
	await snap("02_stabi_vadi")
	look_from(hall.global_position+(hall.global_basis*Vector3(0,0,1))*30.0,hall.global_position+Vector3.UP*3.0,0.0)
	await settle(30)
	await snap("03_vadi_pie_ekas")
	# Griezējs (savējais) pie Sabiles līnijas: novelk vadus, griež.
	var cutter: Node3D = null
	var wire := "sabile"
	for ally in sc.members("Vadu griezēji"):
		if ally!=game.player and cutter==null: cutter = ally; wire = sc.wire_of(ally.nickname)
	print("CAP cutter ",cutter.nickname if cutter else "none"," line ",wire)
	var stand: Vector3 = sc.posts["wire_"+wire]
	if cutter!=null:
		cutter.global_position = game.landscape.on_ground(stand,0.1)
		cutter.go(stand,1.0)
	var pole: Vector3 = sc.phones.cut_pole(wire)
	var side: Vector3 = (stand-pole); side.y = 0; side = side.normalized()
	var eye: Vector3 = stand+side*3.0+side.cross(Vector3.UP)*3.5
	Engine.time_scale = 3.0
	for target in [0.25,0.6,0.85]:
		while sc.cut_clock[wire]<sc.CUT_TIME*target and not sc.cut[wire]:
			if cutter!=null: cutter.global_position = game.landscape.on_ground(stand,0.1)
			look_from(eye,stand+Vector3.UP*1.6,0.05)
			await game.get_tree().process_frame
		await snap("04_griezejs_%d" % int(target*100))
		print("CAP cut_clock ",sc.cut_clock[wire])
	look_from(eye+side*4.0,pole+Vector3.UP*3.5,0.2)
	await settle(10)
	await snap("05_griezejs_tuvak_stabam")
	while not sc.cut[wire]: await game.get_tree().process_frame
	await settle(20)
	look_from(eye+side*4.0,pole+Vector3.UP*3.0,0.15)
	await settle(10)
	await snap("06_vadi_parGriezti")
	Engine.time_scale = 1.0
	# Spēlētājs ar knaiblēm (pie sāna) — no savējā skata uz spēlētāja modeli: pārvieto kameru? Spēlētāja modelis redzams
	# tikai trešajā personā — tāpēc parāda otru griezēju (savējo) tuvplānā.
	if cutter!=null:
		var c: Vector3 = cutter.global_position
		var f: Vector3 = cutter.facing if cutter.get("facing")!=null else Vector3.FORWARD
		look_from(c+f*2.2+f.cross(Vector3.UP)*0.8,c+Vector3.UP*1.0,-0.1)
		await settle(20)
		await snap("07_griezejs_pie_sana")
	# Pēdas: pēc kāda laika ar visiem kustībā.
	Engine.time_scale = 4.0
	await settle(600)
	Engine.time_scale = 1.0
	print("CAP npc footprints ",game.tracks.npc_count())
	var walker: Node3D = null
	for ally in sc.allies:
		if is_instance_valid(ally) and ally!=game.player and ally.visible: walker = ally; break
	if walker!=null:
		var w: Vector3 = walker.global_position
		look_from(w+Vector3(3,0,3),w,-0.45)
		await settle(15)
		await snap("08_pedas")
	# Gultas un paslēpušies zem tām.
	sc.hide_all()
	Engine.time_scale = 4.0
	await settle(240)
	Engine.time_scale = 1.0
	var room: Vector3 = hall.to_global(Vector3(-1.6,3.45,0.0))
	game.player.position = room
	var look: Vector3 = hall.to_global(Vector3(-4.2,3.45,2.9))
	var d: Vector3 = look-room
	game.player.yaw = atan2(-d.x,-d.z)
	game.player.pitch = -0.35
	game.player.apply_camera()
	await settle(20)
	await snap("09_gultas_A")
	look = hall.to_global(Vector3(-4.2,3.45,-2.9)); d = look-room
	game.player.yaw = atan2(-d.x,-d.z)
	game.player.apply_camera()
	await settle(10)
	await snap("10_gultas_B")
	var shaking := 0.0
	for guard in game.guards:
		if guard.cowering: shaking = maxf(shaking,absf(guard.model.rotation.x))
	print("CAP cowering ",game.guards.filter(func(x): return x.cowering).size()," max tilt ",shaking)
	# Krūmi ziemā: meža mala.
	var ring: PackedVector2Array = game.landscape.forests[0]
	var edge := Vector3(ring[0].x,0,ring[0].y)
	look_from(edge+Vector3(14,0,10),edge,0.0)
	await settle(30)
	await snap("11_krumi")
	game.get_tree().quit(0)

func look_from(at: Vector3, target: Vector3, pitch: float) -> void:
	game.player.position = game.landscape.on_ground(at,0.1)
	var d: Vector3 = target-game.player.position
	game.player.yaw = atan2(-d.x,-d.z)
	game.player.pitch = pitch
	game.player.apply_camera()

func settle(frames: int) -> void:
	for n in range(frames): await game.get_tree().process_frame

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png(out+name+".png")
	print("CAP snap ",name)

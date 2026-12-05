extends RefCounted
# 0.99.35 pārbaudes kadri: kanceleja 1. stāvā (Ļeņina portrets, Staļina krūšutēls), milicijas kabinets, rakstveža dzīvoklis mansardā.
# Runtime\Godot_v4.7.2-stable_win64_console.exe --path project --resolution 1600x900 -- --capture --no-shots --site=kabile --capture-script=res://tests/capture35_office.gd --perf-out=<mape>/x
var game: Node3D
var out := "user://"

func run(g: Node3D) -> void:
	game = g
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--perf-out="): out = value.get_slice("=",1).get_base_dir()+"/"
	var sc = game.scenario
	if not sc.start(str(sc.selectable_roles()[0].iesauka)):
		game.get_tree().quit(2); return
	game.start_or_resume()
	game.player.set_physics_process(false)
	await settle(60)
	var hall: Node3D = sc.hall.holder
	var f0: float = sc.hall.FLOOR0
	var f1: float = sc.hall.FLOOR1
	await view(hall,Vector3(3.2,f0,4.2),Vector3(3.0,f0+1.9,0.0),"o1_kanceleja_lenins")
	await view(hall,Vector3(5.5,f0,1.2),Vector3(3.6,f0+1.2,5.5),"o2_kanceleja_staļins")
	await view(hall,Vector3(-2.5,f0,4.5),Vector3(-0.6,f0+1.9,0.0),"o3_milicija_lenins")
	await view(hall,Vector3(4.0,f1,2.5),Vector3(7.6,f1+0.4,-2.6),"o4_dzivoklis_mansarda")
	print("OFFICE family ",sc.family.map(func(p): return sc.hall.room_of(hall.to_local(p.position)*Vector3(1,0,1),true)))
	game.get_tree().quit(0)

func view(hall: Node3D, at: Vector3, look: Vector3, name: String) -> void:
	game.player.position = hall.to_global(at)
	var d: Vector3 = hall.to_global(look)-(game.player.position+Vector3.UP*1.6)
	game.player.yaw = atan2(-d.x,-d.z)
	game.player.pitch = atan2(d.y,Vector2(d.x,d.z).length())
	game.player.apply_camera()
	await settle(20)
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png(out+name+".png")
	print("OFFICE snap ",name)

func settle(frames: int) -> void:
	for n in range(frames): await game.get_tree().process_frame

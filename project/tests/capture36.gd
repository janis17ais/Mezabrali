extends RefCounted
# 0.99.36 pārbaudes kadri: tēla sīkās daļas pirms un pēc apvienošanas (art.gd merge_parts()) — pikseļu starpība; pagastmāja un
# ciema māja pēc apvienošanas (mesh_merge.gd).
# Runtime\Godot_v4.7.2-stable_win64_console.exe --path project --resolution 1600x900 -- --capture --no-shots --site=kabile --capture-script=res://tests/capture36.gd --perf-out=<mape>/x
var game: Node3D
var out := "user://"

func run(g: Node3D) -> void:
	game = g
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--perf-out="): out = value.get_slice("=",1).get_base_dir()+"/"
	var sc = game.scenario
	if not sc.start(str(sc.selectable_roles()[0].iesauka)):
		game.get_tree().quit(2); return
	var people: Array = []
	for node in sc.allies+game.guards:
		if is_instance_valid(node) and node!=game.player:
			people.append(node)
			node.model.set_meta("parts_merged",true) # vēl neapvieno
	game.start_or_resume()
	game.player.set_physics_process(false)
	await settle(30)
	for node in people: node.set_physics_process(false)
	var hall: Node3D = sc.hall.holder
	var front: Vector3 = hall.global_basis*Vector3(0,0,1)
	for pick in [[sc.allies[3],"savejais"],[game.guards[2],"sargs"]]:
		var person: Node3D = pick[0]
		person.position = game.landscape.on_ground(hall.global_position+front*20.0,0.05)
		person.facing = front
		person.rotation.y = atan2(front.x,front.z)
		await settle(5)
		var eye: Vector3 = person.global_position+front*1.3+Vector3.UP*1.45
		await view(eye,person.global_position+Vector3.UP*1.35,pick[1]+"_pirms")
		var before: Image = game.get_viewport().get_texture().get_image()
		var count_before: int = person.model.find_children("*","MeshInstance3D",true,false).filter(func(m): return m.is_visible_in_tree()).size()
		person.model.remove_meta("parts_merged")
		game.art.merge_parts(person.model)
		await settle(5)
		await view(eye,person.global_position+Vector3.UP*1.35,pick[1]+"_pec")
		var after: Image = game.get_viewport().get_texture().get_image()
		var count_after: int = person.model.find_children("*","MeshInstance3D",true,false).filter(func(m): return m.is_visible_in_tree() and not m.is_queued_for_deletion()).size()
		var differ := 0
		for y in range(0,before.get_height(),2):
			for x in range(0,before.get_width(),2):
				var a := before.get_pixel(x,y)
				var b := after.get_pixel(x,y)
				if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>0.03: differ += 1
		print("MERGE36 %s: tīkli %d -> %d, atšķirīgi pikseļi %d no %d" % [pick[1],count_before,count_after,differ,before.get_width()*before.get_height()/4])
	await view(hall.global_position+front*30.0+Vector3.UP*4.0,hall.global_position+Vector3.UP*3.0,"pagastmaja_arpuse")
	await view(hall.to_global(Vector3(-2.5,sc.hall.FLOOR0+1.6,4.5)),hall.to_global(Vector3(3.0,sc.hall.FLOOR0+1.2,0.0)),"pagastmaja_iekspuse")
	game.get_tree().quit(0)

func view(eye: Vector3, look: Vector3, name: String) -> void:
	game.player.position = eye-Vector3.UP*1.6
	var d: Vector3 = look-eye
	game.player.yaw = atan2(-d.x,-d.z)
	game.player.pitch = atan2(d.y,Vector2(d.x,d.z).length())
	game.player.apply_camera()
	await settle(10)
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png(out+name+".png")

func settle(frames: int) -> void:
	for n in range(frames): await game.get_tree().process_frame

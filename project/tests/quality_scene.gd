extends RefCounted
# Īstās spēles ainas kvalitātes attēli (reālie laikapstākļi un gaisma).
# godot --path project -- --capture --capture-script=res://tests/quality_scene.gd --out=<mape>
func run(game: Node3D) -> void:
	var out := "res://"
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--out="): out = value.get_slice("=",1)
	game.combat.set_physics_process(false)
	game.start_or_resume()
	game.player.set_physics_process(false)
	game.dog.set_physics_process(false)
	game.squad.set_physics_process(false)
	for guard in game.guards:
		guard.set_physics_process(false)
		guard.cone.hide()
	game.weather.time_scale = 1
	game.player.position = Vector3(18,0.2,-7)
	game.player.yaw = -0.2
	game.player.pitch = -0.23
	game.player.apply_camera()
	for i in range(40):
		game.art.animate(game.player.model,i*0.1,0,false,false,0,0,false,1.0/60)
		for guard in game.guards: game.art.animate(guard.model,i*0.1,0,false,false,0,0,false,1.0/60)
		await game.get_tree().process_frame
	await shot(game,out,"speles-skats")
	game.combat.aiming = true
	game.player.update_view()
	await shot(game,out,"merke-pirma-persona")
	game.combat.aiming = false
	game.player.update_view()
	var camera: Camera3D = game.player.camera
	camera.reparent(game)
	camera.fov = 32
	for index in range(game.guards.size()):
		var guard: Node3D = game.guards[index]
		var forward: Vector3 = -guard.model.global_basis.z
		var head: Vector3 = game.art.head_position(guard.model)
		camera.global_position = head+forward*1.25+Vector3(0.25,0.02,0)
		camera.look_at(head-Vector3(0,0.12,0))
		await shot(game,out,"sargs%d-tuvplans" % index)
		camera.global_position = guard.global_position+forward*4.2+Vector3(0.8,1.3,0)
		camera.look_at(guard.global_position+Vector3(0,0.95,0))
		await shot(game,out,"sargs%d-augums" % index)
	var forward: Vector3 = -game.player.model.global_basis.z
	var head: Vector3 = game.art.head_position(game.player.model)
	camera.global_position = head+forward*1.25+Vector3(0.25,0.02,0)
	camera.look_at(head-Vector3(0,0.12,0))
	await shot(game,out,"kurjers-tuvplans")
	camera.global_position = game.player.global_position+forward*4.2+Vector3(0.8,1.3,0)
	camera.look_at(game.player.global_position+Vector3(0,0.95,0))
	await shot(game,out,"kurjers-augums")
	for i in range(40):
		game.art.animate(game.player.model,0,0,false,true,0,0,false,1.0/60)
		await game.get_tree().process_frame
	camera.global_position = game.player.global_position+forward*2.2+game.player.model.global_basis.x*1.6+Vector3(0,1.45,0)
	camera.look_at(game.player.global_position+Vector3(0,1.35,0))
	await shot(game,out,"kurjers-merke")
	print("QUALITY_SCENE_OK ",RenderingServer.get_current_rendering_method())
	game.get_tree().quit()
func shot(game: Node3D, out: String, name: String) -> void:
	for i in range(6): await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png(out.path_join(name+".png"))

extends RefCounted
func run(game: Node3D) -> void:
	game.combat.set_physics_process(false)
	game.start_or_resume()
	game.player.set_physics_process(false)
	game.dog.set_physics_process(false)
	game.squad.set_physics_process(false)
	for guard in game.guards: guard.set_physics_process(false)
	game.weather.time_scale = 1
	game.player.position = Vector3(18,0.2,-7)
	game.player.yaw = -0.2
	game.player.pitch = -0.23
	game.player.apply_camera()
	for i in range(75):
		game.art.animate(game.player.model,i*0.1,0,false,false,0,0,false,1.0/60)
		for guard in game.guards: game.art.animate(guard.model,i*0.1,0,false,false,0,0,false,1.0/60)
		await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png("res://preview.png")
	var frame_times: Array[float] = []
	var previous := Time.get_ticks_usec()
	for i in range(120):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		frame_times.append((now-previous)/1000.0)
		previous = now
	var total := 0.0
	for t in frame_times: total+=t
	frame_times.sort()
	print("RENDER_SAMPLE mean_fps=",120000.0/total," p95_ms=",frame_times[113]," frames=120 1280x720; trees=",game.landscape.tree_count," grass=",game.landscape.grass_count)
	game.player.position = game.landscape.on_ground(Vector3(-17,0,14),0.1)
	game.player.yaw = 0.3
	game.player.pitch = -0.1
	game.player.apply_camera()
	game.player.set_prone(true)
	for i in range(20):
		game.player._physics_process(0.016)
		await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png("res://crawl-preview.png")
	game.player.prone = false
	game.player.set_crouch(false)
	game.player.model.rotation.x = 0
	game.player.model.hide()
	game.player.camera.reparent(game)
	game.player.camera.global_position = game.guards[0].position+Vector3(2.5,1.7,-3)
	game.player.camera.look_at(game.guards[0].position+Vector3.UP)
	for i in range(8): await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png("res://uniform-preview.png")
	game.player.model.show()
	game.player.position = game.BUNKER+Vector3(0,0.1,8)
	game.player.yaw = 0
	game.player.pitch = -0.15
	game.player.camera.reparent(game.player.arm)
	game.player.camera.position = Vector3.ZERO
	game.player.camera.rotation = Vector3.ZERO
	game.player.apply_camera()
	for i in range(8): await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png("res://bunker-preview.png")
	game.doors[1].set_open(true,true)
	for i in range(8): await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png("res://bunker-open-preview.png")
	game.doors[1].set_open(false,true)
	game.player.position = game.landscape.on_ground(Vector3(-110,0,130),0.1)
	game.player.yaw = 0.4
	game.player.pitch = -0.10
	game.player.apply_camera()
	for i in range(8): await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png("res://forest-preview.png")
	game.player.position = Vector3(18,0.2,-7)
	game.player.yaw = -0.2
	game.player.pitch = 0
	game.combat.set_physics_process(false)
	game.combat.switch_to(0)
	game.combat.aiming = true
	game.player.apply_camera()
	game.reticle.hide()
	for i in range(15): await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png("res://aim-preview.png")
	game.combat.aiming = false
	game.player.position = Vector3(0,0.1,20)
	game.player.yaw = 0
	game.player.pitch = -0.3
	game.player.apply_camera()
	game.dog.reset()
	game.dog.position = game.player.position+Vector3(0.36,0,-0.72)
	await game.get_tree().physics_frame
	game.dog.try_bite()
	for i in range(45):
		game.dog._physics_process(1.0/60)
		game.player._physics_process(1.0/60)
	game.combat.fire()
	game.combat.advance(0.24)
	game.player._physics_process(0.016)
	game.dog._physics_process(0.016)
	for i in range(6): await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png("res://grapple-preview.png")
	print("MELEE mouth_local=",game.player.model.to_local(game.dog.visual.mouth_position()))
	game.player.camera.reparent(game)
	game.player.camera.global_position = game.player.position+Vector3(2.5,1.5,-2.4)
	game.player.camera.look_at(game.player.position+Vector3(0,0.9,-0.2))
	for i in range(6): await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png("res://melee-detail.png")
	game.combat.advance(0.4)
	game.combat.fire()
	for frame in range(37):
		if frame>0: game.combat.advance(1.0/60)
		game.dog._physics_process(1.0/60)
		game.player._physics_process(1.0/60)
		if frame%3==0:
			await game.get_tree().process_frame
			await RenderingServer.frame_post_draw
			game.get_viewport().get_texture().get_image().save_png("res://melee-%02d.png" % (frame/3))
	game.player.camera.global_position = game.dog.position+Vector3(1.6,1.2,-2.3)
	game.player.camera.look_at(game.dog.position+Vector3.UP*0.6)
	game.player.model.hide()
	game.dog.model.rotation.y = 0
	for i in range(6): await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png("res://dog-preview.png")
	game.doors[1].set_open(true,true)
	game.player.model.hide()
	for child in game.get_children():
		if child is CanvasLayer: child.hide()
	var pond_view: Vector3 = game.landscape.POND
	var road_view: Vector3 = game.landscape.on_ground(Vector3(game.landscape.road_x(180),0,180))
	var forest_view: Vector3 = game.landscape.on_ground(Vector3(-110,0,130))
	var views := [
		["boundary-preview.png",game.landscape.on_ground(Vector3(-120,0,-68))+Vector3.UP*1.7,game.landscape.on_ground(Vector3(-120,0,-110))+Vector3.UP*2],
		["pond-preview.png",pond_view+Vector3(12,7,15),pond_view],
		["road-preview.png",game.landscape.on_ground(Vector3(game.landscape.road_x(198),0,198))+Vector3.UP*2.5,game.landscape.on_ground(Vector3(game.landscape.road_x(160),0,160))+Vector3.UP*1.0],
		["forest-tall-preview.png",forest_view+Vector3(0,1.7,0),forest_view+Vector3(0,14,-30)],
		["bunker-interior-preview.png",game.BUNKER+Vector3(0,1.25,1.2),game.BUNKER+Vector3(0,1.10,-2.6)]
	]
	for view in views:
		game.player.camera.global_position = view[1]
		game.player.camera.look_at(view[2])
		game.player.camera.fov = 72
		for i in range(8): await game.get_tree().process_frame
		await RenderingServer.frame_post_draw
		game.get_viewport().get_texture().get_image().save_png("res://"+view[0])
	for child in game.get_children():
		if child is CanvasLayer:child.show()
	game.finish(false,"dead")
	await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png("res://death-preview.png")
	await game.get_node("/root/UserSettings").open(game)
	for i in range(5):await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png("res://settings-preview.png")
	game.get_node("/root/UserSettings").panel.hide()
	print("CAPTURE_OK")
	game.weather.set_process(false)
	game.weather.rain_particles.queue_free()
	game.weather.snow_particles.queue_free()
	game.weather.environment.sky = null
	game.weather.sky_mat = null
	game.art.cache.clear()
	for i in range(4): await game.get_tree().process_frame
	game.get_tree().quit()



extends RefCounted
# 0.40 pārbaudes: lēciens, ieroču aplis, elpa, ekrāna efekti, sargu apturēšana, tālo koku bildes.
func settle(game: Node3D, frames: int) -> void:
	for frame in range(frames):
		game.player._physics_process(0.0166)
		await game.get_tree().physics_frame

func run(test: Node, game: Node3D) -> void:
	var player: CharacterBody3D = game.player
	var before := {"started":game.started,"paused":game.paused,"result":game.result,"position":player.position,"yaw":player.yaw,"weapon":game.combat.weapon,"health":game.combat.health}
	game.started = true; game.paused = false; game.result = ""
	for guard in game.guards: guard.set_physics_process(false)
	game.dog.set_physics_process(false)
	for action in [["jump",KEY_SPACE],["wheel",KEY_TAB],["freeze",KEY_F7]]:
		var events := InputMap.action_get_events(action[0]) if InputMap.has_action(action[0]) else []
		test.check(events.size()==1 and events[0] is InputEventKey and events[0].physical_keycode==action[1],"new action has its key: "+action[0])
	# Lēciens klajā vietā.
	player.set_prone(false)
	player.position = game.landscape.on_ground(Vector3(-40,0,30),0.1)
	player.velocity = Vector3.ZERO
	await settle(game,20)
	var ground: float = player.position.y
	test.check(player.is_on_floor() and player.jump() and player.airborne,"jump starts from the ground")
	test.check(not player.jump(),"no second jump in the air")
	var peak := 0.0
	var frames := 0
	while player.airborne and frames<120:
		await settle(game,1)
		peak = maxf(peak,player.position.y-ground)
		test.check((player.collider.shape as CapsuleShape3D).height<1.1 or not player.airborne,"body is tucked in the air") if frames==5 else null
		frames += 1
	test.check(peak>0.60 and peak<0.90 and not player.airborne and frames<60,"plain jump rises about 0.75 m and lands: %.2f m in %d frames" % [peak,frames])
	await settle(game,3)
	test.check((player.collider.shape as CapsuleShape3D).height>1.6,"body stands up again after landing")
	player.set_prone(true)
	test.check(not player.jump(),"no jump while lying down")
	player.set_prone(false)
	# Šķērslis 1,1 m augstumā: lēciens kļūst tik augsts, lai tiktu pāri.
	player.yaw = 0.0
	var crate: MeshInstance3D = game.box(game,player.position+Vector3(0,0.55,-0.95),Vector3(1.6,1.1,0.5),Color("776145"),true)
	await settle(game,3)
	var ledge: float = player.ledge_ahead()
	test.check(absf(ledge-1.1)<0.12,"obstacle ahead is measured: %.2f m" % ledge)
	ground = player.position.y
	player.jump()
	peak = 0.0; frames = 0
	Input.action_press("forward")
	while player.airborne and frames<150:
		await settle(game,1)
		peak = maxf(peak,player.position.y-ground)
		frames += 1
	Input.action_release("forward")
	test.check(peak>1.2 and peak<1.5,"vault clears a 1.1 m obstacle: rise %.2f m" % peak)
	test.check(player.position.y-ground>0.9 or player.position.z<crate.position.z-0.3,"player ends up on or beyond the obstacle: height %.2f m" % (player.position.y-ground))
	crate.queue_free()
	await settle(game,2)
	# Lēciens cauri logam izsit stiklu.
	var glass = game.farm15.windows[0]
	glass.restore(false)
	player.position = glass.global_position+Vector3(0.5,-0.6,0)
	player.airborne = true
	player.update_jump()
	test.check(glass.broken,"jumping through a window breaks the glass")
	glass.restore(false)
	player.airborne = false
	player.position = game.landscape.on_ground(Vector3(-40,0,30),0.1)
	await settle(game,10)
	# Ieroču aplis.
	var wheel = game.effects.wheel
	game.combat.reload_left = 0; game.combat.cooldown = 0
	game.combat.switch_to(0)
	test.check(wheel.open() and wheel.opened and game.paused and not game.active(),"weapon wheel opens and stops the game")
	# Septiņi sektori pulksteņa virzienā no augšas: šautene, pistole (51°), granāta, nazis (154°), pudele, bez ieroča, trofeja.
	wheel.point(Vector2(70,-57))
	test.check(wheel.SLOTS[wheel.pick].value==1,"moving the mouse up and right picks the pistol")
	wheel.point(Vector2(-31,138))
	test.check(wheel.SLOTS[wheel.pick].value==2,"moving the mouse down picks the knife")
	wheel.close()
	test.check(not wheel.opened and not game.paused and game.combat.weapon==2,"releasing the key equips the pick and resumes")
	wheel.open(); wheel.point(Vector2(0,-90)); wheel.close(false)
	test.check(game.combat.weapon==2,"cancelling the wheel keeps the weapon")
	game.combat.has_pistol = false
	wheel.open(); wheel.point(Vector2(70,-57))
	test.check(wheel.SLOTS[wheel.pick].value!=1,"a weapon the player does not have cannot be picked")
	wheel.close(false); game.combat.has_pistol = true
	game.combat.switch_to(0)
	game.combat.reload_left = 1.0
	test.check(not wheel.open(),"wheel stays closed while reloading")
	game.combat.reload_left = 0
	# Elpa tēmējot.
	game.combat.aiming = true
	player.running = false; player.exertion = 0.0; player.breath = 1.0; player.winded = 0.0
	var loose := 0.0
	for frame in range(120):
		player.update_breath(0.05)
		loose = maxf(loose,player.sway.length())
	Input.action_press("run")
	var held := 0.0
	for frame in range(40):
		player.update_breath(0.05)
		held = maxf(held,player.sway.length())
	test.check(player.holding_breath and held<loose*0.3 and loose>0.002 and loose<0.01,"holding breath steadies the aim: sway %.4f rad, held %.4f rad" % [loose,held])
	for frame in range(60): player.update_breath(0.05)
	test.check(not player.holding_breath and player.winded>0.0,"breath runs out after %.0f seconds" % player.HOLD_TIME)
	Input.action_release("run")
	game.combat.aiming = false
	player.update_breath(0.05)
	test.check(player.sway==Vector2.ZERO,"no sway when not aiming")
	player.winded = 0.0; player.breath = 1.0
	# Ekrāna efekti.
	var effects = game.effects
	effects.hit_strength = 0.0
	game.combat.health = 100
	test.check(effects.vignette_strength()==0.0,"no vignette at full health")
	game.combat.hurt(20)
	var struck: float = effects.vignette_strength()
	effects._process(3.0)
	test.check(struck>0.3 and effects.vignette_strength()<0.05,"damage flashes the screen edges and fades: %.2f" % struck)
	game.combat.health = 20
	test.check(effects.vignette_strength()>0.15,"low health keeps the edges red")
	game.combat.health = 100
	test.check(effects.edge_distance()>effects.EDGE_WARN,"no edge warning inside the map")
	player.position = Vector3(game.WORLD_MAX.x-5,player.position.y,100)
	effects._process(0.016)
	test.check(effects.edge_distance()<5.0 and effects.edge_label.visible and effects.edge_shade.color.a>0.3,"map edge warning near the border: %.1f m" % effects.edge_distance())
	player.position = game.landscape.on_ground(Vector3(-40,0,30),0.1)
	effects._process(0.016)
	test.check(not effects.edge_label.visible,"edge warning goes away")
	# Sargu apturēšana pārbaudēm.
	effects.set_frozen(true)
	var still := true
	for guard in game.guards: still = still and not guard.is_physics_processing()
	test.check(still and not game.dog.is_physics_processing() and effects.frozen,"test command freezes guards and dog")
	effects.set_frozen(false)
	var moving := true
	for guard in game.guards: moving = moving and guard.is_physics_processing()
	test.check(moving and game.dog.is_physics_processing(),"test command releases them again")
	# Tālo koku bildes.
	var far_trees := 0
	var near_limited := 0
	for node in game.get_children():
		if node is MultiMeshInstance3D:
			if node.get_meta("impostor",false):
				far_trees += node.multimesh.instance_count
				if node.visibility_range_begin!=game.landscape.IMPOSTOR_FROM: far_trees = -100000
			elif node.visibility_range_end==game.landscape.IMPOSTOR_FROM: near_limited += 1
	var flat: ArrayMesh = game.art.impostor_mesh("pine")
	test.check(far_trees>=game.landscape.pine_count+game.landscape.spruce_count and near_limited>0,"distant conifers are drawn as pictures: %d trees" % far_trees)
	test.check(flat.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==12 and flat.surface_get_material(0).albedo_texture!=null,"a tree picture is two crossed quads with a baked image")
	for guard in game.guards: guard.set_physics_process(false)
	game.dog.set_physics_process(false)
	game.combat.switch_to(before.weapon)
	game.combat.health = before.health
	player.position = before.position; player.yaw = before.yaw; player.velocity = Vector3.ZERO
	game.started = before.started; game.paused = before.paused; game.result = before.result

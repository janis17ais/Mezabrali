extends RefCounted
# 0.42 pārbaudes: misijas atskaite un vērošana pēc tēla nāves.
func run(test: Node, game: Node3D) -> void:
	var combat = game.combat
	var debrief = game.debrief
	var spectator = game.spectator
	var before := {"started":game.started,"paused":game.paused,"result":game.result,"menu":game.menu.visible,"title":game.menu_title.text,"body":game.menu_body.text,"button":game.start_button.text,"position":game.player.position,"documents":game.documents,"mouse":Input.mouse_mode}
	var guards_before: Array = []
	for guard in game.guards: guards_before.append({"health":guard.health,"position":guard.position,"ammo":guard.ammo})
	game.started = true; game.paused = false; game.result = ""; game.documents = false
	for guard in game.guards:
		guard.set_physics_process(false)
		guard.restore_health(100)
	game.dog.set_physics_process(false)
	combat.reset()
	game.player.position = game.landscape.on_ground(Vector3(-40,0,30),0.1)
	for index in range(game.guards.size()): game.guards[index].position = game.player.position+Vector3(40+3*index,0,40)
	# Atskaites skaitītāji.
	test.check(debrief.elapsed==0.0 and debrief.shots()==0 and debrief.enemy_dead()==0,"debrief counters start at zero")
	for frame in range(60): debrief._physics_process(0.5)
	game.paused = true
	debrief._physics_process(100.0)
	game.paused = false
	test.check(absf(debrief.elapsed-30.0)<0.01 and debrief.duration_text(95.0)=="1 min 35 s","mission time runs only while playing: %.1f s" % debrief.elapsed)
	combat.cooldown = 0
	combat.fire()
	game.throwables.counts["grenade"] = 1
	game.guards[0].restore_health(0)
	game.guards[1].spend_round()
	test.check(debrief.shots()==1 and debrief.thrown("grenade")==1 and debrief.enemy_dead()==1 and debrief.enemy_rounds()==1,"debrief counts shots, grenades, enemy dead and enemy rounds")
	var saved: Dictionary = combat.save_data()
	test.check(combat.valid_data(saved) and absf(saved.debrief.elapsed-30.0)<0.01 and saved.debrief.shots==1,"debrief counters are saved")
	var past: Dictionary = debrief.historical("kligene")
	test.check(not past.is_empty() and str(past.get("iznakums","")).length()>10 and debrief.historical("demo").is_empty(),"historical outcome comes from the mission data")
	var won_text: String = debrief.report(true,"")
	test.check(won_text.begins_with("MISIJAS ATSKAITE") and won_text.contains("dokumenti nogādāti") and won_text.contains("krituši 1 no 3 sargiem") and won_text.contains("šāvieni: 1, granātas: 1") and won_text.contains("izdomāta"),"report compares the player's result and says the demo has no historical outcome")
	debrief.mission = "kligene"
	test.check(debrief.report(true,"").contains("Vēsturiski: "+str(past.iznakums)) and debrief.report(true,"").contains("avotos nav"),"for a historical mission the report quotes the sources and marks unknown numbers")
	debrief.mission = "demo"
	# Tēla nāve: misija beidzas, bet var vērot tālāk.
	test.check(not spectator.available(),"no spectating while the courier lives")
	combat.hurt(500)
	test.check(game.result=="lost" and not game.active() and game.menu.visible and game.menu_body.text.contains("MISIJAS ATSKAITE") and game.menu_body.text.contains("kurjers kritis") and game.menu_body.text.contains("vērot"),"death ends the mission with a report and an offer to watch on")
	test.check(spectator.available() and spectator.start(),"spectating can start after death")
	test.check(spectator.running and game.active() and game.spectating() and not game.playing() and not game.menu.visible and spectator.camera.current,"the world runs on while the player only watches")
	test.check(spectator.actors().size()==2 and not spectator.free,"living guards can be watched: %d" % spectator.actors().size())
	spectator._process(0.016)
	var watched: Node3D = spectator.actors()[spectator.index]
	test.check(spectator.camera.global_position.distance_to(game.art.head_position(watched.model))<0.3 and not watched.model.visible and spectator.label.text.begins_with("VĒRO: pretinieks 1 no 2"),"camera sits in the watched guard's head")
	spectator.step(1)
	spectator._process(0.016)
	test.check(spectator.index==1 and watched.model.visible and not spectator.actors()[1].model.visible,"switching to the next guard")
	spectator.step(1)
	test.check(spectator.index==0,"the list wraps around")
	test.check(not spectator.possess(),"an enemy cannot be taken over")
	spectator.toggle_free()
	var free_from: Vector3 = spectator.camera.global_position
	Input.action_press("forward")
	spectator._process(0.5)
	Input.action_release("forward")
	test.check(spectator.free and spectator.camera.global_position.distance_to(free_from)>3.0 and spectator.label.text.begins_with("BRĪVĀ KAMERA"),"free camera flies")
	test.check(not game.guards[1].can_see_player(),"guards no longer look for the dead courier")
	var health_dead: int = combat.health
	combat.hurt(10); combat.cooldown = 0
	test.check(combat.health==health_dead and not combat.fire() and not game.save_game() and not game.effects.wheel.open(),"the dead courier cannot act, be hurt or save")
	game.finish(true)
	test.check(game.result=="lost","a finished mission cannot finish again")
	game.player._physics_process(0.016)
	spectator.stop()
	test.check(not spectator.running and game.menu.visible and not game.active() and game.player.camera.current,"ending the watch returns to the result screen")
	spectator.start()
	combat.health = 100
	spectator._process(0.016)
	test.check(not spectator.running,"a new game ends spectating")
	# Atjauno stāvokli.
	game.result_gate.locked = false
	game.result_gate.set_buttons(game,false)
	combat.reset()
	for index in range(game.guards.size()):
		game.guards[index].restore_health(guards_before[index].health)
		game.guards[index].position = guards_before[index].position
		game.guards[index].ammo = guards_before[index].ammo
	game.player.position = before.position
	game.documents = before.documents
	game.menu.visible = before.menu; game.menu_title.text = before.title; game.menu_body.text = before.body; game.start_button.text = before.button
	Input.mouse_mode = before.mouse
	game.started = before.started; game.paused = before.paused; game.result = before.result

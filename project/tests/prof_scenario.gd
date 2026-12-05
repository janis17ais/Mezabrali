extends RefCounted
# Pārbaude (0.99.36): cik ilgi rit katra Kabiles scenārija soļa daļa (advance()).
func run(game: Node3D) -> void:
	var sc = game.scenario
	if not sc.start(str(sc.selectable_roles()[0].iesauka)):
		game.get_tree().quit(2); return
	game.start_or_resume()
	for i in range(240): await game.get_tree().physics_frame
	var parts := {
		"watch":func(): sc.watch(1.0/60),
		"spot_enemies":func(): sc.spot_enemies(1.0/60),
		"crossfire":func(): sc.crossfire(1.0/60),
		"hold_defenders":func(): sc.hold_defenders(),
		"capture_hidden":func(): sc.capture_hidden(1.0/60),
		"feed_gun":func(): sc.feed_gun(),
		"unstick":func(): sc.unstick(),
		"farm_dogs":func(): sc.farm_dogs(1.0/60),
		"cover_height":func(): sc.sight.cover_height(game.guards[3].position),
		"light":func(): sc.sight.light(),
		"screen 150m":func(): sc.sight.screen(game.guards[3].position+Vector3(150,1.5,0),game.guards[3].position),
		"ray":func(): game.combat.ray(game.guards[3].position+Vector3(50,1.5,0),game.guards[3].position+Vector3.UP,1),
		"advance":func(): sc.advance(1.0/60),
		"game._process":func(): game._process(1.0/60),
		"scenario._process":func(): sc._process(1.0/60),
	}
	for key in parts:
		var t := Time.get_ticks_usec()
		for i in range(100): parts[key].call()
		print("PROF %-20s %.3f ms" % [key,(Time.get_ticks_usec()-t)/100000.0])
	game.get_tree().quit(0)

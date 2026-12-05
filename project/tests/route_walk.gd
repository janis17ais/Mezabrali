extends RefCounted
# Pārbaude: kā savējie īstenībā iet uz izejas pozīcijām (nostaigātais ceļš pret taisni, lielākā novirze no taisnes).
func run(game: Node3D) -> void:
	var sc = game.scenario
	sc.roster = sc.read_roster()
	if not sc.start(str(sc.selectable_roles()[0].iesauka)):
		print("WALK start fail"); game.get_tree().quit(2); return
	game.start_or_resume()
	game.player.set_physics_process(false)
	var track := {}
	for ally in sc.allies:
		if is_instance_valid(ally) and ally!=game.player: track[ally] = {"from":ally.position,"last":ally.position,"walked":0.0,"off":0.0,"pts":[]}
	Engine.time_scale = 4.0
	for frame in range(60*60):
		await game.get_tree().physics_frame
		if frame%60==0:
			for ally in track:
				var t: Dictionary = track[ally]
				t.walked += Vector2(ally.position.x-t.last.x,ally.position.z-t.last.z).length()
				t.last = ally.position
				if frame%600==0: t.pts.append(Vector2i(int(ally.position.x),int(ally.position.z)))
				if ally.goal!=Vector3.INF:
					var a := Vector2(t.from.x,t.from.z); var b := Vector2(ally.goal.x,ally.goal.z); var p := Vector2(ally.position.x,ally.position.z)
					var off: float = absf((b-a).normalized().cross(p-a)) if a.distance_to(b)>1 else 0.0
					t.off = maxf(t.off,off)
	for ally in track:
		var t: Dictionary = track[ally]
		var goal: Vector3 = ally.goal if ally.goal!=Vector3.INF else ally.position
		print("WALK %s %s: nogājis %d m, līdz mērķim taisni no sākuma %d m, atlicis %d m, lielākā novirze %d m, phase %d %s" % [ally.group,ally.nickname,int(t.walked),int(Vector2(goal.x-t.from.x,goal.z-t.from.z).length()),int(Vector2(goal.x-ally.position.x,goal.z-ally.position.z).length()),int(t.off),sc.phase,str(t.pts)])
	game.get_tree().quit(0)

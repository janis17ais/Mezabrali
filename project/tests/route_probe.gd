extends RefCounted
# Pārbaude: savējo ceļi no sākuma līdz pozīcijām — garums un cik metru ceļa ir redzami no pagastmājas (parastais un zagšanās ceļš).
func run(game: Node3D) -> void:
	var sc = game.scenario
	if not sc.start(str(sc.selectable_roles()[0].iesauka)):
		print("ROUTE start fail"); game.get_tree().quit(2); return
	var land = game.landscape
	if land.sneak_thread!=null: land.sneak_ready(land.sneak_thread.wait_to_finish()) # karte top pavedienā — pārbaudei gaida
	for key in ["stage","support","wire_kuldiga","wire_sabile","Bloķētāji — Kuldīgas ceļš","Bloķētāji — Sabiles ceļš","Bloķētāji — Rendas ceļš"]:
		var to: Vector3 = sc.posts[key]
		var line := ""
		for kind in ["parasts","zogas"]:
			var route: Array = land.path(sc.posts.start,to) if kind=="parasts" else land.sneak_path(sc.posts.start,to)
			var length := 0.0
			var seen := 0.0
			var near_seen := 0.0
			for i in range(1,route.size()):
				var a: Vector3 = route[i-1]; var b: Vector3 = route[i]
				var seg := Vector2(b.x-a.x,b.z-a.z).length()
				length += seg
				var n := maxi(1,int(seg/2.0))
				for k in range(n):
					var p: Vector3 = a.lerp(b,(k+0.5)/n)
					if land.seen_from_watch(p):
						seen += seg/n
						if Vector2(p.x-land.sneak_from.x,p.z-land.sneak_from.z).length()<250.0: near_seen += seg/n
			line += "  %s: %d m, redzams %d m (tuvāk par 250 m: %d m)" % [kind,int(length),int(seen),int(near_seen)]
		print("ROUTE %s:%s" % [key,line])
	game.get_tree().quit(0)

extends RefCounted
# Pārbaude: cik garš ir savējo ceļš no sākuma līdz izejas pozīcijām (salīdzinājumā ar taisni).
func run(game: Node3D) -> void:
	var sc = game.scenario
	sc.roster = sc.read_roster()
	if not sc.start(str(sc.selectable_roles()[0].iesauka)):
		print("ROUTE start fail"); game.get_tree().quit(2); return
	var hall: Vector3 = sc.hall.holder.global_position
	print("ROUTE hall ",hall," start ",sc.posts.start," stage ",sc.posts.stage)
	for key in ["stage","support","wire_kuldiga","wire_sabile","Bloķētāji — Kuldīgas ceļš","Bloķētāji — Sabiles ceļš","Bloķētāji — Rendas ceļš"]:
		var to: Vector3 = sc.posts[key]
		var route: Array = game.landscape.path(sc.posts.start,to)
		var length := 0.0
		var nearest := INF
		for i in range(route.size()):
			if i>0: length += Vector2(route[i].x-route[i-1].x,route[i].z-route[i-1].z).length()
			nearest = minf(nearest,Vector2(route[i].x-hall.x,route[i].z-hall.z).length())
		var straight := Vector2(to.x-sc.posts.start.x,to.z-sc.posts.start.z).length()
		var pts := []
		for i in range(0,route.size(),maxi(1,route.size()/8)): pts.append(Vector2i(int(route[i].x),int(route[i].z)))
		print("ROUTE %s: %d m pa ceļu, %d m taisni, tuvāk ēkai %d m; %s" % [key,int(length),int(straight),int(nearest),str(pts)])
	game.get_tree().quit(0)

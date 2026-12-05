extends RefCounted
# Pārbaude (0.99.36): cik redzamu zīmējamu objektu (MeshInstance3D, MultiMeshInstance3D) ir Kabiles ainā un kur — lai zinātu,
# ko apvienot. Katram objektam skaita arī virsmas (katra virsma — atsevišķs zīmēšanas izsaukums).
func run(game: Node3D) -> void:
	var sc = game.scenario
	if not sc.start(str(sc.selectable_roles()[0].iesauka)):
		game.get_tree().quit(2); return
	var hall: Node3D = game.landscape.hall.holder
	var groups := {}
	var people: Array = []
	for node in game.guards: people.append(node)
	for node in sc.allies: if is_instance_valid(node): people.append(node)
	for item in game.find_children("*","GeometryInstance3D",true,false):
		if not (item is MeshInstance3D or item is MultiMeshInstance3D) or not item.is_visible_in_tree(): continue
		var key := "cits"
		if hall.is_ancestor_of(item): key = "pagastmaja"
		else:
			for person in people:
				if person.is_ancestor_of(item): key = "teli"; break
			if key=="cits":
				var top: Node = item
				while top.get_parent()!=game and top.get_parent()!=null: top = top.get_parent()
				key = "cits:"+str(top.name).left(24)
		var surfaces := 0
		var mesh: Mesh = item.mesh if item is MeshInstance3D else (item.multimesh.mesh if item.multimesh else null)
		if mesh: surfaces = mesh.get_surface_count()
		if not groups.has(key): groups[key] = [0,0]
		groups[key][0] += 1
		groups[key][1] += surfaces
	var keys := groups.keys()
	keys.sort_custom(func(a,b): return groups[a][1]>groups[b][1])
	for key in keys.slice(0,25): print("CENSUS %-34s objekti %5d virsmas %5d" % [key,groups[key][0],groups[key][1]])
	print("CENSUS teli %d" % people.size())
	game.get_tree().quit(0)

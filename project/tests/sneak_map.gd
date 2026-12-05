extends RefCounted
# Pārbaude: redzamības karte ap pagastmāju kā attēls (balts — redzams, zaļš — mežs, pelēks — šķērslis, sarkans — ēka).
func run(game: Node3D) -> void:
	var sc = game.scenario
	if not sc.start(str(sc.selectable_roles()[0].iesauka)):
		game.get_tree().quit(2); return
	var land = game.landscape
	if land.sneak_thread!=null: land.sneak_ready(land.sneak_thread.wait_to_finish()) # karte top pavedienā — pārbaudei gaida
	var w: Vector3 = land.sneak_from
	var size := 460
	var image := Image.create(size,size,false,Image.FORMAT_RGB8)
	var seen := 0; var total := 0
	for y in range(size):
		for x in range(size):
			var p := Vector3(w.x+(x-size/2)*2.0,0,w.z+(y-size/2)*2.0)
			var col := Color(0.35,0.3,0.25)
			if land.in_forest(p): col = Color(0.1,0.35,0.1)
			var c: Vector2i = land.cell(p)
			if land.nav.is_in_boundsv(c) and land.nav.is_point_solid(c): col = Color(0.5,0.5,0.5)
			if Vector2(p.x-w.x,p.z-w.z).length()<land.SNEAK_REACH:
				total += 1
				if land.seen_from_watch(p): col = col.lerp(Color(1,1,0.8),0.7); seen += 1
			image.set_pixel(x,y,col)
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--perf-out="): image.save_png(value.get_slice("=",1))
	print("SNEAKMAP redzams %d%% no loka" % int(100.0*seen/maxi(1,total)))
	game.get_tree().quit(0)

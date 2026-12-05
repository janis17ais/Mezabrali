extends RefCounted
# Kabiles ātrdarbības mērījums ar īstu ekrānu (nevis headless): palaiž misiju, tad pa posmiem mēra kadru laiku,
# skriptu/fizikas laiku un zīmēšanas izsaukumus, pārslēdzot tēlus, AI un ēnas, lai redzētu, kas cik maksā.
# Runtime\Godot_v4.7.2-stable_win64_console.exe --path project -- --capture --no-shots --capture-script=res://tests/perf_kabile.gd [--perf-out=<fails>]
var game: Node3D
var lines: PackedStringArray = []

func run(g: Node3D) -> void:
	game = g
	var roles: Array = game.scenario.selectable_roles()
	var role: String = str(roles[0].iesauka)
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--perf-role="): role = value.get_slice("=",1)
	if not game.scenario.start(role):
		print("PERF_FAIL start"); game.get_tree().quit(2); return
	game.start_or_resume()
	game.player.set_physics_process(false) # spēlētājs stāv; kameru liekam paši
	var hall: Node3D = game.landscape.hall.holder
	var front: Vector3 = hall.global_basis*Vector3(0,0,1)
	await settle(180)
	await measure("sakums (300 m no ēkas)")
	await snap("sakums")
	if "--perf-layers" in OS.get_cmdline_user_args(): await layers()
	# Skats uz pagastmāju no ielas puses 45 m attālumā — tur ir visi aizstāvji un uzbrucēji.
	look_from(hall.global_position+front*45.0+Vector3.UP*1.7,hall.global_position+Vector3.UP*2.0)
	await settle(120)
	await measure("pie ekas (45 m)")
	# Visi savējie pie ēkas (kā uzbrukuma brīdī): partizāni noliekti ap ēku.
	var i := 0
	for ally in game.scenario.allies:
		if not is_instance_valid(ally) or ally==game.player: continue
		var spot: Vector3 = hall.global_position+front*(14.0+float(i%5)*3.0)+(hall.global_basis*Vector3(1,0,0))*(-12.0+float(i/5)*5.0)
		ally.global_position = game.landscape.on_ground(spot,0.1)
		i += 1
	await settle(120)
	await measure("visi pie ekas")
	await snap("visi_pie_ekas")
	var tri := 0
	for ally in game.scenario.allies:
		if is_instance_valid(ally): tri = triangles(ally); break
	var gtri := triangles(game.guards[1])
	lines.append("trijsturi vienam: savejais %d, sargs %d" % [tri,gtri]); print("PERF ",lines[-1])
	var people := characters()
	micro()
	var live_faces: Array = []
	for node in people:
		for face in node.find_children("FaceMesh","MeshInstance3D",true,false):
			if face.visible: live_faces.append(face)
	for face in live_faces: face.visible = false
	await settle(20)
	await measure("AI darbojas, bez sejam")
	for face in live_faces: face.visible = true
	await settle(20)
	await measure("AI darbojas, ar sejam (atkal)")
	lines.append("teli: sargi %d, savejie %d, kopa redzami %d; fizikas soli/s %d, max soli kadra %d" % [game.guards.filter(func(x): return x.visible).size(),game.scenario.allies.size(),people.size(),Engine.physics_ticks_per_second,Engine.max_physics_steps_per_frame])
	print("PERF ",lines[-1])
	for ally in game.scenario.allies:
		if is_instance_valid(ally): ally.set_physics_process(false)
	await settle(30)
	await measure("savejo AI izslegts")
	for ally in game.scenario.allies:
		if is_instance_valid(ally): ally.set_physics_process(true)
	for guard in game.guards: guard.set_physics_process(false)
	await settle(30)
	await measure("sargu AI izslegts")
	for guard in people:
		if guard in game.guards: guard.set_physics_process(true)
	game.scenario.set_physics_process(false); game.scenario.set_process(false)
	await settle(30)
	await measure("scenarijs izslegts")
	game.scenario.set_physics_process(true); game.scenario.set_process(true)
	for node in people: node.visible = false
	await settle(30)
	await measure("teli paslepti (AI darbojas)")
	for node in people: node.visible = true
	for node in people: node.set_physics_process(false)
	await settle(30)
	await measure("teli redzami, AI izslegts")
	var faces: Array = []
	for node in people:
		for face in node.find_children("FaceMesh","MeshInstance3D",true,false):
			if face.visible: faces.append(face)
	for face in faces: face.visible = false
	await settle(20)
	await measure("bez sejam (%d)" % faces.size())
	for face in faces: face.visible = true
	var far: Array = []
	for node in people:
		far.append(node.global_position)
		node.global_position += Vector3(0,-500,0)
	await settle(20)
	await measure("teli zem zemes (arpus skata)")
	for k in range(people.size()): people[k].global_position = far[k]
	for node in people: node.set_physics_process(true)
	var sun: DirectionalLight3D = find_sun()
	if sun!=null:
		sun.shadow_enabled = false
		await settle(30)
		await measure("bez saules enam")
		sun.shadow_enabled = true
	var file_path := "user://perf_kabile.txt"
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--perf-out="): file_path = value.get_slice("=",1)
	var f := FileAccess.open(file_path,FileAccess.WRITE)
	if f!=null: f.store_string("\n".join(lines)+"\n"); f.close()
	print("PERF_DONE ",ProjectSettings.globalize_path(file_path))
	game.get_tree().quit()

func characters() -> Array:
	var list: Array = []
	for guard in game.guards:
		if guard.visible: list.append(guard)
	for ally in game.scenario.allies:
		if is_instance_valid(ally) and ally.visible: list.append(ally)
	return list

func find_sun() -> DirectionalLight3D:
	for node in game.find_children("*","DirectionalLight3D",true,false): return node
	return null

func look_from(at: Vector3, target: Vector3) -> void:
	# Kameru vada spēlētājs (game.player.apply_camera()), tāpēc pārvieto spēlētāju un pagriež skatu.
	game.player.position = game.landscape.on_ground(at,0.1)
	var d := target-at
	game.player.yaw = atan2(-d.x,-d.z)
	game.player.pitch = -0.12
	game.player.apply_camera()

func settle(frames: int) -> void:
	for n in range(frames): await game.get_tree().process_frame

func measure(label: String) -> void:
	var frames := 0
	var start := Time.get_ticks_usec()
	var proc := 0.0; var phys := 0.0; var draws := 0.0; var objects := 0.0; var prims := 0.0
	var worst := 0.0
	var last := start
	while Time.get_ticks_usec()-start<5000000:
		await game.get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst,float(now-last)/1000.0); last = now
		frames += 1
		proc += Performance.get_monitor(Performance.TIME_PROCESS)*1000.0
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		objects += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var secs := float(Time.get_ticks_usec()-start)/1000000.0
	var n := float(maxi(frames,1))
	var line := "%-30s FPS %5.1f | kadrs %5.1f ms (sliktakais %5.1f) | process %5.1f ms | fizika %5.1f ms | draw %6.0f | objekti %6.0f | trijst. %8.0f" % [label,frames/secs,secs*1000.0/n,worst,proc/n,phys/n,draws/n,objects/n,prims/n]
	print("PERF ",line)
	lines.append(line)

func timed(label: String, reps: int, job: Callable) -> void:
	var start := Time.get_ticks_usec()
	for n in range(reps): job.call()
	var line := "  mikro %-44s %7.3f ms" % [label,float(Time.get_ticks_usec()-start)/1000.0/reps]
	print("PERF ",line); lines.append(line)

func micro() -> void:
	var ally: Node = null
	for item in game.scenario.allies:
		if is_instance_valid(item) and item!=game.player and not item.dead: ally = item; break
	var guard: Node = null
	for item in game.guards:
		if item.visible and item.is_physics_processing() and not item.dead and not item.riding: guard = item; break
	var sleeper: Node = null
	for item in game.guards:
		if item.visible and item.riding and not item.dead: sleeper = item; break
	var dt := 1.0/60.0
	if ally!=null:
		ally.model.set_meta("pose_skip_tick",-1)
		timed("savejais animate()",50,func(): game.art.animate(ally.model,0.3,1.0,false,false,0,0,false,dt))
		timed("savejais animate() temejot",50,func(): game.art.animate(ally.model,0.3,0.0,false,true,0,0,false,dt))
		timed("savejais target_for()",50,func(): game.scenario.target_for(ally))
		timed("savejais _physics_process() viss",50,func(): ally._physics_process(dt))
	if guard!=null:
		timed("sargs animate()",50,func(): game.art.animate(guard.model,0.3,1.0,false,false,0,0,false,dt))
		timed("sargs can_see_player()",50,func(): guard.can_see_player())
		timed("sargs _physics_process() viss",50,func(): guard._physics_process(dt))
	if sleeper!=null:
		timed("gulosais sargs _physics_process()",50,func(): sleeper._physics_process(dt))
	var team: Array = game.scenario.allies.filter(func(x): return is_instance_valid(x) and not x.dead)
	var awake: Array = game.guards.filter(func(x): return x.visible and x.is_physics_processing())
	timed("VISI savejie _physics_process() (%d)" % team.size(),10,func():
		for a in team: a._physics_process(dt))
	timed("VISI savejie animate() temejot",10,func():
		for a in team: game.art.animate(a.model,0.3,0.0,false,true,0,0,false,dt))
	timed("VISI savejie animate() ejot",10,func():
		for a in team: game.art.animate(a.model,0.3,1.0,false,false,0,0,false,dt))
	timed("VISI savejie move_and_slide()",10,func():
		for a in team: a.move_and_slide())
	timed("VISI savejie formation()",10,func():
		for a in team: game.scenario.formation(a))
	timed("VISI savejie suppress_point()",10,func():
		for a in team: game.scenario.suppress_point(a))
	timed("VISI savejie deadwood_slow()",10,func():
		for a in team: game.landscape.deadwood_slow(a.position))
	timed("VISI savejie water_depth()",10,func():
		for a in team: if game.landscape.has_method("water_depth"): game.landscape.water_depth(a.position.x,a.position.z))
	timed("VISI savejie pose_due()",10,func():
		for a in team: game.art.pose_due(a.model,dt))
	timed("VISI savejie target_for()",10,func():
		for a in team: game.scenario.target_for(a))
	timed("VISI nomodā sargi _physics_process() (%d)" % awake.size(),10,func():
		for g in awake: g._physics_process(dt))
	var rigs: Array = []
	for a in team+awake:
		if a.model.has_meta("skeleton"): rigs.append(a.model.get_meta("skeleton"))
	timed("VISI skeleti force_update_all_bone_transforms (%d)" % rigs.size(),10,func():
		for r in rigs: r.force_update_all_bone_transforms())
	timed("scenario _physics_process()",20,func(): game.scenario._physics_process(dt))
	timed("scenario _process()",20,func(): game.scenario._process(dt))
	timed("game _process()",20,func(): game._process(dt))
	if game.squad.has_method("_physics_process"): timed("squad _physics_process()",20,func(): game.squad._physics_process(dt))
	if game.combat.has_method("_physics_process"): timed("combat _physics_process()",20,func(): game.combat._physics_process(dt))
	if game.insects.has_method("_process"): timed("insects _process()",20,func(): game.insects._process(dt))
	if game.sound.has_method("_process"): timed("sound _process()",20,func(): game.sound._process(dt))
	if game.weather.has_method("_process"): timed("weather _process()",20,func(): game.weather._process(dt))
	if game.weather.has_method("_physics_process"): timed("weather _physics_process()",20,func(): game.weather._physics_process(dt))

# Sākuma skatā pa vienam paslēpj spēles tiešos bērnus un ainavas bērnus, lai redzētu, kurš zīmē visvairāk.
func layers() -> void:
	var groups: Array = []
	for child in game.get_children():
		if child is Node3D and child.visible: groups.append(child)
	for node in groups:
		node.visible = false
		await settle(6)
		await measure_short("bez "+str(node.name)+" ("+str(node.get_child_count())+")")
		node.visible = true

func measure_short(label: String) -> void:
	var frames := 0; var start := Time.get_ticks_usec(); var draws := 0.0; var prims := 0.0
	while Time.get_ticks_usec()-start<1500000:
		await game.get_tree().process_frame
		frames += 1
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var n := float(maxi(frames,1))
	var line := "  %-40s kadrs %6.1f ms | draw %5.0f | trijst. %8.0f" % [label,float(Time.get_ticks_usec()-start)/1000.0/n,draws/n,prims/n]
	print("PERF ",line); lines.append(line)

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var out := "user://"
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--perf-out="): out = value.get_slice("=",1).get_base_dir()+"/"
	game.get_viewport().get_texture().get_image().save_png(out+"perf_"+name+".png")

func triangles(root: Node) -> int:
	var total := 0
	for mesh_node in root.find_children("*","MeshInstance3D",true,false):
		if mesh_node.mesh==null or not mesh_node.is_visible_in_tree(): continue
		for surface in range(mesh_node.mesh.get_surface_count()):
			var arrays: Array = mesh_node.mesh.surface_get_arrays(surface)
			var index: Variant = arrays[Mesh.ARRAY_INDEX]
			total += (index.size() if index!=null else arrays[Mesh.ARRAY_VERTEX].size())/3
	return total

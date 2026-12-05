extends Node3D
var game: Node3D
var marks: Array = []
var scents: Array = []
var side := -1.0
# 0.99.35 (lietotājs: „pēdas atstāj visi, ne tikai spēlētājs”): sargu, savējo un ciema ļaužu pēdas. Visas vienā MultiMesh
# (viens zīmēšanas izsaukums, arī Kabilē ar ~45 tēliem); riņķa buferis — jaunākā pēda aizstāj vecāko. Soļus nosaka pēc
# nostaigātā attāluma (ik NPC_STRIDE m), tēlu pārbauda ik NPC_TICK s. Pēdas nav: guļus/rāpus, mašīnā, ēkas augšstāvā
# (tēls augstāk par zemi), paslēpušies. Suņa smakas pēdas (scents) — tikai spēlētāja, kā līdz šim. Skaitļi — spēles iecere.
const NPC_MARKS := 1600
const NPC_STRIDE := 0.72
const NPC_TICK := 0.1
const NPC_AGE := 180.0
var npc_marks: MultiMeshInstance3D
var npc_born := PackedFloat32Array()
var npc_next := 0
var npc_clock := 0.0
var npc_tick := 0.0
var npc_sweep := 0.0
var walkers := {} # instance_id -> [pēdējā pēdas vieta, puse]

func _ready() -> void:
	npc_marks = MultiMeshInstance3D.new()
	npc_marks.name = "CitasPedas"
	npc_marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.size = Vector3(0.12,0.014,0.28)
	multi.mesh = box
	multi.instance_count = NPC_MARKS
	for index in range(NPC_MARKS): multi.set_instance_transform(index,Transform3D(Basis().scaled(Vector3.ZERO),Vector3.ZERO))
	npc_marks.multimesh = multi
	npc_marks.material_override = StandardMaterial3D.new()
	add_child(npc_marks)
	npc_born.resize(NPC_MARKS)
	npc_born.fill(-1.0)
	paint_npc()

func paint_npc() -> void:
	if npc_marks==null or game==null or game.weather==null: return
	npc_marks.material_override.albedo_color = Color("79838a") if game.weather.snow_cover>0.005 else Color("292b20")

func stamp(p: Vector3, yaw: float) -> void:
	if game.player.prone:
		scents.append({"position":game.landscape.on_ground(p),"age":0.0})
		if scents.size()>240: scents.pop_front()
		return
	side = -side
	p += Vector3(side*0.14,0,0).rotated(Vector3.UP,yaw)
	p = game.landscape.on_ground(p,0.035)
	create_mark(p,yaw,0)
	scents.append({"position":p,"age":0.0})
	if scents.size()>240: scents.pop_front()

func create_mark(p: Vector3, yaw: float, age: float) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.12,0.014,0.28)
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("79838a") if game.weather.snow_cover>0.005 else Color("292b20")
	node.material_override = mat
	node.position = p
	var up: Vector3 = game.landscape.normal_at(p)
	var z := Vector3(sin(yaw),0,cos(yaw))
	var x := up.cross(z).normalized()
	node.basis = Basis(x,up,x.cross(up).normalized())
	add_child(node)
	marks.append({"node":node,"age":age,"yaw":yaw})
	if marks.size()>240:
		marks.pop_front().node.queue_free()

func save_data() -> Dictionary:
	var saved_marks := []
	var saved_scents := []
	for mark in marks: saved_marks.append({"position":game.vector_data(mark.node.position),"age":mark.age,"yaw":mark.yaw})
	for scent in scents: saved_scents.append({"position":game.vector_data(scent.position),"age":scent.age})
	return {"marks":saved_marks,"scents":saved_scents}

func valid_data(data: Variant) -> bool:
	if not data is Dictionary: return false
	for key in ["marks","scents"]:
		if not data.get(key) is Array or data[key].size()>240: return false
		for item in data[key]:
			if not item is Dictionary or not game.valid_vector(item.get("position")) or not game.valid_number(item.get("age"),0,1000): return false
			if key=="marks" and not game.valid_number(item.get("yaw"),-10000,10000): return false
	return true

func restore(data: Dictionary) -> void:
	clear()
	for mark in data.marks: create_mark(game.from_data(mark.position),mark.yaw,mark.age)
	for scent in data.scents: scents.append({"position":game.from_data(scent.position),"age":scent.age})

func clear() -> void:
	for mark in marks: mark.node.queue_free()
	marks.clear()
	scents.clear()
	walkers.clear()
	if npc_marks!=null:
		for index in range(NPC_MARKS):
			if npc_born[index]>=0.0: npc_marks.multimesh.set_instance_transform(index,Transform3D(Basis().scaled(Vector3.ZERO),Vector3.ZERO))
		npc_born.fill(-1.0)
		npc_next = 0
	paint_npc.call_deferred() # laikapstākļi (sniegs) jaunajai misijai tiek iestatīti pēc clear()

func _process(delta: float) -> void:
	if not game.active(): return
	for mark in marks: mark.age += delta * (1+game.weather.rain*0.5)
	for scent in scents: scent.age += delta * (1+game.weather.rain)
	while not marks.is_empty() and marks[0].age>180: marks.pop_front().node.queue_free()
	while not scents.is_empty() and scents[0].age>120: scents.pop_front()
	npc_clock += delta*(1+game.weather.rain*0.5)
	npc_tick += delta
	if npc_tick>=NPC_TICK:
		npc_tick = 0.0
		step_people()
	npc_sweep += delta
	if npc_sweep>=1.0: # vecās pēdas izzūd (lietus — ātrāk), kā spēlētāja pēdas
		npc_sweep = 0.0
		for index in range(NPC_MARKS):
			if npc_born[index]>=0.0 and npc_clock-npc_born[index]>NPC_AGE:
				npc_born[index] = -1.0
				npc_marks.multimesh.set_instance_transform(index,Transform3D(Basis().scaled(Vector3.ZERO),Vector3.ZERO))

func people() -> Array:
	var list: Array = []
	for guard in game.guards: list.append(guard)
	for person in get_tree().get_nodes_in_group("burnable"): list.append(person) # savējie un ciema ļaudis (ally.gd)
	return list

func step_people() -> void:
	for person in people():
		if not is_instance_valid(person) or not person.is_inside_tree() or not person.visible: continue
		var id: int = person.get_instance_id()
		if person.get("dead") or person.get("riding") or person.get("cowering") or person.get("hiding_inside"):
			walkers.erase(id); continue
		var model: Node3D = person.get("model")
		if model!=null and model.get_meta("prone",false): walkers.erase(id); continue
		var at: Vector3 = person.global_position
		if not walkers.has(id):
			walkers[id] = [at,1.0]
			continue
		var last: Vector3 = walkers[id][0]
		var gap := Vector2(at.x-last.x,at.z-last.z).length()
		if gap>4.0: walkers[id][0] = at; continue # pārcelts (ne soļi)
		if gap<NPC_STRIDE: continue
		var ground: Vector3 = game.landscape.on_ground(at,0.035)
		walkers[id][0] = at
		if at.y-ground.y>0.45: continue # ēkas stāvā, uz gultas u. c. — ne uz zemes
		var yaw := atan2(at.x-last.x,at.z-last.z)
		var foot: float = -float(walkers[id][1])
		walkers[id][1] = foot
		stamp_npc(game.landscape.on_ground(ground+Vector3(foot*0.14,0,0).rotated(Vector3.UP,yaw),0.035),yaw)

func stamp_npc(p: Vector3, yaw: float) -> void:
	var up: Vector3 = game.landscape.normal_at(p)
	var z := Vector3(sin(yaw),0,cos(yaw))
	var x := up.cross(z).normalized()
	npc_marks.multimesh.set_instance_transform(npc_next,Transform3D(Basis(x,up,x.cross(up).normalized()),p))
	npc_born[npc_next] = npc_clock
	npc_next = (npc_next+1)%NPC_MARKS

func npc_count() -> int:
	var count := 0
	for born in npc_born:
		if born>=0.0: count += 1
	return count

func recent_scent(p: Vector3, radius: float) -> Variant:
	for i in range(scents.size()-1,-1,-1):
		if p.distance_to(scents[i].position)<radius*game.weather.propagation(scents[i].position,p,true): return scents[i].position
	return null

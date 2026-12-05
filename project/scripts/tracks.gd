extends Node3D
var game: Node3D
var marks: Array = []
var scents: Array = []
var side := -1.0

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

func _process(delta: float) -> void:
	if not game.active(): return
	for mark in marks: mark.age += delta * (1+game.weather.rain*0.5)
	for scent in scents: scent.age += delta * (1+game.weather.rain)
	while not marks.is_empty() and marks[0].age>180: marks.pop_front().node.queue_free()
	while not scents.is_empty() and scents[0].age>120: scents.pop_front()

func recent_scent(p: Vector3, radius: float) -> Variant:
	for i in range(scents.size()-1,-1,-1):
		if p.distance_to(scents[i].position)<radius*game.weather.propagation(scents[i].position,p,true): return scents[i].position
	return null

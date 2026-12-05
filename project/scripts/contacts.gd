extends RefCounted
var game: Node3D
var known := {}
var seen := {}
func visible_guard(guard: Node3D) -> bool:
	var camera: Camera3D=game.player.camera
	var target: Vector3=guard.global_position+Vector3.UP*1.4
	var eye: Vector3=game.player.global_position+Vector3.UP*game.player.eye_height()
	if eye.distance_to(target)>85 or camera.is_position_behind(target):return false
	if not game.get_viewport().get_visible_rect().has_point(camera.unproject_position(target)):return false
	return game.combat.ray(eye,target,1).is_empty()
func update() -> void:
	seen.clear()
	for i in range(game.guards.size()):
		var guard: Node3D=game.guards[i]
		if visible_guard(guard):
			seen[i]=true
			known[i]={"position":game.vector_data(guard.position),"dead":guard.dead}
func reset() -> void:
	known.clear();seen.clear()
func save_data() -> Dictionary:
	var data: Dictionary={}
	for i in known:data[str(i)]=known[i].duplicate(true)
	return data
func valid_data(data: Variant) -> bool:
	if not data is Dictionary or data.size()>3:return false
	for key in data:
		if str(key) not in ["0","1","2"] or not data[key] is Dictionary or not game.valid_vector(data[key].get("position")) or not data[key].get("dead") is bool:return false
	return true
func restore(data: Dictionary) -> void:
	reset()
	for key in data:known[int(key)]=data[key].duplicate(true)

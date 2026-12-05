extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var model = load("res://assets/models/partizans.scn").instantiate()
	root.add_child(model)
	for m in model.find_children("*","MeshInstance3D",true,false):
		for s in range(m.mesh.get_surface_count()):
			var mat = m.mesh.surface_get_material(s)
			print(m.name," ",mat.resource_name," texture=",mat.albedo_texture!=null," normal=",mat.normal_enabled," rough=",mat.roughness)
	quit()

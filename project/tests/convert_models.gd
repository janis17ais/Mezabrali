extends SceneTree

func _initialize() -> void:
	for name in ["soldier", "courier"]:
		var doc := FBXDocument.new()
		var state := FBXState.new()
		var error := doc.append_from_file("res://assets/models/" + name + ".fbx", state)
		assert(error == OK)
		var scene := doc.generate_scene(state)
		root.add_child(scene)
		print("MODEL ", name)
		inspect(scene)
		var packed := PackedScene.new()
		packed.pack(scene)
		print("SAVE ", ResourceSaver.save(packed, "res://assets/models/" + name + ".scn"))
		scene.queue_free()
	quit()

func inspect(node: Node) -> void:
	if node is Node3D: print("NODE ", node.name, " ", node.transform)
	if node is AnimationPlayer: print("ANIMATIONS ", node.get_animation_list())
	if node is MeshInstance3D:
		for i in range(node.mesh.get_surface_count()):
			var mat = node.mesh.surface_get_material(i)
			print("MATERIAL ", i, " ", mat.resource_name, " ", mat.albedo_color)
	if node is Skeleton3D:
		print("BONES ", node.name)
		for i in range(node.get_bone_count()): print(node.get_bone_name(i))
	for child in node.get_children(): inspect(child)

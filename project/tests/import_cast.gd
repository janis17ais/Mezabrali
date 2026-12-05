extends SceneTree
func _initialize() -> void:
	for name in ["human","shepherd"]:
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		var err := document.append_from_file("res://assets/models/"+name+".glb",state)
		assert(err==OK)
		var scene := document.generate_scene(state)
		var anim: AnimationPlayer = scene.find_child("AnimationPlayer",true,false)
		print(name," CLIPS ",anim.get_animation_list())
		var sk: Skeleton3D = scene.find_child("Skeleton3D",true,false)
		print(name," BONES ",sk.get_bone_count())
		var packed := PackedScene.new()
		assert(packed.pack(scene)==OK)
		assert(ResourceSaver.save(packed,"res://assets/models/"+name+".scn",ResourceSaver.FLAG_BUNDLE_RESOURCES|ResourceSaver.FLAG_COMPRESS)==OK)
		scene.free()
	quit()

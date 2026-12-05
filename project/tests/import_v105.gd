extends SceneTree
func _initialize() -> void:
	for title in ["partizans","cekists","istrebikelis","kar98","ppsh","mosin"]:
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		assert(doc.append_from_file("res://assets/models/"+title+".glb",state)==OK)
		var scene := doc.generate_scene(state)
		var skeleton := scene.find_child("Skeleton3D",true,false) as Skeleton3D
		if skeleton:
			print(title," bones=",skeleton.get_bone_count()," clips=",scene.find_child("AnimationPlayer",true,false).get_animation_list())
			for bone in ["Hips","Head","UpperArm.L","Fist.L","LowerLeg.L_end"]:
				print(bone," ",skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin)
		var packed := PackedScene.new()
		assert(packed.pack(scene)==OK)
		assert(ResourceSaver.save(packed,"res://assets/models/"+title+".scn",ResourceSaver.FLAG_BUNDLE_RESOURCES|ResourceSaver.FLAG_COMPRESS)==OK)
		scene.free()
	quit()

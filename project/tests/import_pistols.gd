extends SceneTree
# Pārvērš lejupielādētos pistoļu modeļus (assets/models/p38.glb, tt33.glb) par .scn ieroča telpā:
# stobrs uz -Z, augšup +Y, metri, sākumpunkts uz aizslēga ass virs spala. Lietošana:
# godot --headless --path project -s res://tests/import_pistols.gd
const SHIFT := {"p38":Vector3(0,-0.035,-0.05),"tt33":Vector3(0,-0.037,-0.05)}
const DROP := ["cartridge_Case_001","bullet_001"]
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	for title in ["p38","tt33"]:
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		assert(doc.append_from_file("res://assets/models/"+title+".glb",state)==OK)
		var scene := doc.generate_scene(state)
		root.add_child(scene)
		var holder := Node3D.new()
		holder.name = "Pistol"
		root.add_child(holder)
		var box := AABB()
		var first := true
		for mesh in scene.find_children("*","MeshInstance3D",true,false):
			var skip := false
			var parent: Node = mesh
			while parent!=null and parent!=scene:
				if str(parent.name) in DROP: skip = true
				parent = parent.get_parent()
			if skip: continue
			var part := MeshInstance3D.new()
			part.name = str(mesh.name).replace("_set2_0","").replace("_set1_0","").replace("_Material_0","")
			part.mesh = mesh.mesh
			# Modeļos stobrs rāda uz +Z: pagriež par 180° ap Y un pārbīda.
			part.transform = Transform3D(Basis(Vector3.UP,PI),SHIFT[title])*mesh.global_transform
			holder.add_child(part)
			part.owner = holder
			var world: AABB = part.transform*mesh.mesh.get_aabb()
			box = world if first else box.merge(world)
			first = false
			for surface in range(mesh.mesh.get_surface_count()):
				var material: BaseMaterial3D = mesh.mesh.surface_get_material(surface)
				material.cull_mode = BaseMaterial3D.CULL_BACK
		var packed := PackedScene.new()
		assert(packed.pack(holder)==OK)
		assert(ResourceSaver.save(packed,"res://assets/models/"+title+".scn",ResourceSaver.FLAG_BUNDLE_RESOURCES|ResourceSaver.FLAG_COMPRESS)==OK)
		print("PISTOL ",title," parts ",holder.get_child_count()," from ",box.position.snapped(Vector3.ONE*0.001)," to ",box.end.snapped(Vector3.ONE*0.001))
		scene.queue_free()
		holder.queue_free()
	quit()

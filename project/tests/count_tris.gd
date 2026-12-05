extends SceneTree
# Trijstūru un LOD līmeņu skaits modeļos (0.99.33 ātrdarbībai): godot --headless --path project -s tests/count_tris.gd
func _init() -> void:
	for kind in ["partizans","cekists","istrebikelis","kar98","mosin","ppsh","mp40","mg34","man2","stg44","woman","woman2"]:
		var root: Node = load("res://assets/models/"+kind+".scn").instantiate()
		var total := 0
		var parts := []
		for node in root.find_children("*","MeshInstance3D",true,false):
			var mesh: Mesh = node.mesh
			if mesh==null: continue
			var count := 0; var lods := 0
			for s in range(mesh.get_surface_count()):
				var data: Dictionary = RenderingServer.mesh_get_surface(mesh.get_rid(),s)
				var arrays: Array = mesh.surface_get_arrays(s)
				var index: Variant = arrays[Mesh.ARRAY_INDEX]
				count += (index.size() if index!=null else arrays[Mesh.ARRAY_VERTEX].size())/3
				lods = maxi(lods,(data.get("lods",[]) as Array).size())
			total += count
			parts.append("%s:%d%s" % [node.name,count,"" if lods==0 else "(lod %d)" % lods])
		print("TRIS %s %d  %s" % [kind,total," ".join(parts)])
		root.free()
	quit()

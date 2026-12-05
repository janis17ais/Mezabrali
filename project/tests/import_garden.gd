extends SceneTree
# Dārza augu modeļu ievešana no Quaternius „Nature Crops Pack” (CC0) OBJ failiem:
#   godot --headless --path project -s res://tests/import_garden.gd -- --src=<mape ar .obj un .mtl>
# Katram modelim saglabā res://assets/models/garden/<nosaukums>.res — viens ArrayMesh, pa virsmai uz materiālu.
const MODELS := ["Apple_4","Lettuce_4","Beet_4","Carrot_4","Pumpkin_4","Tomato_2","BushBerries_4","Grass_3"]

func _init() -> void:
	var src := ""
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--src="): src = value.get_slice("=",1)
	for name in MODELS:
		var mesh := convert_model(src.path_join(name+".obj"),src.path_join(name+".mtl"))
		var path := "res://assets/models/garden/%s.res" % name.to_lower()
		print("GARDEN ",name," ",ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)," ",mesh.get_surface_count()," ",mesh.get_aabb())
	quit()

func colours(path: String) -> Dictionary:
	var found := {}
	var current := ""
	for line in FileAccess.get_file_as_string(path).split("\n"):
		var parts := line.strip_edges().split(" ",false)
		if parts.size()>=2 and parts[0]=="newmtl": current = parts[1]
		elif parts.size()>=4 and parts[0]=="Kd": found[current] = Color(float(parts[1]),float(parts[2]),float(parts[3])).linear_to_srgb()
	return found

func convert_model(obj: String, mtl: String) -> ArrayMesh:
	var paints := colours(mtl)
	var points: Array[Vector3] = []
	var normals: Array[Vector3] = []
	var tools := {}
	var current := ""
	for line in FileAccess.get_file_as_string(obj).split("\n"):
		var parts := line.strip_edges().split(" ",false)
		if parts.is_empty(): continue
		if parts[0]=="v": points.append(Vector3(float(parts[1]),float(parts[2]),float(parts[3])))
		elif parts[0]=="vn": normals.append(Vector3(float(parts[1]),float(parts[2]),float(parts[3])))
		elif parts[0]=="usemtl": current = parts[1]
		elif parts[0]=="f":
			if not tools.has(current):
				tools[current] = SurfaceTool.new()
				tools[current].begin(Mesh.PRIMITIVE_TRIANGLES)
			var corners := []
			for index in range(1,parts.size()):
				var ids := parts[index].split("/")
				corners.append([points[int(ids[0])-1],normals[int(ids[2])-1] if ids.size()>2 and ids[2]!="" else Vector3.UP])
			for index in range(1,corners.size()-1): # daudzstūri sadala trijstūros; Godot priekšpuse ir pulksteņrādītāja virzienā
				for corner in [corners[0],corners[index+1],corners[index]]:
					tools[current].set_normal(corner[1])
					tools[current].add_vertex(corner[0])
	var mesh := ArrayMesh.new()
	for name in tools:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = paints.get(name,Color.GRAY)
		paint.roughness = 1.0
		tools[name].set_material(paint)
		tools[name].commit(mesh)
		mesh.surface_set_name(mesh.get_surface_count()-1,name)
	return mesh

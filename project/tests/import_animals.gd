extends SceneTree
# Pārvērš Quaternius „Farm Animals” komplekta govi (CC0, Cow.obj) par assets/models/cow.scn.
# Avotā govs ir balta ar melniem laukumiem; Vidzemē 1949. gadā valdošā šķirne bija Latvijas brūnā, tāpēc krāsas nomainītas.
# Mērogs: avota augstums 5,15 vienības -> 1,40 m (skausts ap 1,3 m). Lietošana:
# godot --headless --path project -s res://tests/import_animals.gd -- --src=/ceļš/uz/mapi/ar/cow.obj
const COLORS := {"White":Color("7a4a2e"),"Black":Color("643a26"),"Pink":Color("c39a8a")}
const SCALE := 0.272

func _initialize() -> void:
	var source := ""
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--src="): source = value.get_slice("=",1)
	var text := FileAccess.get_file_as_string(source.path_join("cow.obj"))
	if text.is_empty():
		print("IMPORT cow — avota fails nav atrasts")
		quit()
		return
	var points := PackedVector3Array()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var color := Color.WHITE
	var faces := 0
	for line in text.split("\n"):
		var parts := line.strip_edges().split(" ",false)
		if parts.is_empty(): continue
		if parts[0]=="v": points.append(Vector3(float(parts[1]),float(parts[2]),float(parts[3]))*SCALE)
		elif parts[0]=="usemtl": color = COLORS.get(parts[1],Color.WHITE)
		elif parts[0]=="f":
			var corners: Array = []
			for index in range(1,parts.size()): corners.append(points[int(parts[index].get_slice("/",0))-1])
			for index in range(1,corners.size()-1): # daudzstūri sadala vēdeklī; OBJ tinums ir pretējs Godot tinumam
				var normal: Vector3 = (corners[index+1]-corners[0]).cross(corners[index]-corners[0]).normalized()
				for corner in [corners[0],corners[index+1],corners[index]]:
					tool.set_color(color)
					tool.set_normal(-normal)
					tool.add_vertex(corner)
				faces += 1
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.95
	var mesh := tool.commit()
	mesh.surface_set_material(0,material)
	var node := MeshInstance3D.new()
	node.name = "cow"
	node.mesh = mesh
	var packed := PackedScene.new()
	assert(packed.pack(node)==OK)
	assert(ResourceSaver.save(packed,"res://assets/models/cow.scn",ResourceSaver.FLAG_COMPRESS)==OK)
	print("IMPORT cow trijstūri ",faces," robežas ",mesh.get_aabb().position.snapped(Vector3.ONE*0.01)," ",mesh.get_aabb().end.snapped(Vector3.ONE*0.01))
	quit()

extends RefCounted
# Tēlu materiāli: āda, acis, audums, āda (jostas) un metāls ar vienotu
# debess puslodes apgaismojumu. Darbojas abos kvalitātes režīmos.
const ShaderLibrary = preload("res://scripts/shader_library.gd")
var cache := {}
var eye_meshes := {}

func shader(name: String) -> Shader:
	return ShaderLibrary.fetch(name)

func apply(body: Node3D, kind: String) -> void:
	for mesh in body.find_children("*","MeshInstance3D",true,false):
		var title := str(mesh.name)
		if title.begins_with("Eyeball") or title.begins_with("Iris") or title.begins_with("Pupil"):
			eye(mesh,kind,0 if title.begins_with("Eyeball") else 1 if title.begins_with("Iris") else 2)
			continue
		for surface in range(mesh.mesh.get_surface_count()):
			var source: Material = mesh.mesh.surface_get_material(surface)
			if not source is StandardMaterial3D: continue
			var label: String = source.resource_name
			if label.contains("Skin"):
				if source.albedo_texture!=null: mesh.set_surface_override_material(surface,skin(source,kind if title.begins_with("Hand") else ""))
			elif label.contains("Wool") or label=="CapGrey":
				pass # cloth.gdshader, uzlikts art.finish_cloth()
			else:
				mesh.set_surface_override_material(surface,surface_material(source,label))

# Plaukstu tekstūras tonis pieskaņots katra tēla sejas fotogrāfijai (vaiga krāsa / plaukstas krāsa).
const HAND_TONE := {"partizans":Vector3(0.90,0.86,0.87),"istrebikelis":Vector3(0.90,0.82,0.83),"cekists":Vector3(0.95,0.98,1.20)}
func skin(source: StandardMaterial3D, hand: String="") -> ShaderMaterial:
	var key := "skin%d%s" % [source.albedo_texture.get_rid().get_id(),hand]
	if cache.has(key): return cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = shader("skin")
	mat.set_shader_parameter("skin_texture",source.albedo_texture)
	if HAND_TONE.has(hand):
		mat.set_shader_parameter("tone",HAND_TONE[hand])
		mat.set_shader_parameter("mottle",1.0)
	cache[key] = mat
	return mat

func surface_material(source: StandardMaterial3D, label: String) -> ShaderMaterial:
	var key := "surface%d" % source.get_rid().get_id()
	if cache.has(key): return cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = shader("surface")
	mat.set_shader_parameter("tint",ShaderLibrary.rgba(source.albedo_color))
	mat.set_shader_parameter("use_albedo",source.albedo_texture!=null)
	if source.albedo_texture!=null: mat.set_shader_parameter("albedo_tex",source.albedo_texture)
	mat.set_shader_parameter("use_normal",source.normal_enabled and source.normal_texture!=null)
	if source.normal_texture!=null: mat.set_shader_parameter("normal_tex",source.normal_texture)
	mat.set_shader_parameter("normal_depth",source.normal_scale)
	if source.ao_enabled and source.ao_texture!=null: mat.set_shader_parameter("ao_tex",source.ao_texture)
	if source.roughness_texture!=null: mat.set_shader_parameter("rough_tex",source.roughness_texture)
	if source.metallic_texture!=null: mat.set_shader_parameter("metal_tex",source.metallic_texture)
	mat.set_shader_parameter("roughness",source.roughness)
	mat.set_shader_parameter("metallic",source.metallic)
	var leather := label.contains("Leather") or label.contains("Visor")
	var hard := leather or label.contains("Button") or label.contains("Teeth") or source.metallic>0.5
	mat.set_shader_parameter("specular",0.5 if leather else 0.3)
	mat.set_shader_parameter("fuzz",0.0 if hard else 0.5)
	if leather: mat.set_shader_parameter("roughness",0.42 if label.contains("Visor") else 0.55)
	cache[key] = mat
	return mat

# Ieroču PBR kartes paliek, bet laka un koks pieskaņoti apmākušās dienas gaismai:
# oriģinālās tekstūras ir stipri piesātinātas un bez debess atspīdumiem izskatās oranžas.
const WEAPON_TONE := {"mosin":[0.62,0.40],"ppsh":[0.70,0.58]}
func weapon(model: Node3D, kind: String) -> void:
	if not WEAPON_TONE.has(kind): return
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		for surface in range(mesh.mesh.get_surface_count()):
			var source: Material = mesh.mesh.surface_get_material(surface)
			if not source is StandardMaterial3D or source.albedo_texture==null: continue
			var mat: ShaderMaterial = surface_material(source,"Weapon").duplicate()
			mat.set_shader_parameter("saturation",WEAPON_TONE[kind][0])
			mat.set_shader_parameter("brightness",WEAPON_TONE[kind][1])
			mat.set_shader_parameter("fuzz",0.0)
			mat.set_shader_parameter("specular",0.5)
			mesh.set_surface_override_material(surface,mat)

# Acu daļām pievieno UV2 = vieta acs plaknē, lai ēnotājs zinātu centru arī pēc skeleta deformācijas.
func eye(mesh: MeshInstance3D, kind: String, part: int) -> void:
	var source: ArrayMesh = mesh.mesh
	var key := source.get_rid().get_id()
	if not eye_meshes.has(key):
		var arrays := source.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bounds := AABB(points[0],Vector3.ZERO)
		for point in points: bounds = bounds.expand(point)
		var centre := bounds.get_center()
		var radius := maxf(bounds.size.x,bounds.size.y)*0.5
		var plane := PackedVector2Array(); plane.resize(points.size())
		for i in range(points.size()): plane[i] = Vector2((points[i].x-centre.x)/radius,(points[i].y-centre.y)/radius)
		arrays[Mesh.ARRAY_TEX_UV2] = plane
		var rebuilt := ArrayMesh.new()
		rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},source.surface_get_format(0)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		rebuilt.surface_set_material(0,source.surface_get_material(0))
		eye_meshes[key] = rebuilt
	mesh.mesh = eye_meshes[key]
	var mat_key := "eye%d%s" % [part,kind]
	if not cache.has(mat_key):
		var mat := ShaderMaterial.new()
		mat.shader = shader("eye")
		mat.set_shader_parameter("part",part)
		mat.set_shader_parameter("iris_color",ShaderLibrary.rgb(Color("46565c") if kind=="partizans" else Color("4b3d2a") if kind=="cekists" else Color("4a524d")))
		cache[mat_key] = mat
	mesh.set_surface_override_material(0,cache[mat_key])

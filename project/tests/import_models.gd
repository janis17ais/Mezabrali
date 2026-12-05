extends SceneTree
# Pārvērš lejupielādētos .glb modeļus par spēles .scn (assets/models/): pagriež ieroča telpā (stobrs uz -Z, augšup +Y, metri,
# labās rokas tvēriens pie (0; -0,04; 0,06)), izmet liekās daļas un samazina tekstūras līdz LIMIT pikseļiem.
# Avota faili nav projektā (lieli): ceļu padod ar --src=<mape>. Autori un licences — ASSETU-LICENCES.md.
# Lietošana: godot --headless --path project -s res://tests/import_models.gd -- --src=/ceļš/uz/glb [--only=kar98s]
var LIMIT := 1024 # tekstūru lielākā mala; modeļa ierakstā "limit" to nomaina
# basis — modeļa asis spēles telpā (kolonnas: kur nonāk modeļa X, Y, Z); shift — pārbīde pēc pagriešanas; keep — atstājamo daļu vārdu sākumi.
const MODELS := {
	"mg34":{"file":"mg34.glb","basis":Basis(Vector3(-1,0,0),Vector3(0,1,0),Vector3(0,0,-1)),"shift":Vector3(0,-0.03,-0.14),"scale":1.0,"keep":["mg 34"]},
	"stg44":{"file":"stg44.glb","basis":Basis(Vector3(0,0,-1),Vector3(0,1,0),Vector3(1,0,0)),"shift":Vector3(0,-0.08,0.035),"scale":0.01,"keep":[]},
	"mp40":{"file":"mp40.glb","basis":Basis(Vector3(0,0,1),Vector3(-1,0,0),Vector3(0,-1,0)),"shift":Vector3(0,-0.06,-0.10),"scale":1.0,"keep":[]},
	# Kar 98k ar optiku (Kérian Fiter): modelis avotā pagriezts par 9,8° ap vertikāli un ir 2,05 vienības garš; virs šautenes peld
	# aptveres makets — to nogriež (drop_above: avota augstums, virs kura trijstūrus izmet). Novietots tāpat kā kar98.scn.
	"kar98s":{"file":"kar98s.glb","basis":Basis(Vector3(-0.17029,0,0.9854),Vector3(0,1,0),Vector3(-0.9854,0,-0.17029)),"shift":Vector3(0.980,-0.1767,2.414),"scale":0.5413,"keep":[],"drop_above":0.6},
	# Willys džips (Ranger_08): 297 tūkst. trijstūru — vienkāršots (simplify: paturamā trijstūru daļa).
	"willys":{"file":"willys.glb","basis":Basis.IDENTITY,"shift":Vector3(0.015,-0.023,0.113),"scale":0.3426,"keep":[],"simplify":0.14,"limit":512,"albedo":{"Jeep":"willys_jeep.png"}}, # albedo: materiāls -> pārkrāsota tekstūra (bez baltās zvaigznes un „U.S.A.”)
	# DP-27 (TheDevilsEye): avotā stāv uz divkājas ar stobru 14,7° uz augšu, blakus guļ rezerves disks un detaļa —
	# tos nogriež (drop_right: avota X, aiz kura trijstūrus izmet); stobrs nolīdzināts, 75 vienības -> 1,27 m.
	"dp27":{"file":"dp27.glb","basis":Basis(Vector3(1,0,0),Vector3(0,0.96745,-0.25306),Vector3(0,0.25306,0.96745)),"shift":Vector3(0.034,-0.305,-0.16),"scale":0.01693,"keep":[],"drop_right":10.0},
	# Zoss un zirgs no „Ultimate Animal Pack” (WildMesh 3D, CC BY-NC 4.0): daļas izvēlas pēc materiāla; zirgam segli un iemaukti izmesti.
	"goose":{"file":"animals.glb","basis":Basis.IDENTITY,"shift":Vector3(2.63,0,-2.29),"scale":1.0,"keep":[],"ends":["_M_Goose_0"],"limit":512},
	"horse":{"file":"animals.glb","basis":Basis.IDENTITY,"shift":Vector3(2.58,0,-0.68),"scale":1.0,"keep":[],"ends":["_M_Body_0","_M_Eye_0","_M_Hair_0"],"limit":512},
	# Lauku dzīvnieki no atsūtītajiem modeļiem: brūnā govs (iRahulRajput), raibā govs (kenchoo), gailis (Galaxy Abundant), vista (landout).
	"cow":{"file":"cow2.glb","basis":Basis.IDENTITY,"shift":Vector3(0,0.675,0),"scale":1.22,"keep":[],"simplify":0.12,"limit":512},
	"cow2":{"file":"cow4.glb","basis":Basis.IDENTITY,"shift":Vector3.ZERO,"scale":1.0,"keep":[],"simplify":0.35,"limit":512},
	"rooster":{"file":"rooster.glb","basis":Basis.IDENTITY,"shift":Vector3.ZERO,"scale":0.33,"keep":[],"simplify":0.05,"limit":512},
	"hen":{"file":"hen.glb","basis":Basis(Vector3(0,0,-1),Vector3(0,1,0),Vector3(1,0,0)),"shift":Vector3(0,0.011,0),"scale":1.0,"keep":[],"limit":512}}
var shrunk := {}
var kept_triangles := 0

func _initialize() -> void:
	call_deferred("run")

func small(texture: Texture2D) -> Texture2D:
	if texture==null or maxi(texture.get_width(),texture.get_height())<=LIMIT: return texture
	var key := texture.get_rid().get_id()
	if not shrunk.has(key):
		var image := texture.get_image()
		if image.is_compressed(): image.decompress()
		var ratio := float(LIMIT)/float(maxi(image.get_width(),image.get_height()))
		image.resize(int(image.get_width()*ratio),int(image.get_height()*ratio),Image.INTERPOLATE_LANCZOS)
		image.generate_mipmaps()
		shrunk[key] = ImageTexture.create_from_image(image)
	return shrunk[key]

# Tīkls bez trijstūriem, kuru kāda virsotne avota telpā pa asi axis (0 — X, 1 — Y) ir aiz limit.
func trimmed(source: MeshInstance3D, limit: float, axis: int) -> ArrayMesh:
	var out := ArrayMesh.new()
	for surface in range(source.mesh.get_surface_count()):
		var arrays: Array = source.mesh.surface_get_arrays(surface)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		if indices.is_empty(): indices = PackedInt32Array(range(verts.size())) # tīkls bez indeksiem
		var kept := PackedInt32Array()
		for start in range(0,indices.size(),3):
			var high := false
			for corner in range(3): high = high or (source.global_transform*verts[indices[start+corner]])[axis]>limit
			if not high:
				for corner in range(3): kept.append(indices[start+corner])
		arrays[Mesh.ARRAY_INDEX] = kept
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},source.mesh.surface_get_format(surface))
		out.surface_set_material(out.get_surface_count()-1,source.mesh.surface_get_material(surface))
	return out

# Vienkāršots tīkls: no Godot aprēķinātajiem detalizācijas līmeņiem ņem pirmo, kurā palicis ne vairāk par ratio no trijstūriem.
func simplified(source: Mesh, ratio: float) -> ArrayMesh:
	var importer := ImporterMesh.new()
	for surface in range(source.get_surface_count()):
		var plain: Array = source.surface_get_arrays(surface)
		for slot in range(plain.size()): # vienkāršotājam der tikai pamata lauki; krāsas, svari un papildu lauki tiek atmesti
			if slot not in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX]: plain[slot] = null
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES,plain,[],{},source.surface_get_material(surface))
	importer.generate_lods(60.0,60.0,[])
	var out := ArrayMesh.new()
	for surface in range(importer.get_surface_count()):
		var arrays: Array = importer.get_surface_arrays(surface)
		var full: int = (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
		for lod in range(importer.get_surface_lod_count(surface)):
			var indices: PackedInt32Array = importer.get_surface_lod_indices(surface,lod)
			if indices.size()<=full*ratio or lod==importer.get_surface_lod_count(surface)-1:
				arrays[Mesh.ARRAY_INDEX] = indices
				break
		kept_triangles += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size()/3
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		out.surface_set_material(out.get_surface_count()-1,importer.get_surface_material(surface))
	return out

func run() -> void:
	var source := ""
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--src="): source = value.get_slice("=",1)
	var only := ""
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--only="): only = value.get_slice("=",1) # pārveidot tikai vienu modeli
	for title in MODELS:
		if only!="" and title!=only: continue
		var spec: Dictionary = MODELS[title]
		LIMIT = int(spec.get("limit",1024))
		shrunk.clear()
		kept_triangles = 0
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(source.path_join(spec.file),state)!=OK:
			print("IMPORT ",title," — avota fails nav atrasts")
			continue
		var scene := doc.generate_scene(state)
		root.add_child(scene)
		var holder := Node3D.new()
		holder.name = title
		root.add_child(holder)
		var box := AABB()
		var first := true
		var turn := Transform3D(spec.basis.scaled(Vector3.ONE*float(spec.scale)),spec.shift)
		for mesh in scene.find_children("*","MeshInstance3D",true,false):
			var wanted: bool = spec.keep.is_empty()
			for start in spec.keep: wanted = wanted or str(mesh.name).begins_with(start)
			if spec.has("ends"): # daļas izvēlas pēc vārda beigām (materiāla nosaukums)
				wanted = false
				for ending in spec.ends: wanted = wanted or str(mesh.name).ends_with(ending)
			if not wanted: continue
			var part := MeshInstance3D.new()
			part.name = str(mesh.name).replace(" ","_")
			part.mesh = trimmed(mesh,float(spec.drop_above),1) if spec.has("drop_above") else trimmed(mesh,float(spec.drop_right),0) if spec.has("drop_right") else simplified(mesh.mesh,float(spec.simplify)) if spec.has("simplify") else mesh.mesh
			part.transform = turn*mesh.global_transform
			holder.add_child(part)
			part.owner = holder
			var world: AABB = part.transform*part.mesh.get_aabb()
			box = world if first else box.merge(world)
			first = false
			for surface in range(part.mesh.get_surface_count()):
				var material: BaseMaterial3D = part.mesh.surface_get_material(surface)
				material.cull_mode = BaseMaterial3D.CULL_BACK
				if spec.get("albedo",{}).has(material.resource_name):
					var paint := Image.load_from_file(source.path_join(spec.albedo[material.resource_name]))
					paint.generate_mipmaps()
					material.albedo_texture = ImageTexture.create_from_image(paint)
				for key in ["albedo_texture","normal_texture","roughness_texture","metallic_texture","ao_texture","emission_texture"]:
					material.set(key,small(material.get(key)))
		var packed := PackedScene.new()
		assert(packed.pack(holder)==OK)
		assert(ResourceSaver.save(packed,"res://assets/models/"+title+".scn",ResourceSaver.FLAG_BUNDLE_RESOURCES|ResourceSaver.FLAG_COMPRESS)==OK)
		print("IMPORT ",title," parts ",holder.get_child_count()," triangles after simplify ",kept_triangles," from ",box.position.snapped(Vector3.ONE*0.001)," to ",box.end.snapped(Vector3.ONE*0.001))
		scene.queue_free()
		holder.queue_free()
	quit()

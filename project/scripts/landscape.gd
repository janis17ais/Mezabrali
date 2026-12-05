extends RefCounted
const ShaderLibrary = preload("res://scripts/shader_library.gd")
var game: Node3D
var road_material: ShaderMaterial
var ground_material: ShaderMaterial
var grass_material: ShaderMaterial
var wind_materials: Array[ShaderMaterial] = [] # lapu koku un krūmu materiāli, kam weather.gd uzliek vēju (windy(), set_wind())
var wind_parts: Array = [] # [modelis, virsma, parastais materiāls, vēja materiāls] — use_wind() pārslēdz
var wind_on := true
var tree_count := 0
var tree_heights: Array[float] = []
var shrub_count := 0
var leaning=preload("res://scripts/leaning_trees.gd").new()
const POND := Vector3(45,0,4)
var pine_count := 0
var spruce_count := 0
var tree_positions: Array[Vector3] = []
var grass_count := 0
var nav := AStarGrid2D.new()
var blockers: Array[Vector3] = []
var cover_points: Array[Vector3] = []
var puddles := [Vector3(-24, 0, 25), Vector3(-40, 0, 6), Vector3(-65, 0, 51), Vector3(-170, 0, 140), Vector3(-330, 0, 290)]
const STEP := 3.0

func road_x(z: float) -> float:
	return 8*sin(z*0.024)+18*sin(z*0.009)

func road_distance(p: Vector3) -> float:
	var main := absf(p.x-road_x(p.z))
	var spur := p.distance_to(Geometry3D.get_closest_point_to_segment(Vector3(p.x,0,p.z),Vector3(road_x(-17),0,-17),Vector3(22,0,-15.5)))
	return minf(main,spur)

func pond_radius(p: Vector3) -> float:
	return Vector2((p.x-POND.x)/9.5,(p.z-POND.z)/6.5).length()

func height_at(x: float, z: float) -> float:
	var p := Vector3(x, 0, z)
	var rolling := 3.2 * sin(x * 0.028) * cos(z * 0.023) + 1.5 * sin((x + z) * 0.06) + 0.5 * cos(x * 0.15) * sin(z * 0.12)
	var flatten := smoothstep(33, 60, p.distance_to(game.FARM))
	flatten *= smoothstep(17, 30, p.distance_to(game.BUNKER))
	# Keep the existing farm yard and start position level, surrounding woods undulate.
	flatten *= smoothstep(48, 72, Vector2(x, z).length())
	var h := rolling * flatten
	for basin in puddles:
		h -= 0.24 * exp(-pow(Vector2(x-basin.x,z-basin.z).length() / 2.3, 4))
	h -= 1.35*exp(-pow(pond_radius(p)/0.83,4))
	return h

func on_ground(p: Vector3, offset: float = 0.0) -> Vector3:
	return Vector3(p.x, height_at(p.x, p.z) + offset, p.z)

func normal_at(p: Vector3) -> Vector3:
	return Vector3(height_at(p.x-0.2,p.z)-height_at(p.x+0.2,p.z),0.4,height_at(p.x,p.z-0.2)-height_at(p.x,p.z+0.2)).normalized()

func trail_distance(p: Vector3) -> float:
	var flat := Vector3(p.x, 0, p.z)
	return flat.distance_to(Geometry3D.get_closest_point_to_segment(flat,Vector3(-14,0,12),game.BUNKER+Vector3(0,0,5)))

func mound_height(x: float, z: float) -> float:
	return 3.5*pow(maxf(0,1-x*x/49-z*z/36),0.65)*(1+0.045*sin(x*1.1)+0.03*cos(z*1.3))

func build_bunker_mound() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in range(28):
		for iz in range(24):
			var x := -7+ix*0.5
			var z := -6+iz*0.5
			# Recessed entrance cut; no collision surface across the doorway.
			if absf(x+0.25)<1.05 and z>=2.0 and mound_height(x+0.25,z)<2.15: continue
			var corners := [Vector3(x,mound_height(x,z),z),Vector3(x+0.5,mound_height(x+0.5,z),z),Vector3(x,mound_height(x,z+0.5),z+0.5),Vector3(x+0.5,mound_height(x+0.5,z+0.5),z+0.5)]
			for i in [0,1,2,1,3,2]:
				st.set_uv(Vector2(corners[i].x+game.BUNKER.x,corners[i].z+game.BUNKER.z-1)*0.32)
				st.add_vertex(corners[i])
	st.generate_normals()
	st.generate_tangents()
	var mound := MeshInstance3D.new()
	mound.name = "CamouflagedMound"
	mound.position = game.BUNKER+Vector3(0,0,-1)
	mound.mesh = st.commit()
	mound.material_override = ground_material
	game.add_child(mound)
	mound.create_trimesh_collision()
	var rng := RandomNumberGenerator.new()
	rng.seed = 194801
	var cover_grass: Array[Transform3D] = []
	for i in range(230):
		var x := rng.randf_range(-6.6,6.6)
		var z := rng.randf_range(-5.6,5.6)
		if absf(x)<1.3 and z>2: continue
		var h := mound_height(x,z)
		if h<0.2: continue
		cover_grass.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(1,rng.randf_range(0.25,0.55),1)),mound.position+Vector3(x,h+0.01,z)))
	add_multimeshes(game.art.cache["meadow_mesh"],cover_grass,60)
	for p in [Vector3(-3,0,-2),Vector3(3,0,-1),Vector3(-2,0,3),Vector3(2.5,0,-3)]:
		p.y = mound_height(p.x,p.z)
		game.art.shrub(game,mound.position+p)

# Māja, kurā „iekšā” trāpījusi degpudele (site.gd); pamata apvidū māju ar šādu uzskaiti nav.
# Kritalas kavē kustību: guļošs stumbrs, pussagāzta koka resgalis un stumbenis ir šķērslis, kam jākāpj pāri.
# Katra kritala ir nogrieznis (a–b, zemes plaknē) ar rādiusu; meklēšanai tās saliktas 4 m rūtīs.
# deadwood_slow() dod ātruma reizinātāju vietā p: 1 — brīvs, DEADWOOD_SLOW — kāpj pāri kritalai.
const DEADWOOD_SLOW := 0.4
const DEADWOOD_CELL := 4.0
const DEADWOOD_BODY := 0.35 # cilvēka pusplatums
var deadwood := {}
var deadwood_total := 0
func add_deadwood(a: Vector3, b: Vector3, radius: float) -> void:
	deadwood_total += 1
	var piece := [Vector2(a.x,a.z),Vector2(b.x,b.z),radius+DEADWOOD_BODY]
	var low := Vector2(minf(a.x,b.x)-piece[2],minf(a.z,b.z)-piece[2])
	var high := Vector2(maxf(a.x,b.x)+piece[2],maxf(a.z,b.z)+piece[2])
	for ix in range(floori(low.x/DEADWOOD_CELL),floori(high.x/DEADWOOD_CELL)+1):
		for iz in range(floori(low.y/DEADWOOD_CELL),floori(high.y/DEADWOOD_CELL)+1):
			var key := Vector2i(ix,iz)
			if not deadwood.has(key): deadwood[key] = []
			deadwood[key].append(piece)

func deadwood_slow(p: Vector3) -> float:
	var pieces = deadwood.get(Vector2i(floori(p.x/DEADWOOD_CELL),floori(p.z/DEADWOOD_CELL)))
	if pieces==null: return 1.0
	var at := Vector2(p.x,p.z)
	for piece in pieces:
		if Geometry2D.get_closest_point_to_segment(at,piece[0],piece[1]).distance_to(at)<float(piece[2]): return DEADWOOD_SLOW
	return 1.0

# Lopu aploka žogs tieši priekšā (FENCE_REACH metros virzienā dir): atgriež augstumu, kāds jāpārlec (0 — žoga nav).
# Žoga posmus (fences: [a, b, augšējās kārts augstums]) ieraksta site.gd, paddock(); lēciens — player.gd, jump().
const FENCE_REACH := 1.1
const FENCE_CLEAR := 0.25 # tik daudz virs augšējās kārts jāpaceļas, lai tiktu pāri arī no vietas
var fences: Array = []
func fence_ahead(p: Vector3, dir: Vector3) -> float:
	var from := Vector2(p.x,p.z)
	var to := from+Vector2(dir.x,dir.z).normalized()*FENCE_REACH
	for fence in fences:
		if Geometry2D.segment_intersects_segment(from,to,fence[0],fence[1])!=null: return float(fence[2])+FENCE_CLEAR
	return 0.0

func house_at(_point: Vector3) -> Dictionary:
	return {}

func grass_height(p: Vector3) -> float:
	if p.distance_to(Vector3(35,0,9))<4 or p.distance_to(Vector3(34,0,-21))<6 or p.distance_to(game.FARM) < 15 or p.distance_to(game.BUNKER) < 2 or road_distance(Vector3(p.x,0,p.z)) < 1.7 or pond_radius(p)<1.08: return 0.12
	# The unmown meadow has 1–1.5 m grasses. Under trees the growth is shorter.
	if p.x > -65 and p.z > -12 and p.z < 55: return 1.0 + 0.5 * (sin(p.x*0.7+p.z*0.4)*0.5+0.5)
	return 0.55 + 0.45 * (sin(p.x*0.3+p.z*0.6)*0.5+0.5)

func build_ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in range(242):
		for iz in range(220):
			var x := -590.0 + ix * STEP
			var z := -130.0 + iz * STEP
			var a := on_ground(Vector3(x,0,z))
			var b := on_ground(Vector3(x+STEP,0,z))
			var c := on_ground(Vector3(x,0,z+STEP))
			var d := on_ground(Vector3(x+STEP,0,z+STEP))
			for v in [a,b,c,b,d,c]:
				st.set_normal(normal_at(v))
				st.set_uv(Vector2(v.x,v.z) * 0.32)
				st.add_vertex(v)
	st.generate_tangents()
	var mesh := st.commit()
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	ground_material = ShaderMaterial.new()
	ground_material.shader = ShaderLibrary.fetch("terrain")
	ground_material.set_shader_parameter("soil", game.art.pbr("brown_mud_leaves_01", 0.5).albedo_texture)
	ground_material.set_shader_parameter("soil_normal",game.art.pbr("brown_mud_leaves_01",0.5).normal_texture)
	ground_material.set_shader_parameter("soil_rough",game.art.pbr("brown_mud_leaves_01",0.5).roughness_texture)
	ground_material.set_shader_parameter("moss_tex",moss_texture())
	instance.material_override = ground_material
	game.add_child(instance)
	instance.create_trimesh_collision()
	# Water surfaces sit just above modeled shallow basins.
	for p in puddles:
		var water := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(3.0,2.3)
		water.mesh = plane
		water.position = on_ground(p,0.13)
		var mat := ShaderMaterial.new()
		mat.shader = ShaderLibrary.fetch("water")
		water.material_override = mat
		game.add_child(water)

# Koku vainagi tālāk par IMPOSTOR_FROM metriem tiek zīmēti kā bildes (far_mesh), tuvāk — pilns tīkls.
const IMPOSTOR_FROM := 110.0
const IMPOSTOR_MARGIN := 6.0
# Lapu koka, krūma vai augļu koka modelim sagatavo otru materiālu komplektu, kas kustas vējā: virsmām ar izgriezumu
# pēc caurspīdības (lapas) — leaf.gdshader, pārējām (stumbrs, zari) — bough.gdshader. Tekstūra, krāsa un raupjums paliek.
# Sākotnējie StandardMaterial3D tiek saglabāti: use_wind(false) tos uzliek atpakaļ, un tad modelis maksā tikpat, cik pirms 0.99.
# Modelis ir kopīgs resurss, tāpēc pāri glabājas tā metadatos un pēc misijas pārlādes tos tikai piereģistrē.
func windy(mesh: Mesh) -> Mesh:
	if not mesh.has_meta("wind_parts"):
		var pairs: Array = []
		for surface in range(mesh.get_surface_count()):
			var old := mesh.surface_get_material(surface)
			if not old is BaseMaterial3D: continue
			var leaf: bool = old.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			var mat := ShaderMaterial.new()
			mat.shader = ShaderLibrary.fetch("leaf" if leaf else "bough")
			mat.set_shader_parameter("albedo_tex",old.albedo_texture)
			mat.set_shader_parameter("tint",ShaderLibrary.rgba(old.albedo_color))
			if leaf: mat.set_shader_parameter("scissor",old.alpha_scissor_threshold)
			else: mat.set_shader_parameter("roughness",old.roughness)
			mat.set_meta("wind",true)
			pairs.append([surface,old,mat])
		mesh.set_meta("wind_parts",pairs)
	if wind_parts.is_empty(): wind_on = game.get_node("/root/UserSettings").leaf_wind_on()
	for pair in mesh.get_meta("wind_parts"):
		wind_parts.append([mesh,pair[0],pair[1],pair[2]])
		wind_materials.append(pair[2])
		mesh.surface_set_material(pair[0],pair[2] if wind_on else pair[1])
	return mesh

# Ieslēdz vai izslēdz lapu un zaru kustību: modeļiem uzliek vēja vai sākotnējos materiālus.
func use_wind(on: bool) -> void:
	if on==wind_on: return
	wind_on = on
	for part in wind_parts: part[0].surface_set_material(part[1],part[3] if on else part[2])

# Vēja stiprums (kā zālei, 0,2–2) un virziens, uz kuru pūš — visiem lapu materiāliem.
func set_wind(strength: float, flow: Vector3) -> void:
	for mat in wind_materials:
		mat.set_shader_parameter("wind_strength",strength)
		mat.set_shader_parameter("wind_direction",Vector2(flow.x,flow.z))

# begin — no cik metriem sāk rādīt (0 — vienmēr): tā vienkāršāku tīklu rāda tikai tālumā, kur tuvumā ir sīkāks modelis.
func add_multimeshes(mesh: Mesh, transforms: Array[Transform3D], distance: float, far_mesh: Mesh = null, begin: float = 0.0, shadows: bool = false) -> void:
	var chunks := {}
	for t in transforms:
		var key := Vector2i(floori(t.origin.x/32),floori(t.origin.z/32))
		if not chunks.has(key): chunks[key] = []
		chunks[key].append(t)
	for key in chunks:
		var origin := Vector3(key.x*32,0,key.y*32)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = chunks[key].size()
		for i in range(mm.instance_count):
			var t: Transform3D = chunks[key][i]
			t.origin -= origin
			mm.set_instance_transform(i,t)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.position = origin
		node.visibility_range_end = distance
		if begin>0.0:
			node.visibility_range_begin = begin
			node.visibility_range_begin_margin = 8.0
		if distance<100 and not shadows: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		game.add_child(node)
		if far_mesh!=null:
			node.visibility_range_end = IMPOSTOR_FROM
			node.visibility_range_end_margin = IMPOSTOR_MARGIN
			var far_mm := MultiMesh.new()
			far_mm.transform_format = MultiMesh.TRANSFORM_3D
			far_mm.mesh = far_mesh
			far_mm.instance_count = mm.instance_count
			for i in range(mm.instance_count): far_mm.set_instance_transform(i,mm.get_instance_transform(i))
			var far_node := MultiMeshInstance3D.new()
			far_node.multimesh = far_mm
			far_node.position = origin
			far_node.visibility_range_begin = IMPOSTOR_FROM
			far_node.visibility_range_begin_margin = IMPOSTOR_MARGIN
			far_node.visibility_range_end = distance
			far_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			far_node.set_meta("impostor",true)
			game.add_child(far_node)

# --- Kopīgs visiem apvidiem: priedes, sūnas ---
const PINE_HEIGHT := 8.8   # priedes modeļa (assets/models/trees/ntp-pine.res) augstums, m
const PINE_SLIM := 0.55    # pieaugušu priedi platumā sašaurina: citādi trīskārt palielinātam modelim stumbrs būtu ap 0,9 m resns
const PINE_NEAR := 50.0    # līdz šim attālumam priedes rāda kā modeli; tālāk — vienkāršais vainags ar stumbru
const MOSS_NEAR := 80.0    # līdz šim attālumam rāda sūnu ciņus
var moss_count := 0
var moss_cover: StandardMaterial3D # sūnu ciņu materiāls; sniegā to nobalsina weather.gd

# Priedes: līdz PINE_NEAR metriem — modelis ar zariem, skujām un pelēko apakšējo mizu, tālāk — vienkāršais vainags
# un stumbrs ar mizas tekstūru (lejā pelēka plākšņaina, augšā oranža; assets/textures/pine_stem.jpg).
# pines — vainagu vietas (pamats pie zemes, mērogs: platums, augstums/7,2, platums); stems — stumbru cilindru vietas.
func add_pines(pines: Array[Transform3D], stems: Array[Transform3D]) -> void:
	var near_pines: Array[Transform3D] = []
	for t in pines:
		var grown: float = 7.2*t.basis.y.length()/PINE_HEIGHT
		var wide: float = grown*clampf(t.basis.x.length()/1.3,0.75,1.25)*(PINE_SLIM if grown>1.2 else 0.85) # jaunaudzes priedītes nesašaurina tik stipri
		near_pines.append(Transform3D(Basis(t.basis.get_rotation_quaternion()).scaled(Vector3(wide,grown,wide)),t.origin))
	add_multimeshes(load("res://assets/models/trees/ntp-pine.res"),near_pines,PINE_NEAR+8.0,null,0.0,true)
	add_multimeshes(game.art.pine_mesh(),pines,290,game.art.impostor_mesh("pine"),PINE_NEAR)
	var trunk := CylinderMesh.new()
	trunk.bottom_radius = 0.25
	trunk.top_radius = 0.10
	trunk.height = 6.4
	trunk.radial_segments = 7
	var bark := Image.new()
	bark.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://assets/textures/pine_stem.jpg"))
	bark.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(bark)
	mat.uv1_scale = Vector3(1,2,1) # cilindra sāna UV ir 0–0,5: izstiepj pa visu tekstūru
	mat.roughness = 1.0
	trunk.material = mat
	add_multimeshes(trunk,stems,290,null,PINE_NEAR)

var moss_image: ImageTexture
func moss_texture() -> ImageTexture:
	if moss_image==null:
		var image := Image.new()
		image.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://assets/textures/moss_ground.jpg"))
		image.generate_mipmaps()
		moss_image = ImageTexture.create_from_image(image)
	return moss_image

# Sūnu ciņi: zemi kupoli ar zemes sūnu tekstūru (tāds pats mērogs kā zemes ēnotājā). Bez sadursmes.
func add_moss(clumps: Array[Transform3D]) -> void:
	moss_count = clumps.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[1.0,0.0],[0.82,0.17],[0.5,0.29],[0.0,0.33]] # rādiuss un augstums
	for ring in range(3):
		for side in range(8):
			var corners := []
			for pair in [[ring,side],[ring,side+1],[ring+1,side+1],[ring+1,side]]:
				var angle: float = pair[1]*TAU/8.0
				corners.append(Vector3(sin(angle)*rings[pair[0]][0],rings[pair[0]][1],cos(angle)*rings[pair[0]][0]))
			for index in [0,1,2,0,2,3]:
				st.set_normal((corners[index]*Vector3(0.35,0,0.35)+Vector3.UP).normalized())
				st.add_vertex(corners[index])
	moss_cover = StandardMaterial3D.new()
	moss_cover.albedo_texture = moss_texture()
	moss_cover.uv1_triplanar = true
	moss_cover.uv1_world_triplanar = true
	moss_cover.uv1_scale = Vector3.ONE*0.37
	moss_cover.roughness = 1.0
	st.set_material(moss_cover)
	add_multimeshes(st.commit(),clumps,MOSS_NEAR)

# Sniega sega uz sūnu ciņiem (weather.gd): ciņi nobalē kopā ar zemi.
func snow_on_moss(amount: float) -> void:
	if moss_cover==null: return
	moss_cover.albedo_texture = null if amount>0.5 else moss_texture()
	moss_cover.albedo_color = Color(0.83,0.87,0.88) if amount>0.5 else Color.WHITE

# Klajums (pļava, ceļš, pagalms) vai mežs: no tā atkarīgs kustības izkārtojums (ally.gd, guard.gd).
func open_at(p: Vector3) -> bool:
	return road_distance(p)<4.0 or p.distance_to(game.FARM)<20.0 or (p.x>-60 and p.x<-21 and p.z>14 and p.z<48)

# Demo apvidus sūnas: visur mežā, izņemot ceļu, sētu, pļavu un dīķi (tāpat kā zemes ēnotājā terrain.gdshader).
func moss_here(p: Vector3) -> bool:
	if road_distance(p)<3.0 or pond_radius(p)<1.6 or p.distance_to(game.FARM)<20.0 or p.distance_to(game.BUNKER)<5.0: return false
	if p.x>-60 and p.x<-21 and p.z>14 and p.z<48: return false # pļava
	return sin(p.x*.19+cos(p.z*.13)*2.)*cos(p.z*.17+sin(p.x*.11)*2.)*.5+.5<0.84 # skuju nobiru laukumos ciņu nav

func build_moss() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19481111
	var clumps: Array[Transform3D] = []
	for i in range(9000):
		var p := Vector3(rng.randf_range(-530,75),0,rng.randf_range(-70,470))
		if not moss_here(p): continue
		p = on_ground(p)
		var wide := rng.randf_range(0.7,2.0)
		clumps.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(wide,rng.randf_range(0.8,1.6),wide)),p+Vector3.DOWN*0.04))
	add_moss(clumps)

# --- Meža zemsedze: papardes, sēnes, laukakmeņi, celmi (kopīgi visiem apvidiem) ---
const FERN_NEAR := 60.0
const MUSHROOM_NEAR := 28.0
const BOULDER_FAR := 160.0
const STUMP_NEAR := 80.0
const BOULDER_SOLID := 0.9 # no šī platuma (m) laukakmenim ir sadursme un aiz tā var slēpties
var fern_count := 0
var mushroom_count := 0
var boulder_count := 0
var stump_count := 0
var boulders: Array[Vector3] = []
var boulder_radius: Array[float] = [] # tāda paša garuma kā boulders

# Apvidus robežas zemsedzes izkaisīšanai un gadalaiks (vasarā ir papardes un sēnes; novembrī — tikai akmeņi un celmi).
func floor_area() -> Rect2:
	return Rect2(-530,-70,605,540)
func summer() -> bool:
	return false

# Sēne: kāts un cepurīte (0 — baravika, 1 — mušmire ar baltiem punktiem), ap 10 cm augsta.
func mushroom_mesh(kind: int) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var stem := CylinderMesh.new()
	stem.bottom_radius = 0.022 if kind==0 else 0.012
	stem.top_radius = 0.016 if kind==0 else 0.010
	stem.height = 0.07 if kind==0 else 0.10
	stem.radial_segments = 6; stem.rings = 1
	var cap := SphereMesh.new()
	cap.radius = 0.055 if kind==0 else 0.05
	cap.height = 0.05 if kind==0 else 0.045
	cap.is_hemisphere = true
	cap.radial_segments = 8; cap.rings = 3
	for part in [[stem,stem.height*0.5,Color("d8cdb4") if kind==0 else Color("e6e2d6")],[cap,stem.height,Color("6b4226") if kind==0 else Color("b3221a")]]:
		var arrays: Array = part[0].get_mesh_arrays()
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for index in range(points.size()): points[index].y += part[1]
		arrays[Mesh.ARRAY_VERTEX] = points
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = part[2]
		paint.roughness = 0.8
		mesh.surface_set_material(mesh.get_surface_count()-1,paint)
	if kind==1: # baltie punkti uz mušmires cepurītes
		var dots := SurfaceTool.new()
		dots.begin(Mesh.PRIMITIVE_TRIANGLES)
		for index in range(7):
			var angle := index*2.4
			var out := 0.012+0.005*index
			var centre := Vector3(sin(angle)*out,stem.height+0.046-out*out*9.0,cos(angle)*out)
			for corner in [Vector3(-0.005,0,-0.005),Vector3(0.005,0,-0.005),Vector3(0.005,0,0.005),Vector3(-0.005,0,-0.005),Vector3(0.005,0,0.005),Vector3(-0.005,0,0.005)]:
				dots.set_normal(Vector3.UP)
				dots.add_vertex(centre+corner)
		var white := StandardMaterial3D.new()
		white.albedo_color = Color("f1efe6")
		white.cull_mode = BaseMaterial3D.CULL_DISABLED
		dots.set_material(white)
		dots.commit(mesh)
	return mesh

# Laukakmens: nelīdzena lode ar akmens un sūnu ēnotāju (stone.gdshader), apakšdaļa zemē.
func boulder_mesh() -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 12
	sphere.rings = 7
	sphere.radius = 0.5
	sphere.height = 1.0
	var arrays := sphere.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for index in range(points.size()):
		var v := points[index]
		points[index] = v*(1.0+0.16*sin(v.x*9.0+v.y*5.0)*cos(v.z*7.0)+0.10*cos(v.y*13.0+v.x*4.0))
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var rock := ShaderMaterial.new()
	rock.shader = ShaderLibrary.fetch("stone")
	rock.set_shader_parameter("pale",1.0)
	mesh.surface_set_material(0,rock)
	return mesh

# Izkaisa zemsedzi: papardes un sēnes (vasarā) tur, kur ir sūnas (moss_here()); laukakmeņus un celmus — mežā.
func build_floor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19481112
	var area := floor_area()
	var share := area.get_area()/326700.0 # blīvums pret demo apvidus laukumu
	var ferns := [[] as Array[Transform3D],[] as Array[Transform3D]]
	var shrooms := [[] as Array[Transform3D],[] as Array[Transform3D]]
	var rocks: Array[Transform3D] = []
	var stumps: Array[Transform3D] = []
	if summer():
		# Papardes aug puduros: ap katru vietu trīs līdz septiņas.
		for i in range(int(520*share)):
			var centre := Vector3(rng.randf_range(area.position.x,area.end.x),0,rng.randf_range(area.position.y,area.end.y))
			if not moss_here(centre): continue
			var small := rng.randf()<0.3 # saldsaknīte (mazāka) vai melnā ozolpaparde
			for index in range(rng.randi_range(3,7)):
				var p := centre+Vector3(rng.randf_range(-3.5,3.5),0,rng.randf_range(-3.5,3.5))
				if not moss_here(p): continue
				var grown := rng.randf_range(0.7,1.1) if small else rng.randf_range(0.8,1.4)
				ferns[1 if small else 0].append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*grown),on_ground(p)))
		for i in range(int(900*share)):
			var centre := Vector3(rng.randf_range(area.position.x,area.end.x),0,rng.randf_range(area.position.y,area.end.y))
			if not moss_here(centre): continue
			var kind := 1 if rng.randf()<0.3 else 0
			for index in range(rng.randi_range(1,4)):
				var p := centre+Vector3(rng.randf_range(-0.8,0.8),0,rng.randf_range(-0.8,0.8))
				shrooms[kind].append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*rng.randf_range(0.7,1.6)),on_ground(p)))
	for i in range(int(700*share)):
		var p := Vector3(rng.randf_range(area.position.x,area.end.x),0,rng.randf_range(area.position.y,area.end.y))
		if not boulder_here(p): continue
		var wide := rng.randf_range(0.3,1.0) if rng.randf()<0.85 else rng.randf_range(1.0,2.2)
		var tall := wide*rng.randf_range(0.5,0.8)
		p = on_ground(p)
		rocks.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(wide,tall,wide*rng.randf_range(0.7,1.0))),p+Vector3.UP*tall*0.22))
		if wide>=BOULDER_SOLID:
			var body := StaticBody3D.new()
			body.position = p+Vector3.UP*tall*0.22
			var col := CollisionShape3D.new()
			var shape := SphereShape3D.new()
			shape.radius = wide*0.42
			col.shape = shape
			body.add_child(col)
			game.add_child(body)
			blockers.append(p)
			cover_points.append(p)
			boulders.append(p)
			boulder_radius.append(wide*0.5) # redzamais rādiuss (sadursmes lode ir mazāka: wide*0.42)
	for i in range(int(520*share)):
		var p := Vector3(rng.randf_range(area.position.x,area.end.x),0,rng.randf_range(area.position.y,area.end.y))
		if not moss_here(p): continue
		stumps.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*rng.randf_range(0.9,1.6)),on_ground(p)+Vector3.DOWN*0.03))
	fern_count = ferns[0].size()+ferns[1].size()
	mushroom_count = shrooms[0].size()+shrooms[1].size()
	boulder_count = rocks.size()
	stump_count = stumps.size()
	add_multimeshes(load("res://assets/models/trees/fern.res"),ferns[0],FERN_NEAR)
	add_multimeshes(load("res://assets/models/trees/fern-small.res"),ferns[1],FERN_NEAR)
	for kind in range(2): add_multimeshes(mushroom_mesh(kind),shrooms[kind],MUSHROOM_NEAR)
	add_multimeshes(boulder_mesh(),rocks,BOULDER_FAR)
	add_multimeshes(load("res://assets/models/trees/stump.res"),stumps,STUMP_NEAR)

# Laukakmeņi demo apvidū: mežā, ne uz ceļa, ne sētā.
func boulder_here(p: Vector3) -> bool:
	return road_distance(p)>4.0 and pond_radius(p)>2.0 and p.distance_to(game.FARM)>22.0 and p.distance_to(game.BUNKER)>8.0 and p.distance_to(game.START)>4.0

func build_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19481110
	var crowns: Array[Transform3D] = []
	var trunks: Array[Transform3D] = []
	var birches: Array[Transform3D] = []
	var birch_crowns: Array[Transform3D] = []
	var pines: Array[Transform3D] = []
	var stems: Array[Transform3D] = []
	var occupied := {}
	for i in range(16500):
		var p := Vector3(rng.randf_range(-530,75),0,rng.randf_range(-70,470))
		if tree_positions.size()>=9500: break
		if i < 1400: p = Vector3(rng.randf_range(-100,65),0,rng.randf_range(-60,100))
		if p.distance_to(Vector3(35,0,9))<5 or p.distance_to(Vector3(34,0,-21))<7 or p.distance_to(game.FARM)<18 or p.distance_to(game.BUNKER)<8 or p.distance_to(game.START)<3: continue
		if road_distance(p)<3.4 or pond_radius(p)<1.25 or (p.x>-21 and p.x<12 and p.z>-31 and p.z<29): continue
		if p.x>35 and p.x<45 and p.z>20 and p.z<45: continue
		# Clear meadow: tall uncut grass instead of a plantation.
		if p.x>-60 and p.x<-21 and p.z>14 and p.z<48 and rng.randf()<0.9: continue
		var cell_key := Vector2i(floori(p.x/4),floori(p.z/4))
		var too_close := false
		for dx in range(-1,2):
			for dz in range(-1,2):
				for other in occupied.get(cell_key+Vector2i(dx,dz),[]):
					if Vector2(p.x-other.x,p.z-other.z).length()<2.7: too_close = true
		if too_close: continue
		if not occupied.has(cell_key): occupied[cell_key] = []
		occupied[cell_key].append(p)
		tree_positions.append(p)
		var patch := sin(p.x*0.016)*cos(p.z*0.018)
		var scale_value := rng.randf_range(3.1,4.3)+patch*0.7
		if i%19==0: scale_value *= 0.55
		var girth := rng.randf_range(1.05,1.65)
		tree_heights.append(7.2*scale_value)
		p = on_ground(p)
		var basis := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(girth,scale_value,girth))
		var birch := i%10==0
		var spruce := not birch and (Vector2(p.x+75,p.z-70).length()<24 or Vector2(p.x+260,p.z-220).length()<35 or Vector2(p.x+410,p.z-355).length()<30)
		if birch: birch_crowns.append(Transform3D(basis,p))
		elif spruce: crowns.append(Transform3D(basis,p))
		else: pines.append(Transform3D(basis,p))
		var trunk_transform := Transform3D(basis,p+Vector3.UP*3.2*scale_value)
		if birch: birches.append(trunk_transform)
		elif spruce: trunks.append(trunk_transform)
		else: stems.append(trunk_transform)
		var body := StaticBody3D.new()
		body.position = p+Vector3.UP*3.2*scale_value
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.25*girth
		shape.height = 6.4*scale_value
		col.shape = shape
		body.add_child(col)
		game.add_child(body)
		blockers.append(p)
		cover_points.append(p)
	tree_count = crowns.size()+birch_crowns.size()+pines.size()
	pine_count = pines.size()
	spruce_count = crowns.size()
	add_pines(pines,stems)
	add_multimeshes(game.art.tree_mesh(),crowns,260,game.art.impostor_mesh("spruce"))
	add_multimeshes(birch_branches(),birch_crowns,240)
	for pair in [[trunks,false],[birches,true]]:
		var trunk := CylinderMesh.new()
		trunk.bottom_radius = 0.25
		trunk.top_radius = 0.10
		trunk.height = 6.4
		trunk.radial_segments = 7
		var mat: StandardMaterial3D = game.art.pbr("bark_brown_01",0.7).duplicate()
		if pair[1]: mat.albedo_color = Color("dedccc")
		trunk.material = mat
		add_multimeshes(trunk,pair[0],290)
	preload("res://scripts/forest_backdrop.gd").new().build(self)
	leaning.game=game;leaning.build()
	build_understory(rng)
	build_moss()
	build_floor()
	build_grass(rng)
	build_cover()
	build_navigation()

func birch_branches() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(18):
		var angle := i*2.4
		var start := Vector3(0,2.5+i*0.21,0)
		var tip := start+Vector3(sin(angle)*1.7,1.4,cos(angle)*1.7)
		for branch in [[start,tip,0.055],[tip,tip+Vector3(sin(angle+1)*0.8,1,cos(angle+1)*0.8),0.022]]:
			var a: Vector3 = branch[0]
			var b: Vector3 = branch[1]
			var axis := (b-a).normalized()
			var side := axis.cross(Vector3.UP).normalized()
			var other := side.cross(axis).normalized()
			for k in range(5):
				var u := (side*cos(k*TAU/5)+other*sin(k*TAU/5))*float(branch[2])
				var v := (side*cos((k+1)*TAU/5)+other*sin((k+1)*TAU/5))*float(branch[2])
				for vertex in [a+u,b+u*0.35,a+v,a+v,b+u*0.35,b+v*0.35]: st.add_vertex(vertex)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("8c8c7c")
	mat.roughness = 1
	st.set_material(mat)
	return st.commit()

func build_grass(rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(5):
		var a := k * 2.4
		var x := sin(a)*0.16
		var z := cos(a)*0.16
		for segment in range(3):
			var a0 := segment/3.0
			var a1 := (segment+1)/3.0
			var base := Vector3(x+a0*a0*0.22,a0,z+a0*0.12)
			var tip := Vector3(x+a1*a1*0.22,a1,z+a1*0.12)
			var w0 := Vector3(0.026*(1-a0),0,0)
			var w1 := Vector3(0.026*(1-a1),0,0)
			for v in [base-w0,tip-w1,base+w0,base+w0,tip-w1,tip+w1]: st.add_vertex(v)
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = ShaderLibrary.fetch("grass")
	grass_material = mat
	st.set_material(mat)
	var transforms: Array[Transform3D] = []
	for i in range(145000):
		var p := Vector3(rng.randf_range(-530,75),0,rng.randf_range(-70,470))
		if i<55000: p = Vector3(rng.randf_range(-90,60),0,rng.randf_range(-50,90))
		var h := grass_height(p)
		if h < 0.2: continue
		p = on_ground(p,0.01)
		var basis := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(1,h,1))
		transforms.append(Transform3D(basis,p))
	grass_count = transforms.size()
	var grass_mesh := st.commit()
	game.art.cache["meadow_mesh"] = grass_mesh
	add_multimeshes(grass_mesh,transforms,60)
	var edge_grass: Array[Transform3D]=[]
	for i in range(20000):
		var p:=Vector3(rng.randf_range(-545,90),0,rng.randf_range(-85,485))
		if p.x>-530 and p.x<75 and p.z>-70 and p.z<470:continue
		if road_distance(p)<2:continue
		edge_grass.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(1,grass_height(p),1)),on_ground(p,0.01)))
	add_multimeshes(grass_mesh,edge_grass,60)
	# Moss carpets and sparse late-season flower/seed heads.
	for i in range(180):
		var p := on_ground(Vector3(rng.randf_range(-90,48),0,rng.randf_range(-42,75)),0.035)
		if p.distance_to(game.FARM)<10: continue
		var moss = game.art.ellipsoid(game,p,Vector3(rng.randf_range(1,3),0.08,rng.randf_range(1,3)),Color("354627"))
		moss.visibility_range_end = 55
		var moss_mat := ShaderMaterial.new()
		moss_mat.shader = ShaderLibrary.fetch("stone")
		moss_mat.set_shader_parameter("moss_only",true)
		moss.material_override = moss_mat
	for i in range(160):
		var p := on_ground(Vector3(rng.randf_range(-65,-23),0,rng.randf_range(14,48)))
		var stem = game.cylinder(game,p+Vector3.UP*0.4,0.012,0.008,0.8,Color("736b3d"))
		stem.visibility_range_end = 35
		var flower = game.art.ellipsoid(game,p+Vector3.UP*0.8,Vector3(0.12,0.05,0.12),Color("a89a68"))
		flower.visibility_range_end = 35

func build_cover() -> void:
	for p in [Vector3(8,0,-8),Vector3(32,0,-8),Vector3(-13,0,8),Vector3(-5,0,21),Vector3(13,0,-32)]:
		p = on_ground(p)
		var rock = game.art.stone(game,p+Vector3.UP*0.65,Vector3(2.6,1.5,2.1))
		rock.create_trimesh_collision()
		cover_points.append(p)
		blockers.append(p)

func cell(p: Vector3) -> Vector2i:
	return Vector2i(roundi((p.x+530)/2),roundi((p.z+70)/2))

func world(c: Vector2i) -> Vector3:
	return on_ground(Vector3(c.x*2-530,0,c.y*2-70))

func build_navigation() -> void:
	nav.region = Rect2i(0,0,303,271)
	nav.cell_size = Vector2(2,2)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for p in blockers:
		var c := cell(p)
		if nav.is_in_boundsv(c): nav.set_point_solid(c)
	for x in range(16,38,2):
		for z in range(-26,-14,2):
			if x>=32 or x==16 or x==28 or z==-26 or (z==-16 and x!=22): nav.set_point_solid(cell(Vector3(x,0,z)))

func nearest_open(c: Vector2i) -> Vector2i:
	for r in range(5):
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				var test := c+Vector2i(x,y)
				if nav.is_in_boundsv(test) and not nav.is_point_solid(test): return test
	return c

func path(from: Vector3, to: Vector3) -> Array[Vector3]:
	var output: Array[Vector3] = []
	var a := nearest_open(cell(from))
	var b := nearest_open(cell(to))
	if not nav.is_in_boundsv(a) or not nav.is_in_boundsv(b): return output
	for c in straighten(nav.get_id_path(a,b)): output.append(world(c))
	return output

# 0.99.35 (lietotājs: „partizāni dodas uz pozīciju ar ļoti lielu loku”): režģa ceļš iet tikai taisni vai pa 45°, tāpēc
# garā ceļā sanāk „L” — vispirms gar vienu asi, tad slīpi (novirze no taisnes līdz 30–40 m). Iztaisno: no katra punkta
# lec uz tālāko punktu (līdz STRAIGHT_LOOK šūnām uz priekšu), uz kuru taisne nešķērso nevienu šķērsli (ēku, sētu u. c.).
const STRAIGHT_LOOK := 48
func straighten(cells: Array[Vector2i]) -> Array[Vector2i]:
	if cells.size()<3: return cells
	var kept: Array[Vector2i] = [cells[0]]
	var at := 0
	while at<cells.size()-1:
		var next := at+1
		var far := mini(at+STRAIGHT_LOOK,cells.size()-1)
		while far>at+1:
			if clear_line(cells[at],cells[far]): next = far; break
			far -= maxi(1,(far-at)/4)
		kept.append(cells[next])
		at = next
	return kept

func clear_line(a: Vector2i, b: Vector2i) -> bool:
	var steps := maxi(absi(b.x-a.x),absi(b.y-a.y))*2
	for i in range(1,steps):
		var t := float(i)/steps
		var p := Vector2(a).lerp(Vector2(b),t)
		for c in [Vector2i(floori(p.x),floori(p.y)),Vector2i(ceili(p.x),ceili(p.y)),Vector2i(floori(p.x),ceili(p.y)),Vector2i(ceili(p.x),floori(p.y))]:
			if nav.is_in_boundsv(c) and nav.is_point_solid(c): return false
	return true

func car_path(from: Vector3, to: Vector3) -> Array[Vector3]:
	return path(from,to)

# 0.99.36 (lietotājs: „ejot uz pozīcijām visām grupām ir jāzogas aiz aizsegiem, lai no mājas neredz un nedzird vairāku simtu
# metru attālumā”): kuras režģa šūnas redz no sargājamās ēkas (build_sneak()), un ceļš, kas tās apiet (sneak_path()).
# Redzamību rēķina staros no ēkas logu augstuma (SNEAK_EYE) ik SNEAK_STEP m līdz SNEAK_REACH m: šūnu aizsedz reljefs (pakalns,
# grava — „horizonta” metode), mežs (vairāk par SNEAK_WOOD m meža starp ēku un šūnu) vai ēka/šķērslis režģī. Mērķis — noliecies
# cilvēks (SNEAK_BODY m). Redzamās šūnas ceļa meklēšanā maksā dārgāk — jo tuvāk ēkai, jo dārgāk (SNEAK_COST), tāpēc ceļš iet
# pa mežu, aiz ēkām un pakalniem, un pa klaju tikai tur, kur citādi nevar. Skaitļi — spēles iecere.
const SNEAK_REACH := 450.0
const SNEAK_STEP := 4.0
const SNEAK_RAYS := 540
const SNEAK_EYE := 4.5
const SNEAK_BODY := 1.1
const SNEAK_WOOD := 25.0
const SNEAK_COST := 14.0
const SNEAK_CROUCH := 260.0 # tuvāk par šo — redzamās vietās iet noliecies (lēnāk, klusāk)
var sneak_nav: AStarGrid2D
var sneak_from := Vector3.INF
var sneak_seen := PackedByteArray() # SNEAK_RAYS × soļi: 1 — redzams

# Karti rēķina atsevišķā pavedienā (~2–3 s), lai misijas sākums neaizķeras; kamēr tā nav gatava, ceļš ir parastais (path()),
# un gatavu karti kaujinieki paņem, pārplānojot ceļu (sneak_version). wait — gaidīt līdz galam (pārbaudēm).
var sneak_thread: Thread
var sneak_version := 0
func build_sneak(watch: Vector3, wait: bool = false) -> void:
	if sneak_from.is_equal_approx(watch) and (sneak_nav!=null or sneak_thread!=null): return
	sneak_from = watch
	if sneak_thread!=null: sneak_thread.wait_to_finish()
	sneak_thread = Thread.new()
	sneak_thread.start(sneak_job.bind(watch))
	if wait: sneak_ready(sneak_thread.wait_to_finish())

func sneak_job(watch: Vector3) -> Array:
	var steps := int(SNEAK_REACH/SNEAK_STEP)
	var seen := PackedByteArray()
	seen.resize(SNEAK_RAYS*steps)
	seen.fill(0)
	var eye: float = height_at(watch.x,watch.z)+SNEAK_EYE
	var forest: bool = has_method("in_forest")
	var relief: bool = has_method("relief_at") # reljefa modelis (bez grāvjiem un pagalmu nolīdzināšanas) — ātrāk
	var building: bool = has_method("in_building")
	for ray in range(SNEAK_RAYS):
		var angle := TAU*ray/SNEAK_RAYS
		var dir := Vector2(cos(angle),sin(angle))
		var horizon := -INF
		var wood := 0.0
		var blocked := false
		for step in range(steps):
			var d := (step+1)*SNEAK_STEP
			var p := Vector3(watch.x+dir.x*d,0,watch.z+dir.y*d)
			var ground: float = call("relief_at",p.x,p.z) if relief else height_at(p.x,p.z)
			if not blocked and d>14.0: # pašas ēkas šūnas neaizsedz
				var c := cell(p)
				if nav.is_in_boundsv(c) and nav.is_point_solid(c) and (not building or call("in_building",p,1.0)): blocked = true # ēka; atsevišķs koks vai akmens skatu neaizsedz
			if forest and call("in_forest",p): wood += SNEAK_STEP
			var slope := (ground+SNEAK_BODY-eye)/d
			if not blocked and wood<SNEAK_WOOD and slope>=horizon: seen[ray*steps+step] = 1
			horizon = maxf(horizon,(ground-eye)/d)
	var grid := AStarGrid2D.new()
	grid.region = nav.region
	grid.cell_size = nav.cell_size
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for cz in range(nav.region.size.y): # šķēršļi tie paši, kas parastajā režģī
		for cx in range(nav.region.size.x):
			if nav.is_point_solid(Vector2i(cx,cz)): grid.set_point_solid(Vector2i(cx,cz))
	var middle := cell(watch)
	var span := int(SNEAK_REACH/2.0)+1
	for cz in range(maxi(0,middle.y-span),mini(nav.region.size.y,middle.y+span+1)):
		for cx in range(maxi(0,middle.x-span),mini(nav.region.size.x,middle.x+span+1)):
			var c := Vector2i(cx,cz)
			if grid.is_point_solid(c): continue
			var p := world_flat(c)
			var d := Vector2(p.x-watch.x,p.z-watch.z).length()
			if d>=SNEAK_REACH or not seen_in(seen,watch,p): continue
			grid.set_point_weight_scale(c,1.0+SNEAK_COST*(1.0-d/SNEAK_REACH))
	call_deferred("sneak_finish")
	return [seen,grid]

func sneak_finish() -> void:
	if sneak_thread!=null and sneak_thread.is_started(): sneak_ready(sneak_thread.wait_to_finish())

func sneak_ready(result: Array) -> void:
	sneak_thread = null
	sneak_seen = result[0]
	sneak_nav = result[1]
	sneak_version += 1

# Šūnas vidus bez augstuma (world() rēķina augstumu, kas te nav vajadzīgs).
func world_flat(c: Vector2i) -> Vector3:
	var a := world(Vector2i.ZERO)
	var b := world(Vector2i.ONE)
	return Vector3(a.x+(b.x-a.x)*c.x,0,a.z+(b.z-a.z)*c.y)

# Vai šo vietu redz no sargājamās ēkas (noliecies cilvēks).
func seen_from_watch(p: Vector3) -> bool:
	if sneak_nav==null: return false
	return seen_in(sneak_seen,sneak_from,p)

func seen_in(seen: PackedByteArray, watch: Vector3, p: Vector3) -> bool:
	var gap := Vector2(p.x-watch.x,p.z-watch.z)
	var d := gap.length()
	if d>=SNEAK_REACH or d<SNEAK_STEP: return d<SNEAK_STEP
	var ray := posmod(roundi(atan2(gap.y,gap.x)/TAU*SNEAK_RAYS),SNEAK_RAYS)
	var step := clampi(roundi(d/SNEAK_STEP)-1,0,int(SNEAK_REACH/SNEAK_STEP)-1)
	return seen[ray*int(SNEAK_REACH/SNEAK_STEP)+step]==1

# Tuvu ēkai un redzamā vietā — jāzogas noliecies.
func sneak_crouch(p: Vector3) -> bool:
	return sneak_nav!=null and Vector2(p.x-sneak_from.x,p.z-sneak_from.z).length()<SNEAK_CROUCH and seen_from_watch(p)

func sneak_path(from: Vector3, to: Vector3) -> Array[Vector3]:
	if sneak_nav==null: return path(from,to)
	var output: Array[Vector3] = []
	var a := nearest_open(cell(from))
	var b := nearest_open(cell(to))
	if not sneak_nav.is_in_boundsv(a) or not sneak_nav.is_in_boundsv(b): return output
	var cells: Array[Vector2i] = sneak_nav.get_id_path(a,b)
	# Iztaisno tikai pa neredzamām šūnām (lai taisne nepārlec pāri klajumam, ko ceļš apgāja).
	var kept: Array[Vector2i] = []
	if not cells.is_empty(): kept.append(cells[0])
	var at := 0
	while at<cells.size()-1:
		var next := at+1
		var far := mini(at+STRAIGHT_LOOK,cells.size()-1)
		while far>at+1:
			if clear_line(cells[at],cells[far]) and hidden_line(cells[at],cells[far]): next = far; break
			far -= maxi(1,(far-at)/4)
		kept.append(cells[next])
		at = next
	for c in kept: output.append(world(c))
	return output

func hidden_line(a: Vector2i, b: Vector2i) -> bool:
	var steps := maxi(absi(b.x-a.x),absi(b.y-a.y))
	var limit := maxf(sneak_nav.get_point_weight_scale(a),sneak_nav.get_point_weight_scale(b))
	for i in range(1,steps):
		var c := Vector2i(Vector2(a).lerp(Vector2(b),float(i)/steps).round())
		if sneak_nav.is_in_boundsv(c) and sneak_nav.get_point_weight_scale(c)>limit+0.01: return false
	return true

func build_understory(rng: RandomNumberGenerator) -> void:
	var shrubs: Array[Transform3D] = []
	var fallen: Array[Transform3D] = []
	for i in range(1600):
		var p := Vector3(rng.randf_range(-530,75),0,rng.randf_range(-70,470))
		var patch := sin(p.x*0.045)*cos(p.z*0.038)
		if patch<0.18 or road_distance(p)<3 or pond_radius(p)<1.1 or p.distance_to(game.FARM)<17 or p.distance_to(game.BUNKER)<9: continue
		p = on_ground(p)
		shrubs.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(rng.randf_range(0.5,1.1),rng.randf_range(0.15,0.38),0.7)),p))
		if i%3==0: game.bushes.append(p)
		if i%2==0:
			var girth := rng.randf_range(0.25,0.55)
			var long := rng.randf_range(4,11)
			var turn := rng.randf_range(0,TAU)
			fallen.append(Transform3D(Basis.from_scale(Vector3(girth,long,0.35)).rotated(Vector3.FORWARD,PI/2).rotated(Vector3.UP,turn),p+Vector3.UP*0.14))
			var along := Vector3(cos(turn),0,-sin(turn))*long*0.5
			add_deadwood(p-along,p+along,0.2)
	var broken: Array[Transform3D] = []
	for i in range(180):
		var p := on_ground(Vector3(rng.randf_range(-510,60),0,rng.randf_range(-55,450)))
		if road_distance(p)<4 or p.distance_to(game.FARM)<30 or p.distance_to(game.START)<5 or pond_radius(p)<1.3: continue
		var h := rng.randf_range(1.2,5.5)
		broken.append(Transform3D(Basis(Vector3.FORWARD,rng.randf_range(-0.2,0.2)).scaled(Vector3(0.45,h,0.45)),p+Vector3.UP*h/2))
	var snag := CylinderMesh.new(); snag.height=1; snag.top_radius=0.24; snag.bottom_radius=0.55; snag.material=game.art.pbr("bark_brown_01",0.7)
	add_multimeshes(snag,broken,110)
	shrub_count = shrubs.size()
	add_multimeshes(game.art.tree_mesh(),shrubs,90)
	var bare: Array[Transform3D] = []
	for t in shrubs:
		t.origin += Vector3(1.2,0,0.6)
		bare.append(t)
	add_multimeshes(birch_branches(),bare,85)
	var log_mesh := CylinderMesh.new()
	log_mesh.height = 1.0
	log_mesh.top_radius = 0.5
	log_mesh.bottom_radius = 0.6
	log_mesh.material = game.art.pbr("bark_brown_01",0.7)
	add_multimeshes(log_mesh,fallen,85)

func build_pond() -> void:
	var water := MeshInstance3D.new()
	water.name = "FarmPond"
	var plane := PlaneMesh.new()
	plane.size = Vector2(19,13)
	water.mesh = plane
	water.position = POND+Vector3(0,-0.21,0)
	var mat := ShaderMaterial.new()
	mat.shader = ShaderLibrary.fetch("water")
	water.material_override = mat
	game.add_child(water)
	for i in range(72):
		var angle := i*TAU/72
		var p := on_ground(POND+Vector3(cos(angle)*9.4,0,sin(angle)*6.4))
		if i%3==0: game.art.stone(game,p,Vector3(0.35,0.2,0.4))
		var reed: MeshInstance3D = game.cylinder(game,p+Vector3.UP*0.6,0.014,0.008,1.2,Color("847444"))
		reed.visibility_range_end = 75
		game.art.ellipsoid(game,p+Vector3.UP*1.15,Vector3(0.07,0.3,0.07),Color("58442d")).visibility_range_end = 75


func build_road() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(540):
		var z := -70.0+iz
		for vertex in [Vector2(-1.7,0),Vector2(1.7,0),Vector2(-1.7,1),Vector2(1.7,0),Vector2(1.7,1),Vector2(-1.7,1)]:
			var p := on_ground(Vector3(road_x(z+vertex.y)+vertex.x,0,z+vertex.y),0.035)
			st.set_uv(Vector2((vertex.x+1.7)/3.4,(z+vertex.y)/3.0))
			st.add_vertex(p)
	st.generate_normals()
	var road := MeshInstance3D.new()
	road.name = "RuralRoad"
	road.mesh = st.commit()
	road_material = ShaderMaterial.new()
	road_material.shader = ShaderLibrary.fetch("road")
	road_material.set_shader_parameter("soil",game.art.pbr("brown_mud_leaves_01",0.5).albedo_texture)
	road.material_override = road_material
	game.add_child(road)

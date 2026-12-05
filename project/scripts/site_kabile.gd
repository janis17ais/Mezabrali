extends "res://scripts/site.gd"
# Kabiles apvidus (0.99.19) — 1945. gada 24. decembris, ziema.
# Ēkas, ceļi, dīķis, ezers, strauti un meža robežas — no PSRS 1:25 000 kartes, nolasīti ar roku (tests/kabile_vesture.py →
# plans/kabile.json, slānis apvidus_vesturiskais); reljefs — LĢIA lāzerskenēšanas modelis (plans/kabile_reljefs.json).
# Ziema: lapu kokiem un krūmiem nav lapu (seasonal()), laukos un dārzos nekā neaug, lopi kūtīs; ūdeņi aizsaluši (ledus ar sniegu).
# Sniega sega: spēles sniega modelis (weather.gd integrate_surface()) ar ERA5 sniegputeni no 1945. g. 20. novembra
# (Open-Meteo arhīvs, https://archive-api.open-meteo.com/) 24. decembra rītā dod ~10 cm (SNOW_COVER). Vai ūdeņi bija aizsaluši,
# avotos nav teikts: pēc ERA5 decembra vidus naktīs bija līdz −10 °C, 18.–23. decembrī atkusnis — ledus ir spēles pieņēmums.
const SNOW_COVER := 0.1037
var PAGASTMAJA_M := Vector2(30.7,11.2) # pārraksta _init() no plāna (tests/kabile_vesture.py)
const Pagastmaja := preload("res://scripts/pagastmaja.gd")
var hall := Pagastmaja.new()
var hall_turn := 0.0
var ice_rings: Array = []   # PackedVector2Array spēles koordinātās
var ice_levels: Array = []
var ice_flags := PackedByteArray()

func _init() -> void:
	ID = "kabile"
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/history/plans/kabile.json"))
	if plan is Dictionary:
		for item in plan.shemas[0].get("apvidus_vesturiskais",{}).get("ekas",[]):
			if str(item.veids)=="pagastmaja": PAGASTMAJA_M = Vector2(float(item.x),float(item.y))
	# Pagastmāja (60,2; 4,7) atrodas spēles FARM vietā (22; −18).
	OFFSET = Vector2(22.0-PAGASTMAJA_M.x,-18.0+PAGASTMAJA_M.y)
	AREA = Rect2(-720,-640,1420,1300)
	RELIEF = "res://assets/history/plans/kabile_reljefs.json"
	COUNCIL_M = PAGASTMAJA_M
	SHOP_M = Vector2(9000,9000) # veikala nav

func summer() -> bool:
	return false

# Sienu apdare pēc mūsdienu ielu attēliem un satelītuzņēmuma (Google Maps, 2026): ciema centrā apmestas mūra ēkas
# (bēšas, pelēcīgas), muiža — dzeltena ar baltiem logiem; sētās lielākoties koka mājas. Kura ēka 1945. gadā bija apmesta,
# nav zināms — sadalījums ir spēles iecere.
const RENDERS := [Color("c9bea4"),Color("b8b2a2"),Color("cdb999")]
func wall_finish(house: Dictionary) -> Variant:
	if house.get("render",null) is Color: return house.render # no ielu attēla (tests/kabile_vesture.py STYLES)
	if house.get("wood",false): return null
	var kind: String = house.get("kind","")
	var roll := absi(int(house.centre.x*7.0+house.centre.z*13.0))%3
	if kind=="muiza": return Color("e2ddd0") # 1930. g. foto (Zudusī Latvija): balta
	if kind=="muizas_eka": return Color("d9d3c4")
	if kind=="muris": return RENDERS[1]
	if kind=="eka" and roll!=0: return RENDERS[roll]
	if kind=="seta" and roll==0: return RENDERS[2]
	return null

func prepare() -> void:
	super.prepare()
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/history/plans/%s.json" % ID))
	var data: Dictionary = plan.shemas[0].apvidus_vesturiskais
	# Pagastmāja nav parasta māja: to būvē pagastmaja.gd spēles FARM vietā.
	for item in data.get("ekas",[]):
		if str(item.veids)=="pagastmaja": hall_turn = float(item.lenkis)
	houses = houses.filter(func(house): return house.get("kind","")!="pagastmaja")
	for house in houses:
		if house.get("kind","")=="skola": house.kind = "muris"
	# Ūdeņi: ziemā aizsaluši — bez bedres reljefā, ledus virsma savā līmenī.
	ponds.clear(); pond_base.clear()
	for feature in data.get("water",[]):
		var ring := PackedVector2Array()
		for point in feature.arejais: ring.append(to_game(point))
		var level := INF
		for point in ring: level = minf(level,relief_at(point.x,point.y))
		ice_rings.append(ring)
		ice_levels.append(level)
	ice_flags.resize(cells_x*cells_z)
	for iz in range(cells_z):
		for ix in range(cells_x):
			var p := Vector2(min_x+ix*CELL,min_z+iz*CELL)
			var frozen := 0
			for index in range(ice_rings.size()):
				if Geometry2D.is_point_in_polygon(p,ice_rings[index]): frozen = index+1
			ice_flags[iz*cells_x+ix] = frozen

func ice_at(x: float, z: float) -> int:
	var ix := clampi(int(round((x-min_x)/CELL)),0,cells_x-1)
	var iz := clampi(int(round((z-min_z)/CELL)),0,cells_z-1)
	return ice_flags[iz*cells_x+ix] if ice_flags.size()==cells_x*cells_z else 0

# 0.99.23: ledus seko reljefam (ice_surface()). Līdz tam ledus bija plakans zemākā krasta punkta līmenī un reljefs zem tā
# tika pazemināts — ezerā (lāzerskenēšanas modelī virsma tur ir 1–3 m augstāk) izveidojās bedre, no kuras kaujinieki neizkāpa.
func height_at(x: float, z: float) -> float:
	return super.height_at(x,z)

func ice_surface(x: float, z: float) -> float:
	return height_at(x,z)+0.04

# Koki un krūmi ziemā: no modeļa paliek tikai virsmas bez caurspīdīguma (stumbrs un zari); lapu virsmas
# (alfa griezums — breakable lapu kartītes) izmestas.
# 0.99.35 (lietotājs: „daži krūmi ziemai par zaļu”): krūmi bush-01/03/04, mellenes, jāņogas u. c. ir tikai no lapu
# kartītēm — līdz šim tie palika zaļi. Tagad to kartītes ir nokaltušu zaru un vecu lapu krāsā (pelēkbrūnas), kā ziemā.
const WINTER_TWIGS := Color(0.92,0.70,0.52)
var bare := {}
func seasonal(path: String) -> Mesh:
	if bare.has(path): return bare[path]
	var source: Mesh = load(path)
	var out := ArrayMesh.new()
	for index in range(source.get_surface_count()):
		var mat: Material = source.surface_get_material(index)
		if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED: continue
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,source.surface_get_arrays(index))
		out.surface_set_material(out.get_surface_count()-1,mat)
	if out.get_surface_count()==0: # modelis tikai no lapu kartītēm — tās pašas kartītes, bet ziemas krāsā
		for index in range(source.get_surface_count()):
			var mat: Material = source.surface_get_material(index)
			if mat is BaseMaterial3D:
				mat = mat.duplicate()
				(mat as BaseMaterial3D).albedo_color = WINTER_TWIGS
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,source.surface_get_arrays(index))
			out.surface_set_material(out.get_surface_count()-1,mat)
	bare[path] = out
	return out

# Tālie lapu koku vainagi ziemā: tā pati forma, bet pelēcīgi brūni un reti (kailu zaru masa no tāluma).
func leaf_texture() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1945
	var image := Image.create(64,64,false,Image.FORMAT_RGBA8)
	image.fill(Color(0,0,0,0))
	for i in range(260):
		var at := Vector2i(rng.randi_range(0,63),rng.randi_range(0,63))
		var tone := rng.randf_range(0.26,0.38)
		image.set_pixelv(at,Color(tone,tone*0.92,tone*0.84,1.0))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

# Sniegā zāle nav redzama; laukos nekā neaug (build_fields() ziemā liek tikai suņus pie būdām).
func build_grass(rng: RandomNumberGenerator) -> void:
	grass_material = ShaderMaterial.new() # weather.gd tam iestata vēju arī tad, ja zāles nav
	grass_material.shader = ShaderLibrary.fetch("grass")
	build_fields(rng)

func build_blueberries() -> void:
	pass

func plan_plots() -> void:
	plots.clear()

func build_plots(_rng: RandomNumberGenerator) -> void:
	pass

func build_shop() -> void:
	pass

func build_flag() -> void:
	pass

func build_houses() -> void:
	super.build_houses()
	# Fasāde pret ceļu: ja kartes leņķis rāda prom no tuvākā ceļa, pagriež otrādi.
	var front := Basis(Vector3.UP,hall_turn)*Vector3(0,0,1)
	var best := Vector2.ZERO
	var near := INF
	for road in roads:
		for point in road.points:
			var gap: float = point.distance_to(Vector2(game.FARM.x,game.FARM.z))
			if gap<near:
				near = gap
				best = point
	if front.dot(Vector3(best.x-game.FARM.x,0,best.y-game.FARM.z))<0.0: hall_turn += PI
	hall.build(game,on_ground(game.FARM),hall_turn)

func build_pond() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Ledus: režģa šūnas (CELL) dīķa un ezera kontūrā, katrs stūris savā reljefa augstumā (ice_surface()).
	for iz in range(cells_z-1):
		for ix in range(cells_x-1):
			if ice_flags[iz*cells_x+ix]==0 and ice_flags[iz*cells_x+ix+1]==0 and ice_flags[(iz+1)*cells_x+ix]==0 and ice_flags[(iz+1)*cells_x+ix+1]==0: continue
			var x0 := min_x+ix*CELL
			var z0 := min_z+iz*CELL
			for p in [Vector2(x0,z0),Vector2(x0+CELL,z0),Vector2(x0,z0+CELL),Vector2(x0+CELL,z0),Vector2(x0+CELL,z0+CELL),Vector2(x0,z0+CELL)]:
				st.set_uv(p*0.05)
				st.add_vertex(Vector3(p.x,ice_surface(p.x,p.y),p.y))
	# Strauti: šaura ledus josla savā līmenī.
	for river_index in range(rivers.size()):
		var river: PackedVector2Array = rivers[river_index]
		var levels: PackedFloat32Array = river_levels[river_index]
		for index in range(river.size()-1):
			var a: Vector2 = river[index]
			var b: Vector2 = river[index+1]
			if not inside(a,GROUND_MARGIN) and not inside(b,GROUND_MARGIN): continue
			var side := Vector2(-(b-a).normalized().y,(b-a).normalized().x)*1.6
			for p in [[a-side,levels[index]],[a+side,levels[index]],[b-side,levels[index+1]],[a+side,levels[index]],[b+side,levels[index+1]],[b-side,levels[index+1]]]:
				st.add_vertex(Vector3(p[0].x,float(p[1])+0.05,p[0].y))
	st.generate_normals()
	var ice := MeshInstance3D.new()
	ice.name = "SiteIce"
	ice.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("d9e1e4")
	mat.roughness = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ice.material_override = mat
	game.add_child(ice)
	var body := StaticBody3D.new() # pa ledu var iet
	ice.add_child(body)
	var shape := CollisionShape3D.new()
	shape.shape = ice.mesh.create_trimesh_shape()
	body.add_child(shape)

# Pagastmāja apvidus režģī ir šķērslis (0.99.23): citādi kaujinieki un sargi meklē ceļu cauri sienām un iestrēgst.
func build_navigation() -> void:
	super.build_navigation()
	var half := Vector2(hall.LENGTH*0.5+1.0,hall.DEPTH*0.5+1.0)
	for ix in range(int(-half.x),int(half.x)+1):
		for iz in range(int(-half.y),int(half.y)+1):
			var c := cell(hall.holder.to_global(Vector3(ix,0,iz)))
			if nav.is_in_boundsv(c): nav.set_point_solid(c)

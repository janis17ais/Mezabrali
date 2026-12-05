extends "res://scripts/landscape.gd"
# Vēsturiskās misijas apvidus: Kliģene pēc OpenStreetMap vektoriem
# (assets/history/plans/kligene.json → shemas[0].apvidus_musdienu; mūsdienu stāvoklis, © OpenStreetMap līdzstrādnieki, ODbL).
# Kartes koordinātas ir metri (x uz austrumiem, y uz ziemeļiem); spēlē x = x_m+OFFSET.x, z = -y_m+OFFSET.y.
# OFFSET izvēlēts tā, lai ēka (23; 55) — šajā misijā ciema padome — atrastos spēles FARM vietā, kur tiek būvēta ieejamā māja.
const SiteShader := "terrain_site"
# 0.99.19: apvidus iestatījumi ir mainīgie, lai cits apvidus (site_kabile.gd) tos var iestatīt _init().
var ID := "kligene"
var OFFSET := Vector2(-1,37)
var AREA := Rect2(-460,-470,1260,970) # spēles laukums kartes metros
const CELL := 2.0
const GROUND_MARGIN := 60.0
const GROUND_TILE := 48 # zemes gabala malas garums šūnās (0.99.33, build_ground())
const APPROACH_OUTSIDE := 45.0 # palīgspēku ceļa sākums — tik metru aiz spēles laukuma rietumu malas
var RELIEF := "res://assets/history/plans/kligene_reljefs.json" # LĢIA reljefa modelis (lāzerskenēšana), 10 m režģis (tests/kligene_vesture.py)
const Animal := preload("res://scripts/animal.gd")
const CONTOUR := 2.5 # horizontāļu solis kartē, m (kā 1:25 000 kartē)
const WATER_DROP := 0.45 # ūdens līmenis zem apkārtējās zemes
const RIVER_DEPTH := 0.85 # gultne zem ūdens līmeņa: brienams līdz jostasvietai
const RIVER_HALF := 3.5 # ūdens joslas pusplatums; Līčupe ir neliela upe
const WIDTHS := {"main":4.2,"road":3.4,"minor":2.6,"track":2.2}
var COUNCIL_M := Vector2(23,55)
var SHOP_M := Vector2(-51,7)
const TREE_TRIES := 44000
var min_x := 0.0
var min_z := 0.0
var size_x := 0.0
var size_z := 0.0
var cells_x := 0
var cells_z := 0
var road_field := PackedFloat32Array()
var river_field := PackedFloat32Array()
var river_level_field := PackedFloat32Array() # ūdens līmenis tuvākajā upes punktā
var grain_count := 0
var stook_count := 0
var cows: Array = []
var animals: Array = [] # visi dzīvnieki (animal.gd): govis, suņi, gaiļi — tādā secībā, kādā uzbūvēti
var dogs: Array = []
var kennels: Array = [] # suņu būdas viensētās
var yards := 0 # uzbūvēto pagalmu skaits (build_yard())
var hives: Array = [] # bišu stropi (0.99.16): {"at": Vector3, "turn": float} — insects.gd tos uzbūvē
var orchard: Array = [] # augļu koki pie mājām: {"at": Vector3, "kind": "apple"|"cherry"|"plum"}
var plots: Array = []   # sakņu dārzi un kartupeļu lauki: {"kind": "garden"|"potato", "centre": Vector3, "turn": float, "half": Vector2}
var flag: MeshInstance3D # karogs mastā pie ciema padomes
var flag_latvian := false
const POTATO_HALF := Vector2(16,22)  # kartupeļu lauka pusizmēri, m
const GARDEN_HALF := Vector2(4.5,5.5)
const POTATO_FIELDS := 3
const FLAG_POLE := Vector3(5.5,0,6.0) # masta vieta pret ciema padomi
var river_levels: Array = [] # katrai upei: ūdens līmenis katrā lauzuma punktā
var pond_base: Array = []    # katram dīķim: zemes augstums tā vidū
var relief := PackedFloat32Array()
var relief_cols := 0
var relief_rows := 0
var relief_origin := Vector2.ZERO
var relief_step := 30.0
var relief_zero := 0.0 # ciema padomes augstums virs jūras līmeņa; spēlē tas ir 0
var forest_flags := PackedByteArray()
var roads: Array = []      # {"points": PackedVector2Array, "width": float, "kind": String}
var rivers: Array = []     # PackedVector2Array
var forests: Array = []    # PackedVector2Array
var ponds: Array = []      # Vector3 (x, rādiuss, z)
var houses: Array = []     # {"centre": Vector3, "size": Vector2, "turn": float}
var places: Array = []     # {"name": String, "at": Vector3}
var ditches: Array = []    # PackedVector2Array: grāvji (seklas tranšejas bez ūdens virsmas)
var ditch_field := PackedFloat32Array()
var spots: Array = []      # kartes augstuma atzīmes: {"at": Vector3, "height": float}
var contours: Array = []   # {"a": Vector3, "b": Vector3, "bold": bool} — horizontāļu posmi kartei
var posts: Array = []       # šaušanas vietas ēkās: {"kind": "attic"|"cellar", "entry": vieta uz zemes, "at": spēlētāja vieta, "yaw": skata ass}
var historic := false      # apvidus no vēsturiskās kartes slāņa
var shop: Vector3
var grove: Vector3
var approach: Array[Vector3] = [] # galvenais ceļš no rietumu malas (Zaubes puse) līdz ciemam
var leafy_count := 0
var house_count := 0

func to_game(point: Array) -> Vector2:
	return Vector2(float(point[0])+OFFSET.x,-float(point[1])+OFFSET.y)

func from_map(x_m: float, y_m: float) -> Vector3:
	return on_ground(Vector3(x_m+OFFSET.x,0,-y_m+OFFSET.y))

func line(feature: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point in feature.punkti: out.append(to_game(point))
	return out

func inside(p: Vector2, margin: float = 0.0) -> bool:
	return p.x>=min_x-margin and p.x<=min_x+size_x+margin and p.y>=min_z-margin and p.y<=min_z+size_z+margin

# Nolasa vektorus un sagatavo attāluma laukus; jāizsauc pirms būves.
func prepare() -> void:
	min_x = AREA.position.x+OFFSET.x
	size_x = AREA.size.x
	min_z = -(AREA.position.y+AREA.size.y)+OFFSET.y
	size_z = AREA.size.y
	game.WORLD_MIN = Vector3(min_x,-8,min_z)
	game.WORLD_MAX = Vector3(min_x+size_x,50,min_z+size_z)
	cells_x = int(size_x/CELL)+1
	cells_z = int(size_z/CELL)+1
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/history/plans/%s.json" % ID))
	# Apvidus — no 1949. gada stāvoklim tuvākās kartes (PSRS 1:25 000); ja slāņa nav, no mūsdienu OpenStreetMap.
	historic = plan.shemas[0].has("apvidus_vesturiskais")
	var data: Dictionary = plan.shemas[0].apvidus_vesturiskais if historic else plan.shemas[0].apvidus_musdienu
	for kind in WIDTHS:
		for feature in data.get(kind,[]): roads.append({"points":line(feature),"width":float(WIDTHS[kind]),"kind":kind})
	for feature in data.get("river",[]): rivers.append(line(feature))
	for feature in data.get("forest",[]):
		var ring := PackedVector2Array()
		for point in feature.arejais: ring.append(to_game(point))
		forests.append(ring)
	for feature in data.get("water",[]):
		var centre := Vector2.ZERO
		var ring: Array = feature.arejais
		for point in ring: centre += to_game(point)/float(ring.size())
		var radius := 0.0
		for point in ring: radius = maxf(radius,centre.distance_to(to_game(point)))
		if inside(centre): ponds.append(Vector3(centre.x,minf(radius,16.0),centre.y))
	road_field.resize(cells_x*cells_z); road_field.fill(99.0)
	river_field.resize(cells_x*cells_z); river_field.fill(99.0)
	river_level_field.resize(cells_x*cells_z); river_level_field.fill(0.0)
	ditch_field.resize(cells_x*cells_z); ditch_field.fill(99.0)
	for feature in data.get("ditch",[]):
		ditches.append(dense(line(feature),6.0))
		stamp(ditch_field,ditches[-1],8.0,0.0)
	load_relief()
	for road in roads: stamp(road_field,road.points,12.0,float(road.width)*0.5)
	for index in range(rivers.size()):
		rivers[index] = dense(rivers[index],6.0)
		river_levels.append(water_levels(rivers[index]))
		stamp_river(rivers[index],river_levels[index])
	for pond in ponds: pond_base.append(relief_at(pond.x,pond.z))
	forest_flags.resize(cells_x*cells_z)
	for iz in range(cells_z):
		for ix in range(cells_x):
			var p := Vector2(min_x+ix*CELL,min_z+iz*CELL)
			var wooded := false
			for ring in forests: wooded = wooded or Geometry2D.is_point_in_polygon(p,ring)
			forest_flags[iz*cells_x+ix] = 1 if wooded else 0
	measure_forest()
	for feature in data.get("building",[]):
		var ring: Array = feature.arejais
		var centre := Vector2.ZERO
		for index in range(ring.size()-1): centre += to_game(ring[index])/float(ring.size()-1)
		if not inside(centre,-12.0): continue
		var map_centre := Vector2(centre.x-OFFSET.x,-(centre.y-OFFSET.y))
		if map_centre.distance_to(COUNCIL_M)<12.0 or map_centre.distance_to(SHOP_M)<12.0: continue
		# Garākā mala nosaka ēkas virzienu; izmēri — pēc malu garumiem.
		var longest := Vector2.RIGHT
		var lengths: Array = []
		for index in range(ring.size()-1):
			var edge := to_game(ring[index+1])-to_game(ring[index])
			lengths.append(edge.length())
			if edge.length()>longest.length() or index==0: longest = edge
		lengths.sort()
		houses.append({"centre":Vector3(centre.x,0,centre.y),"size":Vector2(clampf(longest.length(),5.0,16.0),clampf(float(lengths[0]),4.0,9.0)),"turn":-atan2(longest.y,longest.x)})
	for item in data.get("ekas",[]):
		var at := to_game([item.x,item.y])
		if not inside(at,-12.0): continue
		var house := {"centre":Vector3(at.x,0,at.y),"size":Vector2(float(item.garums),float(item.platums)),"turn":float(item.lenkis),"kind":str(item.veids)}
		# 0.99.22: izskats no ielu attēliem (tests/kabile_vesture.py STYLES), ja norādīts.
		if item.has("stavi"): house["storeys"] = int(item.stavi)
		if item.has("jumts"): house["roof_shape"] = str(item.jumts)
		if item.has("jumta_krasa"): house["roof_color"] = Color(str(item.jumta_krasa))
		if item.has("apdare"): house["render"] = Color(str(item.apdare))
		if item.has("jumta_logi"): house["dormers"] = int(item.jumta_logi)
		# Kartes apzīmējums stāv cieši pie ceļa: ēku atbīda, lai tā nestāvētu uz brauktuves.
		var clear: float = house.size.x*0.5+3.0
		if road_edge(at.x,at.y)<clear:
			for ring in range(1,7):
				var moved := false
				for wedge in range(12):
					var probe := at+Vector2.RIGHT.rotated(wedge*TAU/12.0)*ring*4.0
					if road_edge(probe.x,probe.y)>=clear and river_distance(probe.x,probe.y)>12.0:
						house.centre = Vector3(probe.x,0,probe.y)
						moved = true
						break
				if moved: break
		houses.append(house)
	for spot in data.get("augstuma_atzimes",[]):
		var at := to_game([spot.x_m,spot.y_m])
		if inside(at): spots.append({"at":Vector3(at.x,0,at.y),"height":float(spot.augstums_m)})
	for place in data.get("vietas",[]):
		var at := to_game([place.x_m,place.y_m])
		if inside(at): places.append({"name":str(place.nosaukums),"at":Vector3(at.x,0,at.y)})
	shop = Vector3(SHOP_M.x+OFFSET.x,0,-SHOP_M.y+OFFSET.y)
	# Ceļš Mālpils–Zaube–Kliģene ienāk no rietumiem: pa to nāk palīgspēki.
	for feature in data.get("main",[]):
		if float(feature.punkti[0][0])>-1000.0: continue
		var previous := Vector2.ZERO
		for index in range(feature.punkti.size()):
			var at := to_game(feature.punkti[index])
			if at.x>=min_x-APPROACH_OUTSIDE:
				if approach.is_empty() and index>0: approach.append(Vector3(min_x-APPROACH_OUTSIDE,0,lerpf(previous.y,at.y,(min_x-APPROACH_OUTSIDE-previous.x)/maxf(0.01,at.x-previous.x))))
				approach.append(Vector3(at.x,0,at.y))
			previous = at
	grove = game.BUNKER
	plan_plots()

# Vai taisnstūris (centrs, pagrieziens, pusizmēri) ir brīvs: ne mežā, ne uz ceļa, ne pie upes, ne ēkā, ne citā dobē vai laukā.
func plot_free(centre: Vector3, turn: float, half: Vector2, clear: float) -> bool:
	var basis := Basis(Vector3.UP,turn)
	for corner in [Vector3.ZERO,Vector3(-1,0,-1),Vector3(1,0,-1),Vector3(-1,0,1),Vector3(1,0,1),Vector3(0,0,-1),Vector3(0,0,1),Vector3(-1,0,0),Vector3(1,0,0)]:
		var p: Vector3 = centre+basis*Vector3(corner.x*half.x,0,corner.z*half.y)
		if not inside(Vector2(p.x,p.z),12.0) or in_forest(p) or road_edge(p.x,p.z)<clear or river_distance(p.x,p.z)<12.0 or in_building(p,clear*0.5) or plot_at(p.x,p.z)!=0: return false
		if p.distance_to(game.FARM)<24.0 or p.distance_to(shop)<10.0: return false
	return true

# Sakņu dārzs pie katras dzīvojamās mājas un POTATO_FIELDS kartupeļu lauki pie viensētām.
# Kur tie bija īstenībā, nav zināms: vietas ir spēles iecere.
func plan_plots() -> void:
	plots.clear()
	for house in houses:
		if not house.get("kind","") in ["seta","eka","muris"]: continue
		var basis := Basis(Vector3.UP,float(house.turn))
		var reach: float = house.size.x*0.5
		var back: float = house.size.y*0.5
		for offset in [Vector3(reach+7.5,0,-1.0),Vector3(-reach-9.0,0,-2.0),Vector3(reach+7.5,0,-13.0),Vector3(4.0,0,-back-8.0),Vector3(-reach-9.0,0,10.0)]:
			var centre: Vector3 = house.centre+basis*offset
			if plot_free(centre,float(house.turn),GARDEN_HALF,2.5):
				plots.append({"kind":"garden","centre":centre,"turn":float(house.turn),"half":GARDEN_HALF})
				break
	var fields := 0
	for house in houses:
		if fields>=POTATO_FIELDS: break
		if house.get("kind","")!="seta" or house.centre.distance_to(game.FARM)<80.0: continue
		var basis := Basis(Vector3.UP,float(house.turn))
		for offset in [Vector3(-38,0,-38),Vector3(38,0,-38),Vector3(0,0,-52),Vector3(-48,0,6),Vector3(48,0,6),Vector3(0,0,56)]:
			var centre: Vector3 = house.centre+basis*offset
			if plot_free(centre,float(house.turn),POTATO_HALF,5.0):
				plots.append({"kind":"potato","centre":centre,"turn":float(house.turn),"half":POTATO_HALF})
				fields += 1
				break

# 0 — nekas, 1 — sakņu dārzs, 2 — kartupeļu lauks.
func plot_at(x: float, z: float) -> int:
	for plot in plots:
		if absf(x-plot.centre.x)>40.0 or absf(z-plot.centre.z)>40.0: continue
		var local: Vector3 = Basis(Vector3.UP,float(plot.turn)).inverse()*(Vector3(x,0,z)-plot.centre)
		if absf(local.x)<=plot.half.x and absf(local.z)<=plot.half.y: return 1 if plot.kind=="garden" else 2
	return 0

# Ieraksta laukā attālumu līdz lauztajai līnijai (mīnus half) visās šūnās līdz radius metriem.
# Reljefs: LĢIA digitālais reljefa modelis (zemes virsma bez kokiem un ēkām, 20 m), pārrēķināts 10 m režģī; augstumi pret ciema padomi.
func load_relief() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RELIEF))
	relief = PackedFloat32Array(data.augstumi_m)
	relief_cols = int(data.kolonnas)
	relief_rows = int(data.rindas)
	relief_origin = Vector2(float(data.x0_m),float(data.y0_m))
	relief_step = float(data.solis_m)
	relief_zero = 0.0
	relief_zero = relief_at(game.FARM.x,game.FARM.z)

# Zemes augstums pēc augstuma modeļa (bez upes gultnes, dīķiem un pagalmu nolīdzināšanas).
func relief_at(x: float, z: float) -> float:
	var u := clampf((x-OFFSET.x-relief_origin.x)/relief_step,0.0,relief_cols-1.001)
	var v := clampf((OFFSET.y-z-relief_origin.y)/relief_step,0.0,relief_rows-1.001)
	var ix := int(u)
	var iy := int(v)
	var low := lerpf(relief[iy*relief_cols+ix],relief[iy*relief_cols+ix+1],u-ix)
	var high := lerpf(relief[(iy+1)*relief_cols+ix],relief[(iy+1)*relief_cols+ix+1],u-ix)
	return lerpf(low,high,v-iy)-relief_zero

# Lauzto līniju sadala posmos, kas nav garāki par limit.
func dense(points: PackedVector2Array, limit: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for index in range(points.size()-1):
		var steps := maxi(1,int(ceil(points[index].distance_to(points[index+1])/limit)))
		for step in range(steps): out.append(points[index].lerp(points[index+1],float(step)/float(steps)))
	if not points.is_empty(): out.append(points[points.size()-1])
	return out

# Ūdens līmenis gar upi: zemākā vieta 20 m apkārtnē (augstuma modelis šauru upi neredz), un lejup pa straumi tas nekad neceļas.
func water_levels(points: PackedVector2Array) -> PackedFloat32Array:
	var levels := PackedFloat32Array()
	for point in points:
		var lowest := relief_at(point.x,point.y)
		for wedge in range(8): lowest = minf(lowest,relief_at(point.x+cos(wedge*TAU/8.0)*20.0,point.y+sin(wedge*TAU/8.0)*20.0))
		levels.append(lowest-WATER_DROP)
	if levels.size()<2: return levels
	var downstream := levels[0]>=levels[levels.size()-1]
	var order := range(levels.size()) if downstream else range(levels.size()-1,-1,-1)
	var running := 1e9
	for index in order:
		running = minf(running,levels[index])
		levels[index] = running
	return levels

func stamp_river(points: PackedVector2Array, levels: PackedFloat32Array) -> void:
	var reach := int(30.0/CELL)+1
	for index in range(points.size()):
		var p := points[index]
		if not inside(p,30.0): continue
		var cx := int((p.x-min_x)/CELL)
		var cz := int((p.y-min_z)/CELL)
		for iz in range(maxi(0,cz-reach),mini(cells_z,cz+reach+1)):
			for ix in range(maxi(0,cx-reach),mini(cells_x,cx+reach+1)):
				var distance := Vector2(min_x+ix*CELL,min_z+iz*CELL).distance_to(p)
				var slot := iz*cells_x+ix
				if distance<river_field[slot]:
					river_field[slot] = distance
					river_level_field[slot] = levels[index]

func water_level(x: float, z: float) -> float:
	return sample(river_level_field,x,z)

# Cik dziļi ūdenī ir šī vieta (0 — sauss). Spēlētājs un biedri ūdenī brien lēnāk (player.gd, ally.gd).
func water_depth(x: float, z: float) -> float:
	if river_distance(x,z)>RIVER_HALF+1.0: return 0.0
	return maxf(0.0,water_level(x,z)-height_at(x,z))

# Augusta lauki: 0 — pļava vai ganības, 1 — nenopļauta labība (rudzi, kvieši), 2 — rugaine ar statiņiem, 3 — uzarts lauks (vagas).
# Lauku robežas un kas kurā laukā auga, nav zināms: sadalījums ir spēles iecere (slīpi ap 150 x 120 m gabali).
func field_kind(x: float, z: float) -> int:
	var roll := field_roll(x,z)
	return 0 if roll<0 else 1 if roll<34 else 2 if roll<58 else 3 if roll>=78 and roll<88 else 0

# Lauku gabala „loze” 0–99 (slīps 150 × 120 m režģis) vai -1, kur lauka nav: mežā, pie mājām, ceļa, upes, ciema vidū, dobēs.
# 0–33 labība, 34–57 rugaine, 58–77 nepļauta pļava ar garu zāli, 78–87 uzarts lauks, pārējais — ganības.
const BRUSH_TRIES := 26000

func field_roll(x: float, z: float) -> int:
	var p := Vector3(x,0,z)
	if plot_at(x,z)!=0: return -1
	if in_forest(p) or house_distance(p)<26.0 or road_edge(x,z)<3.0 or river_distance(x,z)<14.0 or p.distance_to(game.FARM)<70.0 or p.distance_to(shop)<30.0 or p.distance_to(grove)<36.0: return -1
	return grid_roll(x,z)

func grid_roll(x: float, z: float) -> int:
	var column := int(floor((x+0.35*z)/150.0))
	var row := int(floor((z-0.2*x)/120.0))
	return absi((column*73856093)^(row*19349663))%100

# Nepļauta pļava: zāle ap 1,5 m.
func tall_meadow(x: float, z: float) -> bool:
	var roll := field_roll(x,z)
	return roll>=58 and roll<78
const TALL_GRASS := 1.5
const LEAFY_HEIGHT := 9.35 # lapu koka modeļa augstums, m
const LEAFY_NEAR := 110.0  # līdz šim attālumam lapu kokus rāda kā modeli
const ALDER_HEIGHT := 5.5  # otra lapu koka modeļa (assets/models/trees/leafy2.res) augstums, m
# Bērzu modeļi (Dari „Various Forest Assets Pack”, CC BY 4.0): fails assets/models/trees/<nosaukums>.res un modeļa augstums, m.
const BIRCHES := [["birch-1",17.18],["birch-2",22.15]]
const BIRCH_EVERY := 7
var birch_count := 0
const ALDER_LIMIT := 17.0  # augstākiem kokiem šo modeli neliek: lapas kļūtu par lielu

# Attālums līdz tuvākajai lauku gabalu robežai (tas pats slīpais režģis, kas field_kind()): tur aug koku un krūmu rindas.
func field_edge(x: float, z: float) -> float:
	var u := (x+0.35*z)/150.0
	var v := (z-0.2*x)/120.0
	return minf(absf(u-roundf(u))*150.0,absf(v-roundf(v))*120.0)

func stamp(field: PackedFloat32Array, points: PackedVector2Array, radius: float, half: float) -> void:
	var reach := int(radius/CELL)+1
	for index in range(points.size()-1):
		var a := points[index]
		var b := points[index+1]
		if not inside(a,radius) and not inside(b,radius): continue
		var steps := maxi(1,int(a.distance_to(b)/1.5))
		for step in range(steps+1):
			var p := a.lerp(b,float(step)/float(steps))
			var cx := int((p.x-min_x)/CELL)
			var cz := int((p.y-min_z)/CELL)
			for iz in range(maxi(0,cz-reach),mini(cells_z,cz+reach+1)):
				for ix in range(maxi(0,cx-reach),mini(cells_x,cx+reach+1)):
					var distance := Vector2(min_x+ix*CELL,min_z+iz*CELL).distance_to(p)-half
					var slot := iz*cells_x+ix
					if distance<field[slot]: field[slot] = distance

func sample(field: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x-min_x)/CELL,0.0,float(cells_x-1)-0.001)
	var fz := clampf((z-min_z)/CELL,0.0,float(cells_z-1)-0.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx-float(ix)
	var tz := fz-float(iz)
	var slot := iz*cells_x+ix
	return lerpf(lerpf(field[slot],field[slot+1],tx),lerpf(field[slot+cells_x],field[slot+cells_x+1],tx),tz)

# Attālums līdz tuvākā ceļa malai (0 uz ceļa).
func road_edge(x: float, z: float) -> float:
	return maxf(0.0,sample(road_field,x,z))

func river_distance(x: float, z: float) -> float:
	return sample(river_field,x,z)

# Cik dziļi mežā ir katra šūna: attālums metros līdz tuvākajai meža malai (0 — ārpus meža). Pēc tā izvēlas koku sugas,
# pamežu un sūnas: dziļumā priežu sils ar sūnām, malās un pie mājām — lapu koki un krūmi.
var forest_depth := PackedFloat32Array()
const EDGE_BELT := 25.0   # tik plata ir meža mala ar lapu kokiem un krūmiem
const DEEP_FOREST := 60.0 # no šī dziļuma — priežu sils ar sūnām
const MOSS_FROM := 4.0    # no šī dziļuma mežā zemi sāk klāt sūnas
const MOSS_FULL := 30.0   # no šī dziļuma sūnu sega ir vienlaidu (izņemot skuju nobiru laukumus)
const MOSS_TRIES := 60000 # sūnu ciņu mēģinājumi

func measure_forest() -> void:
	forest_depth.resize(cells_x*cells_z)
	var queue: Array[int] = []
	for slot in range(cells_x*cells_z):
		if forest_flags[slot]==0:
			forest_depth[slot] = 0.0
			queue.append(slot)
		else: forest_depth[slot] = -1.0
	var head := 0
	while head<queue.size(): # platuma meklēšana no visām šūnām ārpus meža
		var slot := queue[head]
		head += 1
		var ix := slot%cells_x
		var iz := slot/cells_x
		for step in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			var nx: int = ix+step.x
			var nz: int = iz+step.y
			if nx<0 or nz<0 or nx>=cells_x or nz>=cells_z: continue
			var next := nz*cells_x+nx
			if forest_depth[next]>=0.0: continue
			forest_depth[next] = forest_depth[slot]+CELL
			queue.append(next)
	for slot in range(cells_x*cells_z): # mežs, kam laukumā nav nevienas malas
		if forest_depth[slot]<0.0: forest_depth[slot] = DEEP_FOREST*2.0

func depth_in_forest(p: Vector3) -> float:
	var ix := int((p.x-min_x)/CELL)
	var iz := int((p.z-min_z)/CELL)
	if ix<0 or iz<0 or ix>=cells_x or iz>=cells_z: return DEEP_FOREST*2.0 if in_forest(p) else 0.0
	return forest_depth[iz*cells_x+ix]

# Jaunaudze: laukumi ar zemiem, bieziem kociņiem (3–8 m) — izcirtumi mežā un aizaugošas ganības.
func young_stand(x: float, z: float) -> bool:
	var p := Vector3(x,0,z)
	if road_edge(x,z)<3.0 or river_distance(x,z)<6.0 or plot_at(x,z)!=0 or pond_depth(x,z)>0.1: return false
	if in_forest(p): return depth_in_forest(p)>6.0 and sin(x*0.011+1.3)*cos(z*0.013+0.7)>0.5
	if house_distance(p)<40.0 or p.distance_to(game.FARM)<90.0: return false
	return field_roll(x,z)>=88 and sin(x*0.017+4.0)*cos(z*0.015+2.0)>0.72 # tikai ganībās: 78–87 ir uzarts lauks
const YOUNG_TRIES := 70000

func open_at(p: Vector3) -> bool:
	return not in_forest(p)

# Zemsedzes izkaisīšana (landscape.gd, build_floor()): Kliģenē ir augusts — papardes un sēnes aug sūnainā mežā;
# laukakmeņi ir mežā un pa retam arī lauku malās un ganībās.
func floor_area() -> Rect2:
	return Rect2(min_x,min_z,size_x,size_z)
func summer() -> bool:
	return true
# Četrslīpju jumts (kā pagastmaja.gd): augstums = base + d·tg(pitch), d — attālums līdz tuvākajai ārsienai; ar 0,4 m pārkari.
func hip_roof(holder: Node3D, length: float, depth: float, base: float, pitch: float, color: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var over := 0.4
	var height := func(x: float, z: float) -> float: return base+minf(depth*0.5-absf(z),length*0.5-absf(x))*tan(pitch)
	var step := maxf(0.5,minf(length,depth)/16.0)
	var x := -length*0.5-over
	while x<length*0.5+over-0.001:
		var x1 := minf(x+step,length*0.5+over)
		var z := -depth*0.5-over
		while z<depth*0.5+over-0.001:
			var z1 := minf(z+step,depth*0.5+over)
			var c: Array = [Vector3(x,height.call(x,z),z),Vector3(x1,height.call(x1,z),z),Vector3(x1,height.call(x1,z1),z1),Vector3(x,height.call(x,z1),z1)]
			for k in [0,2,1,0,3,2]: st.add_vertex(c[k])
			z = z1
		x = x1
	st.generate_normals()
	var roof := MeshInstance3D.new()
	roof.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color; mat.roughness = 0.8; mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	roof.material_override = mat
	holder.add_child(roof)

# Ēkas sienu apdare: null — kā līdz šim (koks, laukakmeņi, ķieģeļi); Color — apmetums šajā krāsā (site_kabile.gd).
func wall_finish(_house: Dictionary) -> Variant:
	return null
# Koka vai krūma modelis gadalaikam: vasarā — kāds ir; ziemā (site_kabile.gd) — bez lapām.
func seasonal(path: String) -> Mesh:
	return load(path)
func moss_here(p: Vector3) -> bool:
	return in_forest(p) and not young_stand(p.x,p.z) and road_edge(p.x,p.z)>2.5 and depth_in_forest(p)>MOSS_FROM and river_distance(p.x,p.z)>3.0
func boulder_here(p: Vector3) -> bool:
	if road_edge(p.x,p.z)<3.0 or river_distance(p.x,p.z)<2.0 or house_distance(p)<9.0 or plot_at(p.x,p.z)!=0: return false
	if in_forest(p): return true
	return field_edge(p.x,p.z)<3.0 or (field_kind(p.x,p.z)==0 and sin(p.x*0.11)*cos(p.z*0.13)>0.9) # akmeņi novākti lauku malās; ganībās pa retam

func in_forest(p: Vector3) -> bool:
	var ix := int((p.x-min_x)/CELL)
	var iz := int((p.z-min_z)/CELL)
	if ix<0 or iz<0 or ix>=cells_x or iz>=cells_z:
		for ring in forests:
			if Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),ring): return true
		return false
	return forest_flags[iz*cells_x+ix]==1

# Tuvākās ēkas attālums (līdz centram).
func house_distance(p: Vector3) -> float:
	var best := minf(Vector2(p.x-game.FARM.x,p.z-game.FARM.z).length(),Vector2(p.x-shop.x,p.z-shop.z).length())
	for house in houses: best = minf(best,Vector2(p.x-house.centre.x,p.z-house.centre.z).length())
	return best

# Vai vieta ir kādas ēkas taisnstūrī (ar rezervi margin metros).
func in_building(p: Vector3, margin: float) -> bool:
	for house in houses:
		var local: Vector3 = Basis(Vector3.UP,float(house.turn)).inverse()*(p-house.centre)
		if absf(local.x)<house.size.x*0.5+margin and absf(local.z)<house.size.y*0.5+margin: return true
	return false

func pond_depth(x: float, z: float) -> float:
	var deep := 0.0
	for pond in ponds: deep = maxf(deep,1.0-smoothstep(pond.y*0.55,pond.y+4.0,Vector2(x-pond.x,z-pond.z).length()))
	return deep

# --- Pamatklases saskarne ---

func road_x(_z: float) -> float:
	return 0.0

# Saderībai ar demo apvidu: attālums līdz 3,4 m plata ceļa viduslīnijai.
func road_distance(p: Vector3) -> float:
	return road_edge(p.x,p.z)+1.7

func pond_radius(p: Vector3) -> float:
	return 2.0-pond_depth(p.x,p.z) # demo kods pārbauda < ~1,1: tas ir dīķa iekšpuse

func trail_distance(_p: Vector3) -> float:
	return 99.0

func height_at(x: float, z: float) -> float:
	var p := Vector3(x,0,z)
	var h := relief_at(x,z)+0.2*cos(x*0.09)*sin(z*0.08)
	# Pagalmi nolīdzināti: ciema padome stāv uz 0, veikals — savā augstumā.
	h = lerpf(relief_at(shop.x,shop.z),h,smoothstep(8,22,Vector2(x-shop.x,z-shop.z).length()))
	h = lerpf(0.0,h,smoothstep(22,50,p.distance_to(game.FARM)))
	var ditch := sample(ditch_field,x,z)
	if ditch<3.0: h -= 0.7*(1.0-smoothstep(0.4,3.0,ditch))*smoothstep(1.0,5.0,road_edge(x,z))
	var river := river_distance(x,z)
	if river<30.0:
		# Upes ieleja: krasti nolaižas uz gultni; ceļa vietā paliek uzbērums (caurteka).
		var bank := (1.0-smoothstep(2.0,13.0,river))*smoothstep(1.0,6.0,road_edge(x,z))
		h = lerpf(h,minf(h,water_level(x,z)-RIVER_DEPTH),bank)
	var best := 0.0
	for index in range(ponds.size()):
		var pond: Vector3 = ponds[index]
		var deep := 1.0-smoothstep(pond.y*0.55,pond.y+4.0,Vector2(x-pond.x,z-pond.z).length())
		if deep>best:
			best = deep
			h = lerpf(h,minf(h,pond_base[index])-1.5,deep)
	return h

func grass_height(p: Vector3) -> float:
	if plot_at(p.x,p.z)!=0: return 0.0 # dobēs un kartupeļu laukā zāles nav
	if road_edge(p.x,p.z)<0.3 or river_distance(p.x,p.z)<5.0 or pond_depth(p.x,p.z)>0.5 or house_distance(p)<9.0 or p.distance_to(game.FARM)<15.0: return 0.12
	if in_forest(p): return 0.35+0.3*(sin(p.x*0.3+p.z*0.6)*0.5+0.5)
	if field_kind(p.x,p.z)!=0: return 0.0 # labību un rugaini liek build_grass() atsevišķi
	if young_stand(p.x,p.z): return 0.25
	if tall_meadow(p.x,p.z): return TALL_GRASS-0.15+0.3*(sin(p.x*0.23+p.z*0.31)*0.5+0.5) # 1,35–1,65 m
	# Ganības un atāls: noganīta zāle ap 0,25–0,5 m.
	return 0.25+0.25*(sin(p.x*0.23+p.z*0.31)*0.5+0.5)

func cell(p: Vector3) -> Vector2i:
	return Vector2i(roundi((p.x-min_x)/2.0),roundi((p.z-min_z)/2.0))

func world(c: Vector2i) -> Vector3:
	return on_ground(Vector3(c.x*2.0+min_x,0,c.y*2.0+min_z))

# --- Būve ---

func bake_mask() -> ImageTexture:
	var image := Image.create(cells_x,cells_z,false,Image.FORMAT_RGBA8)
	for iz in range(cells_z):
		for ix in range(cells_x):
			var slot := iz*cells_x+ix
			var x := min_x+ix*CELL
			var z := min_z+iz*CELL
			var track := clampf(1.0-road_field[slot]/1.3,0,1)
			var yard := maxf(1.0-smoothstep(7.0,16.0,house_distance(Vector3(x,0,z))),1.0-smoothstep(3.0,9.0,river_field[slot]))
			if plot_at(x,z)!=0: yard = 1.0 # uzrakta zeme
			# A kanāls: laukos — lauka veids, mežā — sūnu daudzums (aug ar dziļumu, jaunaudzēs nav).
			var last := float(field_kind(x,z))/3.0 # 0 pļava, 1/3 labība, 2/3 rugaine, 1 aramzeme
			if forest_flags[slot]==1: last = 0.0 if young_stand(x,z) else smoothstep(MOSS_FROM,MOSS_FULL,forest_depth[slot])
			image.set_pixel(ix,iz,Color(track,float(forest_flags[slot]),yard,last))
	return ImageTexture.create_from_image(image)

func build_ground() -> void:
	var step := STEP
	var x0 := min_x-GROUND_MARGIN
	var z0 := min_z-GROUND_MARGIN
	var nx := int((size_x+2.0*GROUND_MARGIN)/step)+1
	var nz := int((size_z+2.0*GROUND_MARGIN)/step)+1
	var heights := PackedFloat32Array()
	heights.resize((nx+1)*(nz+1))
	for iz in range(nz+1):
		for ix in range(nx+1): heights[iz*(nx+1)+ix] = height_at(x0+ix*step,z0+iz*step)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	vertices.resize((nx+1)*(nz+1)); normals.resize((nx+1)*(nz+1)); uvs.resize((nx+1)*(nz+1))
	for iz in range(nz+1):
		for ix in range(nx+1):
			var slot := iz*(nx+1)+ix
			var h := heights[slot]
			var left := heights[slot-1] if ix>0 else h
			var right := heights[slot+1] if ix<nx else h
			var up := heights[slot-(nx+1)] if iz>0 else h
			var down := heights[slot+(nx+1)] if iz<nz else h
			vertices[slot] = Vector3(x0+ix*step,h,z0+iz*step)
			normals[slot] = Vector3(left-right,2.0*step,up-down).normalized()
			uvs[slot] = Vector2(x0+ix*step,z0+iz*step)*0.32
	ground_material = ShaderMaterial.new()
	ground_material.shader = ShaderLibrary.fetch(SiteShader)
	var soil: StandardMaterial3D = game.art.pbr("brown_mud_leaves_01",0.5)
	ground_material.set_shader_parameter("soil",soil.albedo_texture)
	ground_material.set_shader_parameter("soil_normal",soil.normal_texture)
	ground_material.set_shader_parameter("soil_rough",soil.roughness_texture)
	ground_material.set_shader_parameter("mask",bake_mask())
	ground_material.set_shader_parameter("moss_tex",moss_texture())
	ground_material.set_shader_parameter("world_origin",Vector2(min_x,min_z))
	ground_material.set_shader_parameter("world_size",Vector2((cells_x-1)*CELL,(cells_z-1)*CELL))
	# 0.99.33: zeme gabalos pa GROUND_TILE šūnām (līdz tam viens tīkls ~490 tūkst. trijstūru Kabilē, ko zīmēja vienmēr visu,
	# arī aiz kameras, un otrreiz ēnu kartē). Gabalus ārpus skata dzinējs nezīmē. Zemajā kvalitātē zeme ēnu nemet (koku un
	# ēku ēnas uz zemes paliek) — pauguru pašēnojums ir maz redzams, bet ēnu kartē zīmēt visu reljefu maksā daudz.
	var shadow_off: bool = RenderingServer.get_current_rendering_method()!="forward_plus"
	var holder := Node3D.new()
	holder.name = "SiteGround"
	game.add_child(holder)
	for tz in range(0,nz,GROUND_TILE):
		for tx in range(0,nx,GROUND_TILE):
			var wx: int = mini(GROUND_TILE,nx-tx)
			var wz: int = mini(GROUND_TILE,nz-tz)
			var tile_vertices := PackedVector3Array(); tile_vertices.resize((wx+1)*(wz+1))
			var tile_normals := PackedVector3Array(); tile_normals.resize((wx+1)*(wz+1))
			var tile_uvs := PackedVector2Array(); tile_uvs.resize((wx+1)*(wz+1))
			for iz in range(wz+1):
				for ix in range(wx+1):
					var from := (tz+iz)*(nx+1)+tx+ix
					var to := iz*(wx+1)+ix
					tile_vertices[to] = vertices[from]; tile_normals[to] = normals[from]; tile_uvs[to] = uvs[from]
			var indices := PackedInt32Array()
			indices.resize(wx*wz*6)
			var at := 0
			for iz in range(wz):
				for ix in range(wx):
					var a := iz*(wx+1)+ix
					for corner in [a,a+1,a+wx+1,a+1,a+wx+2,a+wx+1]:
						indices[at] = corner
						at += 1
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = tile_vertices
			arrays[Mesh.ARRAY_NORMAL] = tile_normals
			arrays[Mesh.ARRAY_TEX_UV] = tile_uvs
			arrays[Mesh.ARRAY_INDEX] = indices
			var st := SurfaceTool.new()
			st.create_from_arrays(arrays)
			st.generate_tangents()
			var instance := MeshInstance3D.new()
			instance.name = "Tile_%d_%d" % [tx/GROUND_TILE,tz/GROUND_TILE]
			instance.mesh = st.commit()
			instance.material_override = ground_material
			if shadow_off: instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(instance)
			instance.create_trimesh_collision()

func build_road() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for road in roads:
		var points: PackedVector2Array = road.points
		var half: float = float(road.width)*0.5
		var run := 0.0
		for index in range(points.size()-1):
			var a := points[index]
			var b := points[index+1]
			if not inside(a,GROUND_MARGIN) and not inside(b,GROUND_MARGIN): continue
			var along := (b-a).normalized()
			var side := Vector2(-along.y,along.x)*half
			var steps := maxi(1,int(a.distance_to(b)/3.0))
			for step in range(steps):
				var p := a.lerp(b,float(step)/float(steps))
				var q := a.lerp(b,float(step+1)/float(steps))
				var length := p.distance_to(q)
				var corners := [[p-side,0.0,run],[p+side,1.0,run],[q-side,0.0,run+length],[p+side,1.0,run],[q+side,1.0,run+length],[q-side,0.0,run+length]]
				for corner in corners:
					var flat: Vector2 = corner[0]
					st.set_uv(Vector2(corner[1],float(corner[2])/3.0))
					st.add_vertex(on_ground(Vector3(flat.x,0,flat.y),0.04))
				run += length
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = "SiteRoads"
	mesh.mesh = st.commit()
	road_material = ShaderMaterial.new()
	road_material.shader = ShaderLibrary.fetch("road")
	road_material.set_shader_parameter("soil",game.art.pbr("brown_mud_leaves_01",0.5).albedo_texture)
	mesh.material_override = road_material
	game.add_child(mesh)

# Upe un dīķi (demo apvidū šajā vietā tiek būvēts sētas dīķis).
# Ūdens ēnotājs (water.gdshader) zīmē tikai UV apļa iekšpusi — tas rakstīts apaļam dīķim. Upes virsotnēm UV liek apļa vidū
# (0,3–0,7), citādi viss ūdens tiek izmests; tieši tāpēc 0.44–0.48 upe nebija redzama.
func wet(st: SurfaceTool, point: Vector3) -> void:
	st.set_uv(Vector2(0.3+fposmod(point.x,40.0)/100.0,0.3+fposmod(point.z,40.0)/100.0))
	st.add_vertex(point)

func build_pond() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for river in rivers:
		for index in range(river.size()-1):
			var a: Vector2 = river[index]
			var b: Vector2 = river[index+1]
			if not inside(a,GROUND_MARGIN) and not inside(b,GROUND_MARGIN): continue
			var side := Vector2(-(b-a).normalized().y,(b-a).normalized().x)*RIVER_HALF
			var levels: PackedFloat32Array = river_levels[rivers.find(river)]
			var la := levels[index]
			var lb := levels[index+1]
			# Abas trijstūru puses: ūdens ēnotājs rāda tikai priekšpusi, un posma virziens kartē mēdz būt jebkurš.
			var quad: Array = [Vector3(a.x-side.x,la,a.y-side.y),Vector3(a.x+side.x,la,a.y+side.y),Vector3(b.x-side.x,lb,b.y-side.y),Vector3(a.x+side.x,la,a.y+side.y),Vector3(b.x+side.x,lb,b.y+side.y),Vector3(b.x-side.x,lb,b.y-side.y)]
			for corner in quad: wet(st,corner)
			for corner in [quad[0],quad[2],quad[1],quad[3],quad[5],quad[4]]: wet(st,corner)
			# Līkumos starp posmiem paliktu sprauga — to aizpilda disks.
			for wedge in range(8):
				var u := wedge*TAU/8.0
				var v := (wedge+1)*TAU/8.0
				for corner in [b,b+Vector2(cos(v),sin(v))*RIVER_HALF,b+Vector2(cos(u),sin(u))*RIVER_HALF,b,b+Vector2(cos(u),sin(u))*RIVER_HALF,b+Vector2(cos(v),sin(v))*RIVER_HALF]: wet(st,Vector3(corner.x,lb,corner.y))
	for pond in ponds:
		for wedge in range(16):
			var u := wedge*TAU/16.0
			var v := (wedge+1)*TAU/16.0
			var level: float = minf(height_at(pond.x+pond.y+6.0,pond.z),pond_base[ponds.find(pond)])-0.75
			for corner in [Vector2.ZERO,Vector2(cos(v),sin(v))*(pond.y+3.0),Vector2(cos(u),sin(u))*(pond.y+3.0)]: wet(st,Vector3(pond.x+corner.x,level,pond.z+corner.y))
	st.generate_normals()
	var water := MeshInstance3D.new()
	water.name = "SiteWater"
	water.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = ShaderLibrary.fetch("water")
	water.material_override = mat
	game.add_child(water)

func leaf_texture() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 820
	var image := Image.create(64,64,false,Image.FORMAT_RGBA8)
	image.fill(Color(0.2,0.3,0.1,0))
	for leaf in range(46):
		var centre := Vector2(rng.randf_range(6,58),rng.randf_range(6,58))
		var turn := rng.randf_range(0,PI)
		var shade := Color(rng.randf_range(0.16,0.27),rng.randf_range(0.30,0.42),rng.randf_range(0.08,0.14),1)
		for y in range(-5,6):
			for x in range(-5,6):
				var local := Vector2(x,y).rotated(turn)
				if local.x*local.x/22.0+local.y*local.y/7.0<1.0 and centre.x+x>=0 and centre.x+x<64 and centre.y+y>=0 and centre.y+y<64: image.set_pixel(int(centre.x)+x,int(centre.y)+y,shade)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

# Lapu koka vainags: lapu plāksnītes elipsoīdā (vasarā bērzi un alkšņi ir zaļi).
func leafy_crown() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1949
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Vainags no vairākiem lapu puduriem, lai siluets nebūtu apaļa bumba.
	var blobs := [[Vector3(0,5.2,0),2.3],[Vector3(1.3,4.3,0.5),1.6],[Vector3(-1.2,4.6,-0.7),1.7],[Vector3(0.3,6.6,-0.3),1.5],[Vector3(-0.5,3.6,1.1),1.3]]
	for blob in blobs:
		for card in range(26):
			var direction := Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(-1,1)).normalized()
			var centre: Vector3 = blob[0]+direction*float(blob[1])*rng.randf_range(0.45,1.0)
			var across := direction.cross(Vector3.UP).normalized()*0.8
			var up := across.cross(direction).normalized()*0.8+Vector3(0,0.2,0)
			var corners := [[-1,-1],[1,-1],[1,1],[-1,-1],[1,1],[-1,1]]
			for corner in corners:
				st.set_normal((direction+Vector3.UP*0.6).normalized())
				st.set_uv(Vector2(0.5+0.5*corner[0],0.5+0.5*corner[1]))
				st.add_vertex(centre+across*corner[0]+up*corner[1])
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = leaf_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.4
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	st.set_material(mat)
	return st.commit()

# Vai šajā vietā aug koks: mežā, gar upi, birzī ap pagrabu un pa retam ap mājām.
func wooded(p: Vector3, rng: RandomNumberGenerator) -> int:
	if road_edge(p.x,p.z)<2.2 or house_distance(p)<9.0 or p.distance_to(game.FARM)<19.0 or pond_depth(p.x,p.z)>0.2 or plot_at(p.x,p.z)!=0: return 0
	var river := river_distance(p.x,p.z)
	if river<4.5: return 0
	if p.distance_to(grove)<34.0 and p.distance_to(grove)>8.0: return 2 if rng.randf()<0.5 else 1
	if in_forest(p): return 1
	if field_kind(p.x,p.z)!=0: return 0 # labībā, rugainē un uzartā laukā koku nav — lauku apstrādā
	if river<16.0 and rng.randf()<0.5: return 2
	# Sētas stāv koku pudurī (egles, bērzi, liepas), gar grāvjiem un lauku robežām aug koku rindas, laukos — puduri:
	# Street View panorāmās Kliģenē skats visur noslēdzas pēc 200–400 m, klaja apvāršņa nav.
	var home := house_distance(p)
	if home<34.0 and home>11.0 and rng.randf()<0.2: return 1 if rng.randf()<0.4 else 2
	if sample(ditch_field,p.x,p.z)<5.0 and rng.randf()<0.5: return 2
	if field_edge(p.x,p.z)<4.0 and rng.randf()<0.42: return 2 if rng.randf()<0.75 else 1
	var edge := road_edge(p.x,p.z)
	if edge>3.0 and edge<7.0 and rng.randf()<0.035: return 2
	if sin(p.x*0.021+2.0)*cos(p.z*0.017)>0.74 and rng.randf()<0.6: return 2
	return 0

func build_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19490820
	var spruces: Array[Transform3D] = []
	var pines: Array[Transform3D] = []
	var leafy: Array[Transform3D] = []
	var broadleaf: Array[Transform3D] = []
	var trunks: Array[Transform3D] = []
	var stems: Array[Transform3D] = [] # priežu stumbri: tuvumā tos rāda pats priedes modelis
	var alders: Array[Transform3D] = []
	var birches: Array = [] # [modeļa numurs, Transform3D]
	var pale: Array[Transform3D] = []
	var occupied := {}
	for i in range(TREE_TRIES):
		var p := Vector3(rng.randf_range(min_x,min_x+size_x),0,rng.randf_range(min_z,min_z+size_z))
		var kind := wooded(p,rng)
		if kind==0: continue
		if young_stand(p.x,p.z) and rng.randf()>0.04: continue # jaunaudzē lielo koku gandrīz nav; kociņus liek build_young()
		var key := Vector2i(floori(p.x/4),floori(p.z/4))
		var crowded := false
		for dx in range(-1,2):
			for dz in range(-1,2):
				for other in occupied.get(key+Vector2i(dx,dz),[]):
					if Vector2(p.x-other.x,p.z-other.z).length()<2.7: crowded = true
		if crowded: continue
		if not occupied.has(key): occupied[key] = []
		occupied[key].append(p)
		tree_positions.append(p)
		var tall := rng.randf_range(3.1,4.3)+0.6*sin(p.x*0.016)*cos(p.z*0.018)
		if kind==2: tall *= 0.62
		elif i%19==0: tall *= 0.55
		var girth := rng.randf_range(1.05,1.65)
		tree_heights.append(7.2*tall)
		p = on_ground(p)
		var basis := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(girth,tall,girth))
		# Sugas pēc dziļuma mežā: malā vairāk lapu koku un egļu, dziļumā — priežu sils.
		var depth := depth_in_forest(p)
		var leaf_share := 0.55 if depth<EDGE_BELT else 0.18 if depth<DEEP_FOREST else 0.03
		var broad := kind==2 or rng.randf()<leaf_share
		if broad:
			leafy.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(girth*1.5,tall*0.85,girth*1.5)),p+Vector3.UP*tall*0.2))
			var grown: float = 7.2*tall*0.85/LEAFY_HEIGHT # lapu koka modelis (assets/models/trees/leafy.res) tuvumā
			var turned := Basis(Vector3.UP,rng.randf_range(0,TAU))
			if i%3==0 and 7.2*tall*0.85<ALDER_LIMIT:
				var small: float = 7.2*tall*0.85/ALDER_HEIGHT
				alders.append(Transform3D(turned.scaled(Vector3(small*0.8,small,small*0.8)),p))
			elif i%BIRCH_EVERY==1: # 0.99.15: pa kādam bērzam (katrs BIRCH_EVERY-tais lapu koks; autora izvēle)
				var which: int = birches.size()%BIRCHES.size()
				birches.append([which,Transform3D(turned.scaled(Vector3.ONE*clampf(7.2*tall*0.85,13.0,22.0)/float(BIRCHES[which][1])),p)])
			else: broadleaf.append(Transform3D(turned.scaled(Vector3(grown*girth/1.3,grown,grown*girth/1.3)),p))
			pale.append(Transform3D(basis,p+Vector3.UP*3.2*tall))
		else:
			var spruce_share := 0.4 if depth<EDGE_BELT else (0.45 if sin(p.x*0.013)*cos(p.z*0.011)>0.25 else 0.12) if depth<DEEP_FOREST else 0.04
			if rng.randf()<spruce_share:
				spruces.append(Transform3D(basis,p))
				trunks.append(Transform3D(basis,p+Vector3.UP*3.2*tall))
			else:
				pines.append(Transform3D(basis,p))
				stems.append(Transform3D(basis,p+Vector3.UP*3.2*tall))
		var body := StaticBody3D.new()
		body.position = p+Vector3.UP*3.2*tall
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.25*girth
		shape.height = 6.4*tall
		col.shape = shape
		body.add_child(col)
		game.add_child(body)
		blockers.append(p)
		cover_points.append(p)
	build_young(rng,pines,spruces,leafy,broadleaf,trunks,pale,stems)
	build_deadwood()
	pine_count = pines.size()
	spruce_count = spruces.size()
	leafy_count = leafy.size()
	tree_count = pine_count+spruce_count+leafy_count
	add_pines(pines,stems)
	add_multimeshes(game.art.tree_mesh(),spruces,260,game.art.impostor_mesh("spruce"))
	# Lapu koki: līdz LEAFY_NEAR metriem — modelis ar zariem un lapām, tālāk — vienkāršais vainags ar stumbru.
	add_multimeshes(windy(seasonal("res://assets/models/trees/leafy.res")),broadleaf,LEAFY_NEAR+8.0)
	add_multimeshes(windy(seasonal("res://assets/models/trees/leafy2.res")),alders,LEAFY_NEAR+8.0)
	for which in range(BIRCHES.size()):
		var stand: Array[Transform3D] = []
		for birch in birches:
			if birch[0]==which: stand.append(birch[1])
		add_multimeshes(windy(seasonal("res://assets/models/trees/%s.res" % BIRCHES[which][0])),stand,LEAFY_NEAR+8.0)
	birch_count = birches.size()
	add_multimeshes(windy(leafy_crown()),leafy,250,null,LEAFY_NEAR)
	for pair in [[trunks,0.0,false],[pale,LEAFY_NEAR,true]]:
		var trunk := CylinderMesh.new()
		trunk.bottom_radius = 0.25
		trunk.top_radius = 0.10
		trunk.height = 6.4
		trunk.radial_segments = 7
		var mat: StandardMaterial3D = game.art.pbr("bark_brown_01",0.7).duplicate()
		if pair[2]: mat.albedo_color = Color("cfcdbd")
		trunk.material = mat
		add_multimeshes(trunk,pair[0],290,null,pair[1])
	build_backdrop(rng)
	build_brush(rng)
	build_moss()
	build_blueberries()
	build_floor()
	build_grass(rng)
	build_houses()
	build_navigation()

# Mežs un koku josla aiz laukuma malas (bez sadursmēm): apvārsni noslēdz koki, nevis tukša mala.
func build_backdrop(rng: RandomNumberGenerator) -> void:
	var crowns: Array[Transform3D] = []
	var trunks: Array[Transform3D] = []
	for i in range(9000):
		var p := Vector3(rng.randf_range(min_x-GROUND_MARGIN,min_x+size_x+GROUND_MARGIN),0,rng.randf_range(min_z-GROUND_MARGIN,min_z+size_z+GROUND_MARGIN))
		if inside(Vector2(p.x,p.z)) or road_edge(p.x,p.z)<5.0: continue
		if not in_forest(p) and inside(Vector2(p.x,p.z),14.0): continue # aiz laukuma malas visapkārt ir koku siena
		p = on_ground(p)
		var tall := rng.randf_range(3.1,4.4)
		var basis := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(1.4,tall,1.4))
		crowns.append(Transform3D(basis,p))
		trunks.append(Transform3D(basis,p+Vector3.UP*3.2*tall))
	add_multimeshes(game.art.pine_mesh(),crowns,290,game.art.impostor_mesh("pine"))
	var trunk := CylinderMesh.new(); trunk.height = 6.4; trunk.bottom_radius = 0.25; trunk.top_radius = 0.1; trunk.radial_segments = 7
	trunk.material = game.art.pbr("bark_brown_01",0.7)
	add_multimeshes(trunk,trunks,290)

# Kritalas mežā, kā demo apvidū: guļoši stumbri, nolūzuši stumbeņi un pussagāzti koki, kas atbalstījušies pret citiem.
# Bez sadursmes ķermeņa, bet kavē kustību (landscape.gd, add_deadwood(), deadwood_slow()); savs nejaušo skaitļu avots, lai pārējā meža izvietojums nemainītos.
const DEADWOOD_TRIES := 9000
var fallen_count := 0
var leaning_count := 0
var snag_count := 0
func build_deadwood() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19490821
	var fallen: Array[Transform3D] = []
	var leaning: Array[Transform3D] = []
	var snags: Array[Transform3D] = []
	for i in range(DEADWOOD_TRIES):
		var p := Vector3(rng.randf_range(min_x,min_x+size_x),0,rng.randf_range(min_z,min_z+size_z))
		var roll := rng.randf()
		var turn := rng.randf_range(0,TAU)
		var long := rng.randf_range(5.0,12.0)
		var thick := rng.randf_range(0.22,0.5)
		var tilt := rng.randf_range(0.75,1.15) # pussagāzta koka slīpums no vertikāles, rad
		if not in_forest(p) or depth_in_forest(p)<5.0 or young_stand(p.x,p.z) or road_edge(p.x,p.z)<4.0 or river_distance(p.x,p.z)<5.0: continue
		p = on_ground(p)
		if roll<0.62: # guļ zemē
			fallen.append(Transform3D(Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,PI*0.5)*Basis.from_scale(Vector3(thick,long,thick)),p+Vector3.UP*thick*0.45))
			var along := Vector3(sin(turn),0,cos(turn))
			add_deadwood(p-along*long*0.5,p+along*long*0.5,thick*0.5)
		elif roll<0.82: # pussagāzts: resgalis pie zemes, galotne gaisā
			var basis := Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,tilt)
			leaning.append(Transform3D(basis*Basis.from_scale(Vector3(thick*0.8,long+3.0,thick*0.8)),p+basis*Vector3(0,(long+3.0)*0.5,0)-Vector3.UP*0.2))
			add_deadwood(p,p+Vector3(sin(turn),0,cos(turn))*1.2*tan(tilt),thick*0.4) # šķērslis ir tikai resgalis, kamēr stumbrs zemāks par 1,2 m
		else: # nolūzis stumbenis
			var high := rng.randf_range(1.2,5.0)
			snags.append(Transform3D(Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,rng.randf_range(-0.15,0.15))*Basis.from_scale(Vector3(thick*1.1,high,thick*1.1)),p+Vector3.UP*high*0.5))
			add_deadwood(p,p,thick*0.6)
	fallen_count = fallen.size(); leaning_count = leaning.size(); snag_count = snags.size()
	var log_mesh := CylinderMesh.new()
	log_mesh.height = 1.0; log_mesh.top_radius = 0.42; log_mesh.bottom_radius = 0.5; log_mesh.radial_segments = 8; log_mesh.rings = 1
	log_mesh.material = game.art.pbr("bark_brown_01",0.7)
	add_multimeshes(log_mesh,fallen,110)
	add_multimeshes(log_mesh,leaning,160)
	var snag := CylinderMesh.new()
	snag.height = 1.0; snag.top_radius = 0.3; snag.bottom_radius = 0.55; snag.radial_segments = 8; snag.rings = 1
	snag.material = game.art.pbr("bark_brown_01",0.7)
	add_multimeshes(snag,snags,130)

# Jaunaudzes: zemi, biezi kociņi (priedītes, eglītes, bērziņi). Tiem nav sadursmes ķermeņa — cauri var iziet,
# bet jaunaudzē stāvošu pamana no uz pusi mazāka attāluma (guard.gd, can_see_player()).
func build_young(rng: RandomNumberGenerator, pines: Array[Transform3D], spruces: Array[Transform3D], leafy: Array[Transform3D], broadleaf: Array[Transform3D], trunks: Array[Transform3D], pale: Array[Transform3D], stems: Array[Transform3D]) -> void:
	var taken := {}
	var saplings := [[] as Array[Transform3D],[] as Array[Transform3D],[] as Array[Transform3D]]
	for i in range(YOUNG_TRIES):
		var p := Vector3(rng.randf_range(min_x,min_x+size_x),0,rng.randf_range(min_z,min_z+size_z))
		if not young_stand(p.x,p.z): continue
		var key := Vector2i(floori(p.x/1.7),floori(p.z/1.7))
		if taken.has(key): continue
		taken[key] = true
		young_count += 1
		var tall := rng.randf_range(0.45,1.1) # 3,2–8 m
		var girth := rng.randf_range(0.45,0.8)
		p = on_ground(p)
		var basis := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(girth,tall,girth))
		var roll := rng.randf()
		if roll<0.3:
			# Jauns lapu koks: Shapespark komplekta mazie koki (assets/models/trees/tree-0N-4.res, ap 5,5 m), arī tālumā — tie ir viegli.
			var grown: float = 7.2*tall/5.5
			saplings[young_count%3].append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*grown),p))
		else:
			if roll<0.45:
				spruces.append(Transform3D(basis,p))
				trunks.append(Transform3D(basis,p+Vector3.UP*3.2*tall))
			else:
				pines.append(Transform3D(basis,p))
				stems.append(Transform3D(basis,p+Vector3.UP*3.2*tall))
	for index in range(3): add_multimeshes(windy(seasonal("res://assets/models/trees/tree-0%d-4.res" % (index+1))),saplings[index],220)
var young_count := 0

# Pamežs un krūmi: meža malās, jaunaudzēs, upes krastos, gar grāvjiem un lauku robežām, retāk — sila dziļumā.
func build_brush(rng: RandomNumberGenerator) -> void:
	# Krūmu modeļi: Shapespark „Low-Poly Exterior Plants” (CC0) — trīs mazie (ap 1,2 m plati) un viens liels (ap 4 m).
	var shrubs := [[] as Array[Transform3D],[] as Array[Transform3D],[] as Array[Transform3D],[] as Array[Transform3D]]
	shrub_count = 0
	for i in range(BRUSH_TRIES):
		var p := Vector3(rng.randf_range(min_x,min_x+size_x),0,rng.randf_range(min_z,min_z+size_z))
		var river := river_distance(p.x,p.z)
		var wanted := river>4.0 and river<12.0
		if in_forest(p):
			var depth := depth_in_forest(p)
			wanted = wanted or (depth<EDGE_BELT and rng.randf()<0.85) or (depth<DEEP_FOREST and sin(p.x*0.045)*cos(p.z*0.038)>0.1) or (depth>=DEEP_FOREST and sin(p.x*0.045)*cos(p.z*0.038)>0.75)
		else:
			wanted = wanted or (sample(ditch_field,p.x,p.z)<6.0 and rng.randf()<0.6) or (field_edge(p.x,p.z)<5.0 and rng.randf()<0.5)
			var home := house_distance(p)
			wanted = wanted or (home>14.0 and home<36.0 and rng.randf()<0.12)
		wanted = (wanted or (young_stand(p.x,p.z) and rng.randf()<0.35)) and plot_at(p.x,p.z)==0
		if wanted and not in_forest(p) and field_kind(p.x,p.z)!=0: wanted = false # apstrādātā laukā krūmu nav
		if not wanted or road_edge(p.x,p.z)<2.0 or house_distance(p)<10.0: continue
		p = on_ground(p)
		var big := rng.randf()<0.14
		var wide := rng.randf_range(0.6,1.0) if big else rng.randf_range(1.2,2.4)
		shrubs[3 if big else shrub_count%3].append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(wide,wide*rng.randf_range(0.9,1.3),wide)),p))
		shrub_count += 1
		if i%3==0: game.bushes.append(p)
	var bush_models := ["bush-01","bush-03","bush-04","bush-05"]
	for index in range(4): add_multimeshes(windy(seasonal("res://assets/models/trees/%s.res" % bush_models[index])),shrubs[index],120)

# Mellenāji mežā (0.99.17): rufusrockwell „Blueberry” (Sketchfab, CC BY 4.0) — modelis ir 1,2 m augsts dārza mellenes krūms,
# samazināts līdz meža mellenes augstumam 20–35 cm. Puduri pa 6–14 cerām; tikai tuvumā (BLUEBERRY_FAR), jo to ir daudz.
# Puduru skaits, lielums un attālums ir autora izvēle.
const BLUEBERRY_PATCHES := 700
const BLUEBERRY_FAR := 40.0
var blueberry_count := 0
func build_blueberries() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19490712
	var sprigs: Array[Transform3D] = []
	var tries := 0
	var patches := 0
	while patches<BLUEBERRY_PATCHES and tries<BLUEBERRY_PATCHES*12:
		tries += 1
		var centre := Vector3(rng.randf_range(min_x,min_x+size_x),0,rng.randf_range(min_z,min_z+size_z))
		if not in_forest(centre) or depth_in_forest(centre)<6.0 or road_edge(centre.x,centre.z)<3.0 or river_distance(centre.x,centre.z)<10.0: continue
		patches += 1
		for index in range(rng.randi_range(6,14)):
			var turn := rng.randf()*TAU
			var p: Vector3 = on_ground(centre+Vector3(sin(turn),0,cos(turn))*sqrt(rng.randf())*1.8,0.0)
			var grown := rng.randf_range(0.17,0.29)
			sprigs.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(grown,grown*rng.randf_range(0.85,1.15),grown)),p))
	blueberry_count = sprigs.size()
	add_multimeshes(windy(seasonal("res://assets/models/trees/blueberry.res")),sprigs,BLUEBERRY_FAR)

# Sūnu ciņi mežā: zemi klāj sūnu tekstūra (terrain_site.gdshader), ciņi (landscape.gd, add_moss()) tai dod reljefu.
func build_moss() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19490821
	var clumps: Array[Transform3D] = []
	for i in range(MOSS_TRIES):
		var p := Vector3(rng.randf_range(min_x,min_x+size_x),0,rng.randf_range(min_z,min_z+size_z))
		if not in_forest(p) or young_stand(p.x,p.z) or road_edge(p.x,p.z)<2.5: continue
		if rng.randf()>smoothstep(MOSS_FROM,MOSS_FULL,depth_in_forest(p)): continue
		p = on_ground(p)
		var wide := rng.randf_range(0.7,2.0)
		clumps.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(wide,rng.randf_range(0.8,1.6),wide)),p+Vector3.DOWN*0.04))
	add_moss(clumps)

func build_grass(rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(5):
		var turn := k*2.4
		var x := sin(turn)*0.16
		var z := cos(turn)*0.16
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
	mat.set_shader_parameter("base_color",Vector3(0.13,0.24,0.07))
	mat.set_shader_parameter("tip_color",Vector3(0.42,0.48,0.19))
	grass_material = mat
	st.set_material(mat)
	var transforms: Array[Transform3D] = []
	var grain: Array[Transform3D] = []
	# Blīvāka zāle tur, kur notiek darbība: ciems, pieejas ceļš, posteņi.
	var dense: Array = [[game.FARM,150.0,70000],[from_map(390,150),170.0,45000],[from_map(600,270),120.0,26000],[from_map(-281,325),110.0,26000],[from_map(109,-415),110.0,22000],[from_map(700,-60),120.0,22000]]
	for area in dense:
		for i in range(int(area[2])):
			var p: Vector3 = area[0]+Vector3(rng.randf_range(-1,1),0,rng.randf_range(-1,1))*float(area[1])
			var h := grass_height(p)
			if field_kind(p.x,p.z)==1: grain.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(1.3,rng.randf_range(1.0,1.25),1.3)),on_ground(p,0.01)))
			if h<0.2: continue
			transforms.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(1.8 if h>1.2 else 1.0,h,1.8 if h>1.2 else 1.0)),on_ground(p,0.01)))
	for i in range(170000):
		var p := Vector3(rng.randf_range(min_x-15,min_x+size_x+15),0,rng.randf_range(min_z-15,min_z+size_z+15))
		var h := grass_height(p)
		if field_kind(p.x,p.z)==1: grain.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(1.3,rng.randf_range(1.0,1.25),1.3)),on_ground(p,0.01)))
		if h<0.2: continue
		transforms.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(1.8 if h>1.2 else 1.0,h,1.8 if h>1.2 else 1.0)),on_ground(p,0.01)))
	# Nepļautās pļavas: papildu kušķi, lai 1,5 m zāle būtu blīva.
	for i in range(900000):
		var p := Vector3(rng.randf_range(min_x,min_x+size_x),0,rng.randf_range(min_z,min_z+size_z))
		var roll := grid_roll(p.x,p.z) # lētā pārbaude vispirms
		if roll<58 or roll>=78 or not tall_meadow(p.x,p.z): continue
		tall_count += 1
		transforms.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(2.2,grass_height(p),2.2)),on_ground(p,0.01)))
	grass_count = transforms.size()
	var grass_mesh := st.commit()
	game.art.cache["meadow_mesh"] = grass_mesh
	add_multimeshes(grass_mesh,transforms,60)
	# Labība: tās pašas stiebru kopas, dzeltenbrūnas un ap 1,1–1,3 m augstas.
	var ripe: ArrayMesh = grass_mesh.duplicate()
	var straw := ShaderMaterial.new()
	straw.shader = ShaderLibrary.fetch("grass")
	straw.set_shader_parameter("base_color",Vector3(0.50,0.40,0.16))
	straw.set_shader_parameter("tip_color",Vector3(0.80,0.66,0.30))
	ripe.surface_set_material(0,straw)
	grain_count = grain.size()
	add_multimeshes(ripe,grain,90)
	build_fields(rng)

# Rugaines statiņi, govis ganībās un suņi viensētās.
func build_fields(rng: RandomNumberGenerator) -> void:
	var stook := CylinderMesh.new()
	stook.top_radius = 0.06; stook.bottom_radius = 0.55; stook.height = 1.25; stook.radial_segments = 7; stook.rings = 1
	var straw := StandardMaterial3D.new()
	straw.albedo_color = Color("b59a55"); straw.roughness = 1.0
	stook.material = straw
	var stooks: Array[Transform3D] = []
	var x := min_x+8.0 if summer() else INF # ziemā laukā statiņu nav
	while x<min_x+size_x:
		var z := min_z+8.0
		while z<min_z+size_z:
			var p := Vector3(x+rng.randf_range(-2,2),0,z+rng.randf_range(-2,2))
			if field_kind(p.x,p.z)==2 and field_kind(p.x+6,p.z)==2 and field_kind(p.x,p.z+6)==2:
				stooks.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)),on_ground(p,0.62)))
				blockers.append(p)
			z += 16.0
		x += 13.0
	stook_count = stooks.size()
	add_multimeshes(stook,stooks,400)
	# Lopi nestaigā paši par sevi. Govis: ganībās pie tuvākajām mājām pa trim līdz piecām iežogotā aplokā; pie kūts — pa vienai
	# piesietai pie mieta (Latvijas brūnā; modelis — cow.scn). Pie katras otrās kūts aploks ar aitām, pie pārējām — cūku aploks.
	var barns := 0
	for house in (houses if summer() else []): # ziemā lopi ir kūtīs
		var turned := Basis(Vector3.UP,float(house.turn))
		if house.get("kind","")=="kuts":
			var spot: Vector3 = house.centre+turned*Vector3(rng.randf_range(-4,4),0,house.size.y*0.5+rng.randf_range(6,9))
			var cow: Node = add_animal("cow",spot,rng)
			cow.tether(on_ground(cow.position+cow.basis*Vector3(0,0,-3.6)))
			var sheep := barns%2==0
			var pen := Vector3.INF # aploka vieta: aiz kūts vai kādā no galiem — kur nav ēkas, dobju, lauka vai ceļa
			for offer in [Vector3(0,0,-house.size.y*0.5-5.5),Vector3(house.size.x*0.5+6.5,0,0),Vector3(-house.size.x*0.5-6.5,0,0),Vector3(0,0,-house.size.y*0.5-9.0),Vector3(house.size.x*0.5+10.0,0,-4.0),Vector3(-house.size.x*0.5-10.0,0,-4.0),Vector3(house.size.x*0.5+8.0,0,8.0),Vector3(-house.size.x*0.5-8.0,0,8.0)]:
				var at: Vector3 = house.centre+turned*offer
				if pen==Vector3.INF and pen_free(at,5.6 if sheep else 4.2): pen = at
			if pen!=Vector3.INF:
				paddock(pen,5.0 if sheep else 3.5,4.0 if sheep else 3.0,float(house.turn),0.9 if sheep else 1.1)
				for index in range(rng.randi_range(3,5) if sheep else rng.randi_range(2,3)):
					add_animal("sheep" if sheep else "pig",pen+turned*Vector3(rng.randf_range(-3.5,3.5) if sheep else rng.randf_range(-2.2,2.2),0,rng.randf_range(-2.6,2.6) if sheep else rng.randf_range(-1.8,1.8)),rng)
			barns += 1
		if cows.size()>=22: break
		var away: Vector3 = (house.centre-game.FARM).normalized()
		var meadow: Vector3 = house.centre+away*rng.randf_range(45,70)+Vector3(rng.randf_range(-20,20),0,rng.randf_range(-20,20))
		if not inside(Vector2(meadow.x,meadow.z),30.0) or field_kind(meadow.x,meadow.z)!=0 or in_forest(meadow) or river_distance(meadow.x,meadow.z)<25.0 or road_edge(meadow.x,meadow.z)<18.0 or house_distance(meadow)<24.0: continue
		if not pen_free(meadow,15.0): continue
		paddock(meadow,14.0,14.0,0.0,1.1)
		for index in range(rng.randi_range(3,5)):
			var spot := meadow+Vector3(rng.randf_range(-11,11),0,rng.randf_range(-11,11))
			if in_forest(spot): continue
			add_animal("cow",spot,rng)
	var horses := 0
	# Suņi: katrā otrajā sētā pie būdas; rej, kad kāds pienāk tuvāk par 55 m (scenario.gd, farm_dogs()). Gaiļi — dzīvojamo māju pagalmos.
	for index in range(houses.size()):
		var house: Dictionary = houses[index]
		var basis := Basis(Vector3.UP,float(house.turn))
		if index%2==0 and house.get("kind","") in ["seta","eka","muris"] and house.centre.distance_to(game.FARM)>60.0: kennels.append(house.centre+basis*Vector3(house.size.x*0.5+3.0,0,house.size.y*0.5+2.0))
		if not summer(): continue # ziemā zirgi, zosis un vistas ir kūtīs; traktora nav
		if house.get("kind","")=="skunis" and tractor_at==Vector3.INF and house.centre.distance_to(game.FARM)>40.0:
			# Traktors pie šķūņa (Fordson; assets/models/trees/tractor.res). Vai Kliģenē 1949. gadā tāds bija, nav zināms — spēles iecere.
			var spot: Vector3 = house.centre+basis*Vector3(house.size.x*0.5+3.2,0,house.size.y*0.5-1.0)
			if not in_building(spot,1.6) and plot_at(spot.x,spot.z)==0:
				tractor_at = on_ground(spot)
				var machine := MeshInstance3D.new()
				machine.mesh = load("res://assets/models/trees/tractor.res")
				machine.position = tractor_at
				machine.rotation.y = float(house.turn)+0.25
				game.add_child(machine)
				var hull: MeshInstance3D = game.box(machine,Vector3(0,0.75,0),Vector3(1.5,1.5,2.9),Color("000000")) # sadursmes ķermenis: aiz traktora var slēpties
				hull.mesh = null
				blockers.append(spot)
				cover_points.append(tractor_at)
		if house.get("kind","")=="skunis" and horses<4:
			horses += 1
			var horse: Node = add_animal("horse",house.centre+basis*Vector3(rng.randf_range(-3,3),0,house.size.y*0.5+rng.randf_range(6,10)),rng) # darba zirgs pie šķūņa, piesiets
			horse.tether(on_ground(horse.position+horse.basis*Vector3(0,0,-3.8)))
		if house.get("kind","")=="klets": # zosu bars pagalmā pie klēts
			for goose in range(rng.randi_range(3,5)): add_animal("goose",house.centre+basis*Vector3(rng.randf_range(-4,4),0,house.size.y*0.5+rng.randf_range(4,9)),rng)
		if house.get("kind","") in ["seta","muris"]:
			for hen in range(rng.randi_range(3,5)): add_animal("hen",house.centre+basis*Vector3(-house.size.x*0.5-rng.randf_range(1,6),0,house.size.y*0.5+rng.randf_range(1.5,7)),rng)
		if house.get("kind","") in ["seta","muris"]: add_animal("rooster",house.centre+basis*Vector3(-house.size.x*0.5-2.5,0,house.size.y*0.5+3.5),rng)
	for kennel in kennels:
		var at: Vector3 = on_ground(kennel)
		game.box(game,at+Vector3(0,0.35,0),Vector3(0.8,0.7,1.0),Color("5d4b36"))
		game.box(game,at+Vector3(0,0.78,0),Vector3(0.95,0.12,1.15),Color("463c30"),false)
		var dog: Node = add_animal("dog",kennel+Vector3(1.2,0,0.6),rng)
		dog.den = at
		dog.mood = dog.MOODS[(dogs.size()-1)%dog.MOODS.size()] # pēc kārtas: slēpjas būdā, skraida apkārt, uzbrūk
		if dog.mood=="kennel": dog.tether(at,false) # būdas suns ir ķēdē; pārējie divi — vaļā

# Vai ap vietu at (pusizmērs reach) var likt aploku: nav ēkas, dobju, labības lauka, ceļa, upes un meža.
func pen_free(at: Vector3, reach: float) -> bool:
	for corner in [Vector3.ZERO,Vector3(reach,0,reach),Vector3(-reach,0,reach),Vector3(reach,0,-reach),Vector3(-reach,0,-reach)]:
		var p: Vector3 = at+corner
		if in_building(p,1.0) or plot_at(p.x,p.z)!=0 or field_kind(p.x,p.z)!=0 or road_edge(p.x,p.z)<3.0 or river_distance(p.x,p.z)<4.0 or in_forest(p) or not inside(Vector2(p.x,p.z),5.0): return false
	return true

# Aploks: stabu un kāršu žogs ap taisnstūri (pusizmēri half_x × half_z metros, pagrieziens turn). Kārtis ir šķērslis
# gan spēlētājam, gan ceļu meklēšanai; spēlētājs žogu var pārlēkt (landscape.gd, fence_ahead()).
var paddock_count := 0
var tractor_at := Vector3.INF
func paddock(centre: Vector3, half_x: float, half_z: float, turn: float, tall: float) -> void:
	paddock_count += 1
	var basis := Basis(Vector3.UP,turn)
	var corners := [Vector3(-half_x,0,-half_z),Vector3(half_x,0,-half_z),Vector3(half_x,0,half_z),Vector3(-half_x,0,half_z)]
	for side in range(4):
		var a: Vector3 = centre+basis*corners[side]
		var b: Vector3 = centre+basis*corners[(side+1)%4]
		var count := maxi(1,int(round(a.distance_to(b)/2.6)))
		for index in range(count):
			var from: Vector3 = on_ground(a.lerp(b,float(index)/count))
			var to: Vector3 = on_ground(a.lerp(b,float(index+1)/count))
			game.box(game,from+Vector3(0,tall*0.5,0),Vector3(0.11,tall+0.1,0.11),Color("6b5a44"),false)
			var along := to-from
			for rail in [0.4,0.8] if tall<1.0 else [0.35,0.7,1.05]:
				var bar: MeshInstance3D = game.box(game,(from+to)*0.5+Vector3(0,rail,0),Vector3(0.05,0.07,along.length()),Color("6b5a44"),rail>0.5)
				bar.look_at_from_position(bar.position,bar.position+along,Vector3.UP)
			fences.append([Vector2(from.x,from.z),Vector2(to.x,to.z),(0.8 if tall<1.0 else 1.05)+0.035])
			blockers.append((from+to)*0.5)
			blockers.append(from)

# Noliek dzīvnieku (animal.gd) un atzīmē vietu kā šķērsli ceļu meklēšanai.
func add_animal(kind: String, spot: Vector3, rng: RandomNumberGenerator) -> Node:
	# Vieta nedrīkst būt ēkā: ja trāpīts sienā vai iekšpusē, meklē brīvu vietu dažus metrus tālāk.
	for attempt in range(8):
		if not in_building(spot,1.2): break
		spot += Vector3(rng.randf_range(-4,4),0,rng.randf_range(-4,4))
	var animal := Animal.new()
	game.add_child(animal)
	animal.setup(game,kind,on_ground(spot),rng.randf_range(0,TAU),19490820+animals.size())
	animals.append(animal)
	if kind=="cow": cows.append(animal)
	if kind=="dog": dogs.append(animal)
	else: blockers.append(spot) # suns kustas, tāpēc ceļu neaizšķērso
	return animal

# Vidzemes viensētas ēkas (pēc Latvijas Etnogrāfiskā brīvdabas muzeja Vidzemes zemnieka sētas apraksta): guļbaļķu dzīvojamā
# māja uz laukakmeņu pamata ar stāvu lubiņu jumtu, skursteni un maziem logiem baltos rāmjos; saimniecības ēkas (kūts, klēts,
# šķūnis) — garākas, bez skursteņa, ar platām durvīm. Pie dzīvojamās mājas aka ar vindu, ābeles, malkas grēda un sēta.
# Kura OSM ēka 1949. gadā bija dzīvojamā un kura saimniecības, nav zināms: mazākās (garā mala zem 13 m) ir dzīvojamās. Nav ieejamas.
const MeshMerge := preload("res://scripts/mesh_merge.gd")
func build_house(house: Dictionary) -> void:
	var holder := Node3D.new()
	holder.name = "House"
	game.add_child(holder)
	var centre: Vector3 = on_ground(house.centre)
	centre.y = minf(minf(height_at(centre.x-3,centre.z),height_at(centre.x+3,centre.z)),centre.y)-0.15
	holder.position = centre
	holder.rotation.y = float(house.turn)
	var length: float = house.size.x
	var depth: float = house.size.y
	var kind: String = house.get("kind","")
	var stone := kind=="muris" or kind=="dzirnavas" # laukakmeņu mūris — tādas vecās ēkas Kliģenē redzamas vēl šodien
	var dwelling := kind in ["seta","eka","muris","muiza","muizas_eka"] if kind!="" else length<13.0
	var storeys: int = int(house.get("storeys",2 if kind=="muiza" else 1)) # 0.99.20: muižas ēka divos stāvos
	var wall := 2.6*storeys+0.3*(storeys-1) if dwelling else 2.2 if kind=="klets" else 3.4 if kind=="skunis" else 3.0
	var thatch: bool = kind in ["klets","kuts"] or (kind=="seta" and house_count%2==0) # salmu jumts; pārējiem — lubiņu
	game.box(holder,Vector3(0,0.2,0),Vector3(length+0.2,0.5,depth+0.2),Color("77736b")) # laukakmeņu pamats
	var walls: MeshInstance3D = game.box(holder,Vector3(0,0.45+wall*0.5,0),Vector3(length,wall,depth),Color("8a8478") if stone else Color("6b573f"))
	var brick := dwelling and not stone and house_count%5==2 # katra piektā dzīvojamā māja — sarkanu ķieģeļu
	var render: Variant = wall_finish(house) # apmesta siena (Kabile: site_kabile.gd) vai null
	if render is Color:
		var coat := StandardMaterial3D.new()
		coat.albedo_color = render; coat.roughness = 0.95
		walls.material_override = coat
		house["wall"] = "apmetums"
	elif stone or brick:
		var masonry := ShaderMaterial.new()
		masonry.shader = ShaderLibrary.fetch("masonry")
		masonry.set_shader_parameter("kind",1 if brick else 0)
		walls.material_override = masonry
		house["wall"] = "kiegeli" if brick else "laukakmeni"
		if stone:
			for end in [-1,1]:
				var corner: MeshInstance3D = game.box(holder,Vector3(end*(length*0.5-0.2),0.45+wall*0.5,0),Vector3(0.46,wall+0.02,depth+0.06),Color("7d5747"),false) # ķieģeļu stūri
				var red := ShaderMaterial.new()
				red.shader = ShaderLibrary.fetch("masonry")
				red.set_shader_parameter("kind",1)
				corner.material_override = red
	else: walls.material_override = game.art.pbr("weathered_brown_planks",0.7)
	house["holder"] = holder
	house["dwelling"] = dwelling
	house["walls"] = walls
	var roof_from := holder.get_child_count() # jumts un zelmiņi: ja māja nodeg, tie pazūd (burn_down())
	var posts_from := posts.size()
	var pitch := 0.5 if kind=="muiza" else 0.80 if dwelling else 0.66 # stāvs lubiņu vai salmu jumts; muižai lēzenāks
	if depth>10.0: pitch = minf(pitch,atan(5.0/(depth*0.5))) # plata ēka (Kabile, OSM kontūras): kore ne augstāk par 5 m
	var slope := depth*0.5/cos(pitch)+0.45
	var hip: bool = house.get("roof_shape","")=="hip" # 0.99.22: četrslīpju jumts (Kabile, pēc ielu attēliem)
	var roof_tint: Variant = house.get("roof_color",null)
	if hip:
		pitch = 0.62 if kind!="muiza" else 0.75
		hip_roof(holder,length,depth,0.45+wall,pitch,roof_tint if roof_tint is Color else Color("5a5550"))
	for side in ([] if hip else [-1,1]):
		var roof: MeshInstance3D = game.box(holder,Vector3(0,0.45+wall+sin(pitch)*slope*0.5-0.12,side*(depth*0.25+0.12)),Vector3(length+1.0,0.3 if thatch else 0.14,slope),Color("93875f") if thatch else Color("5c564c") if dwelling else Color("7b6c4a"),false)
		roof.rotation.x = side*pitch
		if not thatch: roof.material_override = game.art.pbr("weathered_brown_planks",0.45 if dwelling else 0.6)
		if roof_tint is Color: # dakstiņi vai skārds (krāsa no ielu attēla)
			var tile := StandardMaterial3D.new()
			tile.albedo_color = roof_tint; tile.roughness = 0.8
			roof.material_override = tile
	var ridge := 0.45+wall+tan(pitch)*depth*0.5
	for index in range(int(house.get("dormers",0))): # jumta logi priekšējā slīpnē
		var count: int = int(house.dormers)
		var x: float = -length*0.5+length*(index+1.0)/(count+1.0)
		var base_y: float = 0.45+wall+tan(pitch)*0.9
		var face: MeshInstance3D = game.box(holder,Vector3(x,base_y+0.55,depth*0.5-0.9),Vector3(1.6,1.1,0.12),Color("d8d4c6"),false)
		if house.get("render",null) is Color: face.material_override = game.material(house.render)
		game.box(holder,Vector3(x,base_y+0.55,depth*0.5-0.82),Vector3(0.8,0.7,0.06),Color("1c2224"),false)
		var cap: MeshInstance3D = game.box(holder,Vector3(x,base_y+1.18,depth*0.5-1.6),Vector3(1.8,0.1,1.6),roof_tint if roof_tint is Color else Color("5a5550"),false)
		cap.rotation.x = 0.12
	# Zelmiņi: pilns trijstūris līdz korei ar bēniņu loga atveri (šāvējs ir iekšpusē un skatās pa logu).
	var attic_floor := 0.45+wall+0.2
	for end in ([] if hip else [-1,1]): gable(holder,end*(length*0.5-0.05),0.45+wall,ridge,depth,attic_floor)
	house["roof"] = holder.get_children().slice(roof_from)
	if dwelling:
		game.box(holder,Vector3(length*0.15,ridge+0.35,0),Vector3(0.7,1.3,0.7),Color("8a5a48"),false) # ķieģeļu skurstenis
		game.box(holder,Vector3(0,0.45+1.0,depth*0.5+0.03),Vector3(0.95,2.0,0.08),Color("3a2f22"),false)
		game.box(holder,Vector3(0,0.3,depth*0.5+0.7),Vector3(1.6,0.3,1.2),Color("77736b")) # akmens slieksnis
		var panes: Array = [-length*0.3,length*0.3]
		if length>14.0: # gara ēka: logi ik pa ~3,2 m
			panes = []
			var count := int((length-3.0)/3.2)
			for index in range(count): panes.append(-(count-1)*1.6+index*3.2)
		for storey in range(storeys):
			for x in panes:
				if absf(x)<0.8 and storey==0: continue # durvju vieta
				for side in [-1,1]:
					var y: float = 0.45+1.45+storey*2.9
					game.box(holder,Vector3(x,y,side*(depth*0.5+0.03)),Vector3(0.9,1.0 if storey==0 else 1.2,0.07),Color("d9d6c8"),false) # balts rāmis
					game.box(holder,Vector3(x,y,side*(depth*0.5+0.05)),Vector3(0.74,0.84 if storey==0 else 1.04,0.07),Color("1c2224"),false)
					game.box(holder,Vector3(x,y,side*(depth*0.5+0.07)),Vector3(0.05,0.84 if storey==0 else 1.04,0.07),Color("d9d6c8"),false)
		build_yard(house,centre)
	elif kind=="klets": # klēts: lievenis ar stabiem zem jumta pārkares, zemas durvis
		game.box(holder,Vector3(0,0.35,depth*0.5+0.7),Vector3(length,0.2,1.4),Color("5b4a36"))
		for x in [-length*0.42,-length*0.14,length*0.14,length*0.42]: game.box(holder,Vector3(x,0.45+wall*0.5,depth*0.5+1.3),Vector3(0.16,wall,0.16),Color("4a3b2a"),false)
		game.box(holder,Vector3(0,0.45+wall+0.05,depth*0.5+0.7),Vector3(length+0.6,0.12,1.5),Color("93875f"),false)
		game.box(holder,Vector3(0,0.45+0.85,depth*0.5+0.03),Vector3(0.9,1.7,0.08),Color("332a1f"),false)
	else:
		for x in ([0.0] if kind=="skunis" else [-length*0.22,length*0.22]): game.box(holder,Vector3(x,0.45+1.3,depth*0.5+0.03),Vector3(3.0 if kind=="skunis" else 2.2,2.6 if kind=="skunis" else 2.3,0.08),Color("463829"),false) # platas durvis
		if kind=="kuts":
			for x in [-length*0.4,0.0,length*0.4]: game.box(holder,Vector3(x,0.45+1.9,-depth*0.5-0.03),Vector3(0.6,0.4,0.07),Color("1c2224"),false) # mazi kūts lodziņi
	# Šaušanas vietas: bēniņu atvere katrā zelminī un (dzīvojamām mājām) pagraba logs pamatā zem priekšējās sienas.
	for end in [-1.0,1.0]:
		if not hip: add_post("attic",holder,Vector3(end*(length*0.5+1.4),0,0),Vector3(end*(length*0.5-0.45),attic_floor,0),Vector3(end,0,0))
	if dwelling:
		game.box(holder,Vector3(-length*0.3,0.26,depth*0.5+0.1),Vector3(0.7,0.26,0.08),Color("0d0c0b"),false)
		add_post("cellar",holder,Vector3(-length*0.3,0,depth*0.5+1.6),Vector3(-length*0.3,0.0,depth*0.5+0.45),Vector3(0,0,1))
	for index in range(posts_from,posts.size()): posts[index]["house"] = holder
	house_count += 1
	# 0.99.36: mājas kastes ar vienādu izskatu — vienā tīklā (mesh_merge.gd; izskats tas pats, zīmēšanas izsaukumu daudzkārt
	# mazāk). Atsevišķi paliek sienas (nodegot maina krāsu) un jumts (nodegot pazūd — apvienots atsevišķi).
	var roof_parts: Array = house.roof
	var roof_boxes: Array = MeshMerge.boxes(holder,[]).filter(func(part): return part in roof_parts)
	var kept_roof: Array = roof_parts.filter(func(part): return not (part in roof_boxes))
	house["roof"] = kept_roof+MeshMerge.join(holder,roof_boxes,"Jumts")
	MeshMerge.join(holder,MeshMerge.boxes(holder,[walls]+house.roof),"Māja")

# Māja, kurā trāpīts „iekšā”: punkts ir virs sienu kastes (bēniņos — pudele ielidojusi pa zelmiņa logu vai caur jumtu)
# vai ne tālāk par WINDOW_REACH no dzīvojamās mājas loga vai durvju vidus. Tukša vārdnīca, ja tādas nav.
const WINDOW_REACH := 0.75
func house_at(point: Vector3) -> Dictionary:
	for house in houses:
		if not house.has("holder") or not is_instance_valid(house.holder): continue
		var local: Vector3 = house.holder.global_transform.affine_inverse()*point
		var half := Vector2(house.size.x*0.5,house.size.y*0.5)
		if absf(local.x)<half.x-0.15 and absf(local.z)<half.y-0.15 and local.y>0.4: return house
		if not house.dwelling: continue
		for side in [-1.0,1.0]:
			for x in [-house.size.x*0.3,house.size.x*0.3]:
				if local.distance_to(Vector3(x,1.9,side*half.y))<WINDOW_REACH: return house
		if local.distance_to(Vector3(0,1.45,half.y))<WINDOW_REACH+0.3: return house # durvis
	return {}

# Vai punkts ir mājā vai līdz margin metriem no tās sienām (uguns karstums).
func near_house(house: Dictionary, point: Vector3, margin: float) -> bool:
	var local: Vector3 = house.holder.global_transform.affine_inverse()*point
	return absf(local.x)<house.size.x*0.5+margin and absf(local.z)<house.size.y*0.5+margin

# Māja nodegusi: jumts un zelmiņi iebrukuši, sienas apdegušas, šaušanas vietas tajā vairs nav.
# Jumta daļas netiek iznīcinātas, tikai paslēptas un izņemtas no fizikas, lai māju var atjaunot (rebuild_house()), kad misiju
# sāk no jauna vai ielādē saglabājumu, kurā tā vēl stāv.
func burn_down(house: Dictionary) -> void:
	if house.get("burnt",false): return
	house["burnt"] = true
	house["burning"] = false
	for part in house.get("roof",[]):
		if not is_instance_valid(part): continue
		part.hide()
		part.process_mode = Node.PROCESS_MODE_DISABLED # sadursmes ķermeņi pazūd no fizikas
	if is_instance_valid(house.get("walls")):
		if house.has("wall"): # mūris paliek stāvam, nokvēpis
			var soot := StandardMaterial3D.new()
			soot.albedo_color = Color(0.03,0.03,0.03,0.55)
			soot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			house.walls.material_overlay = soot
		else:
			house["wall_look"] = house.walls.material_override
			house.walls.material_override = game.material(Color("15120f"))
	var lost: Array = []
	for spot in posts.duplicate():
		if spot.get("house")==house.holder:
			posts.erase(spot)
			lost.append(spot)
	house["lost_posts"] = lost
	house_burnt += 1
var house_burnt := 0

func rebuild_house(house: Dictionary) -> void:
	house["burning"] = false
	if not house.get("burnt",false): return
	house["burnt"] = false
	for part in house.get("roof",[]):
		if not is_instance_valid(part): continue
		part.show()
		part.process_mode = Node.PROCESS_MODE_INHERIT
	if is_instance_valid(house.get("walls")):
		house.walls.material_overlay = null
		if house.has("wall_look"): house.walls.material_override = house.wall_look
	for spot in house.get("lost_posts",[]): posts.append(spot)
	house["lost_posts"] = []
	house_burnt -= 1

# Zelminis: dēļu trijstūris no sienas augšas līdz korei ar atveri bēniņu logam (ATTIC_WINDOW plats un augsts, apakša
# ATTIC_SILL virs bēniņu grīdas). Bez sadursmes — lodes iet cauri kā līdz šim.
const ATTIC_WINDOW := Vector2(0.9,1.1)
const ATTIC_SILL := 0.6
func gable(holder: Node3D, x: float, base: float, ridge: float, depth: float, floor_y: float) -> void:
	var triangle := PackedVector2Array([Vector2(-depth*0.5,base),Vector2(depth*0.5,base),Vector2(0,ridge)])
	var low := floor_y+ATTIC_SILL
	var high := minf(low+ATTIC_WINDOW.y,ridge-0.3)
	var half := ATTIC_WINDOW.x*0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in [[-depth,base-1.0,depth,low],[-depth,high,depth,ridge+1.0],[-depth,low,-half,high],[half,low,depth,high]]:
		var cut := PackedVector2Array([Vector2(part[0],part[1]),Vector2(part[2],part[1]),Vector2(part[2],part[3]),Vector2(part[0],part[3])])
		for piece in Geometry2D.intersect_polygons(triangle,cut):
			var order := Geometry2D.triangulate_polygon(piece)
			for index in order:
				st.set_normal(Vector3(signf(x),0,0))
				st.set_uv(Vector2(piece[index].x,piece[index].y)*0.7)
				st.add_vertex(Vector3(0,piece[index].y,piece[index].x))
	st.generate_tangents()
	var wall := MeshInstance3D.new()
	wall.mesh = st.commit()
	var boards: StandardMaterial3D = game.art.pbr("weathered_brown_planks",0.6).duplicate()
	boards.cull_mode = BaseMaterial3D.CULL_DISABLED
	wall.material_override = boards
	wall.position.x = x
	holder.add_child(wall)
	for side in [-1.0,1.0]: game.box(holder,Vector3(x,(low+high)*0.5,side*(half+0.03)),Vector3(0.08,high-low+0.1,0.06),Color("d9d6c8"),false) # loga apmales
	game.box(holder,Vector3(x,low-0.03,0),Vector3(0.1,0.06,ATTIC_WINDOW.x+0.12),Color("d9d6c8"),false)

# Reģistrē šaušanas vietu ēkā. entry un at — ēkas vietējās koordinātās; out — atveres virziens uz āru.
func add_post(kind: String, holder: Node3D, entry: Vector3, at: Vector3, out: Vector3) -> void:
	var world_out: Vector3 = holder.basis*out
	var place: Vector3 = holder.transform*at
	if kind=="cellar": place = on_ground(place,0.0) # pagraba logs ir pie zemes: šāvējs guļ pie pamata
	posts.append({"kind":kind,"entry":on_ground(holder.transform*entry,0.0),"at":place,"yaw":atan2(-world_out.x,-world_out.z)})

# Tuvākā šaušanas vieta, kuras ieeja ir sasniedzama no vietas p (tukša vārdnīca, ja tādas nav).
const POST_REACH := 2.2
func post_near(p: Vector3) -> Dictionary:
	var best := {}
	var best_distance := POST_REACH
	for spot in posts:
		var distance := Vector2(p.x-spot.entry.x,p.z-spot.entry.z).length()
		if distance<best_distance:
			best = spot; best_distance = distance
	return best

# Pagalms pie dzīvojamās mājas: aka ar vindu, malkas grēda, žoga posms, ābeles.
func hive_spot_free(spot: Vector3) -> bool:
	if plot_at(spot.x,spot.z)!=0 or road_edge(spot.x,spot.z)<3.0 or house_distance(spot)<2.5: return false
	for tree in orchard:
		if Vector2(tree.at.x-spot.x,tree.at.z-spot.z).length()<1.8: return false
	return true

func build_yard(house: Dictionary, centre: Vector3) -> void:
	var basis := Basis(Vector3.UP,float(house.turn))
	var front: Vector3 = basis*Vector3(0,0,house.size.y*0.5)
	var well: Vector3 = on_ground(house.centre+basis*Vector3(house.size.x*0.5+4.0,0,house.size.y*0.5+5.0))
	game.cylinder(game,well+Vector3(0,0.45,0),0.6,0.6,0.9,Color("6b6a66"))
	game.box(game,well+Vector3(1.4,1.6,0),Vector3(0.16,3.2,0.16),Color("5d4b36")) # stabs
	var sweep: MeshInstance3D = game.box(game,well+Vector3(0.5,3.2,0),Vector3(5.2,0.12,0.12),Color("5d4b36"),false) # vinda
	sweep.rotation.z = 0.32
	game.box(game,well+Vector3(-1.0,1.9,0),Vector3(0.04,2.2,0.04),Color("3d3327"),false) # kārts ar spaini
	blockers.append(well)
	var pile: Vector3 = on_ground(house.centre+basis*Vector3(-house.size.x*0.5-1.2,0,0))
	var logs: MeshInstance3D = game.box(game,pile+Vector3(0,0.6,0),Vector3(0.6,1.2,3.0),Color("8a7350"))
	logs.rotation.y = float(house.turn)
	for index in range(-3,4): # stabu žogs gar pagalma priekšu
		var post: Vector3 = on_ground(house.centre+front+basis*Vector3(index*2.6,0,9.0))
		game.box(game,post+Vector3(0,0.55,0),Vector3(0.1,1.1,0.1),Color("6b5a44"),false)
		if index<3:
			for rail in [0.4,0.85]:
				var bar: MeshInstance3D = game.box(game,post+basis*Vector3(1.3,0,0)+Vector3(0,rail,0),Vector3(2.6,0.07,0.05),Color("6b5a44"),false)
				bar.rotation.y = float(house.turn)
	# Augļu dārzs aiz mājas: četras ābeles, ķirsis un divas plūmes.
	for index in range(4): orchard.append({"at":house.centre+basis*Vector3(-6.0+4.0*(index%2),0,-house.size.y*0.5-5.0-4.5*(index/2)),"kind":"apple"})
	orchard.append({"at":house.centre+basis*Vector3(-10.5,0,-house.size.y*0.5-6.0),"kind":"cherry"})
	for index in range(2): orchard.append({"at":house.centre+basis*Vector3(-9.5+7.0*index,0,-house.size.y*0.5-14.5),"kind":"plum"})
	# 0.99.16: pie katras piektās dzīvojamās mājas dārza malā divi vai trīs bišu stropi rindā, skreja uz dārza pusi.
	# Kuras mājas un cik — autora izvēle.
	yards += 1
	# Vietu meklē dārza malās, kur nav sakņu dobju, augļu koku un ēku (pirmā derīgā no rindas).
	if (yards-1)%5==0:
		var count: int = 2+(yards/5)%2
		for row in [Vector3(-7.5,0,-house.size.y*0.5-11.5),Vector3(3.0,0,-house.size.y*0.5-6.0),Vector3(-14.0,0,-house.size.y*0.5-9.0),Vector3(3.0,0,-house.size.y*0.5-14.0),Vector3(-6.0,0,-house.size.y*0.5-18.5)]:
			var spots: Array = []
			for index in range(count): spots.append(on_ground(house.centre+basis*(row+Vector3(1.7*index,0,0))))
			if spots.all(func(spot): return hive_spot_free(spot)):
				for spot in spots:
					hives.append({"at":spot,"turn":float(house.turn)})
					blockers.append(spot)
				break

# Veikals: baļķu nojume ar leti (vieta un izskats — spēles pieņēmums; ēka (-51; 7) OSM datos).
func build_shop() -> void:
	var base := on_ground(shop)
	base.y -= 0.1
	var wood := Color("6b573f")
	game.box(game,base+Vector3(0,1.3,-2.5),Vector3(6,2.6,0.3),wood)
	game.box(game,base+Vector3(-3,1.3,0),Vector3(0.3,2.6,5),wood)
	game.box(game,base+Vector3(3,1.3,0),Vector3(0.3,2.6,5),wood)
	game.box(game,base+Vector3(0,2.75,0.2),Vector3(6.8,0.2,6),Color("443d35"))
	game.box(game,base+Vector3(0,0.5,1.2),Vector3(4.4,1.0,0.6),Color("5d4731"))
	game.box(game,base+Vector3(-1.5,0.4,-1.6),Vector3(1.2,0.8,0.9),Color("74603f"))
	game.box(game,base+Vector3(1.4,0.55,-1.7),Vector3(1.0,1.1,0.8),Color("57503c"))
	# Izkārtnes: krāsots dēlis ar latvisku uzrakstu; apgaismojums kā pārējai ainai (shaded), nespīd tumsā.
	for title in [[base+Vector3(0,2.45,2.76),"VEIKALS",52,3.0],[game.FARM+Vector3(0,2.75,2.73),"KLIĢENES CIEMA PADOME",34,4.6]]:
		game.box(game,title[0]+Vector3(0,0,-0.03),Vector3(title[3],0.5,0.04),Color("d8d0b4"),false)
		var sign := Label3D.new()
		sign.text = title[1]
		sign.font_size = title[2]; sign.pixel_size = 0.008
		sign.modulate = Color("1f2420")
		sign.outline_size = 0
		sign.shaded = true
		sign.double_sided = false
		game.add_child(sign)
		sign.position = title[0]

func build_houses() -> void:
	for house in houses: build_house(house)
	build_shop()
	build_flag()
	# Ābeles pie dzīvojamajām mājām: zems stumbrs un plats vainags.
	var crowns: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4919
	var stands := {"apple":[] as Array[Transform3D],"cherry":[] as Array[Transform3D],"plum":[] as Array[Transform3D]}
	for tree in orchard:
		var at: Vector3 = on_ground(tree.at)
		if in_building(at,1.5) or road_edge(at.x,at.z)<2.0 or plot_at(at.x,at.z)!=0 or in_forest(at): continue
		var shape: Dictionary = FRUIT_TREES[tree.kind]
		stands[tree.kind].append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*float(shape.tall)/float(shape.model)*rng.randf_range(0.85,1.15)),at))
		blockers.append(at)
		fruit_trees[tree.kind] = int(fruit_trees.get(tree.kind,0))+1
	for kind in stands:
		# 0.99.15: katram savs modelis no Dari „Various Forest Assets Pack” (CC BY 4.0) — ābele, ķirsis, plūme.
		# Līdz tam visi trīs bija viens zemas izšķirtspējas Quaternius ābeles modelis ar citu mērogu un augļu krāsu.
		add_multimeshes(windy(seasonal("res://assets/models/trees/%s.res" % FRUIT_TREES[kind].mesh)),stands[kind],190,null,0.0,true)
	build_plots(rng)

func garden_mesh(name: String) -> ArrayMesh:
	return load("res://assets/models/garden/%s.res" % name)

# Dārza augi: modelis (assets/models/garden, Quaternius „Nature Crops Pack”, CC0), mērogs, attālums starp augiem dobē (m), redzamības attālums.
const CROPS := {
	"cabbage":{"mesh":"lettuce_4","scale":0.5,"step":0.6,"rows":[0.0],"far":70.0},      # kāposti — pakas salātu galviņa
	"beet":{"mesh":"beet_4","scale":0.42,"step":0.3,"rows":[-0.28,0.28],"far":60.0},
	"carrot":{"mesh":"carrot_4","scale":0.4,"step":0.25,"rows":[-0.3,0.0,0.3],"far":60.0},
	"onion":{"mesh":"grass_3","scale":0.45,"step":0.22,"rows":[-0.3,0.0,0.3],"far":60.0},   # sīpolloki — pakas zāles kušķis
	"pumpkin":{"mesh":"pumpkin_4","scale":0.9,"step":1.7,"rows":[0.0],"far":70.0},
	"bush":{"mesh":"bushberries_4","scale":0.8,"step":0.0,"rows":[],"far":120.0},        # jāņogu krūms
	"potato":{"mesh":"tomato_2","scale":0.7,"step":0.0,"rows":[],"far":80.0}}            # kartupeļu laksti — pakas jaunais tomāta stāds, paplatināts

# Sakņu dārzu dobes (kāposti, bietes, burkāni, sīpoli, ķirbji, ogu krūmi) un kartupeļu lauku vagas.
func build_plots(rng: RandomNumberGenerator) -> void:
	var sets := {"bed":[] as Array[Transform3D],"ridge":[] as Array[Transform3D]}
	var currants := {"red":[] as Array[Transform3D],"black":[] as Array[Transform3D]}
	for name in CROPS: sets[name] = [] as Array[Transform3D]
	var beds := ["cabbage","beet","carrot","onion","pumpkin"]
	for plot in plots:
		var basis := Basis(Vector3.UP,float(plot.turn))
		if plot.kind=="garden":
			for bed in range(4):
				var x := -3.0+bed*2.0
				for part in range(5): # dobe pa posmiem, lai sekotu zemei
					sets.bed.append(Transform3D(basis.scaled(Vector3(1.15,0.18,2.0)),on_ground(plot.centre+basis*Vector3(x,0,-4.0+part*2.0),0.06)))
				var crop: String = beds[(bed+int(absf(plot.centre.x)))%beds.size()]
				var kind: Dictionary = CROPS[crop]
				var z := -4.7
				while z<4.8:
					for row in kind.rows:
						var at: Vector3 = on_ground(plot.centre+basis*Vector3(x+row+rng.randf_range(-0.04,0.04),0,z+rng.randf_range(-0.04,0.04)),0.15)
						sets[crop].append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*kind.scale*rng.randf_range(0.8,1.15)),at))
					z += kind.step
			for index in range(3): # jāņogu un upeņu krūmi gar dārza malu
				var at: Vector3 = on_ground(plot.centre+basis*Vector3(plot.half.x-0.2,0,-3.6+index*3.6))
				var turned := Basis(Vector3.UP,rng.randf_range(0,TAU))
				var grown := rng.randf_range(0.85,1.1)
				sets.bush.append(Transform3D(turned.scaled(Vector3.ONE*CROPS.bush.scale*grown),at))
				# 0.99.17: tuvumā īsti krūmu modeļi — sarkanā jāņoga (Arkikon, CC BY 4.0) un upene (licence nav zināma), ap 1,3 m.
				var red: bool = (index+int(absf(plot.centre.z)))%2==0
				currants["red" if red else "black"].append(Transform3D(turned.scaled(Vector3.ONE*grown*(0.8 if red else 0.95)),at))
				blockers.append(at)
		else:
			potato_fields += 1
			var x: float = -plot.half.x+0.4
			while x<plot.half.x:
				var z: float = -plot.half.y+1.0
				while z<plot.half.y:
					var at: Vector3 = on_ground(plot.centre+basis*Vector3(x,0,z),0.0)
					sets.ridge.append(Transform3D(basis.scaled(Vector3(0.5,0.22,2.02)),at+Vector3(0,0.05,0)))
					for part in range(4):
						var bush: Vector3 = on_ground(plot.centre+basis*Vector3(x+rng.randf_range(-0.05,0.05),0,z-0.75+part*0.5),0.14)
						var grown := CROPS.potato.scale*rng.randf_range(0.85,1.15)
						sets.potato.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(grown*1.6,grown,grown*1.6)),bush))
					z += 2.0
				x += 0.8
	garden_count = plots.filter(func(plot): return plot.kind=="garden").size()
	for name in ["bed","ridge"]:
		var soil := BoxMesh.new()
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("4a3a2a") if name=="bed" else Color("4d3d2c"); paint.roughness = 1.0
		soil.material = paint
		add_multimeshes(soil,sets[name],90.0 if name=="bed" else 160.0)
	for name in CROPS:
		# Ogu krūmiem vienkāršais Quaternius modelis paliek tikai tālumā (aiz CURRANT_NEAR).
		add_multimeshes(garden_mesh(CROPS[name].mesh),sets[name],float(CROPS[name].far),null,CURRANT_NEAR if name=="bush" else 0.0)
	add_multimeshes(windy(seasonal("res://assets/models/trees/red-currant.res")),currants.red,CURRANT_NEAR)
	add_multimeshes(windy(seasonal("res://assets/models/trees/black-currant.res")),currants.black,CURRANT_NEAR)
	currant_count = currants.red.size()+currants.black.size()

# Karoga masts pie ciema padomes. Sarkanais karogs ir vienkrāsains (vienkāršots); Latvijas karogs — sarkanbaltsarkans 2:1:2.
func build_flag() -> void:
	var foot: Vector3 = on_ground(game.FARM+FLAG_POLE)
	game.cylinder(game,foot+Vector3(0,3.5,0),0.06,0.04,7.0,Color("8c8370"))
	blockers.append(foot)
	flag = MeshInstance3D.new()
	var cloth := PlaneMesh.new()
	cloth.size = Vector2(1.8,0.9)
	cloth.orientation = PlaneMesh.FACE_Z
	flag.mesh = cloth
	flag.position = foot+Vector3(0.95,6.4,0)
	game.add_child(flag)
	set_flag(false)

func flag_foot() -> Vector3:
	return on_ground(game.FARM+FLAG_POLE)

func set_flag(latvian: bool) -> void:
	flag_latvian = latvian
	if not is_instance_valid(flag): return
	flag.material_override = flag_material(latvian)

func flag_material(latvian: bool) -> StandardMaterial3D:
	var image := Image.create(4,5,false,Image.FORMAT_RGB8)
	for y in range(5):
		for x in range(4): image.set_pixel(x,y,Color("f2efe6") if latvian and y==2 else Color("9e1b32") if latvian else Color("c4161c"))
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = ImageTexture.create_from_image(image)
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.9
	return paint

# mesh — assets/models/trees/<mesh>.res; model — modeļa augstums (m); tall — augstums spēlē (m, ±15 %; autora izvēle).
# Bumbieres modeļa komplektā nav, tāpēc dārzā tās vietā ir ķirsis.
const FRUIT_TREES := {
	"apple":{"mesh":"apple-tree","model":12.97,"tall":5.4},
	"cherry":{"mesh":"cherry-tree","model":9.77,"tall":5.8},
	"plum":{"mesh":"plum-tree","model":11.11,"tall":4.2}}
var fruit_trees := {}
const CURRANT_NEAR := 55.0 # tik tālu redzami īstie jāņogu un upeņu modeļi (autora izvēle)
var currant_count := 0
var potato_fields := 0
var tall_count := 0 # papildu garās zāles kušķi nepļautajās pļavās
var garden_count := 0

func build_bunker_mound() -> void:
	pass # šajā apvidū bunkura uzkalniņa nav; demo misijas bunkura mezgli stāv birzī un netiek izmantoti

func build_navigation() -> void:
	nav.region = Rect2i(0,0,int(size_x/2.0)+1,int(size_z/2.0)+1)
	nav.cell_size = Vector2(2,2)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for p in blockers:
		var c := cell(p)
		if nav.is_in_boundsv(c): nav.set_point_solid(c)
	# Ciema padome (sētas māja): sienas ir šķērslis, durvis dienvidu pusē.
	for x in range(16,38,2):
		for z in range(-26,-14,2):
			if x>=32 or x==16 or x==28 or z==-26 or (z==-16 and x!=22): nav.set_point_solid(cell(Vector3(x,0,z)))
	for house in houses:
		var basis := Basis(Vector3.UP,float(house.turn))
		for ix in range(-int(house.size.x*0.5)-1,int(house.size.x*0.5)+2,2):
			for iz in range(-int(house.size.y*0.5)-1,int(house.size.y*0.5)+2,2):
				var c := cell(house.centre+basis*Vector3(ix,0,iz))
				if nav.is_in_boundsv(c): nav.set_point_solid(c)
	for x in range(-4,5,2):
		for z in range(-4,1,2):
			if nav.is_in_boundsv(cell(shop+Vector3(x,0,z))): nav.set_point_solid(cell(shop+Vector3(x,0,z))) # Kabilē veikala nav (SHOP_M ārpus laukuma)

# Ceļš mašīnai (scenario.gd, plan_route()): tas pats 2 m režģis kā kājniekiem, bet ūdens, kas dziļāks par CAR_WADE, un dīķi
# ir šķērslis, un priekšroka ir ceļam: uz ceļa svars 1, klajumā CAR_OPEN, mežā CAR_WOODS. Režģi uzbūvē, kad to pirmoreiz vajag.
# Ja līdz mērķim netiek, dod ceļu līdz tuvākajai sasniedzamajai vietai.
const CAR_WADE := 0.25
const CAR_OPEN := 2.0
const CAR_WOODS := 8.0
var car_nav: AStarGrid2D
func build_car_nav() -> void:
	car_nav = AStarGrid2D.new()
	car_nav.region = nav.region
	car_nav.cell_size = nav.cell_size
	car_nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	car_nav.update()
	for cz in range(nav.region.size.y):
		for cx in range(nav.region.size.x):
			var c := Vector2i(cx,cz)
			var x := cx*2.0+min_x
			var z := cz*2.0+min_z
			if nav.is_point_solid(c) or (river_distance(x,z)<RIVER_HALF+1.0 and water_depth(x,z)>CAR_WADE) or pond_depth(x,z)>0.5:
				car_nav.set_point_solid(c)
			elif road_edge(x,z)>=1.0:
				car_nav.set_point_weight_scale(c,CAR_WOODS if depth_in_forest(Vector3(x,0,z))>0.0 else CAR_OPEN)

func car_open(c: Vector2i) -> Vector2i:
	for r in range(8):
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				var test := c+Vector2i(x,y)
				if car_nav.is_in_boundsv(test) and not car_nav.is_point_solid(test): return test
	return c

func car_path(from: Vector3, to: Vector3) -> Array[Vector3]:
	if car_nav==null: build_car_nav()
	var output: Array[Vector3] = []
	var a := car_open(cell(from))
	var b := car_open(cell(to))
	if not car_nav.is_in_boundsv(a) or not car_nav.is_in_boundsv(b): return output
	for c in car_nav.get_id_path(a,b,true): output.append(world(c))
	return output

# Teritorijas karte (map.gd).
func draw_map(canvas: Control) -> void:
	for ring in forests:
		var shape := PackedVector2Array()
		for point in ring: shape.append(canvas.point(Vector3(clampf(point.x,min_x,min_x+size_x),0,clampf(point.y,min_z,min_z+size_z))))
		if Geometry2D.triangulate_polygon(shape).size()>0: canvas.draw_colored_polygon(shape,Color(0.16,0.25,0.15,0.8))
	if contours.is_empty(): trace_contours()
	for piece in contours: canvas.draw_line(canvas.point(piece.a),canvas.point(piece.b),Color(0.62,0.42,0.28,0.85 if piece.bold else 0.5),1.4 if piece.bold else 1.0)
	for ditch in ditches: draw_line_inside(canvas,ditch,Color("526e78"),1.0)
	for river in rivers: draw_line_inside(canvas,river,Color("5f8796"),3.0)
	for road in roads: draw_line_inside(canvas,road.points,Color("b7a67a"),2.0 if road.kind=="main" else 1.4 if road.kind=="road" else 1.0)
	for house in houses:
		var side := 5.0 if house.get("kind","")!="kuts" else 3.5
		canvas.draw_rect(Rect2(canvas.point(house.centre)-Vector2(side,side)*0.5,Vector2(side,side)),Color("e3d9b6"))
	canvas.draw_rect(Rect2(canvas.point(game.FARM)-Vector2(3.5,3.5),Vector2(7,7)),Color("e9b04f"))
	canvas.draw_rect(Rect2(canvas.point(shop)-Vector2(3,3),Vector2(6,6)),Color("e9b04f"))
	var font: Font = ThemeDB.fallback_font
	for spot in spots:
		canvas.draw_circle(canvas.point(spot.at),2.0,Color("e0a878"))
		canvas.draw_string(font,canvas.point(spot.at)+Vector2(5,4),("%.1f" % spot.height).replace(".",","),HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("e0a878"))
	for place in places: canvas.draw_string(font,canvas.point(place.at)+Vector2(-20,0),place.name,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(0.93,0.9,0.78,0.95))

# Horizontāles no spēles zemes virsmas (gājiena kvadrāti 20 m režģī): kartē redzams tas pats reljefs, pa kuru staigā.
func trace_contours() -> void:
	var step := 20.0
	var cols := int(size_x/step)
	var rows := int(size_z/step)
	var grid := PackedFloat32Array()
	grid.resize((cols+1)*(rows+1))
	for iz in range(rows+1):
		for ix in range(cols+1): grid[iz*(cols+1)+ix] = relief_at(min_x+ix*step,min_z+iz*step)+relief_zero
	for iz in range(rows):
		for ix in range(cols):
			var corner := [Vector3(min_x+ix*step,0,min_z+iz*step),Vector3(min_x+(ix+1)*step,0,min_z+iz*step),Vector3(min_x+(ix+1)*step,0,min_z+(iz+1)*step),Vector3(min_x+ix*step,0,min_z+(iz+1)*step)]
			var value := [grid[iz*(cols+1)+ix],grid[iz*(cols+1)+ix+1],grid[(iz+1)*(cols+1)+ix+1],grid[(iz+1)*(cols+1)+ix]]
			var low: float = value.min()
			var high: float = value.max()
			var level := ceilf(low/CONTOUR)*CONTOUR
			while level<high:
				var cuts: Array = []
				for edge in range(4):
					var a: float = value[edge]
					var b: float = value[(edge+1)%4]
					if (a<level)!=(b<level): cuts.append(corner[edge].lerp(corner[(edge+1)%4],(level-a)/(b-a)))
				for index in range(0,cuts.size()-1,2): contours.append({"a":cuts[index],"b":cuts[index+1],"bold":is_zero_approx(fmod(level,10.0))})
				level += CONTOUR

func draw_line_inside(canvas: Control, points: PackedVector2Array, color: Color, width: float) -> void:
	for index in range(points.size()-1):
		if inside(points[index]) and inside(points[index+1]): canvas.draw_line(canvas.point(Vector3(points[index].x,0,points[index].y)),canvas.point(Vector3(points[index+1].x,0,points[index+1].y)),color,width)

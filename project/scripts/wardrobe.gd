extends RefCounted
# Kliģenes akcijas tēlu izskats pēc 1949. g. foto, kur grupa atzīmē šo akciju (assets/history/kligene.jpg): plakanas
# žokejcepures (vienam cepure ar nagu kā lauka cepurei), tumši rūtaini flaneļa krekli, dažiem virs krekla žakete vai veste,
# platas pelēkas bikses; apsēju, zīmotņu un patronsomu nav. Citos grupu foto (assets/history/*.jpg) daļai vīru ir ūsas vai bārda.
# Katram kaujiniekam savs augums, miesasbūve, sejas forma, sejas āda un drēbju krāsas.
# Ķermeņa modelis visiem ir tas pats partizāna modelis: mētelis, apsējs, kokarde un patronsomas paslēpti, formas audums
# pārkrāsots ēnotājā (summer.gdshader), vēdera daļa, ko modelī sedza mētelis, aizpildīta (belly()), žokejcepure uzbūvēta
# kodā (flat_cap()). Sejas forma: MakeHuman (CC0) sejas formu faili — deguns, zods, vaigi, galvas forma u. c. —, pārnesti uz
# spēles galvas tīklu ar tests/heads.py; katram tēlam sava recepte (assets/models/heads/heads.json). Sejas āda: trīs
# spēles tēlu fotogrāfiskās ādas (characters26) un no tām atvasināti varianti ar citu matu krāsu, bārdu vai ūsām (characters46).
# Kā izskatījās katrs īstais grupas dalībnieks, nav zināms: augumi, sejas un krāsu sadalījums ir spēles iecere.
const ShaderLibrary = preload("res://scripts/shader_library.gd")
const SKIN := "res://assets/textures/characters26/%s-skin.png"
const VARIANT := "res://assets/textures/characters46/%s.png"
const BASE_HEIGHT := 1.85 # model_fixes.gd, HEIGHT["partizans"]
const COPIED := ["albedo_tex","use_albedo","normal_tex","use_normal","normal_depth","ao_tex","rough_tex","metal_tex","roughness","metallic","specular","fuzz","tint"]
const HEAD_PARTS := ["FaceMesh","Eyeball13_l","Eyeball13_r","Iris13_l","Iris13_r","Pupil13_l","Pupil13_r","helper-lower-teeth","helper-upper-teeth"]
# height — augums metros; build — platuma reizinātājs; face — ādas tekstūra; tone — ādas tonis;
# head — sejas formas fails assets/models/heads/<head>.f32 (recepte: heads.json un tests/heads.py);
# shirt — rūšu pamatkrāsa, platās joslas, šaurās līnijas; plaid 0 = vienkrāsains; outer — 0 krekls, 1 žakete, 2 veste;
# cap — "flat" (žokejcepure), "field" (modeļa cepure ar nagu), "side" (laiviņcepure) vai "none" (bez cepures);
# trousers — krāsa; stripe — 1 = svītrainas bikses (šauras gaišākas svītras).
const LOOKS := {
	"Mauriņš":{"height":1.80,"build":1.02,"face":VARIANT % "c-brown","tone":Vector3(1.0,0.96,0.94),"head":"maurins",
		"shirt":[Color("5b5a45"),Color("2e2f27"),Color("b9a25a")],"plaid":1.0,"outer":1,"outer_color":Color("3d3a2c"),"trousers":Color("4f5a48"),"stripe":0,"cap":"field","cap_color":Color("3a3b33")},
	"Dzērve":{"height":1.87,"build":0.93,"face":VARIANT % "a-red-mustache","tone":Vector3(1.03,0.97,0.95),"head":"dzerve",
		"shirt":[Color("c9c5b6"),Color("a9a797"),Color("3c3d3a")],"plaid":1.0,"outer":0,"outer_color":Color("3d3a2c"),"trousers":Color("76766f"),"stripe":1,"cap":"none","cap_color":Color("2c2c2e")},
	"Gulbis":{"height":1.84,"build":1.09,"face":VARIANT % "b-beard","tone":Vector3(0.98,0.95,0.92),"head":"gulbis","swap":"s-m4","bare":true,
		"shirt":[Color("3f4a36"),Color("23281f"),Color("c2a43e")],"plaid":1.0,"outer":0,"outer_color":Color("3d3a2c"),"trousers":Color("8a8a86"),"stripe":0,"cap":"flat","cap_color":Color("26262a")},
	"Līdaka":{"height":1.74,"build":1.0,"face":SKIN % "partizans","tone":Vector3(1.0,1.0,1.0),"head":"lidaka","swap":"p-h1","bare":true,
		"shirt":[Color("6a4a3a"),Color("3a2a24"),Color("c9b98a")],"plaid":1.0,"outer":2,"outer_color":Color("8a7355"),"trousers":Color("4a4038"),"stripe":0,"cap":"flat","cap_color":Color("33312c")},
	"Asaris":{"height":1.70,"build":0.94,"face":SKIN % "cekists","tone":Vector3(1.0,1.0,1.04),"head":"asaris",
		"shirt":[Color("45503f"),Color("2a3028"),Color("9fa58a")],"plaid":1.0,"outer":0,"outer_color":Color("3d3a2c"),"trousers":Color("3a3d45"),"stripe":1,"cap":"side","cap_color":Color("4a4c3c")},
	"Rubenis":{"height":1.72,"build":1.07,"face":VARIANT % "c-bald","tone":Vector3(1.02,0.97,0.94),"head":"rubenis","swap":"s-n2","bare":true,
		"shirt":[Color("8f8a78"),Color("8f8a78"),Color("8f8a78")],"plaid":0.0,"outer":1,"outer_color":Color("4a4032"),"trousers":Color("6b6456"),"stripe":0,"cap":"none","cap_color":Color("2f2d2b")},
	"Mednis":{"height":1.82,"build":1.03,"face":VARIANT % "a-brown-beard","tone":Vector3(0.99,0.96,0.94),"head":"mednis","swap":"s-m5","bare":true,
		"shirt":[Color("3b4452"),Color("242830"),Color("b4b6b0")],"plaid":1.0,"outer":0,"outer_color":Color("3d3a2c"),"trousers":Color("2f3033"),"stripe":0,"cap":"flat","cap_color":Color("3a3c40")},
	"Irbe":{"height":1.77,"build":0.97,"face":VARIANT % "b-stubble-mustache","tone":Vector3(0.99,0.97,0.96),"head":"irbe",
		"shirt":[Color("cfcabb"),Color("b3af9f"),Color("47443c")],"plaid":1.0,"outer":2,"outer_color":Color("36342d"),"trousers":Color("8b8266"),"stripe":1,"cap":"flat","cap_color":Color("2a2a2c")}}
const VILLAGERS := [
	{"height":1.71,"build":1.05,"face":SKIN % "istrebikelis","tone":Vector3(1.02,0.97,0.94),"head":"ciems1","swap":"p-h3","swap_tone":Color(0.98,0.86,0.78),
		"shirt":[Color("b9b4a4"),Color("b9b4a4"),Color("b9b4a4")],"plaid":0.0,"outer":2,"outer_color":Color("4c4a45"),"trousers":Color("4c4a45"),"stripe":0,"cap":"flat","cap_color":Color("5e584c")},
	{"height":1.76,"build":0.96,"face":VARIANT % "a-brown-beard","tone":Vector3(1.0,0.97,0.95),"head":"ciems2",
		"shirt":[Color("a59f8e"),Color("7f7b6e"),Color("55524a")],"plaid":1.0,"outer":0,"outer_color":Color("4c4a45"),"trousers":Color("6d685d"),"stripe":0,"cap":"flat","cap_color":Color("44464b")},
	{"height":1.68,"build":1.0,"face":VARIANT % "b-beard","tone":Vector3(1.0,0.97,0.95),"head":"ciems3","swap":"p-h4",
		"shirt":[Color("9b917b"),Color("9b917b"),Color("9b917b")],"plaid":0.0,"outer":1,"outer_color":Color("595650"),"trousers":Color("595650"),"stripe":0,"cap":"none","cap_color":Color("6a6456")}] # trešajam galva ir ar savu cepuri (swap)
var art: RefCounted
var textures := {}
var rest_meshes := {}
var hidden: ShaderMaterial
var heads := {}
var head_info := {}
var head_shifts := {}
var cap_mesh: ArrayMesh
var side_mesh: ArrayMesh

# Čekisti (modelis cekists.scn, formas tērps paliek): katram savs augums, miesasbūve, sejas forma un matu krāsa.
# Visi gludi skūti — ūsu un bārdu nav. tall un build ir reizinātāji pret modeļa izmēru; head — assets/models/heads/cekists/<head>.f32;
# face — sejas āda (cek-blond un cek-brown ir no cekists-skin.png atvasināti ar tests/guard_skins.py). Kā izskatījās īstie, nav zināms.
const GUARD_LOOKS := [
	{"tall":0.96,"build":1.08,"head":"cekists/c1","face":SKIN % "cekists","tone":Vector3(1.0,0.97,0.95)},
	{"tall":1.04,"build":0.93,"head":"cekists/c2","swap":"cekists/c-h1","face":VARIANT % "cek-blond","tone":Vector3(1.03,1.0,0.98)},
	{"tall":0.99,"build":1.0,"head":"cekists/c3","face":VARIANT % "cek-brown","tone":Vector3(0.97,0.94,0.92)},
	{"tall":1.06,"build":1.05,"head":"cekists/c4","swap":"cekists/c-m3","face":SKIN % "cekists","tone":Vector3(1.0,1.0,1.0)},
	{"tall":0.93,"build":1.12,"head":"cekists/c5","face":VARIANT % "cek-brown","tone":Vector3(1.04,0.98,0.95)},
	{"tall":1.01,"build":0.90,"head":"cekists/c6","swap":"cekists/c-n1","face":VARIANT % "cek-blond","tone":Vector3(0.98,0.96,0.96)}]

func vary_guard(model: Node3D, index: int) -> void:
	if model.get_meta("cast","")!="cekists": return
	var look: Dictionary = GUARD_LOOKS[index%GUARD_LOOKS.size()]
	var body: Node3D = model.get_node("Body")
	morph_head(body,str(look.head))
	swap_head(body,look)
	for mesh in body.find_children("*","MeshInstance3D",true,false):
		var title := str(mesh.name)
		if title!="FaceMesh" and not title.begins_with("Hand_"): continue
		for surface in range(mesh.mesh.get_surface_count()):
			var old: Material = mesh.get_surface_override_material(surface)
			if not old is ShaderMaterial: continue
			var skin: ShaderMaterial = old.duplicate()
			if not mesh.has_meta("hand_tone"):
				var own: Variant = old.get_shader_parameter("tone")
				mesh.set_meta("hand_tone",own if own is Vector3 else Vector3.ONE)
			skin.set_shader_parameter("tone",mesh.get_meta("hand_tone")*look.tone)
			if title=="FaceMesh":
				var image := texture(str(look.face))
				if image!=null: skin.set_shader_parameter("skin_texture",image)
			mesh.set_surface_override_material(surface,skin)
	model.scale = Vector3(float(look.tall)*float(look.build),float(look.tall),float(look.tall)*float(look.build))
	model.set_meta("look",look)

func look_for(nickname: String) -> Dictionary:
	return LOOKS.get(nickname,LOOKS["Līdaka"])

func texture(path: String) -> ImageTexture:
	if not textures.has(path):
		var image := Image.new()
		if not FileAccess.file_exists(path) or image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))!=OK: textures[path] = null
		else:
			image.generate_mipmaps()
			textures[path] = ImageTexture.create_from_image(image)
	return textures[path]

# Partizāna modelim starp gurniem (y ap 1,03) un krūtīm (y ap 1,21) nav virsmas: to sedza mētelis. Bez mēteļa tur ir caurums,
# tāpēc pieliek vēdera cauruli. Katra jaunā virsotne pārņem tuvākās esošās virsotnes kaulus un svarus, lai locītos līdzi;
# COLOR.a = 0 pasaka ēnotājam, ka te tekstūras nav un jākrāso kā audums.
const BELLY_RINGS := [0.985,1.06,1.14,1.22,1.295]
# Katra riņķa pusplatums, viduspunkts z un pusdziļums — izmērīti modeļa formas tērpa malām virs un zem cauruma (0.99.14).
# Līdz tam caurule visā augstumā bija 0,176 × 0,142 — šaurāka par krekla apakšmalu (0,199 × 0,165), tāpēc krūšu daļa
# karājās pāri kā kaste ar asu malu. Tagad caurule ir 3–5 mm šaurāka par malām (lai krekls guļ pāri, nevis otrādi).
# Šķērsgriezums ir nedaudz noapaļots taisnstūris (BELLY_SQUARE), nevis elipse — kā rumpim.
const BELLY_SHAPE := [Vector3(0.198,0.005,0.138),Vector3(0.197,0.006,0.144),Vector3(0.196,0.007,0.152),Vector3(0.196,0.0085,0.160),Vector3(0.196,0.0085,0.160)]
const BELLY_SQUARE := 2.3
const BELLY_SIDES := 28
func belly(arrays: Array, rings: Array = BELLY_RINGS, shapes: Array = BELLY_SHAPE, low: float = 0.9, high: float = 1.4) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var before := points.size()
	var torso := PackedInt32Array()
	for index in range(before):
		if absf(points[index].x)<0.23 and points[index].y>low and points[index].y<high: torso.append(index)
	if torso.size()<50: return
	var added := PackedVector3Array()
	var outward := PackedVector3Array()
	var donors := PackedInt32Array()
	for ring in range(rings.size()):
		var height: float = rings[ring]
		var shape: Vector3 = shapes[ring]
		for side in range(BELLY_SIDES):
			var turn := float(side)/float(BELLY_SIDES)*TAU
			var wide: float = signf(sin(turn))*pow(absf(sin(turn)),2.0/BELLY_SQUARE)
			var deep: float = signf(cos(turn))*pow(absf(cos(turn)),2.0/BELLY_SQUARE)
			var spot := Vector3(wide*shape.x,height,shape.y+deep*shape.z)
			added.append(spot)
			outward.append(Vector3(sin(turn)/shape.x,0,cos(turn)/shape.z).normalized())
			var best := torso[0]
			for index in torso:
				if points[index].distance_squared_to(spot)<points[best].distance_squared_to(spot): best = index
			donors.append(best)
	# Katru virsotnes masīvu pagarina ar tuvākās virsotnes vērtībām (kauli, svari, UV, pieskares).
	for slot in range(arrays.size()):
		if slot==Mesh.ARRAY_INDEX or arrays[slot]==null: continue
		var column: Variant = arrays[slot]
		var stride: int = column.size()/before
		for donor in donors:
			for part in range(stride): column.append(column[donor*stride+part])
		arrays[slot] = column
	var zones: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var rest: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var grown: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for index in range(added.size()):
		grown[before+index] = added[index]
		normals[before+index] = outward[index]
		rest[before+index] = Vector2(added[index].x+0.6*added[index].z,added[index].y)
		zones[before+index] = Color(0.0,1.0 if added[index].z>0.0 else 0.0,clampf(absf(added[index].x)/0.3,0.0,1.0),0.0)
	arrays[Mesh.ARRAY_VERTEX] = grown
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV2] = rest
	arrays[Mesh.ARRAY_COLOR] = zones
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for ring in range(rings.size()-1):
		for side in range(BELLY_SIDES):
			var a := before+ring*BELLY_SIDES+side
			var b := before+ring*BELLY_SIDES+(side+1)%BELLY_SIDES
			for corner in [a,b,b+BELLY_SIDES,a,b+BELLY_SIDES,a+BELLY_SIDES]: indices.append(corner)
	arrays[Mesh.ARRAY_INDEX] = indices

# 0.99.27 labojums (lietotājs: „veselai čupai personu vēderi pazuduši”): čekista un iznīcinātāja modeļiem bez mēteļa ir tas
# pats caurums starp bikšu augšu un krūtīm, tikai citā augstumā (čekists 0,82–0,98 m, iznīcinātājs 0,84–1,02 m; mērīts).
# Tāpēc caurumu atrod pašā tīklā: lielākā tukšā josla rumpja virsotņu augstumos 45–80 % no auguma; riņķu forma — no
# virsotnēm pie abām malām (pusplatums, vidus z, pusdziļums), 4 mm šaurāka, lai mala guļ pāri.
func gap_belly(arrays: Array) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var top := 0.0
	for p in points: top = maxf(top,p.y)
	var reach := 0.25*top/PARTIZANS_UNIFORM_HEIGHT
	var heights: Array = []
	for p in points:
		if absf(p.x)<reach and p.y>0.45*top and p.y<0.8*top: heights.append(p.y)
	if heights.size()<50: return
	heights.sort()
	var bottom := 0.0
	var upper := 0.0
	for index in range(heights.size()-1):
		if heights[index+1]-heights[index]>upper-bottom:
			bottom = heights[index]
			upper = heights[index+1]
	if upper-bottom<0.05: return # cauruma nav
	var low_edge := edge_shape(points,bottom,reach)
	var high_edge := edge_shape(points,upper,reach)
	var rings: Array = []
	var shapes: Array = []
	for step in range(9): # ~2–3 cm starp riņķiem
		var share := float(step)/8.0
		rings.append(lerpf(bottom-0.02,upper+0.02,share))
		shapes.append(low_edge.lerp(high_edge,share))
	belly(arrays,rings,shapes,bottom-0.15,upper+0.15)

func edge_shape(points: PackedVector3Array, height: float, reach: float) -> Vector3:
	var wide := 0.0
	var front := -INF
	var back := INF
	for p in points:
		if absf(p.y-height)>0.025 or absf(p.x)>reach: continue
		wide = maxf(wide,absf(p.x))
		front = maxf(front,p.z)
		back = minf(back,p.z)
	if front<back: return Vector3(0.18,0.0,0.13)
	return Vector3(wide-0.004,(front+back)*0.5,(front-back)*0.5-0.004)

# Formas tērpa svārku daļa zem jostas (y 0,88–1,06) ir platāka par vidukli un stāv nost kā riņķis ap gurniem.
# Zemnieka biksēm tādas nav: šīs virsotnes pievelk pie gurnu elipses (pusplatums HEM.x, pusdziļums HEM.y).
const HEM := Vector2(0.222,0.138)
func tuck_hem(arrays: Array) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for index in range(points.size()):
		var p := points[index]
		if p.y<0.88 or p.y>1.06 or absf(p.x)>0.26: continue
		var out := sqrt(pow(p.x/HEM.x,2.0)+pow((p.z-0.005)/HEM.y,2.0))
		if out<=1.0: continue
		var weight := smoothstep(0.88,0.92,p.y)
		var pull := lerpf(1.0,1.0/out,weight)
		points[index] = Vector3(p.x*pull,p.y,0.005+(p.z-0.005)*pull)
	arrays[Mesh.ARRAY_VERTEX] = points

# Tīkla kopija ar UV2 = vieta miera pozā, lai ēnotājs zinātu augstumu (krekls/bikses) un rūšu vietu.
func rest_mesh(source: ArrayMesh, shared: bool, fill_gap: bool = false) -> ArrayMesh:
	var key: Variant = source.get_rid().get_id() if not fill_gap else str(source.get_rid().get_id())+"/gap"
	if shared and rest_meshes.has(key): return rest_meshes[key]
	var rebuilt := ArrayMesh.new()
	for surface in range(source.get_surface_count()):
		var arrays := source.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var rest := PackedVector2Array()
		rest.resize(points.size())
		for index in range(points.size()): rest[index] = Vector2(points[index].x+0.6*points[index].z,points[index].y)
		arrays[Mesh.ARRAY_TEX_UV2] = rest
		# COLOR: r — piedurkne (rokas miera pozā ir sāņus), g — priekšpuse, b — attālums no viduslīnijas.
		var zones := PackedColorArray()
		zones.resize(points.size())
		for index in range(points.size()): zones[index] = Color(smoothstep(0.19,0.25,absf(points[index].x)),1.0 if points[index].z>0.0 else 0.0,clampf(absf(points[index].x)/0.3,0.0,1.0))
		arrays[Mesh.ARRAY_COLOR] = zones
		var material := source.surface_get_material(surface)
		if material!=null and material.resource_name=="Material.003" and points.size()>2000:
			tuck_hem(arrays)
			belly(arrays)
		elif fill_gap and points.size()>2000:
			gap_belly(arrays)
		rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},source.surface_get_format(surface)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		rebuilt.surface_set_material(surface,material)
		rebuilt.surface_set_name(surface,source.surface_get_name(surface))
	if shared: rest_meshes[key] = rebuilt
	return rebuilt

func hide_surface() -> ShaderMaterial:
	if hidden==null:
		var shader := Shader.new()
		shader.code = "shader_type spatial;\nrender_mode unshaded;\nvoid fragment(){ discard; }"
		hidden = ShaderMaterial.new()
		hidden.shader = shader
	return hidden

# Formas auduma virsmai (materiāls „Material.003”) uzliek vasaras drēbju ēnotāju ar šī tēla krāsām.
func summer_cloth(mesh: MeshInstance3D, look: Dictionary, shared: bool) -> void:
	var before: Array = []
	for surface in range(mesh.mesh.get_surface_count()): before.append(mesh.get_surface_override_material(surface))
	mesh.mesh = rest_mesh(mesh.mesh,shared)
	for surface in range(mesh.mesh.get_surface_count()):
		var old: Material = before[surface]
		mesh.set_surface_override_material(surface,old)
		var source: Material = mesh.mesh.surface_get_material(surface)
		if source==null or source.resource_name!="Material.003" or not old is ShaderMaterial: continue
		var cloth := ShaderMaterial.new()
		cloth.shader = ShaderLibrary.fetch("summer")
		for key in COPIED:
			var value: Variant = old.get_shader_parameter(key)
			if value!=null: cloth.set_shader_parameter(key,value)
		cloth.set_shader_parameter("shirt_a",ShaderLibrary.rgb(look.shirt[0]))
		cloth.set_shader_parameter("shirt_b",ShaderLibrary.rgb(look.shirt[1]))
		cloth.set_shader_parameter("shirt_c",ShaderLibrary.rgb(look.shirt[2]))
		cloth.set_shader_parameter("outer",int(look.outer))
		cloth.set_shader_parameter("outer_color",ShaderLibrary.rgb(look.outer_color))
		cloth.set_shader_parameter("plaid",float(look.plaid))
		cloth.set_shader_parameter("trousers",ShaderLibrary.rgb(look.trousers))
		cloth.set_shader_parameter("stripe",float(look.get("stripe",0)))
		mesh.set_surface_override_material(surface,cloth)

const HEADS := "res://assets/models/heads/"

# Sejas formas dati: heads.json (virsotņu skaits katrai galvas daļai, cepures labojums) un <vārds>.f32 (pārbīdes metros).
# title var būt ar apakšmapi („cekists/c1”): katram ķermeņa modelim ar citu galvas tīklu ir sava mape ar savu heads.json.
func head_set(title: String) -> Dictionary:
	var folder := title.get_base_dir()
	if not head_info.has(folder):
		head_info[folder] = {}
		var path := HEADS.path_join(folder).path_join("heads.json")
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary and parsed.get("parts") is Dictionary and parsed.get("looks") is Dictionary: head_info[folder] = parsed
	return head_info[folder]

func head_data(title: String) -> PackedFloat32Array:
	var info := head_set(title)
	if not head_shifts.has(title):
		var total := 0
		for part in HEAD_PARTS: total += int(info.get("parts",{}).get(part,0))
		var data := PackedFloat32Array()
		if info.get("looks",{}).has(title.get_file()) and FileAccess.file_exists(HEADS+title+".f32"): data = FileAccess.get_file_as_bytes(HEADS+title+".f32").to_float32_array()
		head_shifts[title] = data if total>0 and data.size()==total*3 else PackedFloat32Array() # nederīgs fails: forma paliek modeļa
	return head_shifts[title]

# Galvas tīklu (seja, acis, zobi) kopijas ar šī tēla sejas formu; mirkšķināšanas un mīmikas formas pārbīdītas tāpat.
func morph_head(body: Node3D, title: String) -> void:
	var shifts := head_data(title)
	if shifts.is_empty(): return
	var start := 0
	for name in HEAD_PARTS:
		var count := int(head_set(title).parts[name])
		var part: MeshInstance3D = body.find_child(name,true,false)
		var from := start
		start += count
		if part==null: continue
		if not part.has_meta("plain_mesh"): part.set_meta("plain_mesh",part.mesh) # sākotnējais tīkls: pārģērbjot otrreiz, forma nesummējas
		var source: ArrayMesh = part.get_meta("plain_mesh")
		var total := 0
		for surface in range(source.get_surface_count()): total += source.surface_get_array_len(surface)
		if total!=count: continue # modelis mainīts: dati vairs neatbilst
		var cached := "%s/%d/%s" % [name,source.get_rid().get_id(),title]
		if not heads.has(cached):
			var rebuilt := ArrayMesh.new()
			rebuilt.blend_shape_mode = source.blend_shape_mode
			for index in range(source.get_blend_shape_count()): rebuilt.add_blend_shape(source.get_blend_shape_name(index))
			var at := from
			for surface in range(source.get_surface_count()):
				var arrays := source.surface_get_arrays(surface)
				var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var blends: Array = source.surface_get_blend_shape_arrays(surface)
				var moved := PackedVector3Array()
				moved.resize(points.size())
				for index in range(points.size()): moved[index] = Vector3(shifts[(at+index)*3],shifts[(at+index)*3+1],shifts[(at+index)*3+2])
				for index in range(points.size()): points[index] += moved[index]
				arrays[Mesh.ARRAY_VERTEX] = points
				for blend in blends:
					var shaped: PackedVector3Array = blend[Mesh.ARRAY_VERTEX]
					for index in range(shaped.size()): shaped[index] += moved[index]
					blend[Mesh.ARRAY_VERTEX] = shaped
				at += points.size()
				rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,blends,{},source.surface_get_format(surface)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
				rebuilt.surface_set_material(surface,source.surface_get_material(surface))
			heads[cached] = rebuilt
		var overrides: Array = []
		for surface in range(part.mesh.get_surface_count()): overrides.append(part.get_surface_override_material(surface))
		part.mesh = heads[cached]
		for surface in range(overrides.size()): part.set_surface_override_material(surface,overrides[surface])

# Plakana žokejcepure (galvas miera telpā, seja uz +Z): zems, uz priekšu noslīdējis virsus, apmale un īss nags.
func flat_cap() -> ArrayMesh:
	if cap_mesh!=null: return cap_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre := Vector3(0,1.922,-0.010) # apmales augstums: pieres augšmala
	var rings := 7
	var sides := 20
	var grid: Array = []
	for ring in range(rings+1):
		var lift := float(ring)/float(rings)*PI*0.5 # 0 — mala, PI/2 — virsotne
		var row: Array = []
		for side in range(sides):
			var turn := float(side)/float(sides)*TAU
			var spread := pow(cos(lift),0.55) # plakans virsus ar noapaļotu malu
			var flat := Vector3(sin(turn)*0.112*spread,0.0,cos(turn)*0.136*spread)
			# Virsus noslīdējis uz priekšu un pāri nagam.
			var point := centre+flat+Vector3(0,sin(lift)*0.066-flat.z*0.12,0.012*spread)
			row.append(point)
		grid.append(row)
	for ring in range(rings):
		for side in range(sides):
			var next := (side+1)%sides
			for corner in [grid[ring][side],grid[ring][next],grid[ring+1][next],grid[ring][side],grid[ring+1][next],grid[ring+1][side]]: st.add_vertex(corner)
	# Apmale zem virsas.
	for side in range(sides):
		var next := (side+1)%sides
		var top_a: Vector3 = grid[0][side]
		var top_b: Vector3 = grid[0][next]
		var low_a := Vector3(top_a.x*0.86,top_a.y-0.030,(top_a.z-centre.z)*0.86+centre.z)
		var low_b := Vector3(top_b.x*0.86,top_b.y-0.030,(top_b.z-centre.z)*0.86+centre.z)
		for corner in [top_a,low_a,low_b,top_a,low_b,top_b]: st.add_vertex(corner)
	# Nags.
	for side in range(-4,4):
		var from := float(side)/4.0
		var to := float(side+1)/4.0
		var back_a := Vector3(from*0.078,1.900-0.004*absf(from),0.100-0.014*from*from)
		var back_b := Vector3(to*0.078,1.900-0.004*absf(to),0.100-0.014*to*to)
		var edge_a := Vector3(from*0.066,1.884,0.158-0.032*from*from)
		var edge_b := Vector3(to*0.066,1.884,0.158-0.032*to*to)
		for corner in [back_a,edge_a,edge_b,back_a,edge_b,back_b]: st.add_vertex(corner)
	st.generate_normals()
	cap_mesh = st.commit()
	return cap_mesh

# Laiviņcepure (galvas miera telpā): šaura, gara, ar kroku gar virsu, nedaudz uz sāniem.
func side_cap() -> ArrayMesh:
	if side_mesh!=null: return side_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 18
	var rim: Array = []
	var crest: Array = []
	for side in range(sides):
		var turn := float(side)/float(sides)*TAU
		var edge := Vector3(sin(turn)*0.090,1.930-0.020*cos(turn),-0.012+cos(turn)*0.118)
		rim.append(edge)
		# Augšmala saplok uz viduslīniju: divas malas un kroka starp tām.
		crest.append(Vector3(edge.x*0.42,2.012-0.022*cos(turn)-0.018*absf(sin(turn)),-0.012+cos(turn)*0.104))
	for side in range(sides):
		var next := (side+1)%sides
		for corner in [rim[side],rim[next],crest[next],rim[side],crest[next],crest[side]]: st.add_vertex(corner)
		for corner in [crest[side],crest[next],Vector3(0,1.992,-0.012)]: st.add_vertex(corner)
	st.generate_normals()
	side_mesh = st.commit()
	return side_mesh

# Cita galva (look.swap — assets/models/heads/<vārds>.res): modeļa paša seju, acis un zobus paslēpj un pie galvas kaula
# piestiprina atsūtītas galvas tīklu ar tās ādu, matiem un acīm. Tīkls jau ir spēles galvas miera telpā (tests/head_model.py).
# Tā ir stingra galva: sejas izteiksme nemainās.
func swap_head(body: Node3D, look: Dictionary) -> void:
	var rig: Skeleton3D = body.find_child("Skeleton3D",true,false)
	var other: MeshInstance3D = body.find_child("SwapHead",true,false)
	var title := str(look.get("swap",""))
	var wanted := title!="" and ResourceLoader.exists(HEADS+title+".res")
	for name in HEAD_PARTS:
		var part: MeshInstance3D = body.find_child(name,true,false)
		if part!=null: part.visible = not wanted
	if not wanted:
		if other!=null: other.hide()
		return
	if other==null:
		var attachment := BoneAttachment3D.new()
		attachment.bone_name = "Head"
		rig.add_child(attachment)
		other = MeshInstance3D.new()
		other.name = "SwapHead"
		attachment.add_child(other)
	other.mesh = load(HEADS+title+".res")
	var tone: Color = look.get("swap_tone",Color.WHITE)
	for surface in range(other.mesh.get_surface_count()):
		var paint: BaseMaterial3D = other.mesh.surface_get_material(surface).duplicate()
		paint.albedo_color = paint.albedo_color*tone
		other.set_surface_override_material(surface,paint)
	# Vieta: tieši tur, kur modeļa paša seja — sejas tīkla piesaistes (bind) pārveidojums galvas kaulam.
	other.transform = rig.get_bone_global_rest(rig.find_bone("Head")).affine_inverse()
	var face: MeshInstance3D = body.find_child("FaceMesh",true,false)
	if face!=null and face.skin!=null:
		for index in range(face.skin.get_bind_count()):
			if face.skin.get_bind_name(index)=="Head" or (face.skin.get_bind_name(index)=="" and face.skin.get_bind_bone(index)==rig.find_bone("Head")): other.transform = face.skin.get_bind_pose(index)*face.transform
	other.show()

func wear_cap(body: Node3D, look: Dictionary) -> void:
	var rig: Skeleton3D = body.find_child("Skeleton3D",true,false)
	var flat: bool = look.cap!="field" # modeļa cepuri rāda tikai "field"
	for mesh in body.find_children("Cap*","MeshInstance3D",true,false):
		mesh.visible = not flat
		for surface in range(mesh.mesh.get_surface_count()):
			var old: Material = mesh.get_surface_override_material(surface)
			if not old is ShaderMaterial: continue
			var cloth: ShaderMaterial = old.duplicate()
			cloth.set_shader_parameter("tint",ShaderLibrary.rgba(look.cap_color))
			mesh.set_surface_override_material(surface,cloth)
	var stitching: Node3D = body.find_child("CapStitching",true,false)
	if stitching!=null: stitching.visible = not flat
	var cap: MeshInstance3D = body.find_child("FlatCap",true,false)
	if look.cap=="field" or look.cap=="none" or look.get("bare",false): # bare — galva ar saviem matiem vai plika, cepure tai neder
		if cap!=null: cap.hide()
		return
	if cap==null:
		var attachment := BoneAttachment3D.new()
		attachment.bone_name = "Head"
		rig.add_child(attachment)
		cap = MeshInstance3D.new()
		cap.name = "FlatCap"
		attachment.add_child(cap)
	cap.mesh = side_cap() if look.cap=="side" else flat_cap()
	# Cepure seko galvas formai: galvvidus augstumam un sejas platumam.
	head_data(str(look.head))
	var shape: Dictionary = head_set(str(look.head)).get("looks",{}).get(str(look.head).get_file(),{})
	# Citai galvai (swap) cepures platumu un augstumu dod look.cap_fit (platuma reizinātājs, pārbīde uz augšu metros).
	var fit: Vector2 = look.get("cap_fit",Vector2(float(shape.get("width",1.0)),float(shape.get("crown",0.0))))
	cap.transform = rig.get_bone_global_rest(rig.find_bone("Head")).affine_inverse()*Transform3D(Basis.from_scale(Vector3(fit.x,1.0,fit.x if look.has("cap_fit") else 1.0)),Vector3(0,fit.y,0))
	cap.show()
	var cloth := ShaderMaterial.new()
	cloth.shader = ShaderLibrary.fetch("cloth")
	cloth.set_shader_parameter("textured",false)
	cloth.set_shader_parameter("tint",ShaderLibrary.rgba(look.cap_color))
	cap.material_override = cloth

# Pārģērbj partizāna modeli (art.person()) vasaras drēbēs un iedod tēla augumu, sejas formu, sejas ādu un krāsas.
func dress(model: Node3D, look: Dictionary) -> void:
	var body: Node3D = model.get_node("Body")
	morph_head(body,str(look.head))
	wear_cap(body,look)
	swap_head(body,look)
	for mesh in body.find_children("*","MeshInstance3D",true,false):
		var title := str(mesh.name)
		if title.begins_with("Coat") or title.begins_with("Armband") or title=="Cockade":
			mesh.hide()
		elif title=="Uniform":
			summer_cloth(mesh,look,true)
			for surface in range(mesh.mesh.get_surface_count()):
				var source: Material = mesh.mesh.surface_get_material(surface)
				# Mēteļa virsma un vācu patronsomas: fotogrāfijā tādu nav.
				if source!=null and (source.resource_name.contains("Wool") or source.resource_name.begins_with("ammopouches")): mesh.set_surface_override_material(surface,hide_surface())
		elif title=="FaceMesh" or title.begins_with("Hand_"):
			for surface in range(mesh.mesh.get_surface_count()):
				var old: Material = mesh.get_surface_override_material(surface)
				if not old is ShaderMaterial: continue
				var skin: ShaderMaterial = old.duplicate()
				if title=="FaceMesh":
					var image := texture(str(look.face))
					if image!=null: skin.set_shader_parameter("skin_texture",image)
					skin.set_shader_parameter("tone",look.tone)
				else:
					# Sākotnējais plaukstu tonis paliek atmiņā, lai pārģērbjot otrreiz tas nereizinātos vēlreiz.
					if not mesh.has_meta("hand_tone"):
						var own: Variant = old.get_shader_parameter("tone")
						mesh.set_meta("hand_tone",own if own is Vector3 else Vector3.ONE)
					var base: Vector3 = mesh.get_meta("hand_tone")
					skin.set_shader_parameter("tone",base*look.tone)
				mesh.set_surface_override_material(surface,skin)
	var tall: float = float(look.height)/BASE_HEIGHT
	model.scale = Vector3(tall*float(look.build),tall,tall*float(look.build))
	model.set_meta("look",look)

# Pirmās personas piedurknes (art.add_first_person_hands()) tā paša krekla krāsās.
func sleeves(hands: Node3D, look: Dictionary) -> void:
	for mesh in hands.find_children("SleeveFP*","MeshInstance3D",true,false): summer_cloth(mesh,look,false)

# --- Milicijas forma (0.99.19, Kabile 1945) ---
# 1943. g. paraugs (NKVD pavēles Nr. 103, 126, 225; apraksts — https://forma-odezhda.com/encyclopedia/uniforma-sotrudnikov-milicii-sssr/):
# tumši zila gimnastjorka un bridži ar tirkīza kantiem, zils mētelis (rindniekiem — sārtas apkakles lapiņas), ziemā brūnas
# kažokādas kubanka ar zilu virsu; zābaki melni. Spēlē: čekista modeļa formas tekstūras pārkrāsotas pelēkās un tonētas zilā
# (spilgtums saglabāts, tāpēc melnie zābaki paliek tumši), NKVD cepure aizstāta ar kubanku. Kanti un apkakles lapiņas nav attēloti.
const MILITIA_BLUE := Color(0.36,0.42,0.78)  # reizinātājs pelēkajai tekstūrai — autora izvēle pēc toņa
const MILITIA_COAT := Color(0.15,0.18,0.31) # mēteļa audums (cloth.gdshader bez tekstūras) — autora izvēle pēc toņa
const KUBANKA_FUR := Color("4a3626")
const KUBANKA_TOP := Color("1f2a4a")
var gray_cache := {}
func gray_texture(source: Texture2D) -> Texture2D:
	if source==null: return null
	var key := source.get_rid().get_id()
	if not gray_cache.has(key):
		var image: Image = source.get_image()
		if image==null: return source
		image = image.duplicate()
		if image.is_compressed(): image.decompress()
		image.clear_mipmaps()
		image.adjust_bcs(1.0,1.0,0.0) # piesātinājums 0 — pelēks
		image.generate_mipmaps()
		gray_cache[key] = ImageTexture.create_from_image(image)
	return gray_cache[key]

func militia(model: Node3D) -> void:
	if model.get_meta("cast","")!="cekists": return
	var body: Node3D = model.get_node("Body")
	for title in ["Uniform","CoatFlap"]:
		var mesh: MeshInstance3D = body.find_child(title,true,false)
		if mesh==null: continue
		for surface in range(mesh.mesh.get_surface_count()):
			var old: Material = mesh.get_surface_override_material(surface)
			if old==null: old = mesh.mesh.surface_get_material(surface)
			if old is ShaderMaterial: # character_finish.gd: surface (albedo_tex) vai cloth (base_texture) ēnotājs + tint
				var dyed: ShaderMaterial = old.duplicate()
				var source: Variant = dyed.get_shader_parameter("albedo_tex")
				if source is Texture2D: dyed.set_shader_parameter("albedo_tex",gray_texture(source))
				dyed.set_shader_parameter("tint",ShaderLibrary.rgba(MILITIA_BLUE))
				if dyed.get_shader_parameter("base_texture") is Texture2D: # cloth.gdshader ar tekstūru tint neņem vērā — vienkrāsains mētelis
					dyed.set_shader_parameter("textured",false)
					dyed.set_shader_parameter("tint",ShaderLibrary.rgba(MILITIA_COAT))
				mesh.set_surface_override_material(surface,dyed)
				continue
			if not old is StandardMaterial3D: continue
			var cloth: StandardMaterial3D = old.duplicate()
			cloth.albedo_texture = gray_texture(cloth.albedo_texture)
			cloth.albedo_color = MILITIA_BLUE
			mesh.set_surface_override_material(surface,cloth)
	for title in ["Cap_NKVD","Visor"]:
		var part: Node3D = body.find_child(title,true,false)
		if part!=null: part.hide()
	var rig: Skeleton3D = model.get_meta("skeleton")
	var crown: MeshInstance3D = body.find_child("Cap_NKVD",true,false)
	if rig==null or crown==null or rig.find_bone("Head")<0: return
	var mount := BoneAttachment3D.new()
	mount.bone_name = "Head"
	rig.add_child(mount)
	var box: AABB = crown.get_aabb()
	var fur := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = box.size.x*0.47; shape.bottom_radius = box.size.x*0.5; shape.height = box.size.y*0.95
	shape.radial_segments = 18; shape.rings = 1
	fur.mesh = shape
	var pelt := StandardMaterial3D.new()
	pelt.albedo_color = KUBANKA_FUR; pelt.roughness = 1.0
	if art!=null:
		pelt.normal_enabled = true; pelt.normal_texture = art.fabric_normal(); pelt.normal_scale = 0.9
		pelt.uv1_triplanar = true; pelt.uv1_scale = Vector3.ONE*40
	fur.material_override = pelt
	var top := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = shape.top_radius*0.94; disc.bottom_radius = shape.top_radius*0.94; disc.height = 0.006; disc.radial_segments = 18; disc.rings = 1
	top.mesh = disc
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = KUBANKA_TOP; cloth.roughness = 0.9
	top.material_override = cloth
	top.position.y = shape.height*0.5
	fur.add_child(top)
	mount.add_child(fur)
	# Vieta: cepures kastes centrs skeleta telpā, pārrēķināts galvas kaula telpā.
	var centre: Vector3 = rig.global_transform.affine_inverse()*(crown.global_transform*box.get_center())
	fur.transform = rig.get_bone_global_rest(rig.find_bone("Head")).affine_inverse()*Transform3D(Basis(),centre) # stāvus, kā cepure
	model.set_meta("outfit","milicija")

# 0.99.27 (Kabile, lietotāja apraksts): naktī pagastmājā guļošie ir pusģērbti — „bikses” (tikai bikses, kails augums),
# „krekls” (bikses un apakškrekls), „jaka” (formas tērps vai ziemas jaka, kā dienā); daļa bez cepures, daļa miliču resni.
# Ķermeņa virsmai (lielākā „Uniform” daļa) — vasaras drēbju ēnotājs (summer.gdshader) ar krekla un bikšu krāsu; mētelis,
# pogas, somas, siksnas un aproce paslēpti. „Kails augums” ir ādas krāsas krekls — ēnotājs ādu atsevišķi nezīmē (vienkāršots).
# Krāsas — spēles iecere. Jostas un apakšmalas augstumi pārrēķināti pēc modeļa auguma (summer.gdshader tos mēra partizāna modelim).
const PARTIZANS_UNIFORM_HEIGHT := 1.728 # partizans.scn „Uniform” AABB augstums (mērīts)
const UNDERSHIRT := Color("d9d4c6")
const BARE_SKIN := Color("c99a7f")
const NIGHT_TROUSERS := {"cekists":Color("2b3150"),"istrebikelis":Color("3b3a36")}
func undress(model: Node3D, outfit: String, cap: bool, fat: float = 1.0, figure: String = "atlētisks") -> void:
	var body: Node3D = model.get_node("Body")
	if not cap:
		for title in ["Cap_NKVD","Visor","FlatCap","FlatPeak"]:
			var part: Node3D = body.find_child(title,true,false)
			if part!=null: part.hide()
		var rig: Skeleton3D = model.get_meta("skeleton")
		if rig!=null:
			for mount in rig.get_children():
				if mount is BoneAttachment3D: mount.hide() # kubanka (militia())
	if fat!=1.0: model.scale = Vector3(model.scale.x*fat,model.scale.y,model.scale.z*fat)
	model.set_meta("night_outfit",outfit)
	model.set_meta("figure",figure)
	if outfit=="jaka": return
	var drop := neck_drop(model)
	if drop>0.0: model.set_meta("neck_drop",drop)
	for mesh in body.find_children("*","MeshInstance3D",true,false):
		var title := str(mesh.name)
		if title.begins_with("Coat") or title in ["Armband","Holster","MapCase","ShoulderStrap"]: mesh.hide()
	var uniform: MeshInstance3D = body.find_child("Uniform",true,false)
	if uniform==null: return
	var main := 0
	for surface in range(uniform.mesh.get_surface_count()):
		if uniform.mesh.surface_get_array_len(surface)>uniform.mesh.surface_get_array_len(main): main = surface
	var before: Array = []
	for surface in range(uniform.mesh.get_surface_count()): before.append(uniform.get_surface_override_material(surface))
	var height: float = uniform.get_aabb().size.y
	uniform.mesh = rest_mesh(uniform.mesh,true,true)
	for surface in range(uniform.mesh.get_surface_count()):
		if surface!=main:
			uniform.set_surface_override_material(surface,hide_surface()) # somas, siksnas, mēteļa svārki
			continue
		var old: Material = before[surface]
		var cloth := ShaderMaterial.new()
		cloth.shader = ShaderLibrary.fetch("summer")
		if old is ShaderMaterial:
			for key in COPIED:
				var value: Variant = old.get_shader_parameter(key)
				if value!=null: cloth.set_shader_parameter(key,value)
		# Vienmērīgs pelēks pamats bez formas tērpa tekstūras: ēnotājs visu virsmu uzskata par audumu un krāso pēc krekla un
		# bikšu krāsas (ar tekstūru raibā mēteļa piedurkne palika raiba). Gaišums 0,36 — ēnotāja „vidējais audums”.
		cloth.set_shader_parameter("use_albedo",false)
		cloth.set_shader_parameter("tint",ShaderLibrary.rgba(Color(0.36,0.36,0.36)))
		var shirt: Color = BARE_SKIN if outfit=="bikses" else UNDERSHIRT
		for key in ["shirt_a","shirt_b","shirt_c"]: cloth.set_shader_parameter(key,ShaderLibrary.rgb(shirt))
		cloth.set_shader_parameter("plaid",0.0)
		cloth.set_shader_parameter("outer",0)
		cloth.set_shader_parameter("trousers",ShaderLibrary.rgb(NIGHT_TROUSERS.get(str(model.get_meta("cast","")),Color("3b3a36"))))
		var ratio: float = height/PARTIZANS_UNIFORM_HEIGHT
		cloth.set_shader_parameter("hem_y",0.932*ratio)
		cloth.set_shader_parameter("belt_y",1.08*ratio)
		if outfit=="bikses" and bare_body(model,figure)!=null:
			cloth.set_shader_parameter("bare",1.0)
			cloth.set_shader_parameter("bare_from",1.08*ratio) # bikses līdz jostai; ķermenis tajās iekšā
			cloth.set_shader_parameter("hem_y",1.08*ratio-0.02) # bikšu krāsa līdz augšmalai (krekla krāsa sākas hem_y+0,045)
		uniform.set_surface_override_material(surface,cloth)
	var bare: MeshInstance3D = body.find_child("BareBody",true,false)
	if outfit=="bikses" and bare!=null:
		var overrides: Array = []
		for surface in range(uniform.mesh.get_surface_count()): overrides.append(uniform.get_surface_override_material(surface))
		uniform.mesh = slim_trousers(uniform.mesh,main,bare.mesh,1.08*height/PARTIZANS_UNIFORM_HEIGHT)
		for surface in range(overrides.size()): uniform.set_surface_override_material(surface,overrides[surface])

# 0.99.32 (lietotājs: „kakli ir neproporcionāli gari”): zods virs plecu locītavām — čekistam 14,4 cm, iznīcinātājam 18,1 cm
# (mērīts modeļos); kailajā pamatķermenī (man2.scn) ~9 cm. Kakla kaulu nolaiž tā, lai zods būtu NECK_CHIN (×augums/1,75) virs
# plecu locītavām, ne vairāk par NECK_DROP_MAX (spēles iecere). Pielieto art.gd animate().
const NECK_CHIN := 0.10
const NECK_DROP_MAX := 0.09
func neck_drop(model: Node3D) -> float:
	var body: Node = model.get_node("Body")
	var face: MeshInstance3D = body.find_child("FaceMesh",true,false)
	var uniform: MeshInstance3D = body.find_child("Uniform",true,false)
	var rig: Skeleton3D = model.get_meta("skeleton") if model.has_meta("skeleton") else null
	if face==null or uniform==null or uniform.skin==null or rig==null: return 0.0
	var shoulder := INF
	for bind in range(uniform.skin.get_bind_count()):
		if rig.get_bone_name(uniform.skin.get_bind_bone(bind)) in ["UpperArm.L","UpperArm.R"]:
			shoulder = minf(shoulder,uniform.skin.get_bind_pose(bind).affine_inverse().origin.y)
	if shoulder==INF: return 0.0
	var points: PackedVector3Array = face.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var front := -INF
	var top := -INF
	for point in points: front = maxf(front,point.z); top = maxf(top,point.y)
	var chin := INF
	for point in points:
		if point.z>front-0.04: chin = minf(chin,point.y)
	if chin==INF: return 0.0
	return clampf(chin-shoulder-NECK_CHIN*top/1.75,0.0,NECK_DROP_MAX)

# 0.99.31 (lietotājs: „bikses vajag sašaurināt atbilstoši viduklim”): bez mēteļa formas tērpa bikšu augša bija mēteļa platumā —
# daudz platāka par kailo rumpi. Bikšu virsotnes no gurniem (BELT − SLIM_FROM) līdz jostai savelk: pie jostas bikses pieguļ
# ķermeņa viduklim (+SLIM_EASE), uz leju pakāpeniski atpakaļ līdz sākotnējai formai. Viduklis mērīts pašā kailajā ķermenī pie jostas
# (resnajiem tas platāks); bikšu šķērsgriezums — katrā 1 cm joslā. Nekad nepaplašina. Ēnotāja zonas (UV2, COLOR) paliek
# sākotnējās. Atstarpes — spēles iecere.
const SLIM_FROM := 0.22
const SLIM_EASE := 0.012
var slim_cache := {}
func slim_trousers(source: ArrayMesh, main: int, bare_mesh: Mesh, belt: float) -> ArrayMesh:
	var key := "%d/%d/%.3f" % [source.get_rid().get_id(),bare_mesh.get_rid().get_id(),belt]
	if slim_cache.has(key): return slim_cache[key]
	# Ķermeņa viduklis pie jostas (rumpja virsma).
	var wide := 0.0
	var front := -INF
	var back := INF
	for point in bare_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if point.y<belt-0.035 or point.y>belt+0.03: continue
		wide = maxf(wide,absf(point.x)); front = maxf(front,point.z); back = minf(back,point.z)
	var made := ArrayMesh.new()
	for surface in range(source.get_surface_count()):
		var arrays := source.surface_get_arrays(surface)
		if surface==main and front>back:
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var zones: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			var reach := 0.26*belt/1.08
			# Bikšu šķērsgriezums pa 1 cm joslām.
			var bands := {}
			for index in range(points.size()):
				var point := points[index]
				if point.y<belt-SLIM_FROM-0.02 or zones[index].r>0.5 or absf(point.x)>reach: continue
				var band := int(floor(point.y*100.0))
				var stat: Array = bands.get(band,[0.0,-INF,INF])
				stat[0] = maxf(stat[0],absf(point.x)); stat[1] = maxf(stat[1],point.z); stat[2] = minf(stat[2],point.z)
				bands[band] = stat
			var body_mid := (front+back)*0.5
			var body_depth := (front-back)*0.5+SLIM_EASE
			var body_wide := wide+SLIM_EASE
			for index in range(points.size()):
				var point := points[index]
				if point.y<belt-SLIM_FROM or zones[index].r>0.5 or absf(point.x)>reach: continue
				var stat: Array = bands.get(int(floor(minf(point.y,belt+0.02)*100.0)),[])
				if stat.is_empty() or stat[1]<=stat[2] or stat[0]<=0.01: continue
				var share := smoothstep(belt-SLIM_FROM,belt-0.02,point.y)
				var own_mid: float = (stat[1]+stat[2])*0.5
				var own_depth: float = (stat[1]-stat[2])*0.5
				var to_wide: float = lerpf(stat[0],minf(stat[0],body_wide),share)
				var to_depth: float = lerpf(own_depth,minf(own_depth,body_depth),share)
				var to_mid: float = lerpf(own_mid,body_mid,share)
				points[index] = Vector3(point.x*to_wide/stat[0],point.y,to_mid+(point.z-own_mid)*to_depth/maxf(own_depth,0.01))
			arrays[Mesh.ARRAY_VERTEX] = points
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},source.surface_get_format(surface)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		made.surface_set_material(surface,source.surface_get_material(surface))
		made.surface_set_name(surface,source.surface_get_name(surface))
	slim_cache[key] = made
	return made

# 0.99.29 (lietotājs: „tev tak ir normāla plika rumpja 3d modeļi”): „bikses” — kails rumpis un rokas no ciema vīrieša modeļa
# man2.scn (Blender.zip pamatķermenis, CC skelets, T poza; licence nav zināma — sk. GRAFIKA.md 0.88). Ķermeņa (Std_Skin_Body) un
# roku (Std_Skin_Arm) virsmas pārceltas uz aizstāvja skeletu:
#   * rumpis — viens kopīgs pārveidojums: Z augšup → Y augšup, mērogs pēc attāluma gurni–kakls, kakls uz aizstāvja kakla;
#   * augšdelms un apakšdelms — katrs pagriezts no T pozas aizstāvja miera pozas virzienā ap savu locītavu un pārcelts uz
#     aizstāvja plecu/elkoni; virsotnes starp kauliem jauc pēc avota svariem (kā skinning);
#   * svari pārcelti uz atbilstošajiem aizstāvja kauliem (BARE_BONE), atstāti 4 lielākie;
#   * plaukstas (tās paliek aizstāvja) un augšstilbi (bikses) izgriezti.
# Formas tērpa virsma virs bare_from un piedurknes netiek zīmētas (summer.gdshader, bare).
const BARE_SOURCE := "res://assets/models/man2.scn"
const BARE_SURFACES := ["CC_Base_Body_1","CC_Base_Body_2","CC_Base_Body"] # rumpis, rokas, galva (no tās — tikai kakls)
const BARE_NARROW := 0.9 # modelis ir platu plecu atlēts; aizstāvja galvai un augumam — šaurāks (spēles iecere)
var bare_source := {}
var bare_cache := {}
func bare_bone(name: String) -> String:
	var side := ".L" if name.contains("_L_") else (".R" if name.contains("_R_") else "")
	if side!="":
		if name.contains("Clavicle"): return "Shoulder"+side
		if name.contains("Upperarm"): return "UpperArm"+side
		if name.contains("Forearm") or name.contains("Elbow"): return "LowerArm"+side
		if name.contains("Thigh"): return "UpperLeg"+side
		if name.contains("Calf") or name.contains("Knee") or name.contains("Foot") or name.contains("Toe"): return "LowerLeg"+side
		if name.contains("Ribs") or name.contains("Breast"): return "Chest"
		return "Fist"+side # plauksta un pirksti
	if name.contains("Spine02"): return "Chest"
	if name.contains("Spine01"): return "Spine1"
	if name.contains("Waist"): return "Spine"
	if name.contains("Neck"): return "Neck"
	if name.contains("Head") or name.contains("Facial") or name.contains("Jaw") or name.contains("Eye") or name.contains("Teeth") or name.contains("Tongue"): return "Head"
	return "Hips"

func load_bare_source() -> Dictionary:
	if not bare_source.is_empty(): return bare_source
	var scene: Node = load(BARE_SOURCE).instantiate()
	var turn := Transform3D(Basis(Vector3(1,0,0),Vector3(0,0,-1),Vector3(0,1,0)),Vector3.ZERO) # (x,y,z) → (x,z,−y)
	var rig: Skeleton3D = scene.find_children("*","Skeleton3D",true,false)[0]
	var joints := {}
	var parts := []
	# Visu kaulu vietas tīkla telpā: viena piesaistītā kaula miera vieta × piesaiste = tīkla → skeleta telpa (X);
	# jebkura kaula vieta tīklā = X⁻¹ · miera vieta (piem., augšstilbs nav piesaistīts ķermeņa un roku virsmām).
	var sample: MeshInstance3D = scene.find_child(BARE_SURFACES[0],true,false)
	var mesh_to_rig: Transform3D = rig.get_bone_global_rest(sample.skin.get_bind_bone(0))*sample.skin.get_bind_pose(0)
	for bone in range(rig.get_bone_count()):
		joints[rig.get_bone_name(bone)] = turn*(mesh_to_rig.affine_inverse()*rig.get_bone_global_rest(bone).origin)
	for title in BARE_SURFACES:
		var mesh: MeshInstance3D = scene.find_child(title,true,false)
		var names := []
		for bind in range(mesh.skin.get_bind_count()):
			var name := rig.get_bone_name(mesh.skin.get_bind_bone(bind))
			names.append(name)
			joints[name] = turn*mesh.skin.get_bind_pose(bind).affine_inverse().origin
		var material: Material = mesh.get_surface_override_material(0)
		if material==null: material = mesh.mesh.surface_get_material(0)
		parts.append({"arrays":mesh.mesh.surface_get_arrays(0),"names":names,"material":material,
			"stride":8 if (mesh.mesh.surface_get_format(0)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)!=0 else 4})
	scene.free()
	bare_source = {"joints":joints,"parts":parts,"turn":turn}
	return bare_source

func bare_body(model: Node3D, figure: String = "atlētisks") -> MeshInstance3D:
	var uniform: MeshInstance3D = model.get_node("Body").find_child("Uniform",true,false)
	if uniform==null or uniform.skin==null: return null
	var rig: Skeleton3D = uniform.get_node(uniform.skeleton)
	var skin: Skin = uniform.skin
	var bind_of := {}
	var joint := {}
	for bind in range(skin.get_bind_count()):
		var name := rig.get_bone_name(skin.get_bind_bone(bind))
		bind_of[name] = bind
		joint[name] = skin.get_bind_pose(bind).affine_inverse().origin
	var key := ""
	for name in ["Hips","Neck","UpperArm.L","LowerArm.L","Fist.L","UpperArm.R","LowerArm.R","Fist.R"]: key += str(joint.get(name,Vector3.ZERO).snapped(Vector3.ONE*0.001))
	var belt: float = 1.08*uniform.get_aabb().size.y/PARTIZANS_UNIFORM_HEIGHT
	key += str(snappedf(belt,0.001))+figure
	if not bare_cache.has(key): bare_cache[key] = build_bare(load_bare_source(),joint,bind_of,belt,figure)
	var made := MeshInstance3D.new()
	made.name = "BareBody"
	made.mesh = bare_cache[key]
	uniform.get_parent().add_child(made)
	made.transform = uniform.transform
	made.skin = skin
	made.skeleton = made.get_path_to(rig)
	return made

func build_bare(source: Dictionary, joint: Dictionary, bind_of: Dictionary, belt: float, figure: String = "atlētisks") -> ArrayMesh:
	var cc: Dictionary = source.joints
	var hips_cc: Vector3 = (cc["CC_Base_L_Thigh"]+cc["CC_Base_R_Thigh"])*0.5
	var hips_g: Vector3 = (joint["UpperLeg.L"]+joint["UpperLeg.R"])*0.5
	# Mērogs un vieta pēc pleciem (augšdelmu locītavām): pēc kakla rumpja augša sniedzās līdz ausīm.
	var shoulders_cc: Vector3 = (cc["CC_Base_L_Upperarm"]+cc["CC_Base_R_Upperarm"])*0.5
	var shoulders_g: Vector3 = (joint["UpperArm.L"]+joint["UpperArm.R"])*0.5
	var scale: float = (shoulders_g.y-hips_g.y)/(shoulders_cc.y-hips_cc.y)
	var at_cc: Vector3 = shoulders_cc*scale
	var torso := Transform3D(Basis().scaled(Vector3(scale*BARE_NARROW,scale,scale)),Vector3(0.0,shoulders_g.y-at_cc.y,shoulders_g.z-at_cc.z))
	var moves := {}
	for side in ["L","R"]:
		var upper: Vector3 = torso*cc["CC_Base_%s_Upperarm" % side]
		var elbow: Vector3 = torso*cc["CC_Base_%s_Forearm" % side]
		var wrist: Vector3 = torso*cc["CC_Base_%s_Hand" % side]
		var g_upper: Vector3 = joint["UpperArm.%s" % side]
		var g_elbow: Vector3 = joint["LowerArm.%s" % side]
		var g_wrist: Vector3 = joint["Fist.%s" % side]
		var turn_upper := Basis(Quaternion((elbow-upper).normalized(),(g_elbow-g_upper).normalized()))
		var turn_fore := Basis(Quaternion((wrist-elbow).normalized(),(g_wrist-g_elbow).normalized()))
		moves["UpperArm."+side] = Transform3D(turn_upper,g_upper)*Transform3D(Basis(),-upper)*torso
		moves["LowerArm."+side] = Transform3D(turn_fore,g_elbow)*Transform3D(Basis(),-elbow)*torso
		moves["Fist."+side] = moves["LowerArm."+side]
	var built: Array = []
	for part in source.parts:
		var arrays: Array = part.arrays
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT]!=null else PackedFloat32Array()
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var stride: int = part.stride
		var out_points := PackedVector3Array()
		var out_normals := PackedVector3Array()
		var out_tangents := PackedFloat32Array()
		var out_bones := PackedInt32Array()
		var out_weights := PackedFloat32Array()
		var dropped := PackedByteArray()
		out_points.resize(points.size()); out_normals.resize(points.size()); dropped.resize(points.size())
		out_bones.resize(points.size()*4); out_weights.resize(points.size()*4)
		if not tangents.is_empty(): out_tangents.resize(tangents.size())
		for index in range(points.size()):
			var share := {}
			var spot := Vector3.ZERO
			var facing := Vector3.ZERO
			var heading := Vector3.ZERO
			var cut := 0.0
			var p: Vector3 = source.turn*points[index]
			var n: Vector3 = source.turn.basis*normals[index]
			var t := Vector3.ZERO
			if not tangents.is_empty(): t = source.turn.basis*Vector3(tangents[index*4],tangents[index*4+1],tangents[index*4+2])
			var total := 0.0
			for slot in range(stride):
				var w: float = weights[index*stride+slot]
				if w<=0.0: continue
				var target := bare_bone(str(part.names[bones[index*stride+slot]]))
				if target.begins_with("Fist") or target.begins_with("UpperLeg") or target.begins_with("LowerLeg") or target=="Head": cut += w
				var move: Transform3D = moves.get(target,torso)
				spot += move*p*w
				facing += move.basis*n*w
				heading += move.basis*t*w
				total += w
				if bind_of.has(target): share[target] = share.get(target,0.0)+w
			if total<=0.0: spot = torso*p; facing = n; total = 1.0
			out_points[index] = spot/total
			out_normals[index] = facing.normalized()
			if not tangents.is_empty():
				var tt := heading.normalized()
				out_tangents[index*4] = tt.x; out_tangents[index*4+1] = tt.y; out_tangents[index*4+2] = tt.z; out_tangents[index*4+3] = tangents[index*4+3]
			dropped[index] = 1 if cut>0.5 or out_points[index].y<belt-0.03 else 0 # zem jostas — biksēs
			var ranked: Array = share.keys()
			ranked.sort_custom(func(a,b): return share[a]>share[b])
			var kept := 0.0
			for slot in range(mini(4,ranked.size())): kept += share[ranked[slot]]
			for slot in range(4):
				if slot<ranked.size() and kept>0.0:
					out_bones[index*4+slot] = bind_of[ranked[slot]]
					out_weights[index*4+slot] = share[ranked[slot]]/kept
				else:
					out_bones[index*4+slot] = 0
					out_weights[index*4+slot] = 0.0
		var triangles: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept_triangles := PackedInt32Array()
		for corner in range(0,triangles.size(),3):
			if dropped[triangles[corner]]==1 or dropped[triangles[corner+1]]==1 or dropped[triangles[corner+2]]==1: continue
			kept_triangles.append_array([triangles[corner],triangles[corner+1],triangles[corner+2]])
		var result := []
		result.resize(Mesh.ARRAY_MAX)
		result[Mesh.ARRAY_VERTEX] = out_points
		result[Mesh.ARRAY_NORMAL] = out_normals
		if not tangents.is_empty(): result[Mesh.ARRAY_TANGENT] = out_tangents
		result[Mesh.ARRAY_TEX_UV] = arrays[Mesh.ARRAY_TEX_UV]
		result[Mesh.ARRAY_BONES] = out_bones
		result[Mesh.ARRAY_WEIGHTS] = out_weights
		result[Mesh.ARRAY_INDEX] = kept_triangles
		built.append(result)
	var shoulders_y: float = (joint["UpperArm.L"].y+joint["UpperArm.R"].y)*0.5
	shape_figure(built,figure,belt,shoulders_y)
	var made := ArrayMesh.new()
	for index in range(built.size()):
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,built[index])
		made.surface_set_material(index,figure_material(source.parts[index].material,figure))
	return made

# 0.99.30 (lietotājs: „daļu rumpju padari resnākus un mazāk muskuļainus”). Ķermeņa uzbūves (spēles iecere):
#   „atlētisks” — modelis, kāds ir;
#   „viduvējs” — muskuļu reljefs nolīdzināts (Taubina gludināšana, 20 soļi), tauku slānis 8 mm, vēderiņš 4,5 cm,
#                normāļu kartes reljefs 0,3, ādas tekstūra izpludināta (muskuļu ēnas tajā ir iezīmētas);
#   „resns”    — gludināts 24 soļus, tauku slānis 2 cm, vēders līdz 11 cm uz priekšu, sāni 4 cm, krūtis 2,5 cm,
#                normāļu karte 0,2, tekstūra izpludināta. Rokām — tikai trešdaļa slāņa (vēders un sāni tās neskar).
# Virsotnes sametinātas pēc vietas (UV šuvēs tīklā ir dubultvirsotnes), lai šuves neatvērtos; malas (plauksta, josta,
# kakls) netiek kustinātas. Zem jostas nekas netiek bīdīts (tur bikses).
const FIGURES := {"atlētisks":{"smooth":0,"layer":0.0,"belly":0.0,"sides":0.0,"chest":0.0,"normal":1.0,"blur":0},
	"viduvējs":{"smooth":20,"layer":0.008,"belly":0.045,"sides":0.015,"chest":0.008,"normal":0.3,"blur":8},
	"resns":{"smooth":24,"layer":0.02,"belly":0.11,"sides":0.04,"chest":0.025,"normal":0.2,"blur":8}}
func shape_figure(built: Array, figure: String, belt: float, shoulders_y: float) -> void:
	var look: Dictionary = FIGURES.get(figure,FIGURES["atlētisks"])
	if int(look.smooth)==0 and float(look.layer)==0.0: return
	# Sametināšana pēc vietas (0,5 mm).
	var group_of: Array = []
	var where := {}
	var places := PackedVector3Array()
	var on_arm := PackedByteArray() # 1 — roku virsma (BARE_SURFACES[1])
	for part_index in range(built.size()):
		var ids := PackedInt32Array()
		for point in built[part_index][Mesh.ARRAY_VERTEX]:
			var cell := Vector3i(roundi(point.x*2000.0),roundi(point.y*2000.0),roundi(point.z*2000.0))
			if not where.has(cell):
				where[cell] = places.size()
				places.append(point)
				on_arm.append(1 if part_index==1 else 0)
			ids.append(where[cell])
		group_of.append(ids)
	var count := places.size()
	var edges := {}
	for part_index in range(built.size()):
		var tris: PackedInt32Array = built[part_index][Mesh.ARRAY_INDEX]
		var ids: PackedInt32Array = group_of[part_index]
		for corner in range(0,tris.size(),3):
			for side in range(3):
				var a: int = ids[tris[corner+side]]
				var b: int = ids[tris[corner+(side+1)%3]]
				if a==b: continue
				var edge := Vector2i(mini(a,b),maxi(a,b))
				edges[edge] = int(edges.get(edge,0))+1
	var neighbours: Array = []
	neighbours.resize(count)
	for index in range(count): neighbours[index] = PackedInt32Array()
	var fixed := PackedByteArray()
	fixed.resize(count)
	for edge in edges:
		neighbours[edge.x].append(edge.y)
		neighbours[edge.y].append(edge.x)
		if int(edges[edge])==1: fixed[edge.x] = 1; fixed[edge.y] = 1 # mala (izgriezums)
	# Taubina gludināšana (λ 0,5 / μ −0,53): muskuļu reljefs izlīdzinās, apjoms gandrīz nesaraujas.
	for round in range(int(look.smooth)):
		for factor in [0.5,-0.53]:
			var moved := places.duplicate()
			for index in range(count):
				if fixed[index]==1 or neighbours[index].is_empty() or places[index].y<belt-0.02: continue
				var mean := Vector3.ZERO
				for other in neighbours[index]: mean += places[other]
				mean /= float(neighbours[index].size())
				moved[index] = places[index]+(mean-places[index])*factor
			places = moved
	# Normāles: modeļa paša virsotņu normāles, vidējās katrā sametinātajā punktā (vienādas abās šuves pusēs). Pašu rēķinātas
	# skaldņu normāles (Godot trijstūru secībā) rādīja uz iekšu — „resnie” sanāca tievāki (pirmā mēģinājuma kļūda).
	var normals := PackedVector3Array()
	normals.resize(count)
	for part_index in range(built.size()):
		var given: PackedVector3Array = built[part_index][Mesh.ARRAY_NORMAL]
		var ids: PackedInt32Array = group_of[part_index]
		for vertex in range(given.size()): normals[ids[vertex]] += given[vertex]
	for index in range(count): normals[index] = normals[index].normalized()
	# Tauki: slānis visam, vēders priekšā virs jostas, sāni pie jostas, krūtis.
	for index in range(count):
		var p := places[index]
		var n := normals[index]
		if p.y<belt-0.02: continue
		var above: float = smoothstep(belt-0.02,belt+0.04,p.y)
		var torso: float = 1.0-smoothstep(shoulders_y-0.06,shoulders_y+0.04,p.y)
		var push: float = float(look.layer)*above
		if on_arm[index]==1:
			if fixed[index]==0: places[index] = p+n*push/3.0
			continue
		push += float(look.belly)*above*maxf(n.z,0.0)*exp(-0.5*pow((p.y-(belt+0.12))/0.12,2.0))
		push += float(look.sides)*above*absf(n.x)*exp(-0.5*pow((p.y-(belt+0.05))/0.05,2.0))*(1.0-smoothstep(0.17,0.24,absf(p.x)))
		push += float(look.chest)*torso*maxf(n.z,0.0)*exp(-0.5*pow((p.y-(shoulders_y-0.17))/0.06,2.0))
		if fixed[index]==0: places[index] = p+n*push
	for part_index in range(built.size()):
		var points: PackedVector3Array = built[part_index][Mesh.ARRAY_VERTEX]
		var part_normals: PackedVector3Array = built[part_index][Mesh.ARRAY_NORMAL]
		var ids: PackedInt32Array = group_of[part_index]
		for vertex in range(points.size()):
			points[vertex] = places[ids[vertex]]
			part_normals[vertex] = normals[ids[vertex]]
		built[part_index][Mesh.ARRAY_VERTEX] = points
		built[part_index][Mesh.ARRAY_NORMAL] = part_normals

var figure_materials := {}
func figure_material(material: Material, figure: String) -> Material:
	var strength: float = float(FIGURES.get(figure,FIGURES["atlētisks"]).normal)
	if strength>=1.0 or not material is BaseMaterial3D: return material
	var key := str(material.get_instance_id())+figure
	if not figure_materials.has(key):
		var softer: BaseMaterial3D = material.duplicate()
		softer.normal_scale *= strength
		# Izpludināta ādas tekstūra: samazina BLUR reizes un palielina atpakaļ — muskuļu ēnas izzūd, ādas tonis paliek.
		var blur: int = int(FIGURES.get(figure,{}).get("blur",0))
		if blur>1 and softer.albedo_texture!=null:
			var picture: Image = softer.albedo_texture.get_image()
			if picture!=null:
				picture = picture.duplicate()
				if picture.is_compressed(): picture.decompress()
				var size := picture.get_size()
				picture.resize(maxi(4,size.x/blur),maxi(4,size.y/blur),Image.INTERPOLATE_BILINEAR)
				picture.resize(size.x,size.y,Image.INTERPOLATE_CUBIC)
				picture.generate_mipmaps()
				softer.albedo_texture = ImageTexture.create_from_image(picture)
		figure_materials[key] = softer
	return figure_materials[key]

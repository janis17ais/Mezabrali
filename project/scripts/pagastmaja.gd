extends RefCounted
# Kabiles pagasta izpildkomitejas ēka (0.99.21). Tā ir mūsdienu ēka pie P121 (veikals „Vītoli”, 56,95056 N, 22,39811 E).
# Uz tās sienas ir piemiņas plāksne: „1945. gada 24.XII nacionālie partizāni ieņēma Kabiles padomes izpildu komiteju, kas
# atradās šajā ēkā. Komunistiskā režīma vara Kabilē un tās apkārtnē tika likvidēta uz vienu dienu.” Ēku un plāksni lietotājs
# atrada Google Street View (2025. g. augusts).
#
# Izmēri ņemti no OpenStreetMap kontūras „Graviņas” (21,2 × 12,3 m). Izskats ņemts no ielas attēla:
#  - viens stāvs un mansarda stāvs zem četrslīpju sarkanu dakstiņu jumta;
#  - fasādē trīs jumta logi, uz kores divi skursteņi, dzeltens apmetums;
#  - pirmajā stāvā durvis abos fasādes galos un pieci logi.
# Avoti (LNPA, LSM) saka: 1. stāvā bija milicija, 2. stāvā (te — mansardā) iznīcinātāju vads, blakus dzīvoja rakstveža ģimene.
# 0.99.35 (lietotājs: „dzīvoklis taču bija 2. stāvā”): rakstveža dzīvoklis pārcelts uz mansardu (labajā galā, blakus
# iznīcinātāju guļamtelpai), bet izpildkomitejas kanceleja — uz 1. stāva labo pusi (durvis no milicijas kabineta un ārdurvis).
# Telpu izkārtojums, aizmugures logi un jumta logi ir spēles iecere.
#
# Vietējās asis: x gar ēku (−10,6…10,6), z šķērsām (−6,15…6,15), +z — fasāde pret ceļu.
#  1. stāvs: kreisajā galā gaitenis ar kāpnēm un ieejas durvīm, tad milicijas kabinets (priekšā) un arestantu telpa
#            (aizmugurē), labajā pusē kanceleja (dokumenti, rakstāmmašīnas) ar ārdurvīm fasādes labajā galā.
#  Mansards: gaitenis virs kāpnēm, iznīcinātāju guļamtelpa, rakstveža dzīvoklis.
# Logi: katru var izgāzt ar visu rāmi. Pa izgāzto 1. stāva logu var iekāpt (window_action()).
const LENGTH := 21.2
const DEPTH := 12.3
const FLOOR0 := 0.15
const FLOOR1 := 3.45              # mansarda grīda
const EAVE := 3.6                 # ārsienu augša, jumta sākums
const PITCH := 0.70               # jumta slīpums, rad (~40°) — pēc ielas attēla
const OVERHANG := 0.4
const KNEE := 1.9                 # jumta pusstāvs: zemā siena tik metru no ārsienas
const CEILING := 6.05             # mansarda plakanie griesti
const WALL := 0.4
const INNER := 0.15
const HALL_END := -5.0            # gaiteņa labā siena
const SPLIT := 1.0                # siena starp miliciju un kanceleju
const LOFT_SPLIT := 3.0           # mansardā: guļamtelpa | rakstveža dzīvoklis
const OFFICE_DOOR := 3.4          # durvis no milicijas kabineta uz kanceleju (z)
const STAIR := Vector2(-7.7,-6.5) # kāpņu josla pa x
const STAIR_LOW := 2.8
const STAIR_HIGH := -3.2
const DOOR_W := 1.0
const DOOR_H := 2.15
const SILL := 0.95
const PANE := Vector2(1.25,1.1)
const WINDOW_REACH := 1.4
const DORMER_W := 2.2
const DORMER_BACK := 3.2          # jumta loga jumtiņš sniedzas tik tālu no ārsienas
const FRONT_DORMERS := [-4.2,-1.2,1.8]
const BACK_DORMERS := [-1.2,5.2]
const PLASTER := Color("d9c58e")
const TILES := Color("8e3b2c")
const FRAME := Color("5d6b55")
const WOOD := Color("6b573f")
const MeshMerge := preload("res://scripts/mesh_merge.gd")
const BED_TOP := 0.58             # dzelzs gultas matrača virsa virs grīdas (assets/models/props/iron_bed.res)
var game: Node3D
var holder: Node3D
var windows: Array = [] # {"glass", "frame": Array, "outside": Vector3, "inside": Vector3, "upper": bool, "room": String, "smashed": bool}
var rooms := {}
var doors: Array = []
var stair_bottom := Vector3.ZERO
var stair_top := Vector3.ZERO

func build(owner_game: Node3D, at: Vector3, turn: float) -> Node3D:
	game = owner_game
	holder = Node3D.new()
	holder.name = "Pagastmaja"
	game.add_child(holder)
	holder.position = at
	holder.rotation.y = turn
	var hl := LENGTH*0.5
	var hd := DEPTH*0.5
	var loft := hl-KNEE
	rooms = {
		"1. stāva gaitenis":{"floor":0,"rect":Rect2(-hl,-hd,hl+HALL_END,DEPTH)},
		"milicijas kabinets":{"floor":0,"rect":Rect2(HALL_END,0,SPLIT-HALL_END,hd)},
		"arestantu telpa":{"floor":0,"rect":Rect2(HALL_END,-hd,SPLIT-HALL_END,hd)},
		"kanceleja":{"floor":0,"rect":Rect2(SPLIT,-hd,hl-SPLIT,DEPTH)},
		"2. stāva gaitenis":{"floor":1,"rect":Rect2(-loft,-hd,loft+HALL_END,DEPTH)},
		"iznīcinātāju guļamtelpa":{"floor":1,"rect":Rect2(HALL_END,-hd,LOFT_SPLIT-HALL_END,DEPTH)},
		"rakstveža dzīvoklis":{"floor":1,"rect":Rect2(LOFT_SPLIT,-hd,loft-LOFT_SPLIT,DEPTH)}}
	foundation()
	outer_walls()
	inner_walls()
	floors_and_stairs()
	roof()
	dormers()
	furnish()
	merge_pieces()
	return holder

# 0.99.36 (lietotājs: „kāpēc sāk bremzēt”): ēka ir uzbūvēta no ~340 atsevišķām kastēm (sienu gabali, rāmji, mēbeles), katra ar
# savu materiālu — katra ir atsevišķs zīmēšanas izsaukums (un vēl viens ēnu kartē). Pēc uzbūvēšanas kastes ar vienādu izskatu
# (krāsa, raupjums, faktūra) apvieno vienā tīklā: virsotnes, normāles un faktūras koordinātes paliek tās pašas, tātad izskats
# nemainās. Sadursmes (StaticBody3D) paliek kā bija, tikai pārceltas tieši zem ēkas. Atsevišķi paliek: logu rāmji (izgāžot
# pazūd — katram logam savs apvienots rāmis), jumts, durvis, stikli, modeļi (gultas, portreti, krūšutēls), neredzamās kastes.
func merge_pieces() -> void:
	var framed: Array = []
	for window in windows:
		framed.append_array(window.frame)
		window.frame = MeshMerge.join(holder,window.frame,"Rāmis")
	MeshMerge.join(holder,MeshMerge.boxes(holder,framed),"Ēka")

func coat(node: MeshInstance3D, color: Color, rough: float = 0.95) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	node.material_override = mat
	return node

func timber(node: MeshInstance3D) -> MeshInstance3D:
	node.material_override = game.art.pbr("weathered_brown_planks",0.8)
	return node

func piece(pos: Vector3, size: Vector3, color: Color, solid: bool = true) -> MeshInstance3D:
	return game.box(holder,pos,size,color,solid)

# Taisna siena gar x (along_x) vai z asi no a līdz b ar atverēm: [vidus pa sienu, platums, apakša, augša].
func wall(along_x: bool, fixed: float, a: float, b: float, base: float, top: float, thick: float, holes: Array, color: Color) -> void:
	holes.sort_custom(func(p,q): return p[0]<q[0])
	var cursor := a
	var parts: Array = []
	for hole in holes:
		var h0: float = maxf(a,float(hole[0])-float(hole[1])*0.5)
		var h1: float = minf(b,float(hole[0])+float(hole[1])*0.5)
		if h0>cursor: parts.append([cursor,h0,base,top])
		if float(hole[2])>base: parts.append([h0,h1,base,float(hole[2])])
		if float(hole[3])<top: parts.append([h0,h1,float(hole[3]),top])
		cursor = h1
	if cursor<b: parts.append([cursor,b,base,top])
	for part in parts:
		var length: float = float(part[1])-float(part[0])
		var height: float = float(part[3])-float(part[2])
		if length<0.01 or height<0.01: continue
		var mid: float = (float(part[0])+float(part[1]))*0.5
		var y: float = (float(part[2])+float(part[3]))*0.5
		coat(piece(Vector3(mid,y,fixed) if along_x else Vector3(fixed,y,mid),Vector3(length,height,thick) if along_x else Vector3(thick,height,length),color),color)

func foundation() -> void:
	piece(Vector3(0,-0.2,0),Vector3(LENGTH+0.2,0.66,DEPTH+0.2),Color("8a857a"),false) # cokols
	timber(piece(Vector3(0,FLOOR0-0.06,0),Vector3(LENGTH-WALL,0.12,DEPTH-WALL),WOOD))

func window_holes(base: float, xs: Array) -> Array:
	return xs.map(func(x): return [x,PANE.x+0.1,base+SILL,base+SILL+PANE.y])

# Logu un durvju vietas fasādē pēc ielas attēla (no kreisās): logs, durvis, četri logi, durvis.
const FRONT_WINDOWS := [-9.7,-4.2,-0.4,1.9,5.3]
const FRONT_DOOR := -6.8
const SCRIBE_DOOR := 8.3
const BACK_WINDOWS := [-9.0,4.2,7.5]
const CELL_WINDOW := -2.0
func outer_walls() -> void:
	var hl := LENGTH*0.5
	var hd := DEPTH*0.5
	var front := window_holes(FLOOR0,FRONT_WINDOWS)
	front.append([FRONT_DOOR,1.2,FLOOR0-0.05,FLOOR0+2.3])
	front.append([SCRIBE_DOOR,DOOR_W+0.1,FLOOR0-0.05,FLOOR0+DOOR_H+0.1])
	var back := window_holes(FLOOR0,BACK_WINDOWS)
	back.append([CELL_WINDOW,0.6,FLOOR0+1.75,FLOOR0+2.25]) # arestantu telpas lodziņš ar restēm
	wall(true,hd-WALL*0.5,-hl,hl,-0.05,EAVE,WALL,front,PLASTER)
	wall(true,-hd+WALL*0.5,-hl,hl,-0.05,EAVE,WALL,back,PLASTER)
	for end in [-1.0,1.0]: wall(false,end*(hl-WALL*0.5),-hd+WALL,hd-WALL,-0.05,EAVE,WALL,[],PLASTER)
	piece(Vector3(0,EAVE-0.12,0),Vector3(LENGTH+0.12,0.24,DEPTH+0.12),Color("cdbb86"),false).visible = true # dzega
	for x in FRONT_WINDOWS: add_window(Vector3(x,FLOOR0,hd),Vector3(0,0,1),false)
	for x in BACK_WINDOWS: add_window(Vector3(x,FLOOR0,-hd),Vector3(0,0,-1),false)
	for bar in range(4): piece(Vector3(CELL_WINDOW-0.22+bar*0.15,FLOOR0+2.0,-hd+0.05),Vector3(0.025,0.5,0.025),Color("2a2a2a"),false)
	add_door(Vector3(FRONT_DOOR-0.6,FLOOR0,hd-WALL*0.5),0.0,1.2,2.3,"Izpildkomitejas durvis")
	add_door(Vector3(SCRIBE_DOOR-DOOR_W*0.5,FLOOR0,hd-WALL*0.5),0.0,DOOR_W,DOOR_H,"Kancelejas ārdurvis")
	for x in [FRONT_DOOR,SCRIBE_DOOR]: piece(Vector3(x,FLOOR0-0.1,hd+0.55),Vector3(1.8,0.12,0.9),Color("8f8a7c")) # akmens pakāpiens

func room_of(local: Vector3, upper: bool) -> String:
	for title in rooms:
		if int(rooms[title].floor)==(1 if upper else 0) and rooms[title].rect.grow(0.4).has_point(Vector2(local.x,local.z)): return title
	return ""

func add_window(at: Vector3, out: Vector3, upper: bool, inside_at: Vector3 = Vector3.INF) -> void:
	var centre := at+Vector3(0,SILL+PANE.y*0.5,0)
	var glass: StaticBody3D = preload("res://scripts/breakable_glass.gd").new()
	glass.game = game
	glass.position = centre-out*0.05
	glass.rotation.y = 0.0 if absf(out.x)>0.5 else PI*0.5
	holder.add_child(glass)
	glass.build()
	var frame: Array = []
	var across := Vector3(0,0,1) if absf(out.x)>0.5 else Vector3(1,0,0)
	var thin := Vector3(0.09,0,0) if absf(out.x)>0.5 else Vector3(0,0,0.09)
	for side in [-1.0,1.0]: frame.append(piece(centre+across*side*PANE.x*0.5,thin+Vector3(0,PANE.y+0.1,0)+across*0.07,FRAME,false))
	for side in [-1.0,1.0]: frame.append(piece(centre+Vector3(0,side*PANE.y*0.5,0),thin+Vector3(0,0.07,0)+across*(PANE.x+0.1),FRAME,false))
	frame.append(piece(centre,thin+Vector3(0,PANE.y,0)+across*0.05,FRAME,false))
	frame.append(piece(centre+Vector3(0,PANE.y*0.12,0),thin+Vector3(0,0.05,0)+across*PANE.x,FRAME,false))
	piece(at+Vector3(0,SILL-0.03,0)+out*0.12,Vector3(0.3,0.05,0.3)+across*(PANE.x+0.1),Color("8f8a7c"),false)
	var inside := at-out*1.0 if inside_at==Vector3.INF else inside_at
	windows.append({"glass":glass,"frame":frame,"outside":at+out*0.9,"inside":Vector3(inside.x,at.y,inside.z),"upper":upper,"room":room_of(inside,upper),"smashed":false})

func add_door(at: Vector3, turn: float, width: float, height: float, title: String) -> void:
	var door = preload("res://scripts/door.gd").new()
	door.game = game
	door.width = width
	door.height = height
	door.title = title
	door.position = at
	door.rotation.y = turn
	holder.add_child(door)
	game.doors.append(door)
	doors.append(door)

func inner_walls() -> void:
	var hd := DEPTH*0.5
	var inner_z := hd-WALL
	var top0 := FLOOR1-0.2
	var paint := Color("c9bfa6")
	# 1. stāvs: gaiteņa siena ar durvīm uz kabinetu un arestantu telpu; no kabineta durvis uz kanceleju.
	wall(false,HALL_END,-inner_z,inner_z,FLOOR0,top0,INNER,[[3.0,DOOR_W,FLOOR0-0.05,FLOOR0+DOOR_H],[-3.0,DOOR_W,FLOOR0-0.05,FLOOR0+DOOR_H]],paint)
	wall(false,SPLIT,-inner_z,inner_z,FLOOR0,top0,INNER,[[OFFICE_DOOR,DOOR_W,FLOOR0-0.05,FLOOR0+DOOR_H]],paint)
	wall(true,0.0,HALL_END,SPLIT,FLOOR0,top0,INNER,[[-2.0,DOOR_W,FLOOR0-0.05,FLOOR0+DOOR_H]],paint)
	wall(true,0.0,SPLIT,LENGTH*0.5-WALL,FLOOR0,top0,INNER,[[5.5,DOOR_W,FLOOR0-0.05,FLOOR0+DOOR_H]],paint)
	add_door(Vector3(HALL_END,FLOOR0,3.0+DOOR_W*0.5),PI*0.5,DOOR_W,DOOR_H,"Milicijas kabineta durvis")
	add_door(Vector3(HALL_END,FLOOR0,-3.0+DOOR_W*0.5),PI*0.5,DOOR_W,DOOR_H,"Arestantu telpas durvis")
	add_door(Vector3(-2.0-DOOR_W*0.5,FLOOR0,0.0),0.0,DOOR_W,DOOR_H,"Iekšdurvis")
	add_door(Vector3(5.5-DOOR_W*0.5,FLOOR0,0.0),0.0,DOOR_W,DOOR_H,"Iekšdurvis")
	add_door(Vector3(SPLIT,FLOOR0,OFFICE_DOOR+DOOR_W*0.5),PI*0.5,DOOR_W,DOOR_H,"Kancelejas durvis")
	# Mansards: zemās sienas pie jumta (aiz tām jumta stūris), starpsienas ar durvīm.
	var knee_top := EAVE+KNEE*tan(PITCH)-0.2 # nedaudz zem jumta, lai siena neizlien cauri jumtam
	var loft := LENGTH*0.5-KNEE
	var front_holes := FRONT_DORMERS.map(func(x): return [x,DORMER_W-0.1,FLOOR1-0.05,knee_top+0.1])
	var back_holes := BACK_DORMERS.map(func(x): return [x,DORMER_W-0.1,FLOOR1-0.05,knee_top+0.1])
	wall(true,hd-KNEE,-loft,loft,FLOOR1,knee_top,INNER,front_holes,paint)
	wall(true,-hd+KNEE,-loft,loft,FLOOR1,knee_top,INNER,back_holes,paint)
	for end in [-1.0,1.0]: wall(false,end*loft,-(hd-KNEE),hd-KNEE,FLOOR1,knee_top,INNER,[],paint)
	var flat := DEPTH*0.5-(CEILING-EAVE)/tan(PITCH) # līdz šim |z| griesti plakani
	for x in [HALL_END,LOFT_SPLIT]:
		wall(false,x,-flat,flat,FLOOR1,CEILING,INNER,[[0.0,DOOR_W,FLOOR1-0.05,FLOOR1+DOOR_H]],paint)
		for side in [-1.0,1.0]: # zem slīpā jumta — zemāka
			wall(false,x,minf(side*flat,side*(hd-KNEE)),maxf(side*flat,side*(hd-KNEE)),FLOOR1,knee_top,INNER,[],paint)
	add_door(Vector3(HALL_END,FLOOR1,DOOR_W*0.5),PI*0.5,DOOR_W,DOOR_H,"Guļamtelpas durvis")
	add_door(Vector3(LOFT_SPLIT,FLOOR1,DOOR_W*0.5),PI*0.5,DOOR_W,DOOR_H,"Rakstveža dzīvokļa durvis")

func floors_and_stairs() -> void:
	var inner := Rect2(-LENGTH*0.5+WALL,-DEPTH*0.5+WALL,LENGTH-WALL*2,DEPTH-WALL*2)
	var slab := 0.2
	var y := FLOOR1-slab*0.5
	timber(piece(Vector3((inner.position.x+STAIR.x)*0.5,y,0),Vector3(STAIR.x-inner.position.x,slab,inner.size.y),WOOD))
	timber(piece(Vector3((STAIR.y+inner.end.x)*0.5,y,0),Vector3(inner.end.x-STAIR.y,slab,inner.size.y),WOOD))
	timber(piece(Vector3((STAIR.x+STAIR.y)*0.5,y,(STAIR_LOW+inner.end.y)*0.5),Vector3(STAIR.y-STAIR.x,slab,inner.end.y-STAIR_LOW),WOOD))
	timber(piece(Vector3((STAIR.x+STAIR.y)*0.5,y,(inner.position.y+STAIR_HIGH)*0.5),Vector3(STAIR.y-STAIR.x,slab,STAIR_HIGH-inner.position.y),WOOD))
	# Mansarda plakanie griesti tur, kur jumts augstāks par CEILING.
	var flat := (CEILING-EAVE)/tan(PITCH)
	piece(Vector3(0,CEILING+0.06,0),Vector3(LENGTH-flat*2,0.12,DEPTH-flat*2),Color("8a7c66"))
	var rise := FLOOR1-FLOOR0
	var run := STAIR_LOW-STAIR_HIGH
	var ramp := piece(Vector3((STAIR.x+STAIR.y)*0.5,(FLOOR0+FLOOR1)*0.5-0.05,(STAIR_LOW+STAIR_HIGH)*0.5),Vector3(STAIR.y-STAIR.x,0.08,sqrt(rise*rise+run*run)),WOOD)
	ramp.rotation.x = atan2(rise,run)
	ramp.visible = false
	var steps := 18
	for index in range(steps):
		var t := (index+0.5)/steps
		timber(piece(Vector3((STAIR.x+STAIR.y)*0.5,FLOOR0+rise*(index+1)/steps-0.1,STAIR_LOW-run*t),Vector3(STAIR.y-STAIR.x,0.06,run/steps+0.02),WOOD,false))
	for x in [STAIR.x-0.04,STAIR.y+0.04]: piece(Vector3(x,FLOOR1+0.5,(STAIR_LOW+STAIR_HIGH)*0.5+0.4),Vector3(0.06,1.0,run-0.8),Color("4a3b2a"))
	piece(Vector3((STAIR.x+STAIR.y)*0.5,FLOOR1+0.5,STAIR_LOW+0.03),Vector3(STAIR.y-STAIR.x,1.0,0.06),Color("4a3b2a"))
	stair_bottom = Vector3((STAIR.x+STAIR.y)*0.5,FLOOR0,STAIR_LOW+0.6)
	stair_top = Vector3((STAIR.x+STAIR.y)*0.5,FLOOR1,STAIR_HIGH-0.6)

# Četrslīpju jumts: augstums = EAVE + d·tg(PITCH), kur d — attālums no tuvākās ārsienas (gala slīpnēm — no gala sienas).
func roof_height(x: float, z: float) -> float:
	var d := minf(DEPTH*0.5-absf(z),LENGTH*0.5-absf(x))
	return EAVE+d*tan(PITCH)

func in_dormer_hole(x: float, z: float) -> bool:
	var hd := DEPTH*0.5
	for cx in FRONT_DORMERS:
		if absf(x-cx)<DORMER_W*0.5 and z>hd-DORMER_BACK: return true
	for cx in BACK_DORMERS:
		if absf(x-cx)<DORMER_W*0.5 and z< -hd+DORMER_BACK: return true
	return false

func roof() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 0.3
	var x0 := -LENGTH*0.5-OVERHANG
	var z0 := -DEPTH*0.5-OVERHANG
	var nx := int(ceil((LENGTH+OVERHANG*2)/step))
	var nz := int(ceil((DEPTH+OVERHANG*2)/step))
	for ix in range(nx):
		for iz in range(nz):
			var a := Vector2(x0+ix*step,z0+iz*step)
			var b := Vector2(minf(a.x+step,LENGTH*0.5+OVERHANG),minf(a.y+step,DEPTH*0.5+OVERHANG))
			if in_dormer_hole((a.x+b.x)*0.5,(a.y+b.y)*0.5): continue
			var corners := [Vector3(a.x,roof_height(a.x,a.y),a.y),Vector3(b.x,roof_height(b.x,a.y),a.y),Vector3(b.x,roof_height(b.x,b.y),b.y),Vector3(a.x,roof_height(a.x,b.y),b.y)]
			for k in [0,2,1,0,3,2]:
				st.set_uv(Vector2(corners[k].x,corners[k].z)*0.5)
				st.add_vertex(corners[k])
	st.generate_normals()
	var tiles := MeshInstance3D.new()
	tiles.name = "Jumts"
	tiles.mesh = st.commit()
	holder.add_child(tiles)
	var mat := coat(tiles,TILES,0.8).material_override as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := StaticBody3D.new()
	tiles.add_child(body)
	var shape := CollisionShape3D.new()
	shape.shape = tiles.mesh.create_trimesh_shape()
	body.add_child(shape)
	var ridge := roof_height(0,0)
	for x in [-3.2,3.6]: piece(Vector3(x,ridge+0.2,-0.4),Vector3(0.65,1.5,0.65),Color("9a4a38"),false) # skursteņi

# Jumta logi (ar savu jumtiņu): priekšā trīs (kā ielas attēlā), aizmugurē divi (pieņēmums).
func dormers() -> void:
	var hd := DEPTH*0.5
	var face_d := 0.45
	var top_front := FLOOR1+2.45
	var top_back := roof_height(0,hd-DORMER_BACK)-0.05
	for side in [1.0,-1.0]:
		for cx in (FRONT_DORMERS if side>0 else BACK_DORMERS):
			var face_z: float = side*(hd-face_d)
			var holes := window_holes(FLOOR1,[cx])
			wall(true,face_z,cx-DORMER_W*0.5,cx+DORMER_W*0.5,EAVE-0.2,top_front,0.14,holes,PLASTER)
			add_window(Vector3(cx,FLOOR1,face_z+side*0.05),Vector3(0,0,side),true,Vector3(cx,FLOOR1,side*(hd-KNEE-1.0)))
			for edge in [-1.0,1.0]: # vaigi: ārpusē līdz zemajai sienai pilnā augstumā, iekšpusē tikai virs tās (griestu krāsā)
				var len_out := KNEE-face_d
				coat(piece(Vector3(cx+edge*DORMER_W*0.5,(EAVE-0.2+top_back)*0.5,side*(hd-face_d-len_out*0.5)),Vector3(0.14,top_back-EAVE+0.2,len_out),PLASTER),PLASTER)
				var len_in := DORMER_BACK-KNEE
				var low := EAVE+KNEE*tan(PITCH)-0.2
				coat(piece(Vector3(cx+edge*DORMER_W*0.5,(low+top_back)*0.5,side*(hd-KNEE-len_in*0.5)),Vector3(0.14,top_back-low,len_in),Color("8a7c66")),Color("8a7c66"))
			var cap := piece(Vector3(cx,(top_front+top_back)*0.5+0.12,side*(hd-face_d-(DORMER_BACK-face_d)*0.5)),Vector3(DORMER_W+0.4,0.12,DORMER_BACK-face_d+0.5),TILES)
			cap.rotation.x = side*atan2(top_back-top_front,DORMER_BACK-face_d)
			coat(cap,TILES,0.8)

func furnish() -> void:
	var desk := func(at: Vector3, turn: float):
		var top := piece(at+Vector3(0,0.76,0),Vector3(1.4,0.05,0.8),Color("5a4632"),false)
		top.rotation.y = turn
		for corner in [Vector2(-0.62,-0.32),Vector2(0.62,-0.32),Vector2(-0.62,0.32),Vector2(0.62,0.32)]:
			piece(at+Basis(Vector3.UP,turn)*Vector3(corner.x,0.38,corner.y),Vector3(0.06,0.74,0.06),Color("4a3a2a"))
	# Milicijas kabinets.
	desk.call(Vector3(-1.8,FLOOR0,3.6),0.0)
	piece(Vector3(0.45,FLOOR0+0.95,1.6),Vector3(0.6,1.9,1.4),Color("4f3e2c"))       # skapis
	timber(piece(Vector3(-4.5,FLOOR0+0.7,0.9),Vector3(0.4,1.4,1.6),WOOD))           # ieroču statne
	piece(Vector3(0.3,FLOOR0+0.55,5.0),Vector3(0.9,1.1,0.6),Color("6c6c68"))        # seifs
	# Arestantu telpa: soli.
	for z in [-5.3,-1.0]: timber(piece(Vector3(-2.0,FLOOR0+0.25,z),Vector3(5.0,0.08,0.45),WOOD))
	# Kanceleja (1. stāvā): rakstāmgaldi ar rakstāmmašīnām, dokumentu plaukts pie gala sienas.
	for x in [4.6,7.0]:
		desk.call(Vector3(x,FLOOR0,2.4),0.0)
		piece(Vector3(x,FLOOR0+0.85,2.3),Vector3(0.45,0.16,0.35),Color("202020"),false)
	timber(piece(Vector3(9.75,FLOOR0+0.85,1.6),Vector3(0.45,1.7,2.4),WOOD))
	for shelf in range(3): piece(Vector3(9.65,FLOOR0+0.35+shelf*0.45,1.6),Vector3(0.35,0.3,2.1),Color("c9bfa3"),false)
	# 0.99.35 (lietotājs: „izpildkomitejā vajag Ļeņina bildi un Staļina bisti”; lietotāja atsūtītie modeļi): Ļeņina portrets
	# rāmī milicijas kabinetā un kancelejā (pie starpsienas, virs galdu augstuma), Staļina krūšutēls uz postamenta kancelejā
	# starp fasādes logiem, ar seju pret istabu.
	var portrait: Mesh = load("res://assets/models/props/lenin_portrait.res")
	for x in [-0.6,3.0]:
		var picture := MeshInstance3D.new()
		picture.name = "LeninaPortrets"
		picture.mesh = portrait
		picture.position = Vector3(x,FLOOR0+1.5,INNER*0.5+0.03)
		picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(picture)
	coat(piece(Vector3(3.6,FLOOR0+0.5,5.5),Vector3(0.42,1.0,0.42),Color("5a4632")),Color("5a4632"),0.6) # postaments
	var bust := MeshInstance3D.new()
	bust.name = "StaļinaBiste"
	bust.mesh = load("res://assets/models/props/stalin_bust.res")
	bust.position = Vector3(3.6,FLOOR0+1.0,5.5)
	bust.rotation.y = PI
	bust.scale = Vector3.ONE*0.85
	holder.add_child(bust)
	# Rakstveža dzīvoklis (mansardā): galds, divas gultas, plīts.
	desk.call(Vector3(5.2,FLOOR1,1.4),0.0)
	for z in [-3.2,-2.1]: timber(piece(Vector3(7.6,FLOOR1+0.25,z),Vector3(1.9,0.5,0.9),WOOD))
	piece(Vector3(4.3,FLOOR1+0.8,-3.3),Vector3(1.2,1.6,0.9),Color("a69c8a"))        # plīts
	# Mansards: gultas guļamtelpā, krāsns.
	# 0.99.35 (lietotāja atsūtītais modelis „hospital-bed”): dzelzs gultas ar matraci, palagu un spilvenu vecās lāviņu-kastes
	# vietā. Zem gultas ir brīva vieta (matrača apakša 0,35 m) — tur palien paslēpušies (scenario_kabile.gd hide_all()).
	# Spilvens pret istabas vidu: guļošais (prone) ir ar galvu pret istabas vidu (scenario_kabile.gd place_defenders()).
	# Sadursmes kaste — tikai matrača līmenī, lai lodes trāpa gultai, bet apakšā var palīst.
	var bed_mesh: Mesh = load("res://assets/models/props/iron_bed.res")
	for row in [-1,1]:
		for col in range(4):
			var at := Vector3(-4.2+col*1.75,FLOOR1,row*2.9)
			var bed := MeshInstance3D.new()
			bed.name = "Gulta"
			bed.mesh = bed_mesh
			bed.position = at
			bed.rotation.y = PI if row>0 else 0.0
			holder.add_child(bed)
			piece(at+Vector3(0,BED_TOP-0.11,0),Vector3(0.86,0.2,1.8),WOOD).visible = false
	piece(Vector3(2.3,FLOOR1+0.9,-2.0),Vector3(0.9,1.8,0.9),Color("a69c8a"))

func window_near(global: Vector3) -> Dictionary:
	for window in windows:
		if window.upper: continue
		for side in ["outside","inside"]:
			var spot: Vector3 = holder.to_global(window[side])
			if Vector2(global.x-spot.x,global.z-spot.z).length()<WINDOW_REACH and absf(global.y-spot.y)<1.2: return window
	return {}

func smash(window: Dictionary) -> void:
	if window.smashed: return
	window.smashed = true
	window.glass.shatter()
	for part in window.frame: part.hide()

func window_action(body: Node3D) -> bool:
	var window := window_near(body.global_position)
	if window.is_empty(): return false
	if not window.smashed:
		smash(window)
		game.message("Logs izgāzts ar visu rāmi.")
		return true
	var outside: Vector3 = holder.to_global(window.outside)
	var inside: Vector3 = holder.to_global(window.inside)
	var from_out: bool = body.global_position.distance_to(outside)<body.global_position.distance_to(inside)
	body.global_position = (inside if from_out else outside)+Vector3.UP*0.05
	game.message("Tu iekāp pa logu — %s." % window.room if from_out else "Tu izkāp pa logu ārā.")
	return true

func window_hint(global: Vector3) -> String:
	var window := window_near(global)
	if window.is_empty(): return ""
	return "Izgāzt logu" if not window.smashed else "Kāpt pa logu"

# Jauna misija (scenario_kabile.gd start()): logi atkal veseli.
func mend() -> void:
	for window in windows:
		window.smashed = false
		window.glass.restore(false)
		for part in window.frame: part.show()

func save_data() -> Array:
	return windows.map(func(window): return window.smashed)

func restore(data: Variant) -> void:
	if not data is Array or data.size()!=windows.size(): return
	for index in range(windows.size()):
		if data[index] is bool and data[index]: smash(windows[index])

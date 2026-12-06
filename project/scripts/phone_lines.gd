extends Node3D
# 0.99.35 (lietotājs: „telefona stabiem ar vadiem jābūt labi redzamiem, vadus pārgriež ar griezējiem”): telefona līnijas no
# pagastmājas gar ceļiem uz Kuldīgu un Sabili (scenario_kabile.gd build_phone_lines()).
# Stabs: lietotāja atsūtītā „telephone-pole-scene” (Sketchfab) koka stabs ar traversu un četriem stikla izolatoriem, samazināts
# līdz 7 m (assets/models/props/telephone_pole.res, tests/import_props.gd). Vadi tiek veidoti šeit: katrs vads ir tieva caurule
# (tuvumā) un līnija, kas vienmēr ir vismaz pikseli plata (tālumā tieva caurule pazustu). Stabu atstarpe, attālums no ceļa un
# vadu nokare — spēles iecere (lauku telefona līnijas ~40–50 m starp stabiem).
# Griešana: griezējs pie staba (CUT_STAND m no tā) uzkāpj stabā (scenario_kabile.gd pose_cutters()), augšā novelk vadus līdz
# rokām (vads nolīkst līdz viņam) un pārgriež; pārgrieztie vadi nokarājas no abiem stabiem līdz zemei.
const POLE_GAP := 45.0
const SIDE := 7.0              # līnija tik metrus blakus ceļam
const FIRST_POLE := 14.0       # pirmais stabs tik tālu no pagastmājas sienas
const WIRE_Y := 6.66           # izolatoru virsa (modelī)
const INSULATORS := [-1.03,-0.51,0.48,0.91] # izolatori gar traversu (modelī)
const SAG := 0.012             # nokare: daļa no laiduma garuma
const SEGMENTS := 14
const WIRE_R := 0.011
const CUT_STAND := 0.9          # 0.99.37: griezējs stāv pie paša staba (kāpj augšā), nevis 3 m nostāk
const HAND := 1.45             # roku augstums, līdz kuram novelk vadus
const WALL_Y := 3.25           # vadu ievads pagastmājas sienā
var game: Node3D
var lines := {}                # atslēga -> {"poles","tangents","anchors","cut_at","stand","static","live","progress","hand","cut"}
var tube_mat: StandardMaterial3D
var line_mat: StandardMaterial3D

func _init() -> void:
	name = "TelefonaLinijas"
	tube_mat = StandardMaterial3D.new()
	tube_mat.albedo_color = Color(0.13,0.12,0.11)
	tube_mat.metallic = 0.6
	tube_mat.roughness = 0.5
	line_mat = StandardMaterial3D.new()
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_mat.albedo_color = Color(0.10,0.10,0.10)

func clear() -> void:
	for child in get_children(): child.queue_free()
	lines.clear()

# path — punkti pasaules telpā (pirmais — pagastmājas siena, kur vadi ieiet ēkā); cut_near — vieta, kur vadus griež.
# Atgriež vietu, kur jāstāv griezējam.
func build(key: String, path: Array, wall: Vector3, cut_near: Vector3) -> Vector3:
	var pole_mesh: Mesh = load("res://assets/models/props/telephone_pole.res")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	# Līnija paralēli ceļam: katru punktu (izņemot sienu) pabīda SIDE m vienā pusē.
	var route: Array[Vector3] = [wall]
	for index in range(1,path.size()):
		var before: Vector3 = path[index-1]; var after: Vector3 = path[mini(index+1,path.size()-1)]
		var along := Vector3(after.x-before.x,0,after.z-before.z).normalized()
		route.append(path[index]+along.cross(Vector3.UP)*SIDE)
	var poles: Array[Vector3] = []
	var tangents: Array[Vector3] = []
	var walked := 0.0
	var next_at := FIRST_POLE
	for index in range(route.size()-1):
		var a: Vector3 = route[index]; var b: Vector3 = route[index+1]
		var span := Vector2(b.x-a.x,b.z-a.z).length()
		while next_at<=walked+span:
			var p: Vector3 = a.lerp(b,(next_at-walked)/maxf(span,0.01))
			p = game.landscape.world(game.landscape.nearest_open(game.landscape.cell(p)))
			poles.append(p)
			next_at += POLE_GAP
		walked += span
	# Virziens katrā stabā: no iepriekšējā uz nākamo (traversa — šķērsām).
	for index in range(poles.size()):
		var from: Vector3 = poles[index-1] if index>0 else wall
		var to: Vector3 = poles[index+1] if index+1<poles.size() else poles[index]+(poles[index]-from)
		var t := Vector3(to.x-from.x,0,to.z-from.z).normalized()
		tangents.append(t)
	var anchors: Array = [] # katram stabam 4 punkti; 0. — siena
	var wall_t := Vector3(poles[0].x-wall.x,0,poles[0].z-wall.z).normalized()
	var wall_points: Array = []
	for offset in INSULATORS: wall_points.append(Vector3(wall.x,0,wall.z)+wall_t.cross(Vector3.UP)*float(offset)*0.22+Vector3.UP*(wall.y))
	anchors.append(wall_points)
	var placed: Array[Transform3D] = []
	for index in range(poles.size()):
		var t: Vector3 = tangents[index]
		var across := t.cross(Vector3.UP).normalized()
		var lean := Basis(t,rng.randf_range(-0.02,0.02))*Basis(across,rng.randf_range(-0.015,0.015))
		var basis := lean*Basis(t,Vector3.UP,across)
		var place := Transform3D(basis,poles[index]-Vector3.UP*0.25) # stabs ierakts zemē
		placed.append(place)
		var tops: Array = []
		for offset in INSULATORS: tops.append(place*Vector3(0,WIRE_Y,float(offset))) # mezgls ir pasaules sākumpunktā
		anchors.append(tops)
	# Visi līnijas stabi — viena MultiMesh (zīmēšanas izsaukumu skaits nav atkarīgs no stabu skaita).
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = pole_mesh
	many.instance_count = placed.size()
	for index in range(placed.size()): many.set_instance_transform(index,placed[index])
	var stand_poles := MultiMeshInstance3D.new()
	stand_poles.name = "Stabi"
	stand_poles.multimesh = many
	add_child(stand_poles)
	# Griežamais laidums: no staba, kas tuvākais griešanas vietai, uz nākamo (prom no ciema).
	var cut_at := 1
	for index in range(1,poles.size()-1):
		if Vector2(poles[index].x-cut_near.x,poles[index].z-cut_near.z).length()<Vector2(poles[cut_at].x-cut_near.x,poles[cut_at].z-cut_near.z).length(): cut_at = index
	var stand: Vector3 = poles[cut_at]+(poles[cut_at+1]-poles[cut_at]).normalized()*CUT_STAND
	stand = game.landscape.on_ground(Vector3(stand.x,0,stand.z))
	var line := {"poles":poles,"tangents":tangents,"anchors":anchors,"cut_at":cut_at+1,"stand":stand,"progress":0.0,"hand":stand+Vector3.UP*HAND,"cut":false}
	line.static = MeshInstance3D.new(); line.static.name = "Vadi"; add_child(line.static)
	line.live = MeshInstance3D.new(); line.live.name = "GriezamieVadi"; add_child(line.live)
	for node in [line.static,line.live]: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lines[key] = line
	rebuild_static(line)
	rebuild_live(line)
	return stand

# Laidums i: no anchors[i] uz anchors[i+1] (anchors[0] — siena); cut_at — griežamā laiduma numurs.
func rebuild_static(line: Dictionary) -> void:
	var wires: Array = []
	for span in range(line.anchors.size()-1):
		if span==line.cut_at: continue
		for k in range(INSULATORS.size()): wires.append(hang(line.anchors[span][k],line.anchors[span+1][k]))
	line.static.mesh = wire_mesh(wires)

# Griežamais laidums: vesels, novilkts līdz rokām (progress 0..1) vai pārgriezts.
func rebuild_live(line: Dictionary) -> void:
	var a_list: Array = line.anchors[line.cut_at]
	var b_list: Array = line.anchors[line.cut_at+1]
	var wires: Array = []
	var stand: Vector3 = line.stand
	var t_dir: Vector3 = (b_list[0]-a_list[0]); t_dir.y = 0; t_dir = t_dir.normalized()
	var across := t_dir.cross(Vector3.UP)
	for k in range(INSULATORS.size()):
		var a: Vector3 = a_list[k]; var b: Vector3 = b_list[k]
		if line.cut:
			# Nokarājas: no staba gar to lejup līdz zemei, gals guļ sniegā; garais gals nokrīt līdz griešanas vietai.
			var foot_a: Vector3 = game.landscape.on_ground(a+t_dir*0.6+across*float(INSULATORS[k])*0.2,0.02)
			wires.append(bezier(a,Vector3(a.x,foot_a.y+1.2,a.z)+t_dir*0.2,foot_a,10)+[game.landscape.on_ground(foot_a+t_dir*1.2+across*0.1*k,0.02)])
			var end_b: Vector3 = game.landscape.on_ground(stand+t_dir*0.4+across*float(INSULATORS[k])*0.25,0.02)
			var mid: Vector3 = b.lerp(end_b,0.55); mid.y = end_b.y+0.15
			wires.append(bezier(b,mid,end_b,SEGMENTS))
			continue
		var f := smoothstep(0.0,1.0,float(line.progress))
		if f<=0.001:
			wires.append(hang(a,b))
			continue
		var length := Vector2(b.x-a.x,b.z-a.z).length()
		var t0 := clampf(CUT_STAND/maxf(length,0.1),0.02,0.98)
		var natural: Vector3 = a.lerp(b,t0)-Vector3.UP*SAG*length*4.0*t0*(1.0-t0)
		var held: Vector3 = line.hand+across*float(INSULATORS[k])*0.05
		var p: Vector3 = natural.lerp(held,f)
		var first: Array = hang(a,p,6)
		var second: Array = hang(p,b,SEGMENTS)
		second.remove_at(0)
		wires.append(first+second)
	line.live.mesh = wire_mesh(wires)

func set_progress(key: String, progress: float, hand: Vector3) -> void:
	if not lines.has(key): return
	var line: Dictionary = lines[key]
	if line.cut: return
	progress = clampf(progress,0.0,1.0)
	if is_equal_approx(progress,float(line.progress)) and hand.distance_to(line.hand)<0.02: return
	line.progress = progress
	line.hand = hand if progress>0.0 else line.stand+Vector3.UP*HAND
	rebuild_live(line)

func cut(key: String) -> void:
	if not lines.has(key) or lines[key].cut: return
	lines[key].cut = true
	rebuild_live(lines[key])

func reset() -> void:
	for key in lines:
		lines[key].cut = false; lines[key].progress = 0.0
		rebuild_live(lines[key])

func stand(key: String) -> Vector3:
	return lines[key].stand if lines.has(key) else Vector3.INF

# Stabs, pie kura griež (griezējs stāv ar seju pret to).
func cut_pole(key: String) -> Vector3:
	return lines[key].poles[int(lines[key].cut_at)-1] if lines.has(key) else Vector3.INF

# Virziens no griežamā staba uz nākamo (pa līniju prom no ciema): tajā pusē griezējs kāpj.
func cut_side(key: String) -> Vector3:
	if not lines.has(key): return Vector3.BACK
	var poles: Array = lines[key].poles
	var at := int(lines[key].cut_at)
	var d: Vector3 = (poles[mini(at,poles.size()-1)]-poles[at-1])*Vector3(1,0,1)
	return d.normalized() if d.length()>0.1 else Vector3.BACK

func pole_positions(key: String) -> Array:
	return lines[key].poles if lines.has(key) else []

# --- Ģeometrija ---

func hang(a: Vector3, b: Vector3, segments: int = SEGMENTS) -> Array:
	var points: Array = []
	var sag := SAG*Vector2(b.x-a.x,b.z-a.z).length()
	for i in range(segments+1):
		var t := float(i)/float(segments)
		points.append(a.lerp(b,t)-Vector3.UP*sag*4.0*t*(1.0-t))
	return points

func bezier(a: Vector3, c: Vector3, b: Vector3, segments: int) -> Array:
	var points: Array = []
	for i in range(segments+1):
		var t := float(i)/float(segments)
		points.append(a*(1.0-t)*(1.0-t)+c*2.0*t*(1.0-t)+b*t*t)
	return points

# Vadi kā četrstūra caurules (tuvumā) + līnijas (vienmēr redzamas tālumā). Virsotnes — šī mezgla telpā (tas stāv 0 punktā).
func wire_mesh(wires: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if wires.is_empty(): return mesh
	var tube := SurfaceTool.new()
	tube.begin(Mesh.PRIMITIVE_TRIANGLES)
	var strokes := PackedVector3Array()
	for wire in wires:
		for i in range(wire.size()-1):
			var a: Vector3 = to_local(wire[i]); var b: Vector3 = to_local(wire[i+1])
			strokes.append(a); strokes.append(b)
			var dir := (b-a).normalized()
			var side := dir.cross(Vector3.UP)
			if side.length_squared()<0.001: side = dir.cross(Vector3.RIGHT)
			side = side.normalized()*WIRE_R
			var up := dir.cross(side).normalized()*WIRE_R
			var ring := [side,up,-side,-up]
			for j in range(4):
				var o1: Vector3 = ring[j]; var o2: Vector3 = ring[(j+1)%4]
				var n := (o1+o2).normalized()
				tube.set_normal(n); tube.add_vertex(a+o1); tube.set_normal(n); tube.add_vertex(b+o1); tube.set_normal(n); tube.add_vertex(b+o2)
				tube.set_normal(n); tube.add_vertex(a+o1); tube.set_normal(n); tube.add_vertex(b+o2); tube.set_normal(n); tube.add_vertex(a+o2)
	tube.set_material(tube_mat)
	mesh = tube.commit()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = strokes
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES,arrays)
	mesh.surface_set_material(mesh.get_surface_count()-1,line_mat)
	return mesh

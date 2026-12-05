extends CharacterBody3D

var game: Node3D
var colleague_search_left:=0.0
var colleague_look_left:=0.0
var colleague_look:=Vector3.ZERO
var route: Array[Vector3] = []
var waypoint := 0
var suspicion := 0.0
# Stāvokli maina daudzas vietas (squad.gd, scenario.gd). Kas nometis ieroci un bēg (routed), tam pavēles vairs nepienāk;
# "PATROL" piešķir tikai misijas sākums — tas bēgli atgriež ierindā.
var state := "PATROL":
	set(value):
		if routed:
			if value!="PATROL": return
			come_back()
		state = value
var last_seen := Vector3.ZERO
var lost_time := 0.0
var facing := Vector3.FORWARD
var model: Node3D
var cone: MeshInstance3D
var health := 100
var dead := false
var smoking: Node3D
var phase := 0.0
var burst_left := 0
var shot_count := 0
var fire_timer := 1.8
var challenged := false
var report_timer := 0.0
var tactic_timer := 0.0
var cover_target := Vector3.ZERO
var flank_reach := 18.0 # cik tālu no pretinieka ir apiešanas punkts (scenario.gd, guard_tactics())
var flank_side := 0.0   # -1 vai 1: no kuras puses apiet; 0 — pēc sarga numura; mazs skaitlis (±0,05) — gandrīz taisni uz priekšu
const FALLBACK_STEP := 30.0 # viens atkāpšanās pārskrējiens
var path_goal := Vector3.ZERO
var path_points: Array[Vector3] = []
var path_timer := 0.0
var kneel_left := 0.0 # tik ilgi vēl tup aizsegā (aiz mašīnas pēc izlēkšanas)
# Demo misijā sargi nepamet sētas aizsardzības loku (game.gd defense_point(), 100 m ap sētu). Kliģenes palīgspēkiem, kas
# izlēkuši no mašīnas ceļā, tas nedrīkst attiekties: citādi katru taktisko mērķi pārceļ uz loka malu pie ciema, un visi
# iet uz ciemu, lai kāds būtu rīkojums (kļūda līdz 0.99.4 — tāpēc palīgspēki rīkojās haotiski).
var free_range := false
var hold_at := Vector3.INF # stāvoklī COVER paliek tieši šeit (aiz mašīnas vai kur nogūlies), nevis meklē citu aizsegu
var via_car := false # pašreizējais mērķis ir starppunkts gar mašīnas galu
var stuck_time := 0.0
var detour_left := 0.0 # tik ilgi vēl apiet šķērsli, kurā iestrēdzis (stāvoša mašīna ceļā)
var detour_way := Vector3.ZERO
var detour_side := 1.0
var prone_left := 0.0 # tik ilgi vēl guļ (pēc pārskrējiena; scenario.gd reserve_drill()) — tikai stāvot uz vietas stāvoklī COVER
const Ballistics := preload("res://scripts/ballistics.gd")
# --- Iznīcinātāja („istrebiķeļa”) morāle (lietotāja norāde, 0.99.10) ---
# Palicis viens vai pret pārspēku, bieži nomet ieroci un bēg. Skaitļi ir autora izvēle:
const FLEE_CHANCE := 0.6   # „bieži”: iespēja, ka nometīs ieroci, kad apstākļi iestājas un katru reizi, kad pēc tam ievainots
const FRIEND_RADIUS := 80.0 # tik tuvu jābūt citam bruņotam savējam, lai nebūtu „viens”
const FOE_RADIUS := 150.0   # tik tālu skaita pretiniekus
const FLEE_SPEED := 4.2
const FLEE_TIME := 14.0     # tik ilgi skrien, tad ir prom (pazūd no kaujas)
const MORALE_CHECK := 1.0
var routed := false        # nometis ieroci un bēg (state=="FLEE") vai jau aizbēdzis (fled)
var fled := false          # aizbēdzis: kaujā vairs nepiedalās; visur skaitās kā izsists (dead), bet līķa nav
var drop_at := Vector3.INF # kur guļ nomestais ierocis (kit.gd)
var flee_left := 0.0
# Bites (insects.gd, 0.99.18): sakaitināta stropa bites sasniegušas sargu — viņš ar visu ieroci skrien prom no stropa,
# līdz ir tālāk par BEE_CLEAR metriem, tad atsāk savu darbu. Saglabājumā netiek iekļauts.
var bee_from := Vector3.INF
const BEE_CLEAR := 65.0
func bee_step(delta: float) -> bool:
	var away: Vector3 = position-bee_from; away.y = 0
	if away.length()>BEE_CLEAR:
		bee_from = Vector3.INF
		return false
	if away.length()<0.1: away = -facing
	run_along(away.normalized(),delta)
	return true
var morale_timer := 0.0
var morale_rolled := false
var morale_roll := -1.0    # testiem: >=0 aizstāj nejaušo skaitli
# 0.99.11 (lietotāja norāde): dažreiz nevis bēg, bet paslēpjas — krūmos, grāvī, istabas stūrī. Skaitļi ir autora izvēle:
const HIDE_SHARE := 0.35   # „dažreiz”: no tiem, kas nomet ieroci, tik liela daļa slēpjas
const HIDE_REACH := 60.0   # tālāk par tik slēptuvi nemeklē
const HIDE_TIME := 25.0    # ja tik ilgi nav ticis līdz slēptuvei, paliek, kur ir
const ROOM_CORNERS := [Vector3(18.6,0,-23.4),Vector3(26.4,0,-23.4)] # sētas mājas / ciema padomes istabas tālie stūri
var hide_at := Vector3.INF # slēptuve, uz kuru skrien
var hide_kind := ""        # "bush", "ditch", "room"
var cowering := false      # paslēpies: kaujā nepiedalās (skaitās izsists, dead), bet ir redzams — tup vai guļ slēptuvē
var hide_roll := -1.0      # testiem
const TREMBLE := 0.006     # rad: drebēšanas plašums (0.99.35, lietotājs: „lai tik ļoti netrīc” — bija 0,022 rad, ~6 reizes sekundē)
var tremble := 0.0
var hide_path: Array[Vector3] = []
var hide_path_timer := 0.0

func hideouts() -> Array:
	var spots := []
	for bush in game.bushes: spots.append({"at":bush,"kind":"bush"})
	var ditches = game.landscape.get("ditches")
	if ditches is Array:
		for line in ditches:
			var best := Vector2.INF
			for point in line:
				if best==Vector2.INF or point.distance_squared_to(Vector2(position.x,position.z))<best.distance_squared_to(Vector2(position.x,position.z)): best = point
			if best!=Vector2.INF: spots.append({"at":Vector3(best.x,0,best.y),"kind":"ditch"})
	for corner in ROOM_CORNERS: spots.append({"at":corner,"kind":"room"})
	return spots

# Tuvākā slēptuve, kas nav pretinieka pusē; tukša vārdnīca, ja tādas nav.
func pick_hideout() -> Dictionary:
	var best := {}
	var best_distance := HIDE_REACH
	var threat: float = Vector2(position.x-last_seen.x,position.z-last_seen.z).length()
	for spot in hideouts():
		var at: Vector3 = spot.at
		var distance: float = Vector2(at.x-position.x,at.z-position.z).length()
		var from_threat: float = Vector2(at.x-last_seen.x,at.z-last_seen.z).length()
		if distance<best_distance and from_threat>10.0 and from_threat>=threat*0.6:
			best = spot; best_distance = distance
	return best

# Ticis slēptuvē: krūmos un istabas stūrī notupstas, grāvī noguļas.
func settle() -> void:
	cowering = true
	dead = true # kaujas loģikai izsists; lodes viņu joprojām ķer (take_damage())
	collision_layer = 4
	velocity = Vector3.ZERO
	model.set_meta("prone",hide_kind=="ditch")
	model.set_meta("gait_speed",0.0)

# Paslēpies: tup (grāvī guļ) un dreb.
func cower_step(delta: float) -> void:
	game.art.animate(model,phase,0,hide_kind!="ditch",false,0,0,false,delta)
	tremble += delta
	# 0.99.35: viegla drebuļu lēkme ik pa brīdim (ne nepārtraukta kratīšanās); guļus (zem gultas, grāvī) — tikai
	# niecīga plecu kustība ap vertikāli, lai ķermenis nelec caur gultu un zemi.
	var bout := smoothstep(0.35,1.0,sin(tremble*0.9)*0.5+0.5)
	var shake := TREMBLE*bout
	model.rotation.y = atan2(-facing.x,-facing.z)+sin(tremble*17.0)*shake*(0.4 if hide_kind=="ditch" else 0.8)
	model.rotation.x = 0.0 if hide_kind=="ditch" else sin(tremble*21.0)*shake
	model.rotation.z = 0.0 if hide_kind=="ditch" else sin(tremble*19.0+1.3)*shake*0.7

func hide_step(delta: float) -> void:
	flee_left -= delta
	var gap: Vector3 = hide_at-position; gap.y = 0
	if flee_left<=0.0 or gap.length()<0.9:
		settle()
		return
	for door in game.doors:
		if not door.opened and position.distance_to(door.center())<2.2: door.set_open(true)
	hide_path_timer -= delta
	if hide_path_timer<=0.0:
		hide_path = game.landscape.path(position,hide_at)
		hide_path_timer = 1.2
	while not hide_path.is_empty() and Vector2(position.x-hide_path[0].x,position.z-hide_path[0].z).length()<0.7: hide_path.pop_front()
	var next: Vector3 = hide_path[0] if not hide_path.is_empty() else hide_at
	var way: Vector3 = next-position; way.y = 0
	if way.length()<0.05: way = gap
	run_along(way.normalized(),delta)
var dropped_gun: Node3D

func militia() -> bool:
	return model!=null and str(model.get_meta("cast",""))=="istrebikelis"

# Trāpījuma iespējas reizinātājs (guard.gd shoot_if_clear(), scenario.gd crossfire()).
func aim_factor() -> float:
	return Ballistics.MILITIA if militia() else 1.0

func friends_near() -> int:
	var count := 0
	for other in game.guards:
		if other!=self and not other.dead and other.visible and not other.riding and not other.routed and other.position.distance_to(position)<FRIEND_RADIUS: count += 1
	return count

func foes_near() -> int:
	var count := 0
	if game.combat.health>0 and game.player.position.distance_to(position)<FOE_RADIUS: count += 1
	if game.scenario!=null and game.scenario.has_method("living") and game.scenario.running():
		for ally in game.scenario.living():
			if not ally.civilian and ally.position.distance_to(position)<FOE_RADIUS: count += 1
	return count

# Viens vai pret pārspēku (pretinieku vairāk nekā savējo kopā ar viņu pašu).
func shaken() -> bool:
	var friends := friends_near()
	return friends==0 or foes_near()>friends+1

func morale(delta: float) -> void:
	if routed or not militia() or not game.squad.hostile or state=="PATROL": return
	morale_timer -= delta
	if morale_timer>0.0: return
	morale_timer = MORALE_CHECK
	if not shaken(): morale_rolled = false
	elif not morale_rolled: waver()

func waver() -> void:
	morale_rolled = true
	if (morale_roll if morale_roll>=0.0 else 1.0 if game.test_mode else randf())<FLEE_CHANCE: flee() # automātiskajos testos bēg tikai tad, kad tests to liek

# Ielādējot saglabājumu (game.gd load_game()).
func restore_flight(drop: Vector3, left: float, gone: bool, hideout: Vector3 = Vector3.INF, kind: String = "") -> void:
	flee(true)
	hide_at = hideout; hide_kind = kind
	drop_at = drop
	if is_instance_valid(dropped_gun): dropped_gun.global_position = game.landscape.on_ground(drop,0.06)
	flee_left = left
	if gone and hideout!=Vector3.INF: settle()
	elif gone: escape()

func flee(quiet: bool = false) -> void:
	if routed or dead: return
	state = "FLEE"
	routed = true
	flee_left = FLEE_TIME
	drop_at = position
	burst_left = 0
	prone_left = 0.0; kneel_left = 0.0; hold_at = Vector3.INF
	cone.hide()
	var gun: Node3D = model.get_node_or_null("Torso/Weapon")
	if gun!=null:
		dropped_gun = gun.duplicate()
		game.add_child(dropped_gun)
		dropped_gun.global_position = game.landscape.on_ground(position+facing*0.6,0.06)
		dropped_gun.rotation = Vector3(0,randf()*TAU,PI*0.5) # guļ uz sāniem
		gun.hide()
	model.set_meta("equipment",3); model.set_meta("back_primary",false) # art.gd animate(): 3 — tukšas rokas
	# Dažreiz nevis bēg, bet slēpjas tuvākajos krūmos, grāvī vai istabas stūrī.
	if not quiet and (hide_roll if hide_roll>=0.0 else 1.0 if game.test_mode else randf())<HIDE_SHARE:
		var spot := pick_hideout()
		if not spot.is_empty():
			hide_at = game.landscape.on_ground(spot.at,0.1); hide_kind = spot.kind
			flee_left = HIDE_TIME
	if not quiet: game.message("Iznīcinātājs nomet ieroci un slēpjas!" if hide_at!=Vector3.INF else "Iznīcinātājs nomet ieroci un bēg!")

# Aizbēdzis: no kaujas prom. dead = true, lai visa kaujas loģika (mērķi, uzdevumi, palīgspēku skaits) viņu vairs neskaita.
func escape() -> void:
	fled = true
	dead = true
	collision_layer = 0
	velocity = Vector3.ZERO
	hide()

func come_back() -> void:
	routed = false; fled = false; drop_at = Vector3.INF; morale_rolled = false; flee_left = 0.0
	hide_at = Vector3.INF; hide_kind = ""; cowering = false; hide_path.clear()
	if model!=null:
		model.rotation.x = 0.0; model.rotation.z = 0.0
		model.set_meta("prone",false)
		model.remove_meta("equipment"); model.remove_meta("back_primary")
	if is_instance_valid(dropped_gun): dropped_gun.queue_free()
	dropped_gun = null
	var gun: Node3D = model.get_node_or_null("Torso/Weapon") if model!=null else null
	if gun!=null: gun.show()
	show()

func flee_step(delta: float) -> void:
	if hide_at!=Vector3.INF:
		hide_step(delta)
		return
	flee_left -= delta
	if flee_left<=0.0:
		escape()
		return
	var away: Vector3 = position-last_seen; away.y = 0
	if away.length()<0.1: away = -facing
	run_along(away.normalized(),delta)

func run_along(away: Vector3, delta: float) -> void:
	facing = away
	var goal: Vector3 = game.landscape.on_ground(position+away*20.0)
	velocity.x = away.x*FLEE_SPEED; velocity.z = away.z*FLEE_SPEED
	if position.y>goal.y+0.3 or not is_on_floor(): velocity.y -= 20*delta
	move_and_slide()
	position.y = maxf(position.y,game.landscape.on_ground(position,0.1).y)
	model.rotation.y = atan2(-facing.x,-facing.z)
	phase += delta*FLEE_SPEED*TAU/game.art.Gait.cycle(FLEE_SPEED)
	model.set_meta("gait_speed",FLEE_SPEED)
	model.set_meta("move_local",Vector3(0,0,-FLEE_SPEED))
	model.set_meta("prone",false)
	game.art.animate(model,phase,1.5,false,false,0,0,false,delta)
var hit_roll := -1.0 # testiem: >=0 aizstāj nejaušo skaitli trāpījuma pārbaudē (0 — trāpa vienmēr, 1 — nekad)
var riding := false # sēž braucošā mašīnā (scenario.gd): vietu un virzienu dod scenārijs, pats neko nedara
var ride_wheel := Vector3.INF # vadītājam — stūres centrs
var march_speed := 0.0 # ja lielāks par 0: ar šādu ātrumu iet maršrutu (palīgspēki skrien pa ceļu)
const BLIND_SHOTS_MAX := 6 # tik šāvienu viens sargs iztērē, šaujot uz neredzamu šāvēju
var blind_timer := 2.0
var blind_shots := 0
const AMMO_PPSH := 142 # divi diski
const AMMO_RIFLE := 60
var ammo := -1 # patronu atlikums; -1 — vēl nav izsniegts (ieroča veids zināms tikai pēc modeļa izveides)

func ammo_capacity() -> int:
	var gun: Node = model.get_node_or_null("Torso/Weapon") if model!=null else null
	return AMMO_PPSH if gun!=null and gun.get_meta("weapon_kind","") in ["ppsh","dp27","mp40"] else AMMO_RIFLE

func refill_ammo() -> void:
	ammo = ammo_capacity()

func ammo_left() -> int:
	return ammo_capacity() if ammo<0 else ammo

# Magazīna: PPŠ disks 71, šautenes aptvere 5. Kad tā tukša, sargs pārlādē un pa to laiku nešauj.
const MAGAZINE_PPSH := 71
const MAGAZINE_RIFLE := 5
const RELOAD_PPSH := 3.5
const RELOAD_RIFLE := 2.6
var magazine := -1
var reload_left := 0.0

const MAGAZINE_MP40 := 32
func magazine_capacity() -> int:
	var gun: Node = model.get_node_or_null("Torso/Weapon") if model!=null else null
	if gun!=null and gun.get_meta("weapon_kind","")=="mp40": return MAGAZINE_MP40
	return MAGAZINE_PPSH if ammo_capacity()==AMMO_PPSH else MAGAZINE_RIFLE

# Iztērē vienu patronu; false, ja patronu vairs nav vai sargs pārlādē.
func spend_round() -> bool:
	if ammo<0: refill_ammo()
	if ammo<=0 or reload_left>0.0: return false
	if magazine<0: magazine = mini(magazine_capacity(),ammo)
	ammo -= 1
	magazine -= 1
	if game.scenario!=null and game.scenario.running(): game.scenario.enemy_fired(self) # šāviens atklāj šāvēja vietu (scenario.gd, contacts)
	if magazine<=0 and ammo>0:
		magazine = mini(magazine_capacity(),ammo)
		reload_left = RELOAD_PPSH if ammo_capacity()==AMMO_PPSH else RELOAD_RIFLE
		game.sound.play_at("reload",position,-8)
	return true

func restore_health(value: int) -> void:
	colleague_search_left=0;colleague_look_left=0
	if routed: come_back()
	bee_from = Vector3.INF
	health = value
	dead = health <= 0
	collision_layer = 0 if dead else 4
	if dead:
		cone.hide()
	model.rotation.z = 0
	fire_timer = 1.8
	burst_left = 0
	blind_timer = 2.0;blind_shots = 0
	ammo = -1 # jauna misija vai tests: pilns krājums; ielādējot saglabājumu, atlikumu iestata game.gd
	magazine = -1;reload_left = 0.0
	if smoking!=null:smoking.cancel()
	challenged = false
	path_points.clear()
	tactic_timer = 0

func take_damage(amount: int, from: Vector3 = Vector3.INF) -> void:
	if cowering: # 0.99.12: paslēpušos var nošaut; viņš neatbild un trauksmi neceļ
		health = maxi(0,health-amount)
		game.sound.play_at("hit",position)
		if health==0:
			cowering = false
			collision_layer = 0
			model.rotation.x = 0.0; model.rotation.z = 0.0
		return
	if dead: return
	if smoking!=null:smoking.cancel()
	health = maxi(0, health - amount)
	game.sound.play_at("hit", position)
	game.squad.report(self,game.squad.shot_estimate(self,game.player.position if from==Vector3.INF else from),true) # trāpījums neatklāj šāvēja precīzo vietu; from — šāvējs, ja tas nav spēlētājs
	if health == 0:
		dead = true
		collision_layer = 0
		cone.hide()
	else:
		if model!=null: model.set_meta("hit_flinch",1.0) # 0.99.34: satrūkstas (art.gd animate())
		suspicion = 100
		state = "COVER"
		last_seen = game.squad.last_known
		if militia() and not routed and game.squad.hostile and shaken(): waver() # ievainots un viens — vēlreiz izšķiras

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1|2|4
	floor_snap_length = 0.6
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	model = game.person(self, Color("575b4b"))
	cone = MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(24):
		mesh.surface_add_vertex(Vector3(0, 0.04, 0))
		var a := deg_to_rad(-48 + i * 4)
		var b := deg_to_rad(-48 + (i + 1) * 4)
		mesh.surface_add_vertex(Vector3(sin(b) * 13, 0.04, -cos(b) * 13))
		mesh.surface_add_vertex(Vector3(sin(a) * 13, 0.04, -cos(a) * 13))
	mesh.surface_end()
	cone.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.9, 0.7, 0.25, 0.10)
	cone.material_override = mat
	add_child(cone)
	smoking=preload("res://scripts/smoking.gd").new();smoking.guard=self;smoking.game=game;add_child(smoking)

func can_see_player() -> bool:
	if dead or game.spectating(): return false # kritušu spēlētāju vairs nemeklē
	model.rotation.y=atan2(-facing.x,-facing.z)
	if game.scenario!=null and game.scenario.running(): return game.scenario.guard_sees_player(self) # apvidus misijā — redzamības modelis (sight.gd)
	var offset: Vector3 = game.player.global_position - global_position
	var distance := offset.length()
	var reach := 5.0 if game.player.prone else 8.0 if game.player.crouching else 18.0
	if game.squad.hostile and state in ["COVER","BOUND","REINFORCE","HOUSE"]: reach = 70.0
	if game.landscape.grass_height(game.player.position)>0.9 and (game.player.prone or game.player.crouching): reach *= 0.5
	if game.landscape.has_method("young_stand") and game.landscape.young_stand(game.player.position.x,game.player.position.z): reach *= 0.5 # jaunaudze aizsedz arī stāvošu
	if game.in_cover() and game.player.crouching:
		reach = 3.0
	if distance > reach or distance < 0.01:
		return false
	if view_direction().dot(Vector3(offset.x,0,offset.z).normalized()) < cos(deg_to_rad(48)):
		return false
	var target: Vector3 = game.player.global_position + Vector3.UP * game.player.eye_height()
	var query := PhysicsRayQueryParameters3D.create(game.art.head_position(model), target, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func update_awareness(delta: float, visible: bool, heard: bool) -> void:
	colleague_search_left=maxf(0,colleague_search_left-delta)
	if colleague_search_left>0 and not visible and not heard and state=="SEARCH":return
	if state in ["CHALLENGE","CONTAIN","COVER","FLANK","REINFORCE","BOUND","HOUSE","FALLBACK"]:
		if visible:
			last_seen = game.player.position
			lost_time = 0
		elif heard:
			last_seen=game.player.position;lost_time=0
		else: lost_time += delta
		return
	if visible:
		last_seen = game.player.position
		lost_time = 0
		suspicion = minf(100,suspicion+delta*(16 if game.player.prone else 25 if game.player.crouching else 42))
	elif heard:
		last_seen = game.player.position
		suspicion = minf(75,suspicion+delta*22)
		lost_time = 0
	else:
		lost_time += delta
		suspicion = maxf(0,suspicion-delta*12)
	if suspicion>=100: state = "CHALLENGE"
	else: state = "SEARCH" if suspicion>18 else "PATROL"

func choose_cover(desired: Vector3) -> Vector3:
	var best := position
	var score := INF
	for point in game.landscape.cover_points:
		if point.distance_squared_to(position)>1600 or point.distance_to(last_seen)<5: continue
		var away: Vector3 = (point-last_seen).normalized()
		away.y = 0
		var candidate: Vector3 = game.landscape.on_ground(point+away*1.3)
		var ray: Dictionary = game.combat.ray(last_seen+Vector3.UP,candidate+Vector3.UP*0.85,1)
		if ray.is_empty(): continue
		var cost := candidate.distance_to(desired)+candidate.distance_to(position)*0.3
		if cost<score:
			score = cost
			best = candidate
	return best

func house_target() -> Vector3:
	var a := Vector3(18.5,0,-17.2)
	var b := Vector3(24.2,0,-16.9)
	return game.landscape.on_ground(a if a.distance_to(last_seen)>b.distance_to(last_seen) else b)

const PROGRESS_MIN := 6.0
func tactical_target() -> Vector3:
	if state=="HOUSE": return house_target()
	if state=="REINFORCE": return game.guards[game.squad.commander].position+Vector3(0,0,3)
	if state == "CHALLENGE":
		if position.distance_to(last_seen)<4:
			return game.landscape.on_ground(position+(position-last_seen).normalized()*3)
		return position
	var index: int = game.guards.find(self)
	var angle := (-1.15 if index%2==0 else 1.15) if flank_side==0 else 1.15*flank_side
	var away := (position-last_seen).normalized().rotated(Vector3.UP,angle)
	var desired := last_seen+away*(flank_reach if state=="FLANK" else 18.0 if state=="BOUND" else 12.0)
	if state=="FALLBACK": # atkāpšanās: pārskrējiens prom no pretinieka
		var back := position-last_seen; back.y = 0
		desired = position+back.normalized()*FALLBACK_STEP
	if state=="COVER":
		if hold_at!=Vector3.INF: return hold_at
		desired = position
	if state=="CONTAIN": return position
	var spot := choose_cover(desired)
	# Klajā laukā bez aizsega pārskrējiens tomēr notiek: īss metiens uz priekšu (vai atpakaļ, vai sāņus).
	if state=="FALLBACK" and spot.distance_to(last_seen)<position.distance_to(last_seen)+FALLBACK_STEP*0.5: spot = game.landscape.on_ground(desired) # aizsegs, kas nav tālāk no pretinieka, neder
	# Aizsegs, kas nenes tuvāk mērķim (tuvumā cita nav), manevru apstādina: tad pārskrien pa taisno PROGRESS_STEP metrus.
	if state in ["BOUND","FALLBACK","FLANK"] and (spot.distance_to(position)<1.0 or position.distance_to(desired)-spot.distance_to(desired)<PROGRESS_MIN): spot = game.landscape.on_ground(position+(desired-position).limit_length(FALLBACK_STEP if state=="FALLBACK" else 16.0))
	# Ja ceļā stāv mašīna, aiz kuras sargs slēpies, vispirms skrien gar tās galu (scenario.gd round_car()).
	via_car = false
	if game.scenario!=null and game.scenario.has_method("round_car") and game.scenario.running():
		var around: Vector3 = game.scenario.round_car(position,spot)
		via_car = not around.is_equal_approx(spot)
		spot = around
	return spot

func move_toward_target(target: Vector3, delta: float) -> void:
	if not free_range: target=game.defense_point(target)
	var previous:=position
	for door in game.doors:
		if not door.opened and position.distance_to(door.center())<2.2: door.set_open(true)
	path_timer -= delta
	if target.distance_to(position)<0.65:
		velocity.x = 0
		velocity.z = 0
	else:
		if path_timer<=0 or path_goal.distance_to(target)>2:
			path_points = game.landscape.path(position,target)
			path_goal = target
			path_timer = 1.2
		while not path_points.is_empty() and Vector2(position.x-path_points[0].x,position.z-path_points[0].z).length()<0.7: path_points.pop_front()
		var destination: Vector3 = path_points[0] if not path_points.is_empty() else target
		if not free_range: destination=game.defense_point(destination)
		var direction := destination-position
		direction.y = 0
		direction = direction.normalized()
		# Iestrēdzis pret šķērsli, ko ceļa meklētājs nezina (stāvoša mašīna): brīdi iet sāņus gar to.
		if detour_left>0.0:
			detour_left -= delta
			direction = (detour_way+direction*0.25).normalized()
		var speed := 2.8 if state in ["REINFORCE","BOUND","HOUSE","FALLBACK","FLANK"] else 2.2 if state=="COVER" else march_speed if march_speed>0.0 and state=="PATROL" else 1.4 # skrējiens, steidzīgs solis, patruļas solis
		speed *= game.landscape.deadwood_slow(position) # kritalām kāpj pāri lēnāk
		var push := keep_interval(direction,speed)
		velocity.x = push.x
		velocity.z = push.z
		if state in ["PATROL","SEARCH","REINFORCE","BOUND","HOUSE","FALLBACK"]: facing = direction
	apply_personal_space()
	velocity.y -= 20*delta
	var intended := Vector2(velocity.x,velocity.z)
	move_and_slide()
	stuck_time = stuck_time+delta if intended.length()>1.0 and Vector2(position.x-previous.x,position.z-previous.z).length()<intended.length()*delta*0.3 else 0.0
	if stuck_time>0.4:
		stuck_time = 0.0
		detour_side = -detour_side
		detour_left = 1.6
		detour_way = Vector3(-intended.y,0,intended.x).normalized()*detour_side
	if not free_range and game.inside_defense(previous) and not game.inside_defense(position):
		position=previous;velocity.x=0;velocity.z=0;path_timer=0

# Atstatums gājienā: neiet cits citam pakausī. Mežā — INTERVAL kolonnā aiz priekšējā; klajumā — INTERVAL pa diagonāli,
# vairāk par diviem — ķīlis (puses mijas pēc tā, cik biedru ir priekšā). Kaujas pārskrējienos un aizsegā nedarbojas.
const INTERVAL := 5.0
func keep_interval(direction: Vector3, speed: float) -> Vector3:
	if not (state in ["PATROL","SEARCH","REINFORCE"]): return direction*speed
	var ahead := 0
	var nearest: Node3D = null
	var best := INF
	for other in game.guards:
		if other==self or other.dead or not other.visible or other.riding: continue
		var to: Vector3 = other.position-position; to.y = 0
		if to.length()>INTERVAL*3.0 or to.dot(direction)<=0.0: continue
		var moving := Vector3(other.velocity.x,0,other.velocity.z)
		if moving.length()<0.5 or moving.normalized().dot(direction)<0.5: continue # stāv vai iet citur
		ahead += 1
		if to.length()<best:
			best = to.length()
			nearest = other
	if nearest==null: return direction*speed
	var gap: Vector3 = nearest.position-position; gap.y = 0
	var along := gap.dot(direction)
	if not game.landscape.open_at(position):
		return direction*speed*clampf((along-INTERVAL*0.5)/(INTERVAL*0.5),0.0,1.0) # kolonna: piebremzē, līdz atstatums ir INTERVAL
	var aside := Vector3(-direction.z,0,direction.x)
	var want := INTERVAL*0.707*(1.0 if ahead%2==1 else -1.0)
	var drift := clampf(want+gap.dot(aside),-1.0,1.0) # cik vēl jāpavirzās sāņus
	return direction*speed*clampf((along-INTERVAL*0.35)/(INTERVAL*0.35),0.0,1.0)+aside*drift*speed*0.6

func shoot_if_clear(delta: float, visible: bool) -> void:
	if dead or not game.active() or not game.squad.hostile or not visible or state in ["BOUND","REINFORCE","FALLBACK","FLEE"]:
		if burst_left>0: fire_timer = maxf(fire_timer,0.6)
		burst_left = 0
		return
	fire_timer -= delta
	if fire_timer>0: return
	var gun: Node3D = model.get_node("Torso/Weapon")
	var automatic: bool = gun.get_meta("weapon_kind","") in ["ppsh","dp27","mp40"]
	var heavy: bool = gun.get_meta("weapon_kind","")=="dp27" # rokas ložmetējs DP: garākas kārtas, šautenes patrona
	if automatic and burst_left==0: burst_left = 10 if heavy else 3 # ložmetējnieks dod seguguni: garas kārtas ar īsām pauzēm
	var muzzle := gun.to_global(gun.get_meta("muzzle",Vector3(0,0,-0.7)))
	var target: Vector3 = game.player.position+Vector3.UP*game.player.eye_height()
	var hit: Dictionary = game.combat.bullet_ray(muzzle,target,1|2)
	# 0.99.9: tālāk par ieroča tālumu nešauj (ballistics.gd GUARD).
	var spec: Dictionary = Ballistics.GUARD.get(str(gun.get_meta("weapon_kind","mosin")),Ballistics.GUARD["mosin"])
	var distance: float = muzzle.distance_to(target)
	if hit.get("collider")!=game.player or distance>float(spec.range):
		burst_left = 0
		fire_timer = 0.5
		return
	if not spend_round():
		burst_left = 0
		fire_timer = 2.0
		return
	shot_count += 1
	# 0.99.9: pa spēlētāju trāpa ar to pašu iespēju un postījumu kā pa viņa biedriem (līdz tam trāpīja katrs šāviens).
	var roll: float = hit_roll if hit_roll>=0.0 else randf()
	if roll<Ballistics.chance(spec,distance)*aim_factor(): game.combat.hurt(int(spec.damage))
	else: # garām: lode aiziet gar galvu
		var side: Vector3 = (target-muzzle).cross(Vector3.UP).normalized()
		target += side*randf_range(0.5,1.4)*(1.0 if randf()<0.5 else -1.0)+Vector3.UP*randf_range(-0.3,0.6)
	game.sound.play_at("rifle" if heavy else "ppsh" if automatic else "rifle",muzzle,-6)
	game.combat.trace(muzzle,target)
	if automatic:
		burst_left -= 1
		fire_timer = 0.09 if burst_left>0 else 0.6 if heavy else 1.4
	else: fire_timer = 1.8

var think_wait := 0.0 # 0.99.33: laiks, kas uzkrājies izlaistajos domāšanas soļos (art.gd think_skip())
func _physics_process(delta: float) -> void:
	if game!=null and game.art.think_skip(self):
		think_wait += delta
		if not (dead or riding or cowering): game.art.think_glide(self,delta)
		return
	var step := delta+think_wait
	think_wait = 0.0
	think(step)

func think(delta: float) -> void:
	if not game.active(): return
	game.art.pose_due(model,delta)
	reload_left = maxf(0.0,reload_left-delta)
	if routed and is_instance_valid(dropped_gun) and dropped_gun.visible and game.kit.taken.get(game.guards.find(self),false): dropped_gun.hide() # nomesto ieroci kāds paņēmis
	if cowering:
		cower_step(delta)
		return
	if dead:
		if not fled: game.art.animate(model,phase,0,false,false,0,0,true,delta)
		return
	if routed:
		flee_step(delta)
		return
	kneel_left = maxf(0.0,kneel_left-delta)
	prone_left = maxf(0.0,prone_left-delta)
	if riding:
		velocity = Vector3.ZERO
		model.rotation.y = atan2(-facing.x,-facing.z)
		game.art.animate(model,phase,0,false,false,0,0,false,delta)
		game.art.sit(model,ride_wheel)
		cone.hide()
		return
	if bee_from!=Vector3.INF and bee_step(delta): return
	var visible := can_see_player()
	update_awareness(delta,visible,game.player.velocity.length()>0.15 and position.distance_to(game.player.position)<hearing_range())
	report_timer -= delta
	if visible and suspicion>=100 and report_timer<=0:
		game.squad.report(self,game.player.position)
		report_timer = 0.75
	if state=="CHALLENGE" and not challenged:
		challenged = true
		game.message("СТОЙ! БРОСАЙ ОРУЖИЕ! — Stāt! Nomet ieroci! [G] Padoties")
		game.sound.command("command",position,"СТОЙ! БРОСАЙ СТВОЛ, СУКА! РУКИ ВВЕРХ! ЖИВО! — Stāt! Nomet plinti, maita! Rokas augšā! Ātri! [G]")
	var target: Vector3 = route[waypoint] if state=="PATROL" else last_seen
	if state=="PATROL" and position.distance_to(target)<1: waypoint=(waypoint+1)%route.size()
	if state in ["CHALLENGE","CONTAIN","COVER","FLANK","REINFORCE","BOUND","HOUSE","FALLBACK"]:
		facing = (last_seen-position).normalized()
		facing.y = 0
		tactic_timer -= delta
		if via_car and position.distance_to(cover_target)<1.0: tactic_timer = 0.0 # mašīnai garām — tālāk uz īsto mērķi
		if tactic_timer<=0:
			cover_target = tactical_target()
			tactic_timer = 4
		target = cover_target
		# Alternate protected position and short lateral peek while firing.
		if state=="COVER" and game.squad.rallied and tactic_timer<1.2:
			target += Vector3(-facing.z,0,facing.x)*1.2
	if not free_range and not game.inside_defense(last_seen) and state=="SEARCH":target=route[waypoint]
	var smoking_now: bool = smoking.update(delta,visible or suspicion>0)
	if smoking_now:
		velocity.x=0;velocity.z=0;apply_personal_space();velocity.y-=20*delta;move_and_slide()
	else:move_toward_target(target,delta)
	colleague_look_left=maxf(0,colleague_look_left-delta)
	if colleague_look_left>0 and not visible and state in ["PATROL","SEARCH"]:
		var look: Vector3=colleague_look-position;look.y=0
		if look.length_squared()>0.01:facing=look.normalized()
	# 0.99.34: pagriežas plūstoši (kaujā ātrāk), nevis uzreiz; guļus slīpumu (art.gd PRONE_SKEW) neskaita līdzi.
	model.rotation.y = lerp_angle(game.art.facing_yaw(model),atan2(-facing.x,-facing.z),minf(1.0,delta*(10.0 if state in ["CHALLENGE","COVER","FLANK","HOUSE"] else 6.5)))
	update_view_cone()
	phase +=delta*Vector2(velocity.x,velocity.z).length()*TAU/game.art.Gait.cycle(Vector2(velocity.x,velocity.z).length())
	model.set_meta("gait_speed",Vector2(velocity.x,velocity.z).length())
	model.set_meta("move_local",Vector3(velocity.x,0,velocity.z).rotated(Vector3.UP,-model.rotation.y))
	var movement_speed := Vector2(velocity.x,velocity.z).length()
	model.set_meta("prone",prone_left>0.0 and state=="COVER" and movement_speed<0.6 and not riding)
	game.art.animate(model,phase,1.5 if movement_speed>2.8 else minf(1,movement_speed),kneel_left>0.0 and state=="COVER" and movement_speed<0.6,state in ["CHALLENGE","COVER","FLANK","HOUSE"] and movement_speed<0.6,0,0,false,delta)
	smoking.pose()
	update_view_cone()
	shoot_if_clear(delta,visible and Vector2(velocity.x,velocity.z).length()<0.6)
	blind_fire(delta,visible)
	morale(delta)
	cone.visible = game.show_cones

# Šāvēju neredzot: reti, neprecīzi šāvieni aptuvenā virzienā. Tēmē sāņus no pēdējās zināmās vietas, tāpēc trāpa tikai nejauši.
func blind_fire(delta: float, visible: bool) -> void:
	var squad: Node = game.squad
	if dead or visible or not squad.hostile or not squad.shot_alert or squad.calm or squad.quiet>squad.BLIND_FIRE_TIME or state not in ["COVER","HOUSE"] or Vector2(velocity.x,velocity.z).length()>0.6:
		blind_timer = maxf(blind_timer,1.5)
		return
	if blind_shots>=BLIND_SHOTS_MAX: return
	blind_timer -= delta
	if blind_timer>0: return
	var gun: Node3D = model.get_node("Torso/Weapon")
	var automatic: bool = gun.get_meta("weapon_kind","") in ["ppsh","dp27","mp40"]
	var muzzle := gun.to_global(gun.get_meta("muzzle",Vector3(0,0,-0.7)))
	var aim: Vector3 = last_seen+Vector3.UP*1.2
	var side := Vector3(-(aim.z-muzzle.z),0,aim.x-muzzle.x)
	if side.length_squared()<0.0001: return
	if not spend_round():
		blind_timer = 2.0
		return
	var miss := (2.0+3.0*float(blind_shots%3))*(1.0 if blind_shots%2==0 else -1.0)
	var target := aim+side.normalized()*miss+Vector3.UP*0.4*float(blind_shots%3)
	var hit: Dictionary = game.combat.bullet_ray(muzzle,muzzle+(target-muzzle).normalized()*150.0,1|2)
	if hit.get("collider")==game.player: game.combat.hurt(8 if automatic else 20)
	blind_shots += 1
	blind_timer = 2.5+0.7*float(blind_shots%3)
	game.sound.play_at("ppsh" if automatic else "rifle",muzzle,-6)
	game.combat.trace(muzzle,hit.get("position",target))

func hearing_range() -> float:
	var base := 8.0 if game.player.running else 1.2 if game.player.prone else 2.5 if game.player.crouching else 5.0
	return base*game.weather.propagation(game.player.position,position)*(game.kit.noise_factor() if game.kit!=null else 1.0)

func view_direction() -> Vector3:
	var direction: Vector3=game.art.head_direction(model)
	direction.y=0
	return direction.normalized() if direction.length_squared()>0.001 else facing
func update_view_cone() -> void:
	var direction:=view_direction()
	cone.rotation.y=atan2(-direction.x,-direction.z)
	cone.visible=game.show_cones and not dead

func apply_personal_space() -> void:
	var neighbors: Array=game.guards.duplicate()
	neighbors.append(game.player)
	for other in neighbors:
		if other==self or not is_instance_valid(other):continue
		if other.get("dead")==true:continue
		var away: Vector3=global_position-other.global_position;away.y=0
		var distance:=away.length()
		if distance>=1.5:continue
		if distance<0.01:away=Vector3.RIGHT if get_instance_id()>other.get_instance_id() else Vector3.LEFT
		else:away/=distance
		var horizontal:=Vector3(velocity.x,0,velocity.z)
		var approaching:=horizontal.dot(away)
		if approaching<0:horizontal-=away*approaching*(1.0-smoothstep(0.8,1.5,distance))
		horizontal+=away*clampf((1.25-distance)*2,0,1.8)
		velocity.x=horizontal.x;velocity.z=horizontal.z

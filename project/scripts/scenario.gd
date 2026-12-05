extends Node
# Vēsturiskās misijas scenārijs. Pirmā misija: Kliģenes akcija (1949. g. 20. augusts) Kliģenes apvidū (site.gd).
# Vietas ņemtas no manevru shēmas (assets/history/plans/kligene.json, taktiskie_elementi; visas ir spēles iecere):
# grupa sāk mežā aiz Līčupes (640; 250), novērošanas postenis (520; 330), ceļu nosegšana Zaubes pusē (-281; 325),
# novērotājs pēc zīmes Taurupes pusē (109; -415), atiešana pāri Līčupei uz (760; -60).
# Kopš 0.99.2 (lietotāja norāde): palīgspēki nāk tikai pa Zaubes ceļu, tāpēc visa ceļu nosegšanas grupa (MG 34, MP 40,
# optika) ir tur, Taurupes ceļu nosedz novērotājs, kad devis zīmi, un triecienā iet četri. Ciema padomes un veikala ēkas — pieņēmums.
const Ally := preload("res://scripts/ally.gd")
var ID := "kligene"   # 0.99.23: mainīgie, lai Kabiles misija (scenario_kabile.gd) var tos pārrakstīt _init()
var TITLE := "Kliģenes akcija"
const START_UNIX := -642664800.0 # 1949-08-20 21:00 pēc Maskavas laika (spēles pavēlē: sākums 21.00, krēslā)
# Akcijas stunda avotos nav minēta (zināms tikai datums), tāpēc spēlētājs izvēlas vienu no trim brīžiem. Saule, Mēness un
# laikapstākļi katram brīdim ir tās dienas vēsturiskie (assets/data/kligene.json: ERA5 stundu rindas; assets/data/sky/kligene.json).
const MOMENTS := {
	"diena":{"title":"Diena, 12.00","unix":-642697200.0},
	"kresla":{"title":"Krēsla, 21.00 (kā spēles pavēlē)","unix":START_UNIX},
	"nakts":{"title":"Nakts, 23.00","unix":-642657600.0}}
const TIME_LIMIT := 70.0*60.0 # pavēlē: ciemā ne ilgāk par 30 minūtēm; pieeja un atiešana ar īstu gaitas ātrumu — vēl ap 40
var TEAM := 8
var dress_team := true # Kliģenē kaujiniekiem vasaras drēbes pēc foto (wardrobe.gd); Kabilē — ziemas modelis bez pārģērbšanas
const START_M := Vector2(640,250)
const OBSERVE_M := Vector2(520,330)
const WEST_M := Vector2(-281,325)   # ceļš no Zaubes puses
const SOUTH_M := Vector2(109,-415)  # ceļš no Taurupes puses
const RALLY_M := Vector2(760,-60)
const STAGE_M := Vector2(300,130)   # trieciengrupas izejas vieta pusceļā uz ciemu
const OBSERVE_TIME := 20.0
const COVER_WAIT := 480.0 # līdz tālākajam postenim ir ap 950 m; skrienot 2,8 m/s tas ir ap 6 min
const TAKE_TIME := 8.0
const REINFORCE_DELAY := 45.0
const SHOP_GUARD := 0      # vienīgais bruņotais ciemā: iznīcinātāju bataljona kaujinieks („istrebiķelis”) ar šauteni pie veikala
const SENTRY := 2          # čekists ar PPŠ pie ciema padomes
const SPARE := []          # šajā misijā neizmantoti sargi (paslēpti)
const GUNNER := 1          # palīgspēku čekists ar rokas ložmetēju DP-27
const RESERVE := [1,3,4,5] # palīgspēki no Zaubes puses
const CIVILIANS := 3
const HOLD_TIME := 240.0
# Spēlētāja ieroči pēc sastāva kodiem (combat.gd, GUNS).
const PLAYER_GUNS := {"Mos":"mosin","PPS":"ppsh","MP":"mp40","StG":"stg44","MG34":"mg34","Sn":"kar98s","K98":"kar98","MG42":"mg34","P":"p38"} # snaiperšautene: Mauser 98k ar optiku (combat.GUNS)
const GROUP_TITLES := {"Novērotājs":"novērotājs","Ceļu nosegšana":"ceļu nosegšana","Trieciengrupa":"trieciengrupa"}
var game: Node3D
var running_id := ""
var starting := false
var role := ""
var role_group := ""
var roster: Dictionary = {}
var allies: Array = []
var fallen: Array = []
var phase := 0
var phase_clock := 0.0
var clock := 0.0
var alarm := false
var alarm_clock := 0.0
var reinforced := false
var reinforcements_reached := false
var goods := false
var take_clock := 0.0
var goods_clock := 0.0
var steps := [false,false,false,false]
var abandon := false
var rng := RandomNumberGenerator.new()
var guard_timers := {}
var saved_routes: Array = []
var civilians: Array = []
var residents := preload("res://scripts/residents.gd").new() # māju iedzīvotāji
var flag_raised := false # sarkanais karogs pie ciema padomes norauts, mastā Latvijas karogs
var flag_clock := 0.0
const FLAG_TIME := 8.0    # tik ilgi trieciengrupai jābūt pie masta (tikpat, cik dokumentu paņemšanai)
const FLAG_REACH := 2.6
var losses := {"cow":0,"dog":0,"rooster":0,"hen":0,"goose":0,"horse":0,"pig":0,"sheep":0,"civilian_hit":0,"civilian_dead":0} # par ko misijas beigās ir soda punkti
var friendly := "" # savējais, kuram spēlētājs iešāvis (misija izgāzta)
var bound_clock := 0.0
var bound_turn := 0
var post_by_entry := {} # slēpņa vieta (ieeja) -> šaušanas vieta ēkā
var west_spots: Array = []  # slēpņa vietas nostāk no Zaubes ceļa
var south_spots: Array = [] # tas pats Taurupes pusē
var barks := 0
var holding := false # ceļu nosegšana vēl tur posteni, kamēr pārējie atiet
var moment := "kresla" # MOMENTS atslēga; iestata pirms start()
var start_unix := START_UNIX
var guide: Label3D
var leader_mark: Label3D # bulta virs tā, kam jāseko
var posts := {}

func running() -> bool:
	return not running_id.is_empty()

# Sastāvs no missions.json (lauks roster).
func read_roster() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/history/missions.json"))
	if parsed is Array:
		for entry in parsed:
			if entry is Dictionary and entry.get("id","")==ID and entry.get("roster") is Dictionary: return entry.roster
	return {}

# Kaujinieki, kurus spēlētājs drīkst izvēlēties: [{"iesauka","ierocis","grupa"}].
func selectable_roles() -> Array:
	var list: Array = []
	var data := read_roster()
	for unit in data.get("grupas",[]):
		for member in unit.get("dalibnieki",[]):
			if member.get("izvelams",false): list.append({"iesauka":member.iesauka,"ierocis":member.ieroci[0],"grupa":unit.nosaukums,"nosaukums":data.get("ierocu_nosaukumi",{}).get(member.ieroci[0],member.ieroci[0])})
	return list

func ground(point: Vector3) -> Vector3:
	return game.landscape.on_ground(point,0.1)

# Punkts pēc kartes metriem (x uz austrumiem, y uz ziemeļiem).
func at_map(point: Vector2) -> Vector3:
	return ground(game.landscape.from_map(point.x,point.y))

# Tuvākā brīvā vieta (ne kokā un ne ēkā).
func free_spot(point: Vector3) -> Vector3:
	return ground(game.landscape.world(game.landscape.nearest_open(game.landscape.cell(point))))

func start(chosen: String) -> bool:
	roster = read_roster()
	var valid := false
	for item in selectable_roles(): valid = valid or item.iesauka==chosen
	if roster.is_empty() or not valid or game.site!=ID: return false # misijai vajag Kliģenes apvidu
	starting = true
	clear()
	game.reset_mission()
	starting = false
	running_id = ID
	role = chosen
	rng.seed = 19490820
	phase = 0; phase_clock = 0.0; clock = 0.0
	alarm = false; alarm_clock = 0.0; reinforced = false; reinforcements_reached = false; ambush_started = false; ambush_shots = -1
	hunting.clear(); hunt_clock = 0.0
	goods = false; take_clock = 0.0; goods_clock = 0.0; load_clock = 0.0; cargo_delivered = false; flag_raised = false; flag_clock = 0.0; abandon = false; holding = false
	steps = [false,false,false,false]
	fallen.clear(); guard_timers.clear(); contacts.clear(); sightings.clear(); spotted.clear()
	sight.game = game
	for key in losses: losses[key] = 0
	if is_instance_valid(jeep): jeep.queue_free()
	jeep_run = 0.0; jeep_stopped = false
	jeep_seized = false; seize_clock = 0.0; seizer = null; car_state = ""; car_next = ""; crew.clear(); car_route.clear(); passengers.clear()
	friendly = ""; bound_clock = 0.0; bound_turn = 0; threats.clear(); fire_log.clear()
	for animal in game.landscape.animals: animal.revive()
	posts = {"start":free_spot(at_map(START_M)),"west":free_spot(at_map(WEST_M)),"south":free_spot(at_map(SOUTH_M)),"observe":free_spot(at_map(OBSERVE_M)),"stage":free_spot(at_map(STAGE_M)),
		"council":ground(game.FARM+Vector3(-0.8,0,4.5)),"shop":ground(game.landscape.shop+Vector3(0,0,3.5)),"rally":free_spot(at_map(RALLY_M))}
	game.weather.load_mission(ID)
	if not MOMENTS.has(moment): moment = "kresla"
	start_unix = float(MOMENTS[moment].unix)
	game.weather.restore({"timestamp":start_unix,"snow_cover":0.0,"wetness":0.1,"time_scale":1.0})
	game.weather.deadline = start_unix+TIME_LIMIT
	game.dog.set_physics_process(false)
	game.dog.hide()
	# Ciemā divi bruņoti: iznīcinātājs ar šauteni pie veikala un čekists ar PPŠ pie ciema padomes. Palīgspēki — četri čekisti (trim PPŠ, vienam DP-27).
	for index in SPARE:
		game.guards[index].set_physics_process(false)
		game.guards[index].hide()
		game.guards[index].collision_layer = 0
	arm(game.guards[GUNNER],"dp27")
	saved_routes.clear()
	for guard in game.guards: saved_routes.append(guard.route.duplicate())
	var beat: Array[Vector3] = []
	for corner in [Vector3(-7,0,6),Vector3(7,0,6),Vector3(7,0,-7),Vector3(-7,0,-7)]: beat.append(ground(game.landscape.shop+corner))
	game.guards[SHOP_GUARD].route = beat
	game.guards[SHOP_GUARD].waypoint = 0
	game.guards[SHOP_GUARD].position = beat[0]
	game.guards[SHOP_GUARD].path_points.clear()
	var edge: Vector3 = game.landscape.approach[0]
	for slot in range(RESERVE.size()):
		var guard = game.guards[RESERVE[slot]]
		var far: Vector3 = ground(edge+Vector3(2.0*(slot%2),0,3.0*slot))
		var idle: Array[Vector3] = [far,far+Vector3(2,0,3)]
		guard.route = idle
		guard.waypoint = 0
		guard.position = far
		guard.path_points.clear()
		guard.riding = false
		guard.set_physics_process(false) # gaida aiz laukuma malas, neredzami, līdz tiek izsaukti
		guard.hide()
		guard.collision_layer = 0
	game.squad.presence.reset() # sasaukšanās sistēma zina sargu jaunās vietas
	spawn_allies()
	spawn_civilians()
	spawn_workers()
	game.landscape.set_flag(false)
	residents.setup(game,self)
	link_dogs()
	equip(chosen_member().ieroci[0],-1)
	game.player.position = posts.start
	game.player.yaw = PI/2 # ciems ir rietumos
	game.player.apply_camera()
	game.debrief.mission = ID
	game.debrief.reset()
	game.spectator.friends = allies
	# Mazas, puscaurspīdīgas zīmes: mērķa vieta (dzeltenīga) un tas, kam jāseko (zaļgana).
	guide = marker(Color(0.94,0.85,0.63,0.55))
	leader_mark = marker(Color(0.70,0.90,0.66,0.60))
	game.message("%s. Tu esi „%s” (%s). Gaidi „Dzērves” zīmi." % [TITLE,role,role_place()])
	return true

func chosen_member() -> Dictionary:
	for unit in roster.grupas:
		for member in unit.dalibnieki:
			if member.iesauka==role:
				role_group = unit.nosaukums
				return member
	return {}

func spawn_allies() -> void:
	var slot := 0
	for unit in roster.grupas:
		for member in unit.dalibnieki:
			if member.iesauka==role: continue
			var ally := Ally.new()
			ally.game = game
			ally.scenario = self
			ally.nickname = member.iesauka
			ally.code = member.ieroci[0] if Ally.WEAPONS.has(member.ieroci[0]) else "Mos"
			ally.group = unit.nosaukums
			ally.selectable = member.get("izvelams",false)
			ally.commander = member.iesauka==roster.get("komandieris","")
			ally.ammo = int(roster.get("municija_uz_ieroci",{}).get(member.ieroci[0],60))
			game.add_child(ally)
			ally.position = free_spot(posts.start+Vector3(-3.0+2.4*float(slot%4),0,3.0+2.4*float(slot/4)))
			ally.facing = Vector3.LEFT
			if dress_team: game.art.wardrobe.dress(ally.model,game.art.wardrobe.look_for(ally.nickname))
			allies.append(ally)
			slot += 1

# Ciema iedzīvotāji: neapbruņoti, stāv ciema vidū (pie ciema padomes, pie veikala, pie tuvākās mājas);
# pēc trauksmes bēg uz tuvāko māju prom no ciema padomes un paslēpjas.
func spawn_civilians() -> void:
	var homes: Array = game.landscape.houses.duplicate()
	homes.sort_custom(func(a,b): return a.centre.distance_to(game.FARM)<b.centre.distance_to(game.FARM))
	var spots: Array = [game.FARM+Vector3(-9,0,13),game.landscape.shop+Vector3(4,0,6),homes[0].centre+Vector3(0,0,homes[0].size.y*0.5+3.0)]
	for index in range(mini(CIVILIANS,spots.size())):
		var person := Ally.new()
		person.game = game
		person.scenario = self
		person.nickname = "ciema iedzīvotājs"
		person.civilian = true
		game.add_child(person)
		person.position = free_spot(spots[index])
		person.home = homes[0].centre
		for house in homes:
			if house.centre.distance_to(person.position)<person.home.distance_to(person.position): person.home = house.centre
		person.facing = (game.FARM-person.position).normalized()
		game.art.wardrobe.dress(person.model,game.art.wardrobe.VILLAGERS[index%game.art.wardrobe.VILLAGERS.size()])
		civilians.append(person)

func send_civilians_home() -> void:
	for person in civilians+workers:
		if is_instance_valid(person) and person.visible: person.go(free_spot(person.home+(person.home-game.FARM).normalized()*9.0),2.8)

# Lauku strādnieki: kamēr nav šauts un ir gaišs, daži ciema ļaudis strādā laukos (iet šurpu turpu pa vagu). Ieraudzījuši
# bruņotus vīrus tuvāk par WORKER_SIGHT, viņi steidzas uz tuvāko māju un paslēpjas; pēc trauksmes — tāpat (send_civilians_home()).
# Tēli ir ciema sieviešu un vīriešu modeļi (woman.gd). Saglabāšanā nav iekļauti: pēc ielādes viņi atkal ir laukā.
const WORKERS := 5
const WORKER_SIGHT := 70.0
const WORKER_FROM := 90.0   # tik tālu no ciema padomes sākas lauki, kur strādā
const WORKER_TO := 300.0
var workers: Array = []
var workers_seen := false
func spawn_workers() -> void:
	workers_seen = false
	if game.weather.sun_alt< -4.0 or not game.landscape.has_method("field_kind"): return # tumsā laukā neviena nav
	var spots := RandomNumberGenerator.new()
	spots.seed = 19490822
	for attempt in range(900):
		if workers.size()>=WORKERS: break
		var turn := spots.randf_range(0,TAU)
		var far := spots.randf_range(WORKER_FROM,WORKER_TO)
		var at: Vector3 = game.FARM+Vector3(cos(turn),0,sin(turn))*far
		if game.landscape.field_kind(at.x,at.z)==0 or not game.landscape.inside(Vector2(at.x,at.z),20.0): continue
		if workers.any(func(other): return other.position.distance_to(at)<30.0): continue
		if living().any(func(ally): return ally.position.distance_to(at)<WORKER_SIGHT*1.5) or game.player.position.distance_to(at)<WORKER_SIGHT*1.5: continue
		var person := Ally.new()
		person.game = game
		person.scenario = self
		person.civilian = true
		person.woman = workers.size()/2 if workers.size()%2==0 else Ally.Woman.MAN_FROM+workers.size()/2
		person.nickname = "lauku strādniece" if person.woman<Ally.Woman.MAN_FROM else "lauku strādnieks"
		game.add_child(person)
		person.position = ground(at)
		person.home = game.landscape.houses[0].centre
		for house in game.landscape.houses:
			if house.centre.distance_to(person.position)<person.home.distance_to(person.position): person.home = house.centre
		person.set_meta("row",[person.position,ground(at+Vector3(cos(turn+1.3),0,sin(turn+1.3))*7.0)])
		person.go(person.get_meta("row")[1],0.7)
		workers.append(person)

func tend_workers(_delta: float) -> void:
	for person in workers:
		if not is_instance_valid(person) or person.dead or not person.visible or person.hiding or alarm or person.has_meta("bees"): continue
		var row: Array = person.get_meta("row")
		if person.arrived(1.2): person.go(row[0] if person.goal.distance_to(row[1])<0.5 else row[1],0.7)
		var armed: Array = living()
		if game.combat.health>0: armed.append(game.player)
		for fighter in armed:
			if fighter.position.distance_to(person.position)<WORKER_SIGHT and person.sees(fighter.position+Vector3.UP*1.2):
				person.hiding = true
				person.go(free_spot(person.home+(person.home-game.FARM).normalized()*9.0),3.2)
				if not workers_seen:
					workers_seen = true
					game.message("Lauku strādnieki pamanījuši bruņotus vīrus un steidzas uz mājām.")
				break

# Segugunes mērķis ložmetējniekam: tuvākais dzīvais pretinieks līdz pusotram ieroča attālumam — arī tad, ja tas nav redzams.
func suppress_point(ally: Node) -> Vector3:
	if not alarm or ambush_waits(ally) or cover_quiet(ally): return Vector3.INF
	var best := Vector3.INF
	var reach: float = float(ally.spec().range)*1.5
	for index in contacts:
		var contact: Dictionary = contacts[index]
		if game.guards[index].dead or clock-float(contact.time)>CONTACT_KEEP: continue
		var distance: float = ally.position.distance_to(contact.at)
		if distance<reach:
			reach = distance
			best = contact.at
	return best

# Redzamības modelis (sight.gd): cik tālu kurš kuru pamana — pēc apvidus, stājas, gaismas un skata virziena.
var sight := preload("res://scripts/sight.gd").new()
func stance(person: Node) -> int:
	if person==game.player: return sight.PRONE if game.player.prone else sight.CROUCH if game.player.crouching else sight.STAND
	if person.get("kneel_left")!=null: return sight.PRONE if person.model.get_meta("prone",false) else sight.CROUCH if person.kneel_left>0.0 else sight.STAND # sargs
	if person.model.get_meta("prone",false): return sight.PRONE
	return sight.CROUCH if person.crouched or person.posted else sight.STAND

func still(person: Node) -> bool:
	return Vector2(person.velocity.x,person.velocity.z).length()<0.3

# Ko savējie zina par pretinieku (contacts). Ložmetējs seguguni dod nevis uz pretinieka īsto vietu, bet uz ZINĀMO vietu:
#  - redzēts (spot_enemies(): kāds kaujinieks viņu redz pēc sight.gd; vai redzēts šāviena uzliesmojums) — vieta precīza;
#  - tikai dzirdēts šāviens (līdz SHOT_HEARD metriem) — zināms virziens un aptuvens attālums: pirmajā reizē kļūda ir liela
#    (gar virzienu HEARD_DEPTH, šķērsām HEARD_WIDTH no attāluma), ar katru nākamo šāvienu tā dilst — ložmetējs šauj
#    šāvēja virzienā, tad arvien tuvāk. Ziņa noveco pēc CONTACT_KEEP sekundēm; klusi apejošs pretinieks mērķis nav.
const SHOT_HEARD := 800.0
const HEARD_DEPTH := 0.45
const HEARD_WIDTH := 0.12
const HEARD_RESET := 15.0 # pēc tik ilga klusuma dzirdētie šāvieni vairs nesummējas
const CONTACT_KEEP := 20.0
const SPOT_EVERY := 0.25
const SPOT_FRESH := 1.0
var contacts := {} # sarga numurs -> {"at": zināmā vieta, "time": pulkstenis, "exact": vai redzēts, "heard": dzirdēto šāvienu skaits}
var spotted := {}  # kaujinieka instance_id -> {sarga numurs: pulkstenis, kad pēdējoreiz redzēts}
var spot_clock := 0.0
# Aptuvena vieta pēc dzirdes: īstā vieta plus kļūda, kas dilst ar dzirdēto šāvienu skaitu.
func guess(listener: Vector3, source: Vector3, heard: int, hidden: bool) -> Vector3:
	var along: Vector3 = source-listener; along.y = 0
	var distance: float = along.length()
	if distance<1.0: return source
	along = along.normalized()
	var across := Vector3(-along.z,0,along.x)
	var scale: float = (1.5 if hidden else 1.0)/float(maxi(1,heard))
	return ground(source+along*rng.randf_range(-1.0,1.0)*distance*HEARD_DEPTH*scale+across*rng.randf_range(-1.0,1.0)*distance*HEARD_WIDTH*scale)

func enemy_fired(guard: Node) -> void:
	var index: int = game.guards.find(guard)
	if index<0: return
	var nearest: Node = null
	for ally in living():
		if ally.civilian or ally.position.distance_to(guard.position)>SHOT_HEARD: continue
		if not ally.riding and sight.flash_seen(ally.eye(),ally.facing,guard.position):
			contacts[index] = {"at":guard.position,"time":clock,"exact":true,"heard":int(contacts.get(index,{}).get("heard",0))+1}
			return
		if nearest==null or ally.position.distance_to(guard.position)<nearest.position.distance_to(guard.position): nearest = ally
	if nearest==null: return
	var before: Dictionary = contacts.get(index,{})
	if before.get("exact",false) and clock-float(before.time)<SPOT_FRESH: return # tieši tagad redzams — dzirde neko nepieliek
	var heard: int = int(before.get("heard",0))+1 if clock-float(before.get("time",-99.0))<HEARD_RESET else 1
	contacts[index] = {"at":guess(nearest.position,guard.position,heard,sight.cover_height(guard.position)>=sight.CROP_HEIGHT),"time":clock,"exact":false,"heard":heard}

# 0.99.30 (lietotājs: „spēle ļoti bremzē”): agrāk visi biedri × visi pretinieki (redzamība ar raidstariem) vienā fizikas solī ik
# SPOT_EVERY s — Kabilē ~25 ms lēciens ik 15. kadru. Tagad katrā solī pārbauda daļu biedru pēc kārtas (katrs joprojām ik ~SPOT_EVERY s).
# spot_clock ≤ 0 (sākumā vai testos) — visi uzreiz, kā agrāk.
var spot_turn := 0
func spot_enemies(delta: float) -> void:
	var crew: Array = living().filter(func(person): return not person.civilian and not person.riding)
	if crew.is_empty(): return
	var share: int = crew.size()
	if spot_clock>0.0: share = mini(crew.size(),ceili(float(crew.size())*minf(1.0,delta/SPOT_EVERY)))
	spot_clock = SPOT_EVERY
	var first := spot_turn
	spot_turn = (spot_turn+share)%crew.size()
	for step in range(share):
		var ally = crew[(first+step)%crew.size()]
		var seen: Dictionary = spotted.get(ally.get_instance_id(),{})
		var any := false
		for index in range(game.guards.size()):
			var guard = game.guards[index]
			if guard.dead or not guard.visible: continue
			if sight.sees(ally.eye(),ally.facing,guard.position,stance(guard),still(guard),false):
				seen[index] = clock
				contacts[index] = {"at":guard.position,"time":clock,"exact":true,"heard":int(contacts.get(index,{}).get("heard",0))}
				any = true
		spotted[ally.get_instance_id()] = seen
		# Kas nevienu neredz un stāv uz vietas, pagriežas pret tuvāko zināmo pretinieka vietu (redzes leņķis ir arī savējiem).
		if any or ally.posted or not still(ally) or (not alarm and not engine_heard(ally)): continue
		var toward := Vector3.INF
		for index in contacts:
			var contact: Dictionary = contacts[index]
			if game.guards[index].dead or clock-float(contact.time)>CONTACT_KEEP: continue
			if toward==Vector3.INF or ally.position.distance_to(contact.at)<ally.position.distance_to(toward): toward = contact.at
		# Braucošas palīgspēku mašīnas motoru dzird ENGINE_HEARD metru tālumā: tas ir svarīgāk par vecu ziņu no ciema.
		if engine_heard(ally): toward = jeep.position
		if toward!=Vector3.INF:
			var look: Vector3 = toward-ally.position; look.y = 0
			if look.length()>0.5: ally.facing = look.normalized()

# Vai kaujinieks dzird braucošu palīgspēku mašīnu (pēc apstāšanās un sagrābta mašīna neskaitās).
const ENGINE_HEARD := 350.0
func engine_heard(person: Node3D) -> bool:
	return reinforced and not jeep_stopped and not jeep_seized and is_instance_valid(jeep) and person.position.distance_to(jeep.position)<ENGINE_HEARD

# Sedzējgrupa sagrābj čekistu mašīnu un ar to izved laupījumu. Kārtība (car_state):
#   ""      — kad džips stāv, nav sašauts un SEIZE_CLEAR metru rādiusā SEIZE_AFTER sekundes nav dzīva pretinieka, tuvākais ceļu
#             nosegšanas grupas kaujinieks (ne ložmetējnieks, ne spēlētājs) iet pie mašīnas;
#   "taken" — viņš ir pie mašīnas; kad palīgspēki iznīcināti, sēžas pie stūres, un pārējie grupas vīri, kas ir tuvāk par
#             SEIZE_REACH metriem, skrien uz mašīnu;
#   "board" — pārējie salec iekšā (gaida ne ilgāk par BOARD_WAIT);
#   "shop"  — brauc pa ceļu uz veikalu;  "load" — LOAD_TIME sekundes krauj preces;
#   "rally" — brauc uz savākšanās vietu (aizmugurē ir krava, tāpēc brauc tikai vadītājs un blakussēdētājs, pārējie iet kājām);
#   "done"  — mašīna ir galā vai tālāk netiek.
# Ja ceļā CAR_DANGER metru rādiusā parādās pretinieks, visi izlec un kaujas; kad atkal ir tīrs, sēžas atpakaļ.
# Ja pie stūres iesēžas spēlētājs, mašīna ir viņa, un pārējie brauc līdzi (ride_along()). (Skaitļi — spēles pieņēmums.)
const SEIZE_CLEAR := 70.0
const SEIZE_REACH := 160.0
const SEIZE_AFTER := 15.0
const BOARD_WAIT := 45.0
const CAR_DANGER := 45.0
const CAR_ROAD := 7.0     # m/s pa ceļu (ap 25 km/h)
const CAR_FIELD := 3.5    # ārpus ceļa
const CAR_TURN := 1.4     # rad/s
var jeep_seized := false
var seize_clock := 0.0
var seizer: Node = null
var car_state := ""
var car_next := ""        # kurp brauks pēc iekāpšanas: "shop" vai "rally"
var crew: Array = []      # [vadītājs, pārējie]
var car_route: Array[Vector3] = []
var board_clock := 0.0
var crew_load := 0.0

func car_spot(side: float, along: float) -> Vector3:
	return free_spot(jeep.position+jeep.basis*Vector3(side,0,along))

func enemy_near(point: Vector3, radius: float) -> bool:
	for guard in game.guards:
		if not guard.dead and guard.visible and not guard.routed and guard.position.distance_to(point)<radius: return true # bēglis bez ieroča netraucē
	return false

func seat_crew(ally: Node, seat: int) -> void:
	ally.riding = true
	ally.ride_seat = seat
	ally.posted = false
	ally.post = {}
	ally.goal = Vector3.INF

# Viens izkāpj blakus mašīnai (slot — kurā pusē un cik tālu gar sāniem); then_to — kurp iet pēc tam (INF — paliek pie mašīnas).
func step_out(ally: Node, slot: int, then_to: Vector3 = Vector3.INF) -> void:
	if not is_instance_valid(ally) or ally.dead or not ally.riding: return
	ally.riding = false
	ally.model.get_node("Torso/Weapon").show()
	ally.position = car_spot(-1.7 if slot%2==0 else 1.7,0.2+0.9*(slot/2))
	ally.go(ally.position if then_to==Vector3.INF else free_spot(then_to+Vector3(rng.randf_range(-3,3),0,rng.randf_range(-3,3))),2.8,then_to==Vector3.INF)

# Spēlētājs pie stūres: savējie var iekāpt blakus un braukt līdzi. Kad mašīna stāv, tuvākie kaujinieki (ne tālāk par RIDE_REACH)
# iekāpj brīvajās vietās — ceļu nosegšanas grupa vienmēr, pārējie tikai atiešanas laikā (lai trieciengrupa nepamet uzdevumu).
# Bez kravas ir trīs vietas; ar kravu aizmugures sols ir aizņemts, tāpēc līdzi brauc viens — blakus vadītājam.
# Kad spēlētājs izkāpj, izkāpj visi.
const RIDE_REACH := 15.0
var passengers: Array = []
func ride_seats() -> Array:
	return [1] if jeep.loaded else [1,2,3]

func ride_along() -> void:
	if not is_instance_valid(jeep):
		passengers.clear()
		return
	passengers = passengers.filter(func(ally): return is_instance_valid(ally) and not ally.dead)
	if not jeep.driven or jeep.wrecked or jeep.burning:
		for index in range(passengers.size()): step_out(passengers[index],index+1,posts.rally if phase>=3 else Vector3.INF)
		passengers.clear()
		return
	var seats := ride_seats()
	var stopped: bool = absf(jeep.speed)<0.5
	for ally in passengers.duplicate():
		if ally.riding and not (ally.ride_seat in seats): # iekrauta krava — aizmugurē sēdošie izkāpj
			step_out(ally,ally.ride_seat,posts.rally if phase>=3 else Vector3.INF)
			passengers.erase(ally)
		elif not ally.riding and (not stopped or ally.position.distance_to(jeep.position)>RIDE_REACH*1.5): passengers.erase(ally) # mašīna aizbrauca, pirms viņš iekāpa
	for ally in passengers:
		if not ally.riding: continue
		ally.position = jeep.seat_point(ally.ride_seat)
		ally.facing = jeep.forward()
		ally.ride_wheel = Vector3.INF
	if not stopped: return
	var taken: Array = passengers.map(func(ally): return ally.ride_seat)
	var free: Array = seats.filter(func(seat): return not (seat in taken))
	if not free.is_empty():
		var near: Array = living().filter(func(ally): return not ally.civilian and not ally.riding and not ally.aiming and not (ally in passengers) and (ally.group=="Ceļu nosegšana" or phase>=3) and ally.position.distance_to(jeep.position)<RIDE_REACH)
		near.sort_custom(func(a, b): return a.position.distance_to(jeep.position)<b.position.distance_to(jeep.position))
		for ally in near.slice(0,free.size()):
			ally.ride_seat = free.pop_front()
			passengers.append(ally)
			ally.go(car_spot(1.8 if ally.ride_seat!=2 else -1.8,0.6 if ally.ride_seat>1 else 0.0),3.0)
	for ally in passengers:
		if not ally.riding and ally.position.distance_to(jeep.position)<3.6: seat_crew(ally,ally.ride_seat)

# Visi izkāpj blakus mašīnai; then_to — kurp iet pēc tam (INF — paliek pie mašīnas).
func crew_out(then_to: Vector3 = Vector3.INF) -> void:
	for index in range(crew.size()): step_out(crew[index],index,then_to)
	if is_instance_valid(jeep):
		jeep.scripted = false
		jeep.speed = 0.0

# Brauciena ceļš: vispirms pa palīgspēku ceļa līniju (approach) līdz vietai, kas vistuvāk mērķim, tad pa mašīnas ceļu
# meklēšanas režģi (site.gd, car_path()): pa ceļiem, apkārt dziļam ūdenim.
func plan_route(target: Vector3) -> void:
	car_route.clear()
	var line: Array = game.landscape.approach
	var from := 0
	var to := 0
	for index in range(line.size()):
		if flat_gap(line[index],jeep.position)<flat_gap(line[from],jeep.position): from = index
		if flat_gap(line[index],target)<flat_gap(line[to],target): to = index
	var last: Vector3 = jeep.position
	if flat_gap(line[to],target)<flat_gap(jeep.position,target)-20.0: # ceļš ved tuvāk mērķim
		var step := 1 if to>from else -1
		var index := from
		while index!=to:
			index += step
			car_route.append(line[index])
		if not car_route.is_empty(): last = car_route[-1]
	for point in game.landscape.car_path(last,target): car_route.append(point)

# Brauc pa car_route; atgriež true, kad ceļš galā.
func drive_route(delta: float) -> bool:
	while not car_route.is_empty() and flat_gap(car_route[0],jeep.position)<3.0: car_route.remove_at(0)
	if car_route.is_empty():
		jeep.speed = 0.0
		return true
	var toward: Vector3 = car_route[0]-jeep.position
	var wanted := atan2(-toward.x,-toward.z)
	var off := wrapf(wanted-jeep.heading,-PI,PI)
	var on_road: bool = game.landscape.road_edge(jeep.position.x,jeep.position.z)<1.0
	var top: float = (CAR_ROAD if on_road else CAR_FIELD)*float(game.landscape.deadwood_slow(jeep.position))*clampf(cos(off),0.25,1.0)
	jeep.speed = move_toward(jeep.speed,top,3.0*delta)
	jeep.place(jeep.position+jeep.forward()*jeep.speed*delta,jeep.heading+clampf(off,-CAR_TURN*delta,CAR_TURN*delta))
	if game.landscape.water_depth(jeep.position.x,jeep.position.z)>jeep.STUCK_DEPTH:
		jeep.stuck = true
		jeep.speed = 0.0
	return false

# Kurš sedzējs iet sagrābt mašīnu. 0.99.16 (lietotāja norāde: ja kāds no sedzējgrupas paliek dzīvs, viņš sagrābj auto):
# līdz tam to nekad nedarīja ložmetējnieks, un neviens, kas bija tālāk par SEIZE_REACH. Tagad tuvākais no tiem, kas nav
# ložmetējnieks un ir SEIZE_REACH lokā; ja tāda nav — tuvākais dzīvais sedzējs, lai cik tālu un arī ložmetējnieks.
func pick_seizer() -> Node:
	var best: Node = null
	var fallback: Node = null
	for ally in members("Ceļu nosegšana"):
		if ally.riding: continue
		var distance: float = ally.position.distance_to(jeep.position)
		if fallback==null or distance<fallback.position.distance_to(jeep.position): fallback = ally
		if ally.code=="MG34" or distance>SEIZE_REACH: continue
		if best==null or distance<best.position.distance_to(jeep.position): best = ally
	return best if best!=null else fallback

func seize_jeep(delta: float) -> void:
	ride_along()
	if car_state=="done": return
	if not is_instance_valid(jeep) or not jeep_stopped: return
	crew = crew.filter(func(ally): return is_instance_valid(ally) and not ally.dead)
	for index in range(crew.size()): # sēdošie turas savās vietās; ja vadītājs kritis, pie stūres pārsēžas nākamais
		var ally = crew[index]
		if not ally.riding: continue
		if index==0: ally.ride_seat = 0
		ally.position = jeep.seat_point(ally.ride_seat)
		ally.facing = jeep.forward()
		ally.ride_wheel = jeep.wheel_point() if ally.ride_seat==0 else Vector3.INF
	if jeep.driven and not jeep.wrecked and not jeep.burning: # pie stūres iesēdies spēlētājs: kas sēdēja mašīnā, pārsēžas un brauc līdzi (ride_along())
		if not crew.is_empty(): game.message("Tu esi pie stūres — sedzējgrupa brauc līdzi.")
		var seat := 1
		for ally in crew:
			if not ally.riding: continue
			if seat in ride_seats():
				ally.ride_seat = seat
				ally.ride_wheel = Vector3.INF
				ally.model.get_node("Torso/Weapon").show()
				passengers.append(ally)
				seat += 1
			else: step_out(ally,crew.find(ally),posts.rally if phase>=3 else Vector3.INF)
		crew.clear()
		car_state = "taken" if jeep_seized else ""
		return
	if jeep.wrecked or jeep.burning or jeep.stuck: # mašīna zaudēta vai iestrēgusi
		if not crew.is_empty(): game.message("Mašīna tālāk netiek — sedzējgrupa iet kājām.")
		crew_out(posts.rally if phase>=3 else Vector3.INF)
		crew.clear()
		car_state = "done"
		return
	if not passengers.is_empty(): return # vēl izkāpj tie, kas brauca līdzi spēlētājam
	if car_state=="":
		if enemy_near(jeep.position,SEIZE_CLEAR):
			seize_clock = 0.0
			return
		seize_clock += delta
		if seize_clock<SEIZE_AFTER: return
		if seizer==null or not is_instance_valid(seizer) or seizer.dead:
			seizer = pick_seizer()
			if seizer==null: return
			seizer.go(car_spot(-1.8,0.0),3.0)
		if seizer.position.distance_to(jeep.position)<4.0:
			if not jeep_seized: game.message("Sedzējgrupa sagrābusi čekistu mašīnu!")
			jeep_seized = true
			seizer.go(seizer.position,1.0,true)
			car_state = "taken"
			car_next = "rally" if jeep.loaded else "shop"
	elif car_state=="taken":
		if seizer==null or not is_instance_valid(seizer) or seizer.dead:
			seizer = null
			car_state = ""
			return
		if reserve_alive()>0 or enemy_near(jeep.position,SEIZE_CLEAR): return # vēl jākaujas
		if seizer.position.distance_to(jeep.position)>5.0: # atgājis (kāvies) — nāk atpakaļ
			if seizer.goal==Vector3.INF or seizer.goal.distance_to(jeep.position)>5.0: seizer.go(car_spot(-1.8,0.0),3.0)
			return
		car_next = "rally" if jeep.loaded else "shop"
		crew = [seizer]
		seat_crew(seizer,0)
		var seats := 3 if car_next=="shop" else 1 # ar kravu aizmugures solā vietas nav
		var near: Array = members("Ceļu nosegšana").filter(func(ally): return ally!=seizer and ally.position.distance_to(jeep.position)<SEIZE_REACH)
		near.sort_custom(func(a, b): return a.position.distance_to(jeep.position)<b.position.distance_to(jeep.position))
		for ally in near.slice(0,seats):
			crew.append(ally)
			ally.go(car_spot(1.8,0.4*crew.size()),3.0)
		board_clock = 0.0
		car_state = "board"
	elif car_state=="board":
		board_clock += delta
		var aboard := true
		for index in range(1,crew.size()):
			var ally = crew[index]
			if ally.riding: continue
			if ally.position.distance_to(jeep.position)<3.6: seat_crew(ally,index)
			else:
				aboard = false
				if ally.goal==Vector3.INF or ally.goal.distance_to(jeep.position)>6.0: ally.go(car_spot(1.8,0.4*index),3.0) # cits rīkojums viņu aizsaucis — atpakaļ uz mašīnu
		if aboard or board_clock>=BOARD_WAIT:
			crew = crew.filter(func(ally): return ally.riding) # kas nav paspējis, iet kājām
			jeep.scripted = true
			jeep.collision_layer = 1|4
			plan_route(posts.shop if car_next=="shop" else posts.rally)
			car_state = car_next
			game.message("Sedzējgrupa ar čekistu mašīnu brauc uz veikalu pēc precēm." if car_next=="shop" else "Mašīna ar precēm brauc uz savākšanās vietu.")
	elif car_state in ["shop","rally"]:
		if enemy_near(jeep.position,CAR_DANGER):
			game.message("Pretinieks pie ceļa — sedzējgrupa izlec no mašīnas!")
			crew_out()
			crew.clear()
			seize_clock = 0.0
			car_state = "taken"
			return
		var arrived: bool = drive_route(delta)
		if car_state=="shop" and (flat_gap(jeep.position,posts.shop)<LOAD_REACH-3.0 or arrived):
			if flat_gap(jeep.position,posts.shop)>LOAD_REACH: # līdz veikalam netika
				game.message("Mašīna līdz veikalam netiek — sedzējgrupa iet kājām.")
				crew_out(posts.rally if phase>=3 else Vector3.INF)
				crew.clear()
				car_state = "done"
				return
			jeep.speed = 0.0
			jeep.scripted = false
			crew_load = 0.0
			for index in range(1,crew.size()): # pārējie izkāpj un nes preces
				var ally = crew[index]
				ally.riding = false
				ally.position = car_spot(1.7,0.9*index)
				ally.go(free_spot(posts.shop+Vector3(1.2*index,0,1.5)),2.2)
			car_state = "load"
			game.message("Sedzējgrupa piebraukusi pie veikala un krauj preces mašīnā.")
		elif car_state=="rally" and (flat_gap(jeep.position,posts.rally)<DELIVER_REACH*0.5 or arrived):
			crew_out(posts.rally)
			crew.clear()
			car_state = "done"
			game.message("Mašīna ar precēm ir savākšanās vietā." if flat_gap(jeep.position,posts.rally)<DELIVER_REACH else "Mašīna tālāk netiek — preces paliek tajā.")
	elif car_state=="load":
		if enemy_near(jeep.position,CAR_DANGER):
			crew_out()
			crew.clear()
			seize_clock = 0.0
			car_state = "taken"
			return
		if phase<2: return # veikals vēl nav ieņemts
		crew_load += delta
		if crew_load<LOAD_TIME: return
		jeep.load_cargo()
		goods = true
		for index in range(crew.size()-1,1,-1): # aizmugures solā tagad ir krava: divi iet kājām
			crew[index].go(free_spot(posts.rally+Vector3(rng.randf_range(-3,3),0,rng.randf_range(-3,3))),2.8)
			crew.remove_at(index)
		if crew.size()>1: seat_crew(crew[1],1)
		jeep.scripted = true
		plan_route(posts.rally)
		car_state = "rally"
		game.message("Mašīna piekrauta — sedzējgrupa ved preces uz savākšanās vietu pie brasla.")

func equip(code: String, rounds: int) -> void:
	var combat = game.combat
	if dress_team: game.art.wardrobe.dress(game.player.model,game.art.wardrobe.look_for(role)) # spēlētājs izskatās kā izvēlētais kaujinieks
	var kind: String = PLAYER_GUNS.get(code,"mosin")
	var total: int = int(roster.get("municija_uz_ieroci",{}).get(code,60)) if rounds<0 else rounds
	combat.primary_kind = kind
	combat.has_pistol = code=="MG34" # ložmetējniekam otrs ierocis ir pistole
	combat.spread_warned = false
	combat.heat = 0.0; combat.jammed = false
	combat.magazines[0] = mini(int(combat.GUNS[kind].capacity),total)
	combat.reserves[0] = total-combat.magazines[0]
	combat.magazines[1] = 8 if combat.has_pistol else 0
	combat.reserves[1] = maxi(0,int(roster.get("municija_uz_ieroci",{}).get("P",16))-8) if combat.has_pistol else 0
	combat.weapon = 0
	combat.reload_left = 0; combat.cooldown = 0
	game.throwables.reset() # jauna misija: uguns nodzēsta, nodegušās mājas atkal stāv
	game.throwables.counts = {"grenade":int(roster.get("granatas_katram",0)),"molotov":0}
	game.kit.pack_rounds = {}
	combat.update_model()

func marker(color: Color) -> Label3D:
	var mark := Label3D.new()
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.fixed_size = true
	mark.pixel_size = 0.0017
	mark.font_size = 26
	mark.modulate = color
	mark.outline_size = 5
	mark.outline_modulate = Color(0,0,0,color.a*0.6)
	game.add_child(mark)
	return mark

# Kam spēlētājam jāseko: grupas komandierim, ja spēlētājs ir viņa grupā, citādi savas grupas pirmajam dzīvajam biedram.
func leader() -> Node3D:
	var own: Array = members(role_group)
	for ally in own:
		if ally.commander: return ally
	return own[0] if not own.is_empty() else null

# Atjauno demo misijas stāvokli.
func clear() -> void:
	if not running(): return
	running_id = ""
	for ally in allies:
		if is_instance_valid(ally): ally.queue_free()
	allies.clear()
	for person in civilians:
		if is_instance_valid(person): person.queue_free()
	civilians.clear()
	for person in workers:
		if is_instance_valid(person): person.queue_free()
	workers.clear()
	jeep_seized = false; seize_clock = 0.0; seizer = null
	car_state = ""; car_next = ""; crew.clear(); car_route.clear(); passengers.clear()
	residents.clear()
	if game.landscape.has_method("set_flag"): game.landscape.set_flag(false)
	if is_instance_valid(guide): guide.queue_free()
	if is_instance_valid(leader_mark): leader_mark.queue_free()
	for index in range(mini(saved_routes.size(),game.guards.size())):
		var back: Array[Vector3] = []
		for point in saved_routes[index]: back.append(point)
		game.guards[index].route = back
	saved_routes.clear()
	if is_instance_valid(jeep): jeep.queue_free()
	arm(game.guards[GUNNER],"ppsh")
	for guard in game.guards:
		guard.set_physics_process(true)
		guard.show()
		guard.collision_layer = 0 if guard.dead else 4
		guard.march_speed = 0.0
	game.weather.load_site(game.weather.DEMO_SITE,game.weather.DEMO_SKY)
	game.weather.deadline = game.weather.DEADLINE
	game.combat.primary_kind = "kar98"
	game.debrief.mission = "demo"
	game.spectator.friends = []
	role = ""

func restart() -> bool:
	return start(role)

# --- Savējie ---

func living() -> Array:
	return allies.filter(func(ally): return is_instance_valid(ally) and not ally.dead)

# Gājiena izkārtojums (ally.gd): vienas grupas kaujinieki, kas iet uz tuviem mērķiem, veido vienu virkni.
# Atgriež priekšējo (lead; pirmajam — null), vietas numuru un virknes lielumu.
const FORM_GOALS := 40.0 # tik tuvu jābūt mērķiem, lai ietu kopā
const FORM_NEAR := 12.0  # tik tuvu mērķim izkārtojums izjūk — katrs ieņem savu vietu
func formation(ally: Node) -> Dictionary:
	var party := []
	for other in living():
		if other.group!=ally.group or other.civilian or other.posted or other.goal==Vector3.INF or other.arrived(FORM_NEAR): continue
		if other.goal.distance_to(ally.goal)<FORM_GOALS: party.append(other)
	var slot := party.find(ally)
	return {"lead":party[0] if slot>0 else null,"slot":maxi(slot,0),"count":party.size()}

func members(group: String) -> Array:
	return living().filter(func(ally): return ally.group==group)

func alive_count() -> int:
	return living().size()+(1 if game.combat.health>0 else 0)

# Soda punkti: par nošautiem lauku dzīvniekiem un par šaušanu uz ciema iedzīvotājiem. Misiju tie neizgāž.
const PENALTY := {"cow":20,"dog":10,"rooster":5,"hen":5,"goose":5,"horse":40,"pig":15,"sheep":10,"civilian_hit":50,"civilian_dead":100}
const LOSS_TITLES := {"cow":"nošautas govis","dog":"nošauti suņi","rooster":"nošauti gaiļi","hen":"nošautas vistas","goose":"nošautas zosis","horse":"nošauti zirgi","pig":"nošautas cūkas","sheep":"nošautas aitas","civilian_hit":"ievainoti ciema iedzīvotāji","civilian_dead":"nošauti ciema iedzīvotāji"}

func penalty_points() -> int:
	var total := 0
	for key in losses: total += int(losses[key])*int(PENALTY[key])
	return total

func animal_killed(animal: Node) -> void:
	if not running(): return
	losses[animal.kind] += 1
	game.message("%s: −%d punkti." % [{"cow":"Nošauta govs","dog":"Nošauts suns","rooster":"Nošauts gailis","hen":"Nošauta vista","goose":"Nošauta zoss","horse":"Nošauts zirgs","pig":"Nošauta cūka","sheep":"Nošauta aita"}[animal.kind],PENALTY[animal.kind]])

# Spēlētājs trāpījis ciema iedzīvotājam: ievainots vai nošauts — soda punkti.
func civilian_shot(person: Node) -> void:
	if not running(): return
	var key := "civilian_dead" if person.dead else "civilian_hit"
	losses[key] += 1
	game.message("%s: −%d punkti." % ["Nošauts ciema iedzīvotājs" if person.dead else "Ievainots ciema iedzīvotājs",PENALTY[key]])

# Spēlētājs iešāvis savējam: misija izgāzta.
func friendly_fire(ally: Node) -> void:
	if not running() or not game.result.is_empty(): return
	friendly = ally.nickname
	game.finish(false,"friendly")

# Slēpņa vietas ceļa nosegšanai: nevis ceļmalā, bet 32–75 m nostāk aiz aizsega (koka, krūma), no kurienes ceļš ir redzams un apšaudāms.
func ambush_spots(road: Vector3, count: int) -> Array:
	var options: Array = []
	for point in game.landscape.cover_points:
		var offset := Vector3(point.x-road.x,0,point.z-road.z)
		if offset.length()<32.0 or offset.length()>75.0 or game.landscape.road_edge(point.x,point.z)<20.0: continue
		var away := offset.normalized()
		for side in [-1.0,1.0]:
			var spot: Vector3 = ground(point+away*0.9+Vector3(-away.z,0,away.x)*0.8*side)
			if game.landscape.water_depth(spot.x,spot.z)>0.0: continue
			if game.combat.ray(spot+Vector3.UP,road+Vector3.UP,1).is_empty():
				options.append({"spot":spot,"cost":absf(offset.length()-45.0)})
				break
	# Mājas: pozīcija pie ēkas stūra, no kura ceļš redzams (ēkas nav ieejamas, tāpēc „mājā” nozīmē aiz tās sienas).
	for house in game.landscape.houses:
		var basis := Basis(Vector3.UP,float(house.turn))
		for corner in [Vector3(1,0,1),Vector3(1,0,-1),Vector3(-1,0,1),Vector3(-1,0,-1)]:
			var spot: Vector3 = ground(house.centre+basis*Vector3(corner.x*(house.size.x*0.5+0.8),0,corner.z*(house.size.y*0.5+0.8)))
			var reach := Vector2(spot.x-road.x,spot.z-road.z).length()
			if reach<25.0 or reach>90.0: continue
			if game.combat.ray(spot+Vector3.UP,road+Vector3.UP,1).is_empty(): options.append({"spot":spot,"cost":absf(reach-45.0)-10.0})
	# Bēniņi: atvere zelminī, kas vērsta pret ceļu — labākā vieta, ja no tās ceļš redzams.
	for spot in game.landscape.posts:
		if spot.kind!="attic": continue
		var span := Vector2(spot.at.x-road.x,spot.at.z-road.z).length()
		var out := Vector3(-sin(float(spot.yaw)),0,-cos(float(spot.yaw)))
		var to_road: Vector3 = (road-spot.at); to_road.y = 0
		if span<25.0 or span>110.0 or out.dot(to_road.normalized())<0.5 or game.landscape.road_edge(spot.entry.x,spot.entry.z)<18.0: continue
		if game.combat.ray(spot.at+Vector3.UP*1.2,road+Vector3.UP,1).is_empty():
			options.append({"spot":spot.entry,"cost":-30.0+span*0.1})
			post_by_entry[spot.entry] = spot
	options.sort_custom(func(a,b): return a.cost<b.cost)
	var chosen: Array = []
	for option in options:
		var apart := true
		for other in chosen: apart = apart and other.distance_to(option.spot)>=5.0
		if apart: chosen.append(option.spot)
		if chosen.size()>=count: break
	# Ja aizsega nav (klajš lauks): guļus 45 m no ceļa.
	var slot := 0
	while chosen.size()<count:
		chosen.append(free_spot(road+Vector3(6.0*slot,0,45.0)))
		slot += 1
	return chosen

func ally_fell(ally: Node) -> void:
	fallen.append(ally.nickname)
	game.message("„%s” kritis." % ally.nickname)

# Pretinieks, uz kuru šis kaujinieks drīkst šaut: tuvākais sargs ieroča darbības attālumā, kuru viņš pats nupat redzējis
# (spot_enemies(): redzes leņķis, apvidus, gaisma) un līdz kuram ir brīvs stars; tikai pēc trauksmes.
# Slēpņa uguns disciplīna: kamēr palīgspēku mašīna vēl brauc un nav iebraukusi nāves zonā (KILL_ZONE metri no ceļa vietas,
# ko slēpnis sedz), ceļu nosegšanas grupa nešauj — uguni atklāj visi reizē, ložmetējs kopā ar mašīnpistoli un snaiperi.
# Ja mašīna apstājas agrāk (braucēji kādu ierauga vai pa to šauj spēlētājs), gaidīšana beidzas. KILL_ZONE — autora izvēle.
# Noteikums (lietotāja norāde, 0.99.8): kamēr kauja pie slēpņa nav sākusies, pretinieku apzināti pielaiž tuvāk, lai iznīcinātu
# ātrāk un drošāk; kad tā sākusies (ambush_started), šauj visi uz visu, ko aizsniedz. Kauja pie slēpņa sākas, kad:
#  • mašīna iebrauc nāves zonā (KILL_ZONE) vai apstājas agrāk;  • kāds no slēpņa izšauj (arī spēlētājs, ja ir slēpnī);
#  • kādam no slēpņa trāpa vai pretinieks ir tuvāk par COVER_SELF. Kauja ciemā slēpņa kauju nesāk — tas ir cits uzdevums.
const KILL_ZONE := 40.0
const COVER_SELF := 80.0
var ambush_started := false
var ambush_shots := -1 # spēlētāja šāvienu skaits iepriekšējā pārbaudē
func ambush_open() -> bool:
	if ambush_started: return true
	if reinforced and (jeep_stopped or jeep_seized or not is_instance_valid(jeep)): ambush_started = true
	elif reinforced and Vector2(jeep.position.x-posts.west.x,jeep.position.z-posts.west.z).length()<=KILL_ZONE: ambush_started = true
	return ambush_started

# Pārbauda pārējos kaujas sākuma iemeslus; sauc advance().
func ambush_watch() -> void:
	if ambush_started or phase<1: return
	var mine: bool = role_group=="Ceļu nosegšana"
	if mine and ambush_shots>=0 and game.combat.shot_count>ambush_shots: ambush_started = true
	ambush_shots = game.combat.shot_count
	for ally in members("Ceļu nosegšana"):
		if ally.health<100 or ally.shots>0: ambush_started = true
		for guard in game.guards:
			if not guard.dead and guard.visible and not guard.riding and guard.position.distance_to(ally.position)<COVER_SELF: ambush_started = true
	if ambush_started: game.message("Slēpnis atklāj uguni!")

func ambush_waits(ally: Node) -> bool:
	return ally.group=="Ceļu nosegšana" and not ambush_open()

func cover_quiet(ally: Node) -> bool:
	return ambush_waits(ally)

func target_for(ally: Node) -> Node3D:
	if not alarm or ambush_waits(ally): return null
	var best: Node3D = null
	var best_distance: float = float(ally.spec().range)
	var seen: Dictionary = spotted.get(ally.get_instance_id(),{})
	for index in seen:
		var guard = game.guards[index]
		if guard.dead or not guard.visible or guard.routed or clock-float(seen[index])>SPOT_FRESH: continue # uz bēgošu bez ieroča nešauj
		var distance: float = ally.position.distance_to(guard.position)
		if distance<best_distance and ally.sees(guard.position+Vector3.UP*1.2):
			best = guard; best_distance = distance
	return best

func shot_fired(_ally: Node) -> void:
	_ally.last_shot = clock
	raise_alarm(null,_ally.position)

func raise_alarm(guard: Node, at: Vector3) -> void:
	if alarm: return
	alarm = true
	alarm_clock = clock
	game.message("Trauksme! Ciemā šauj.")
	send_civilians_home()
	var observer: Node = guard
	if observer==null:
		for candidate in game.guards:
			if not candidate.dead and candidate.visible and candidate.position.distance_to(at)<game.squad.shot_reach() and (observer==null or candidate.position.distance_to(at)<observer.position.distance_to(at)): observer = candidate # šāvienu ciemā dzird visi; ziņo tuvākais
	if observer!=null: game.squad.report(observer,at,true)

# Sargs pamana kaujinieku pēc redzamības modeļa (sight.gd): pirms trauksmes sargs ir mierīgs un pamana tuvāk.
func notices(guard: Node, target: Node3D, calm: bool) -> bool:
	return sight.sees(guard.position+Vector3.UP*1.55,guard.facing,target.position,stance(target),still(target),calm)

const WATCH_EVERY := 0.25
var watch_clock := 0.0
func watch(delta: float = WATCH_EVERY) -> void:
	if not alarm and game.squad.hostile: raise_alarm(null,game.player.position)
	if alarm: return
	watch_clock -= delta
	if watch_clock>0.0: return
	watch_clock = WATCH_EVERY
	for guard in game.guards:
		if guard.dead or not guard.visible: continue
		for ally in living():
			if notices(guard,ally,true):
				raise_alarm(guard,ally.position)
				return

# Ko sargs zina par kaujinieku (sightings). Sargs redz pēc sight.gd; ko redzējis, to vietu atceras MEMORY sekundes un šauj uz to.
# Sargs un spēlētājs apvidus misijā: tas pats redzamības modelis (guard.gd, can_see_player()).
func guard_sees_player(guard: Node) -> bool:
	var calm: bool = not alarm and not game.squad.hostile
	if game.in_cover() and game.player.crouching: return guard.position.distance_to(game.player.position)<3.0
	return sight.sees(game.art.head_position(guard.model),guard.view_direction(),game.player.global_position,stance(game.player),still(game.player),calm)

# Ko sargs zina par kaujinieku (sightings). Sargs redz pēc sight.gd; ko redzējis, atceras MEMORY sekundes un šauj tēmēti.
# Šāvienu, kura uzliesmojumu neredz (aiz muguras, no krūmiem, par tālu), tikai dzird: pirmajā reizē pagriežas pret skaņu,
# pēc atkārtotiem šāvieniem šauj aptuveni — uz minēto vietu (guess()), un trāpa reti (BLIND_HIT).
const REVEAL := 3.0
const MEMORY := 20.0
const TURN_TIME := 0.7
const BLIND_HIT := 0.04
const BLIND_NEAR := 3.0
var sightings := {} # sarga numurs -> {kaujinieka instance_id: {"seen","heard","shot","at","time"}}
func knowledge(index: int, ally: Node) -> Dictionary:
	if not sightings.has(index): sightings[index] = {}
	var all: Dictionary = sightings[index]
	if not all.has(ally.get_instance_id()): all[ally.get_instance_id()] = {"seen":-99.0,"heard":0,"shot":-99.0,"at":Vector3.INF,"time":-99.0}
	return all[ally.get_instance_id()]

# 2 — redz (tēmēta uguns); 1 — nesen redzēja vai dzirdējis vairākus šāvienus (uguns uz atcerēto vai minēto vietu);
# 0 — nezina vai tikko sadzirdēja pirmo šāvienu.
func aware(index: int, guard: Node, ally: Node) -> int:
	var known := knowledge(index,ally)
	var eye: Vector3 = guard.position+Vector3.UP*1.55
	var fired: bool = clock-float(ally.last_shot)<REVEAL
	if notices(guard,ally,false) or (fired and sight.flash_seen(eye,guard.facing,ally.position)):
		known.seen = clock
		known.at = ally.position
		known.time = clock
		return 2
	if clock-float(known.seen)<=MEMORY: return 1 # vairs neredz, bet atceras, kur bija: šauj uz to vietu
	if float(ally.last_shot)>float(known.shot) and guard.position.distance_to(ally.position)<SHOT_HEARD: # jauns šāviens, ko dzird
		known.heard = int(known.heard)+1 if clock-float(known.time)<HEARD_RESET else 1
		known.shot = ally.last_shot
		known.time = clock
		known.at = guess(guard.position,ally.position,int(known.heard),sight.cover_height(ally.position)>=sight.CROP_HEIGHT)
	return 1 if int(known.heard)>=2 and clock-float(known.time)<HEARD_RESET else 0

func heard_shot(index: int, ally: Node) -> bool:
	var known := knowledge(index,ally)
	return int(known.heard)>=1 and clock-float(known.time)<REVEAL

# Sargi šauj arī uz savējiem kaujiniekiem (guard.gd pats tēmē tikai uz spēlētāju) — tikai uz tiem, par kuriem zina (aware()).
# Pretinieka ieroču iedarbīgais tālums (avoti — ally.gd WEAPONS; DP-27 800 m: https://en.wikipedia.org/wiki/Degtyaryov_machine_gun)
# un trāpījuma iespēja pēc tās pašas mērītās līknes kā savējiem (ballistics.gd; skill un stretch — kā ally.gd WEAPONS tā paša
# veida ierocim). Līdz 0.99.6 visiem bija 0,38, kas krita līdz 130 m, un tāluma robežas nebija.
const Ballistics := preload("res://scripts/ballistics.gd")
const GUARD_GUNS := Ballistics.GUARD
func crossfire(delta: float) -> void:
	if not game.squad.hostile: return
	for index in range(game.guards.size()):
		var guard = game.guards[index]
		if guard.dead or not guard.visible or guard.riding or guard.can_see_player() or guard.state in ["BOUND","FALLBACK","FLEE"]: continue # pārskrienot un bēgot nešauj
		var heavy: bool = index==GUNNER
		var spec: Dictionary = GUARD_GUNS.get(str(guard.model.get_node("Torso/Weapon").get_meta("weapon_kind","mosin")),GUARD_GUNS["mosin"])
		guard_timers[index] = float(guard_timers.get(index,1.5))-delta
		if guard_timers[index]>0.0: continue
		var best: Node3D = null
		var best_distance := INF
		var blind: Node3D = null
		var heard: Node3D = null
		for ally in living():
			var distance: float = guard.position.distance_to(ally.position)
			var level := aware(index,guard,ally)
			if level==2:
				if distance<best_distance and distance<=float(spec.range): # tālāk par ieroča iedarbīgo tālumu nešauj
					best = ally; best_distance = distance
			elif level==1:
				if blind==null or distance<guard.position.distance_to(blind.position): blind = ally
			elif heard_shot(index,ally) and (heard==null or distance<guard.position.distance_to(heard.position)): heard = ally
		var automatic: bool = guard.magazine_capacity()!=guard.MAGAZINE_RIFLE
		if best==null:
			guard_timers[index] = 0.5
			var source: Node3D = blind if blind!=null else heard
			if source==null: continue
			# Šāviens, kura vietu neredz: pagriežas pret minēto vietu (guard.gd skatās uz last_seen).
			var spot: Vector3 = knowledge(index,source).at
			var toward: Vector3 = spot-guard.position; toward.y = 0
			var faced: bool = toward.length()<0.1 or guard.facing.dot(toward.normalized())>0.9
			guard.last_seen = spot
			guard.suspicion = 100
			if guard.state=="PATROL": game.squad.set_role(guard,"COVER")
			if toward.length()>0.1: guard.facing = toward.normalized()
			guard_timers[index] = TURN_TIME
			if blind==null or not faced: continue
			# Atkārtoti šāvieni no neredzamas vietas: šauj aptuveni uz minēto vietu.
			guard_timers[index] = (0.5 if automatic else 2.4)*rng.randf_range(0.8,1.3)
			if not guard.spend_round(): continue
			var blind_gun: Node3D = guard.model.get_node("Torso/Weapon")
			var blind_muzzle: Vector3 = blind_gun.to_global(blind_gun.get_meta("muzzle",Vector3(0,0,-0.7)))
			var blind_at: Vector3 = spot+Vector3(rng.randf_range(-2,2),rng.randf_range(0.3,1.5),rng.randf_range(-2,2))
			if Vector2(spot.x-blind.position.x,spot.z-blind.position.z).length()<BLIND_NEAR and rng.randf()<BLIND_HIT: blind.take_damage(20 if heavy else 14 if automatic else 34)
			game.sound.play_at("ppsh" if automatic else "rifle",blind_muzzle,-6)
			game.combat.trace(blind_muzzle,blind_at)
			continue
		# Soļojošs sargs, ieraudzījis kaujinieku, apstājas un ieņem pozīciju.
		if guard.state=="PATROL":
			guard.last_seen = best.position
			guard.suspicion = 100
			game.squad.set_role(guard,"COVER")
		guard_timers[index] = (0.5 if automatic else 2.4)*rng.randf_range(0.8,1.3)
		if not guard.spend_round(): continue
		var aim: Vector3 = best.position-guard.position; aim.y = 0
		guard.facing = aim.normalized()
		var gun: Node3D = guard.model.get_node("Torso/Weapon")
		var muzzle: Vector3 = gun.to_global(gun.get_meta("muzzle",Vector3(0,0,-0.7)))
		var chest: Vector3 = best.position+Vector3.UP*1.2
		if rng.randf()<Ballistics.chance(spec,best_distance)*guard.aim_factor(): best.take_damage(int(spec.damage))
		else: chest += Vector3(rng.randf_range(-1,1),rng.randf_range(-0.5,0.7),rng.randf_range(-1,1))
		game.sound.play_at("ppsh" if automatic else "rifle",muzzle,-6)
		game.combat.trace(muzzle,chest)

# --- Gaita pa soļiem (pavēles 3.b punkts) ---

func set_phase(value: int) -> void:
	phase = value
	phase_clock = 0.0

func order_cover() -> void:
	var cover := members("Ceļu nosegšana")
	west_spots = ambush_spots(posts.west,3)
	south_spots = ambush_spots(posts.south,3)
	# Visa ceļu nosegšanas grupa — uz Zaubes ceļa: pa to var atbraukt palīgspēki. Spēlētājam paliek pēdējā brīvā vieta (own_post()).
	for index in range(cover.size()):
		var place: Vector3 = west_spots[mini(index,west_spots.size()-1)]
		if post_by_entry.has(place): cover[index].take_post(post_by_entry[place])
		else: cover[index].go(place,2.8,true)
		cover[index].watch = posts.west # savā vietā pagriežas pret ceļu
	# Novērotājs zīmi ir devis; tagad viņš nosedz ceļu no Taurupes puses.
	for ally in members("Novērotājs"):
		if post_by_entry.has(south_spots[0]): ally.take_post(post_by_entry[south_spots[0]])
		else: ally.go(south_spots[0],2.8,true)
		ally.watch = posts.south
	var team := members("Trieciengrupa") # pa to laiku trieciengrupa pievirzās ciemam
	for index in range(team.size()): team[index].go(free_spot(posts.stage+Vector3(2.0*(index%3),0,2.0*(index/3))),2.2)

func cover_ready() -> bool:
	for ally in members("Ceļu nosegšana")+members("Novērotājs"):
		if not ally.arrived(4.0): return false
	return true

func order_assault() -> void:
	var team := members("Trieciengrupa")
	for index in range(team.size()):
		team[index].go(posts.council+Vector3(1.2*index,0,1.0) if team[index].commander or index==0 else posts.shop+Vector3(1.2*index,0,0),2.2)

# Pēc trauksmes ceļu nosegšana paliek postenī, līdz palīgspēki apturēti vai pagājis HOLD_TIME, un tikai tad atiet.
func order_withdraw() -> void:
	holding = alarm
	for ally in living():
		if holding and ally.group=="Ceļu nosegšana": continue
		ally.go(free_spot(posts.rally+Vector3(rng.randf_range(-3,3),0,rng.randf_range(-3,3))),2.8)

func release_cover() -> void:
	holding = false
	game.message("Ceļu nosegšana atraujas un atiet.")
	for ally in members("Ceļu nosegšana"): ally.go(free_spot(posts.rally+Vector3(rng.randf_range(-3,3),0,rng.randf_range(-3,3))),2.8)

# 0.99.15 (lietotāja norāde): sedzējgrupa palīgspēkus piebeidz līdz pēdējam vai krīt pati. Kad kauja pie slēpņa sākusies un
# sedzējs HUNT_AFTER sekundes nevienu neredz un nav šāvis, viņš pamet vietu un pieliecies iet uz tuvāko dzīvo čekistu;
# ieraugot šauj (target_for()). Uz bēgošu vai paslēpušos bez ieroča neiet. Skaitļi ir autora izvēle.
const HUNT_AFTER := 8.0
const HUNT_EVERY := 2.5
var hunt_clock := 0.0
var hunting := {} # sedzēja instance_id -> true, kamēr viņš meklē

func hunt_quarry(ally: Node) -> Node:
	var best: Node = null
	for index in RESERVE:
		var guard = game.guards[index]
		if guard.dead or guard.routed or guard.riding or not guard.visible: continue
		if best==null or guard.position.distance_to(ally.position)<best.position.distance_to(ally.position): best = guard
	return best

func cover_hunt(delta: float) -> void:
	if not ambush_started or not reinforced or reserve_alive()==0:
		hunting.clear()
		return
	hunt_clock -= delta
	if hunt_clock>0.0: return
	hunt_clock = HUNT_EVERY
	for ally in members("Ceļu nosegšana"):
		if ally.riding or ally.civilian: continue
		var id: int = ally.get_instance_id()
		if target_for(ally)!=null:
			hunting.erase(id)
			continue
		if clock-float(ally.last_shot)<HUNT_AFTER and not hunting.has(id): continue
		var quarry := hunt_quarry(ally)
		if quarry==null: continue
		if not hunting.has(id): game.message("„%s” iet piebeigt atlikušos." % ally.nickname)
		hunting[id] = true
		ally.go(free_spot(quarry.position),2.8,true)

func someone_at(point: Vector3, radius: float, group: String) -> bool:
	for ally in members(group):
		if Vector2(ally.position.x-point.x,ally.position.z-point.z).length()<radius: return true
	return role_group==group and game.combat.health>0 and Vector2(game.player.position.x-point.x,game.player.position.z-point.z).length()<radius

func advance(delta: float) -> void:
	clock += delta
	phase_clock += delta
	game.squad.presence.timer = maxf(game.squad.presence.timer,30.0) # šajā misijā sargi nesasaucas
	watch(delta)
	spot_enemies(delta)
	crossfire(delta)
	if alarm and not reinforced and clock-alarm_clock>=REINFORCE_DELAY: send_reinforcements()
	if reinforced and phase<3:
		for index in RESERVE:
			if not game.guards[index].dead and game.guards[index].position.distance_to(game.FARM)<70.0: reinforcements_reached = true
	if reinforced: drive_jeep(delta)
	ambush_watch()
	tend_workers(delta)
	seize_jeep(delta)
	if alarm: guard_tactics(delta)
	residents.update(delta)
	if phase==0 and phase_clock>=OBSERVE_TIME:
		steps[0] = true
		game.message("„Dzērve” noņem cepuri — ciemā karaspēka nav. Nosedz ceļus.")
		order_cover()
		set_phase(1)
	elif phase==1 and (cover_ready() or phase_clock>=COVER_WAIT):
		steps[1] = true
		game.message("Ceļi nosegti. Trieciengrupa iet uz ciema padomi un veikalu.")
		order_assault()
		if not game.doors.is_empty(): game.doors[0].set_open(true,true) # ciema padomes durvis
		set_phase(2)
	elif phase==2:
		if not game.documents:
			take_clock = take_clock+delta if someone_at(game.FARM,8.0,"Trieciengrupa") and members("Trieciengrupa").size()>0 else 0.0
			if take_clock>=TAKE_TIME:
				game.documents = true
				game.message("Ciema padomes dokumenti paņemti.")
		if not flag_raised:
			flag_clock = flag_clock+delta if someone_at(game.landscape.flag_foot(),14.0,"Trieciengrupa") else 0.0
			if flag_clock>=FLAG_TIME: raise_flag()
		load_car(delta)
		if not goods:
			goods_clock = goods_clock+delta if someone_at(posts.shop,4.5,"Trieciengrupa") or Vector2(game.player.position.x-posts.shop.x,game.player.position.z-posts.shop.z).length()<3.0 else 0.0
			if goods_clock>=TAKE_TIME:
				goods = true
				game.message("Preces no veikala paņemtas.")
		if game.documents and goods and flag_raised:
			steps[2] = true
			game.message("„Mauriņa” svilpiens — atiešana uz savākšanās vietu pie brasla!")
			order_withdraw()
			set_phase(3)
	if phase==3: load_car(delta)
	# 0.99.15: ja kauja pie slēpņa ir sākusies, sedzēji neatiet, kamēr dzīvs kaut viens no palīgspēkiem (HOLD_TIME attiecas tikai
	# uz gaidīšanu, ja palīgspēki nav atbraukuši vai kauja nav sākusies).
	if phase==3 and holding and ((reinforced and reserve_alive()==0) or (phase_clock>=HOLD_TIME and not (ambush_started and reserve_alive()>0))): release_cover()
	cover_hunt(delta)
	if phase==3 and game.combat.health>0 and Vector2(game.player.position.x-posts.rally.x,game.player.position.z-posts.rally.z).length()<8.0:
		steps[3] = true
		cargo_delivered = cargo_at_rally()
		game.finish(true,"scenario")
		return
	# Spēlētāja tēls kritis un vairs nav, kurā iemiesoties — akcija beigusies.
	if game.combat.health<=0 and possessable().is_empty() and game.result.is_empty():
		abandon = true
		game.spectator.stop(false)
		game.finish(false,"dead")

# Pretinieka kaujas kārtība pēc saskares (ik BOUND_TIME sekundes; palīgspēku vads un ciema sargi — katrs sava grupa):
#  - grupa kopīgi atceras pretinieka vietu THREAT_KEEP sekundes (threats): jaunākā vieta, ko kāds no grupas redzējis vai
#    pēc šāvieniem minējis (sightings), vai spēlētāja vieta, ja kāds viņu redz;
#  - tālu (tālāk par ASSAULT_RANGE): viens — ložmetējnieks, ja tāds ir — sedz ar uguni no vietas (COVER), pārējie apiet
#    no malām (FLANK), pārmaiņus no kreisās un labās puses;
#  - tuvu: uzbrūk pa pāriem — viens sedz, otrs pārskrien (BOUND), nākamajā reizē mainās; tuvāk par CLOSE_RANGE vairs neskrien;
#  - ja uguns pārsvaru panākt neizdodas (no_superiority()), atkāpjas pa pāriem: viens sedz, otrs pārskrien atpakaļ
#    (FALLBACK), līdz ir RETREAT_FAR metrus no pretinieka; tur paliek aizsegā;
#  - kas sedz garā zālē vai zem uguns, tas notupstas — arī pretinieku garā zālē var neredzēt (sight.gd).
const BOUND_TIME := 5.0
const CLOSE_RANGE := 10.0
const ASSAULT_RANGE := 60.0
const THREAT_KEEP := 120.0
const FIRE_WINDOW := 15.0   # tik ilgā laikā salīdzina abu pušu uguni
const RETREAT_AFTER := 20.0 # tik ilgi pēc saskares par atkāpšanos vēl nelemj
const RETREAT_FAR := 160.0
const PRESSURE_SHOTS := 10  # ar mazāk šāvieniem logā par pārsvaru nerunā
var threats := {}   # grupa (0 — palīgspēki, 1 — ciema sargi) -> {"at","time","since","start","retreat"}
var fire_log: Array = [] # [pulkstenis, savējo šāvieni kopā, [palīgspēku izšautais, ciema sargu izšautais]]
func guard_group(index: int) -> int:
	return 0 if index in RESERVE else 1

func spent_by(group: int) -> int:
	var total := 0
	for index in range(game.guards.size()):
		if guard_group(index)==group: total += maxi(0,game.guards[index].ammo_capacity()-game.guards[index].ammo_left())
	return total

func shots_by_us() -> int:
	var total: int = game.debrief.shots()
	for ally in allies:
		if is_instance_valid(ally): total += ally.shots
	return total

# Uguns pārsvara nav: grupa zaudējusi pusi vīru vai pretinieks logā šāvis vismaz divreiz vairāk nekā grupa.
func no_superiority(group: int, alive: int) -> bool:
	var threat: Dictionary = threats[group]
	if clock-float(threat.since)<RETREAT_AFTER: return false
	if (int(threat.start)-alive)*2>=int(threat.start): return true
	if fire_log.size()<2: return false
	var pressure: int = int(fire_log[-1][1])-int(fire_log[0][1])
	var answer: int = int(fire_log[-1][2][group])-int(fire_log[0][2][group])
	return pressure>=PRESSURE_SHOTS and pressure>answer*2

# Jaunākā pretinieka vieta, ko šis sargs zina: redzēts vai pēc šāvieniem minēts kaujinieks, vai spēlētājs, ja viņu redz.
func known_threat(index: int, guard: Node) -> Dictionary:
	var best := {"at":Vector3.INF,"time":-99.0}
	if game.combat.health>0 and guard.can_see_player(): return {"at":game.player.position,"time":clock}
	for entry in sightings.get(index,{}).values():
		if entry.at!=Vector3.INF and float(entry.time)>float(best.time): best = {"at":entry.at,"time":float(entry.time)}
	return best

func guard_tactics(delta: float) -> void:
	bound_clock -= delta
	if bound_clock>0.0: return
	bound_clock = BOUND_TIME
	bound_turn += 1
	fire_log.append([clock,shots_by_us(),[spent_by(0),spent_by(1)]])
	while fire_log.size()>1 and clock-float(fire_log[0][0])>FIRE_WINDOW: fire_log.remove_at(0)
	for group in range(2):
		var team: Array = []
		var contact := false
		for index in range(game.guards.size()):
			var guard = game.guards[index]
			if guard_group(index)!=group or guard.dead or not guard.visible or guard.riding: continue
			team.append(guard)
			if group==0: guard.free_range = true # arī pēc saglabājuma ielādes
			if guard.state!="PATROL": contact = true
		if team.is_empty() or not contact: continue
		# Kopīgā ziņa par pretinieku.
		for guard in team:
			var found := known_threat(game.guards.find(guard),guard)
			if found.at==Vector3.INF: continue
			if not threats.has(group): threats[group] = {"at":found.at,"time":found.time,"since":clock,"start":team.size(),"retreat":false}
			elif float(found.time)>=float(threats[group].time):
				threats[group].at = found.at
				threats[group].time = found.time
		if not threats.has(group): # pirmā saskare bez redzēta pretinieka (trāpījums, biedra ziņojums): vieta, uz kuru sargs jau skatās
			for guard in team:
				if guard.state!="PATROL":
					threats[group] = {"at":guard.last_seen,"time":clock,"since":clock,"start":team.size(),"retreat":false}
					break
		if not threats.has(group): continue
		var threat: Dictionary = threats[group]
		if clock-float(threat.time)>THREAT_KEEP:
			threats.erase(group) # sen nekas nav redzēts un dzirdēts: pārmeklē pēdējo zināmo vietu (guard.gd, SEARCH)
			for guard in team:
				guard.hold_at = Vector3.INF
				game.squad.set_role(guard,"SEARCH")
				guard.suspicion = 60
				guard.colleague_search_left = game.squad.SEARCH_TIME
			continue
		threat.start = maxi(int(threat.start),team.size())
		if not threat.retreat and no_superiority(group,team.size()):
			threat.retreat = true
			game.sound.command("attack_command",team[0].position,"ОТХОДИМ! ПРИКРОЙ! — Atkāpjamies! Sedz!")
		var nearest := INF
		for guard in team: nearest = minf(nearest,guard.position.distance_to(threat.at))
		var base: Node = team[0]
		for guard in team:
			if game.guards.find(guard)==GUNNER: base = guard
		if group==0 and not threat.retreat and team.size()>=2:
			reserve_drill(team,threat,base)
			continue
		var slot := 0
		for guard in team:
			guard.hold_at = Vector3.INF
			guard.last_seen = threat.at
			guard.suspicion = 100
			var distance: float = guard.position.distance_to(threat.at)
			var role := "COVER"
			if threat.retreat:
				if distance<RETREAT_FAR and (team.size()==1 or (slot+bound_turn)%2==0): role = "FALLBACK"
			elif nearest>ASSAULT_RANGE:
				if guard!=base or team.size()==1:
					role = "FLANK"
					guard.flank_side = -1 if slot%2==0 else 1
					guard.flank_reach = clampf(distance*0.6,25.0,80.0)
			elif (slot+bound_turn)%2==0 and distance>CLOSE_RANGE: role = "BOUND"
			if role=="COVER" and (sight.cover_height(guard.position)>=0.6 or shots_by_us()>int(fire_log[0][1])): guard.kneel_left = maxf(guard.kneel_left,BOUND_TIME+0.5)
			game.squad.set_role(guard,role)
			guard.tactic_timer = 0.0
			slot += 1

# Palīgspēku rīcība zem uguns pēc izlēkšanas no mašīnas (lietotāja norāde, 0.99.5):
#  • uguns bāze — ložmetējnieks un vēl viens čekists — paliek aiz mašīnas un sedz: šauj precīzi, ja redz, citādi uz vietu,
#    no kuras šauj (crossfire());
#  • manevra pāris apiet no vienas puses (tālāk par ASSAULT_RANGE) vai uzbrūk tieši (tuvāk), īsiem pārskrējieniem; pēc katra
#    pārskrējiena noguļas un sedz;
#  • kamēr manevra pāris guļ, uguns bāze pievelkas klāt (ja atpalikusi vairāk par BASE_GAP un nav tuvāk par BASE_KEEP).
# Elementi kustas pamīšus pa BOUND_TIME sekundēm (bound_turn). Skaitļi ir autora izvēle.
const BASE_GAP := 30.0
const BASE_KEEP := 45.0
const BASE_STEP := 25.0
func reserve_drill(team: Array, threat: Dictionary, base: Node) -> void:
	var support: Array = [base]
	var movers: Array = []
	for guard in team:
		if guard==base: continue
		if support.size()<2 and team.size()>=4: support.append(guard)
		else: movers.append(guard)
	# Puse, no kuras apiet: tā, kur apejas galā ir augstāks augājs; izvēlas vienreiz.
	if not threat.has("side"):
		var from_base: Vector3 = base.position-threat.at; from_base.y = 0
		var reach: float = clampf(from_base.length()*0.6,25.0,80.0)
		var right: float = sight.cover_height(threat.at+from_base.normalized().rotated(Vector3.UP,1.15)*reach)
		var left: float = sight.cover_height(threat.at+from_base.normalized().rotated(Vector3.UP,-1.15)*reach)
		threat["side"] = -1.0 if left>right else 1.0
		game.sound.command("attack_command",base.position,"ПРИКРОЙ! ОБХОДИ! — Sedz! Apej!")
	var movers_turn: bool = bound_turn%2==0
	var lead := INF # tuvākā manevra čekista attālums līdz pretiniekam
	for guard in movers:
		var distance: float = guard.position.distance_to(threat.at)
		lead = minf(lead,distance)
		var role := "COVER"
		if movers_turn and distance>CLOSE_RANGE:
			role = "BOUND"
			if distance>ASSAULT_RANGE:
				role = "FLANK"
				guard.flank_reach = clampf(distance*0.6,25.0,80.0)
			guard.flank_side = float(threat.side)
			guard.prone_left = 0.0
			guard.hold_at = Vector3.INF
		else:
			guard.prone_left = BOUND_TIME+0.5 # pēc pārskrējiena noguļas, kur ir
			if guard.hold_at==Vector3.INF: guard.hold_at = guard.position
		drill_role(guard,threat,role)
	for guard in support:
		var distance: float = guard.position.distance_to(threat.at)
		var role := "COVER"
		if not movers_turn and not movers.is_empty() and distance-lead>BASE_GAP and distance>BASE_KEEP:
			role = "FLANK" # pievelkas klāt gandrīz taisni
			guard.flank_side = 0.05*float(threat.side)
			guard.flank_reach = maxf(distance-BASE_STEP,BASE_KEEP)
			guard.prone_left = 0.0; guard.kneel_left = 0.0
			guard.hold_at = Vector3.INF
		else:
			if guard.hold_at==Vector3.INF: guard.hold_at = guard.position # paliek, kur ir: aiz mašīnas vai kur nogūlies
			if is_instance_valid(jeep) and guard.position.distance_to(jeep.position)<6.0: guard.kneel_left = BOUND_TIME+0.5 # aiz mašīnas tup
			else: guard.prone_left = BOUND_TIME+0.5
		drill_role(guard,threat,role)

# Ceļš gar stāvošu mašīnu: ja taisne no vietas uz mērķi iet tuvāk par CAR_CLEAR no mašīnas vidus un sargs ir pie mašīnas,
# atgriež starppunktu aiz tā mašīnas gala, kas tuvāk mērķim, sarga pusē. Ceļa meklētājs mašīnu nezina.
const CAR_CLEAR := 2.2
func round_car(from: Vector3, to: Vector3) -> Vector3:
	if not is_instance_valid(jeep) or not jeep_stopped or from.distance_to(jeep.position)>8.0: return to
	var a := Vector2(from.x,from.z)
	var b := Vector2(to.x,to.z)
	var c := Vector2(jeep.position.x,jeep.position.z)
	var along := b-a
	var share := clampf((c-a).dot(along)/maxf(along.length_squared(),0.0001),0.0,1.0)
	if (a+along*share).distance_to(c)>CAR_CLEAR: return to
	var axis: Vector3 = jeep.global_basis.z; axis.y = 0; axis = axis.normalized()
	var beam: Vector3 = jeep.global_basis.x; beam.y = 0; beam = beam.normalized()
	var end := 1.0 if (to-jeep.position).dot(axis)>=0.0 else -1.0
	var flank := 1.0 if (from-jeep.position).dot(beam)>=0.0 else -1.0
	return ground(jeep.position+axis*end*3.4+beam*flank*2.0)

func drill_role(guard: Node, threat: Dictionary, role: String) -> void:
	guard.last_seen = threat.at
	guard.suspicion = 100
	game.squad.set_role(guard,role)
	guard.tactic_timer = 0.0

# Palīgspēku maršruts: pa Zaubes ceļu līdz ciema padomei.
func set_march_routes() -> void:
	for slot in range(RESERVE.size()):
		var guard = game.guards[RESERVE[slot]]
		if guard.dead: continue
		var march: Array[Vector3] = []
		# Izkārtojums: mežā kolonna, klajumā ķīlis — 3,5 m sāņus uz katru rindu (5 m pa diagonāli); atstatumu tur guard.gd keep_interval().
		var way: Array = game.landscape.approach
		for index in range(way.size()):
			var along: Vector3 = (way[mini(index+1,way.size()-1)]-way[maxi(index-1,0)]); along.y = 0
			var aside := Vector3(-along.z,0,along.x).normalized()
			var shift: float = 0.0 if not game.landscape.open_at(way[index]) else 3.5*float((slot+1)/2)*(1.0 if slot%2==1 else -1.0)
			march.append(ground(way[index]+aside*shift))
		march.append(ground(game.FARM+Vector3(-12+3*slot,0,10)))
		guard.route = march
		guard.set_physics_process(true)

# Palīgspēki atbrauc ar „Willys” džipu (spēles iecere: avotos nav, ar ko tie ieradās). Džips brauc pa Zaubes ceļu no
# vietas aiz kartes; četri vīri izkāpj, kad ierauga pretinieku JEEP_SIGHT attālumā vai kad džips sasniedz ceļa galu pie ciema.
const JEEP_SPEED := 9.0   # m/s, ap 32 km/h pa grants ceļu
const JEEP_SIGHT := 90.0
var jeep: Node3D
var jeep_run := 0.0       # nobrauktais ceļš pa approach līniju, m
var jeep_stopped := false
var jeep_end := 0.0     # ceļa garums līdz vietai JEEP_SHORT metrus pirms ciema padomes — tālāk džips nebrauc
const JEEP_SHORT := 60.0
const RIDE_SEATS := [1,0,2,3] # RESERVE kārtā: ložmetējnieks blakus vadītājam, nākamais pie stūres, divi aizmugurē
const BEHIND_CAR := 6.0       # tik ilgi pēc izlēkšanas šauj no mašīnas aizsega, pirms sāk pārskrējienus
var ride_health := 0          # mašīnas un braucēju veselība kopā; ja sarūk — pa viņiem šauj

func riders_health() -> int:
	var total: int = jeep.health
	for index in RESERVE: total += game.guards[index].health
	return total

# Braucēji sēž savās vietās un ir redzami; pa viņiem var šaut.
func seat_riders() -> void:
	for slot in range(RESERVE.size()):
		var guard = game.guards[RESERVE[slot]]
		guard.riding = true
		guard.show()
		guard.set_physics_process(true)
		guard.collision_layer = 0 if guard.dead else 4
		guard.position = jeep.seat_point(RIDE_SEATS[slot])
		guard.velocity = Vector3.ZERO
		guard.facing = jeep.forward()
		guard.ride_wheel = jeep.wheel_point() if RIDE_SEATS[slot]==0 else Vector3.INF
const LOAD_TIME := 20.0     # tik ilgi mašīnai jāstāv pie veikala, lai to piekrautu
const LOAD_REACH := 12.0    # tik tuvu veikala durvīm jābūt mašīnai un spēlētājam
const DELIVER_REACH := 20.0 # tik tuvu savākšanās vietai jābūt mašīnai misijas beigās
const CARGO_BONUS := 100
var load_clock := 0.0
var cargo_delivered := false

func flat_gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

# Sagrābta mašīna stāv pie veikala un spēlētājs ir turpat: pēc LOAD_TIME sekundēm preces ir kravas vietā.
func loading() -> bool:
	return phase>=2 and is_instance_valid(jeep) and not jeep.loaded and jeep.usable() and not jeep.stuck and absf(jeep.speed)<0.5 and game.combat.health>0 \
		and flat_gap(jeep.position,posts.shop)<LOAD_REACH and flat_gap(game.player.position,posts.shop)<LOAD_REACH

func load_car(delta: float) -> void:
	if not loading():
		load_clock = 0.0
		return
	if load_clock==0.0: game.message("Preces krauj mašīnā — paliec pie veikala.")
	load_clock += delta
	if load_clock>=LOAD_TIME:
		jeep.load_cargo()
		goods = true
		game.message("Mašīna piekrauta. Aizved to uz savākšanās vietu pie brasla.")

func raise_flag() -> void:
	if flag_raised: return
	flag_raised = true
	game.landscape.set_flag(true)
	game.message("Sarkanais karogs norauts. Mastā pie ciema padomes ir Latvijas karogs.")

# Vai pretinieka vairs nav: abi ciema sargi krituši un palīgspēki vai nu iznīcināti, vai nav izsaukti.
func threat_gone() -> bool:
	if not game.guards[SHOP_GUARD].dead or not game.guards[SENTRY].dead: return false
	return reserve_alive()==0 if reinforced else not alarm

# Darbības taustiņš (game.gd, interact()): karogs pie ciema padomes un māju durvis. Atgriež true, ja kaut kas izdarīts.
func interact() -> bool:
	if phase>=2 and not flag_raised and flat_gap(game.player.position,game.landscape.flag_foot())<FLAG_REACH:
		raise_flag()
		return true
	if not residents.door_near(game.player.position).is_empty():
		residents.knock()
		return true
	return false

func cargo_usable() -> bool:
	return is_instance_valid(jeep) and jeep.loaded and jeep.usable() and not jeep.stuck

func cargo_at_rally() -> bool:
	return cargo_usable() and flat_gap(jeep.position,posts.rally)<DELIVER_REACH

func bonus_points() -> int:
	return CARGO_BONUS if cargo_delivered else 0

func send_reinforcements() -> void:
	reinforced = true
	jeep_run = 0.0
	jeep_stopped = false
	build_jeep()
	place_jeep()
	ride_health = riders_health()
	game.squad.presence.reset()
	game.message("No Zaubes puses pa ceļu brauc mašīna ar palīgspēkiem!")

func build_jeep() -> void:
	if is_instance_valid(jeep): jeep.queue_free()
	# Brauciena gals: approach līnijas punkts, kas vistuvāk ciema padomei, mīnus JEEP_SHORT.
	var line: Array = game.landscape.approach
	var run := 0.0
	var best := INF
	for index in range(line.size()-1):
		var span := Vector2(line[index+1].x-line[index].x,line[index+1].z-line[index].z).length()
		for part in range(int(span/5.0)+1):
			var at: Vector3 = line[index].lerp(line[index+1],clampf(part*5.0/maxf(0.01,span),0.0,1.0))
			var away := Vector2(at.x-game.FARM.x,at.z-game.FARM.z).length()
			if away<best:
				best = away
				jeep_end = maxf(0.0,run+part*5.0-JEEP_SHORT)
		run += span
	jeep = preload("res://scripts/vehicle.gd").new()
	jeep.setup(game)
	jeep.scripted = true # līdz izkāpšanai brauc scenārijs
	jeep.destroyed.connect(jeep_lost)
	game.add_child(jeep)

# Vieta un virziens uz approach līnijas pēc nobrauktā ceļa; atgriež true, ja līnija beigusies.
func place_jeep() -> bool:
	var line: Array = game.landscape.approach
	var left := jeep_run
	for index in range(line.size()-1):
		var a: Vector3 = line[index]
		var b: Vector3 = line[index+1]
		var span := Vector2(b.x-a.x,b.z-a.z).length()
		if left<=span or index==line.size()-2:
			var at: Vector3 = a.lerp(b,clampf(left/maxf(0.01,span),0.0,1.0))
			jeep.place(at,atan2(-(b.x-a.x),-(b.z-a.z)))
			if not jeep_stopped: seat_riders()
			return left>=span
		left -= span
	return true

# Mašīna sašauta vai uzspridzināta, kamēr palīgspēki vēl brauc: kas izdzīvo, izlec ievainoti.
func jeep_lost() -> void:
	if jeep_stopped: return
	dismount(game.player.position)
	for index in RESERVE:
		if not game.guards[index].dead: game.guards[index].take_damage(35,game.player.position)

# Vai braucēji no džipa pamana pretinieku. JEEP_SIGHT ir attālums līdz stāvošam cilvēkam klajā vietā braukšanas virzienā;
# pietupies, guļošs, mežā, jaunaudzē vai garā zālē ir pamanāms daudz tuvāk, ēkā vai šaušanas vietā — tikai JEEP_SIGHT_HIDDEN.
# Aiz muguras (vairāk par JEEP_ARC grādiem no braukšanas virziena) neskatās. (Skaitļi — spēles pieņēmums.)
const JEEP_SIGHT_HIDDEN := 12.0
const JEEP_ARC := 100.0
func jeep_sees(enemy: Node3D) -> bool:
	var offset: Vector3 = enemy.position-jeep.position
	offset.y = 0
	var distance := offset.length()
	if distance>JEEP_SIGHT or distance<0.01: return false
	var reach := JEEP_SIGHT
	var prone: bool = enemy.get("prone")==true
	var low: bool = prone or enemy.get("crouching")==true or enemy.get("crouched")==true
	var hidden: bool = enemy.get("posted")==true or (enemy==game.player and not game.player.post.is_empty()) or game.landscape.in_building(enemy.position,0.0)
	if hidden: reach = JEEP_SIGHT_HIDDEN
	else:
		if prone: reach *= 0.2
		elif low: reach *= 0.45
		if game.landscape.in_forest(enemy.position): reach *= 0.35
		if game.landscape.has_method("young_stand") and game.landscape.young_stand(enemy.position.x,enemy.position.z): reach *= 0.5
		if low and game.landscape.grass_height(enemy.position)>0.9: reach *= 0.5
	if distance>reach: return false
	if (-jeep.global_basis.z).dot(offset/distance)<cos(deg_to_rad(JEEP_ARC)): return false
	return game.combat.ray(jeep.position+Vector3.UP*1.4,enemy.position+Vector3.UP*(0.4 if prone else 1.1),1).is_empty()

func drive_jeep(delta: float) -> void:
	if not is_instance_valid(jeep) or jeep_stopped: return
	jeep.speed = JEEP_SPEED
	jeep_run = minf(jeep_end,jeep_run+JEEP_SPEED*minf(delta,0.5))
	place_jeep()
	var finished := jeep_run>=jeep_end
	var threat := Vector3.INF
	var seen: Array = living()
	if game.combat.health>0: seen.append(game.player)
	for enemy in seen:
		if jeep_sees(enemy): threat = enemy.position
	if riders_health()<ride_health: # pa mašīnu vai braucējiem šauj: stāt, izlēkt un slēpties aiz mašīnas
		threat = jeep.hit_from
		if threat==Vector3.INF:
			for enemy in seen:
				if threat==Vector3.INF or jeep.position.distance_to(enemy.position)<jeep.position.distance_to(threat): threat = enemy.position
	if finished or threat!=Vector3.INF: dismount(threat)

# Džips apstājas. Ja pretinieks nav zināms, vīri izkāpj abās pusēs un iet tālāk pa ceļu. Ja ir (redzēts vai šauj),
# visi izlec mašīnas pusē, kas ir prom no pretinieka, BEHIND_CAR sekundes šauj no turienes un tad tuvojas pārskrējieniem (guard_tactics()).
func dismount(threat: Vector3) -> void:
	jeep_stopped = true
	jeep.scripted = false
	jeep.speed = 0.0
	jeep.collision_layer = 1|4 # stāvoša mašīna ir šķērslis un aizsegs; lodes tai trāpa
	set_march_routes()
	var nearest := 1
	for index in range(game.landscape.approach.size()):
		if game.landscape.approach[index].distance_to(jeep.position)<game.landscape.approach[nearest].distance_to(jeep.position): nearest = index
	var side := 0.0 # mašīnas puse, kurā ir pretinieks: 1 — labā, -1 — kreisā
	if threat!=Vector3.INF:
		side = 1.0 if (threat-jeep.position).dot(jeep.global_basis.x)>=0.0 else -1.0
		bound_clock = BEHIND_CAR
		bound_turn = 1 # pirmais gājiens pēc izlēkšanas ir manevra pārim (reserve_drill())
	for slot in range(RESERVE.size()):
		var guard = game.guards[RESERVE[slot]]
		guard.riding = false
		guard.ride_wheel = Vector3.INF
		guard.free_range = true # kaujā ceļā drīkst kustēties ārpus ciema aizsardzības loka (guard.gd)
		if guard.dead: # kritušais izveļas blakus mašīnai
			guard.position = ground(jeep.position+jeep.basis*Vector3((-side if side!=0.0 else 1.0)*1.3,0,0.3+0.6*slot))
			continue
		guard.position = ground(jeep.position+jeep.basis*(Vector3(1.6 if slot%2==0 else -1.6,0,-0.6+1.4*(slot/2)) if side==0.0 else Vector3(-side*1.55,0,-1.3+0.85*slot)))
		guard.show()
		guard.collision_layer = 4
		guard.march_speed = 2.8
		guard.waypoint = mini(nearest+1,guard.route.size()-1)
		guard.state = "PATROL"
		guard.suspicion = 0
		guard.path_points.clear()
		if threat!=Vector3.INF:
			guard.facing = Vector3(threat.x-guard.position.x,0,threat.z-guard.position.z).normalized()
			guard.kneel_left = BEHIND_CAR
			guard.hold_at = guard.position # līdz pirmajam rīkojumam paliek aiz mašīnas
			guard.last_seen = threat
			guard.suspicion = 100
			game.squad.set_role(guard,"COVER")
	if threat!=Vector3.INF: game.squad.hostile = true
	game.message("Palīgspēki izlec no mašīnas un ieņem pozīcijas!" if threat!=Vector3.INF else "Palīgspēki piebrauc pie ciema un izkāpj no mašīnas.")

# --- Saglabāšana (game.gd: save_game(), load_game(); fails slot_path()) ---

func spot_data(point: Vector3) -> Variant:
	return null if point==Vector3.INF else game.vector_data(point)

func save_data() -> Dictionary:
	var team := []
	for ally in allies:
		team.append({"name":ally.nickname,"position":game.vector_data(ally.position),"facing":game.vector_data(ally.facing),"health":ally.health,"dead":ally.dead,"ammo":ally.ammo,"shots":ally.shots,
			"goal":spot_data(ally.goal),"pace":ally.pace,"crouched":ally.crouch_goal,"relocate":ally.relocate})
	var people := []
	for person in civilians: people.append({"position":game.vector_data(person.position),"goal":spot_data(person.goal),"hidden":not person.visible})
	return {"id":ID,"role":role,"moment":moment,"phase":phase,"phase_clock":phase_clock,"clock":clock,"alarm":alarm,"alarm_clock":alarm_clock,"reinforced":reinforced,"reached":reinforcements_reached,
		"goods":goods,"take_clock":take_clock,"goods_clock":goods_clock,"steps":steps.duplicate(),"holding":holding,"ambush":ambush_started,"fallen":fallen.duplicate(),"losses":losses.duplicate(),"dead_animals":dead_animals(),"jeep_run":jeep_run,"jeep_stopped":jeep_stopped,"jeep":jeep_data(),"flag":flag_raised,"residents":residents.save_data(),"allies":team,"civilians":people,
		"workers":workers.map(func(person): return {"position":game.vector_data(person.position),"goal":spot_data(person.goal),"hidden":not person.visible,"hiding":person.hiding,"dead":person.dead,"health":person.health}),
		"workers_seen":workers_seen,
		# Mašīnas sagrābšana: saglabā, vai tā sagrābta un kurp brauks; pats brauciens netiek saglabāts — pēc ielādes sedzējgrupa
		# no stāvokļa "taken" sēžas mašīnā no jauna (seize_jeep()).
		"car":{"seized":jeep_seized,"state":"done" if car_state=="done" else ("taken" if car_state!="" else ""),"next":car_next,"seizer":seizer.nickname if is_instance_valid(seizer) else ""}}

func valid_spot(value: Variant) -> bool:
	return value==null or game.valid_vector(value)

# Pārbauda saglabājuma daļu pirms ielādes: tipi, robežas un vārdi pret sastāvu.
func valid_data(data: Variant) -> bool:
	if not data is Dictionary or data.get("id")!=ID or not data.get("role") is String: return false
	var names := {}
	for group in roster.get("grupas",[]):
		for member in group.get("dalibnieki",[]): names[str(member.iesauka)] = bool(member.get("izvelams",false))
	if not names.get(data.role,false): return false
	if data.has("moment") and not MOMENTS.has(data.moment): return false
	if not game.valid_number(data.get("phase"),0,3): return false
	for key in ["phase_clock","clock","alarm_clock","take_clock","goods_clock"]:
		if not game.valid_number(data.get(key),0,100000): return false
	if data.has("losses"): # jaunāks saglabājums: soda punkti un nošautie dzīvnieki
		if not data.losses is Dictionary or not data.get("dead_animals") is Array: return false
		for key in losses:
			if not game.valid_number(data.losses.get(key,0),0,1000): return false # vecākā saglabājumā jaunu veidu vēl nav
		for index in data.dead_animals:
			if not game.valid_number(index,0,game.landscape.animals.size()-1): return false
	if data.has("jeep_run") and (not game.valid_number(data.jeep_run,0,100000) or not data.get("jeep_stopped") is bool): return false
	if data.get("jeep")!=null:
		var car: Variant = data.jeep
		if not car is Dictionary or not game.valid_vector(car.get("position")) or not game.valid_number(car.get("heading"),-1000,1000) or not game.valid_number(car.get("health"),0,1000) or not car.get("wrecked") is bool or not car.get("loaded",false) is bool or not car.get("stuck",false) is bool: return false
	if not data.get("flag",false) is bool or not residents.valid_data(data.get("residents",[])): return false
	for key in ["alarm","reinforced","reached","goods","holding"]:
		if not data.get(key) is bool: return false
	if not data.get("steps") is Array or data.steps.size()!=4 or not data.steps.all(func(value): return value is bool): return false
	if not data.get("fallen") is Array or not data.fallen.all(func(value): return value is String and names.has(value)): return false
	if not data.get("allies") is Array or data.allies.size()>TEAM: return false
	for ally in data.allies:
		if not ally is Dictionary or not ally.get("name") is String or not names.has(ally.name) or ally.name==data.role: return false
		if not game.valid_vector(ally.get("position")) or not game.valid_vector(ally.get("facing")) or not valid_spot(ally.get("goal")): return false
		if not game.valid_number(ally.get("health"),0,100) or not game.valid_number(ally.get("ammo"),0,10000) or not game.valid_number(ally.get("shots"),0,100000): return false
		if not game.valid_number(ally.get("pace"),0,10) or not game.valid_number(ally.get("relocate"),0,60) or not ally.get("dead") is bool or not ally.get("crouched") is bool: return false
	if not data.get("civilians") is Array or data.civilians.size()>CIVILIANS: return false
	if not data.get("workers",[]) is Array or data.get("workers",[]).size()>WORKERS or not data.get("workers_seen",false) is bool: return false # vecākā saglabājumā lauku strādnieku nav
	for person in data.get("workers",[]):
		if not person is Dictionary or not game.valid_vector(person.get("position")) or not valid_spot(person.get("goal")) or not person.get("hidden") is bool or not person.get("hiding") is bool or not person.get("dead") is bool or not game.valid_number(person.get("health"),0,100): return false
	var car_part: Variant = data.get("car",{})
	if not car_part is Dictionary or not car_part.get("seized",false) is bool or not car_part.get("state","") in ["","taken","done"] or not car_part.get("next","") in ["","shop","rally"] or not car_part.get("seizer","") is String: return false
	for person in data.civilians:
		if not person is Dictionary or not game.valid_vector(person.get("position")) or not valid_spot(person.get("goal")) or not person.get("hidden") is bool: return false
	return true

# Pārklāj saglabāto stāvokli tikko no jauna sāktai misijai (start() jau izsaukts ar saglabāto tēlu).
func restore(data: Dictionary) -> void:
	phase = int(data.phase)
	phase_clock = float(data.phase_clock); clock = float(data.clock)
	alarm = data.alarm; alarm_clock = float(data.alarm_clock)
	reinforced = data.reinforced; reinforcements_reached = data.reached
	goods = data.goods; take_clock = float(data.take_clock); goods_clock = float(data.goods_clock)
	steps.assign(data.steps)
	holding = data.holding
	ambush_started = data.get("ambush",false)==true # vecākos saglabājumos nav
	ambush_shots = -1
	fallen.assign(data.fallen)
	var saved := {}
	for entry in data.allies: saved[entry.name] = entry
	for ally in allies.duplicate():
		if not saved.has(ally.nickname): # kritis un jau aizvākts, vai spēlētājs ir viņa vietā
			allies.erase(ally)
			ally.queue_free()
			continue
		var entry: Dictionary = saved[ally.nickname]
		ally.position = game.from_data(entry.position)
		ally.facing = game.from_data(entry.facing)
		ally.health = int(entry.health)
		ally.ammo = int(entry.ammo)
		ally.shots = int(entry.shots)
		ally.relocate = float(entry.relocate)
		ally.dead = entry.dead
		ally.riding = false
		ally.model.get_node("Torso/Weapon").show()
		if ally.dead: ally.collision_layer = 0
		if entry.goal==null:
			ally.goal = Vector3.INF
			ally.route.clear()
		else: ally.go(game.from_data(entry.goal),float(entry.pace),entry.crouched)
	for index in range(mini(civilians.size(),data.civilians.size())):
		var person = civilians[index]
		var entry: Dictionary = data.civilians[index]
		person.position = game.from_data(entry.position)
		person.visible = not entry.hidden
		if entry.goal!=null: person.go(game.from_data(entry.goal),2.8)
	if data.has("workers"): # lauku strādnieki: kur katrs ir, vai paslēpies, vai dzīvs
		for index in range(workers.size()):
			var person = workers[index]
			if index>=data.workers.size(): # saglabāšanas brīdī laukā bija mazāk ļaužu
				person.hide()
				person.collision_layer = 0
				person.hiding = true
				continue
			var entry: Dictionary = data.workers[index]
			person.position = game.from_data(entry.position)
			person.visible = not entry.hidden
			person.hiding = entry.hiding
			person.health = int(entry.health)
			person.dead = entry.dead
			if person.dead or entry.hidden: person.collision_layer = 0
			if entry.goal!=null: person.go(game.from_data(entry.goal),2.8 if entry.hiding else 0.7)
		workers_seen = bool(data.get("workers_seen",false))
	crew.clear(); passengers.clear(); car_route.clear()
	var car_saved: Dictionary = data.get("car",{})
	jeep_seized = bool(car_saved.get("seized",false))
	car_state = str(car_saved.get("state",""))
	car_next = str(car_saved.get("next",""))
	seize_clock = 0.0
	seizer = null
	for ally in allies:
		if ally.nickname==str(car_saved.get("seizer","")) and not ally.dead: seizer = ally
	if car_state=="taken" and seizer==null: car_state = "" # sagrābējs kritis — izvēlēsies citu
	jeep_run = float(data.get("jeep_run",0.0))
	jeep_stopped = bool(data.get("jeep_stopped",reinforced)) # vecākā saglabājumā palīgspēki jau bija kājām
	if reinforced:
		build_jeep()
		place_jeep()
		if jeep_stopped:
			jeep.scripted = false
			jeep.collision_layer = 1|4
			var car: Variant = data.get("jeep")
			if car!=null: # mašīna var būt pārbraukta citur, sašauta vai sadegusi
				jeep.place(game.from_data(car.position),float(car.heading))
				jeep.health = int(car.health)
				jeep.stuck = bool(car.get("stuck",false))
				if bool(car.get("loaded",false)): jeep.load_cargo()
				if car.wrecked:
					jeep.wrecked = true
					jeep.health = 0
	var afoot: bool = reinforced and jeep_stopped
	for index in RESERVE: # līdz izsaukšanai palīgspēku nav; braucot tie sēž mašīnā (seat_riders())
		var guard = game.guards[index]
		guard.riding = false
		guard.visible = afoot
		guard.collision_layer = 4 if afoot and not guard.dead else 0
		guard.march_speed = 2.8 if afoot else 0.0
		guard.set_physics_process(afoot)
	if afoot: set_march_routes()
	elif reinforced and is_instance_valid(jeep):
		seat_riders()
		ride_health = riders_health()
	for key in losses: losses[key] = int(data.get("losses",{}).get(key,0))
	flag_raised = bool(data.get("flag",phase>=3)) # vecākā saglabājumā karoga vēl nebija
	game.landscape.set_flag(flag_raised)
	residents.restore(data.get("residents",[]))
	for index in data.get("dead_animals",[]): game.landscape.animals[int(index)].fall()
	game.spectator.friends = allies
	game.squad.presence.reset()
	if alarm: game.squad.hostile = true

# Viensētu suņi: rej, kad spēlētājs vai kāds biedrs pienāk tuvāk par 55 m (tikai skaņa; sargi uz to nereaģē).
var bark_wait := 0.0
# Katru sētas suni piesaista tās mājas iedzīvotājiem (residents.gd), pie kuras durvīm ir būda: viņi suni pietur (animal.gd held()).
const KEEPER_REACH := 25.0
func link_dogs() -> void:
	for dog in game.landscape.dogs:
		dog.keeper_entry = -1
		dog.gripping = null
		var best := KEEPER_REACH
		for index in range(residents.people.size()):
			var gap := flat_gap(residents.people[index].door,dog.home)
			if gap<best:
				best = gap
				dog.keeper_entry = index

# Bites (insects.gd): ciema ļaudis, kas ir tuvāk par reach metriem no sakaitināta stropa, iemūk mājā vai, ja māja tālu, aizmūk prom.
const BEE_HOME_REACH := 120.0
const BEE_RUN := 75.0
func flee_bees(hive: Vector3, reach: float) -> void:
	var scared := 0
	for person in civilians+workers:
		if not is_instance_valid(person) or person.dead or not person.visible or person.has_meta("bees"): continue
		if flat_gap(person.position,hive)>=reach: continue
		person.set_meta("bees",true)
		scared += 1
		var away: Vector3 = person.position-hive; away.y = 0
		if away.length()<0.1: away = Vector3(1,0,0)
		if flat_gap(person.position,person.home)<BEE_HOME_REACH:
			person.hiding = true # ally.gd: pie durvīm ieiet mājā (paslēpjas)
			person.go(free_spot(person.home+(person.home-hive).normalized()*9.0),3.2)
		else: person.go(free_spot(hive+away.normalized()*BEE_RUN),3.2)
	if scared>0: game.message("Ciema ļaudis bēg no bitēm.")

func farm_dogs(delta: float) -> void:
	bark_wait -= delta
	if bark_wait>0.0: return
	bark_wait = rng.randf_range(1.6,4.5)
	var near: Array = [game.player.position]
	for ally in living(): near.append(ally.position)
	for dog in game.landscape.dogs:
		if dog.dead: continue # nošauts suns vairs nerej
		var kennel: Vector3 = dog.position
		for spot in near:
			if Vector2(spot.x-kennel.x,spot.z-kennel.z).length()<55.0:
				dog.voice()
				barks += 1
				return

func _physics_process(delta: float) -> void:
	if running() and game.active():
		advance(delta)
		farm_dogs(delta)

# --- Spēlētāja nāve un iemiesošanās ---

func possessable() -> Array:
	return living().filter(func(ally): return ally.selectable)

# Izsauc game.finish(): true — misija turpinās (var iemiesoties citā kaujiniekā).
func player_fell() -> bool:
	if abandon: return false
	if not fallen.has(role): fallen.append(role)
	if possessable().is_empty(): return false
	game.combat.health = 0
	game.spectator.allies = possessable()
	game.spectator.start()
	game.message("„%s” kritis. Izvēlies citu kaujinieku (%s / %s) un spied %s." % [role,key("left"),key("right"),key("interact")])
	return true

# Spēlētājs atsakās turpināt pēc tēla nāves.
func give_up() -> void:
	abandon = true
	game.finish(false,"dead")

func take_over(ally: Node) -> bool:
	if not running() or not allies.has(ally) or ally.dead or not ally.selectable: return false
	role = ally.nickname
	role_group = ally.group
	game.player.position = ally.position
	game.player.velocity = Vector3.ZERO
	game.player.yaw = atan2(-ally.facing.x,-ally.facing.z)
	game.combat.health = ally.health
	equip(ally.code,ally.ammo)
	allies.erase(ally)
	ally.queue_free()
	game.debrief.switches += 1
	game.spectator.allies = []
	game.spectator.stop(false)
	game.player.apply_camera()
	if not game.test_mode: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	game.message("Tagad tu esi „%s” (%s)." % [role,role_place()])
	return true

# --- Uzraksti ---

func key(action: String) -> String:
	return game.get_node("/root/UserSettings").binding_text(action)

# Spēlētāja pašreizējais uzdevums un vieta, kur tam jābūt.
func objective() -> Dictionary:
	if phase==0: return {"text":"Gaidi meža malā, līdz „Dzērve” dod zīmi","at":posts.observe}
	if role_group=="Ceļu nosegšana" and ambush_started and reinforced and reserve_alive()>0: return {"text":"Slēpnis: piebeidz palīgspēkus līdz pēdējam (%d)" % reserve_alive(),"at":own_post()}
	if phase==3 and holding and role_group=="Ceļu nosegšana": return {"text":"Aizturi palīgspēkus uz Zaubes ceļa (%d), līdz trieciengrupa atgājusi" % reserve_alive(),"at":own_post()}
	if phase==3 and cargo_usable(): return {"text":"Aizved mašīnu ar precēm uz savākšanās vietu pie brasla","at":posts.rally}
	if phase==3: return {"text":"Atej uz savākšanās vietu pie brasla","at":posts.rally}
	if role_group=="Ceļu nosegšana":
		if reinforced and reserve_alive()>0 and not ambush_open(): return {"text":"Slēpnis: laid mašīnu tuvāk — uguni atklāj reizē ar ložmetēju","at":own_post()}
		if reinforced and reserve_alive()>0: return {"text":"Slēpnis: apturi palīgspēkus uz Zaubes ceļa (%d), tad atraujies" % reserve_alive(),"at":own_post()}
		return {"text":"Nosedz ceļu no Zaubes puses","at":own_post()}
	if phase==1: return {"text":"Pievirzies ciemam un gaidi, līdz ceļi nosegti","at":posts.stage}
	if not game.documents: return {"text":"Ieej ciema padomē un paņem dokumentus","at":game.FARM}
	if not flag_raised: return {"text":"Norauj sarkano karogu pie ciema padomes un uzvelc Latvijas karogu","at":game.landscape.flag_foot()}
	if is_instance_valid(jeep) and jeep.usable() and not jeep.stuck: return {"text":"Paņem preces veikalā vai piebrauc ar mašīnu un piekrauj to","at":posts.shop}
	return {"text":"Paņem preces veikalā","at":posts.shop}

func reserve_alive() -> int:
	return RESERVE.filter(func(index): return not game.guards[index].dead).size()

func _process(_delta: float) -> void:
	if not running() or not is_instance_valid(game.hud): return
	var task := objective()
	var distance: float = game.player.position.distance_to(task.at)
	var left: float = maxf(0.0,game.weather.deadline-game.weather.timestamp)
	game.hud.text = "%s · „%s”, %s\n%s · %d m\nSavējie: %d no %d  ·  %s\nLaiks: %d min\n%s" % [TITLE,role,GROUP_TITLES.get(role_group,role_group),task.text,distance,alive_count(),TEAM,"TRAUKSME" if alarm else "klusums",int(left/60.0),game.combat.status()]
	game.show_objective(task.text,task.at)
	if is_instance_valid(guide):
		guide.visible = game.playing()
		guide.position = task.at+Vector3.UP*2.4
		guide.text = "▼ %d m" % distance
	if is_instance_valid(leader_mark):
		var ahead := leader()
		leader_mark.visible = game.playing() and ahead!=null
		if ahead!=null:
			leader_mark.position = ahead.position+Vector3.UP*(2.15*ahead.model.scale.y)
			leader_mark.text = "▼ %s" % ahead.nickname
	if game.playing():
		if game.combat.grappling(): game.hint.text = "SUNS IEĶĒRIES!  Spied peles kreiso pogu atkārtoti — nazis"
		elif phase>=2 and not flag_raised and flat_gap(game.player.position,game.landscape.flag_foot())<FLAG_REACH: game.hint.text = "[%s]  Noraut sarkano karogu un uzvilkt Latvijas karogu" % key("interact")
		elif not residents.door_near(game.player.position).is_empty(): game.hint.text = "[%s]  Ieiet mājā" % key("interact")
		elif loading(): game.hint.text = "Krauj mašīnu: vēl %d s" % ceili(LOAD_TIME-load_clock)
		elif game.player.vehicle!=null: game.hint.text = "[%s]  Izkāpt no mašīnas" % key("interact")
		elif is_instance_valid(jeep) and jeep.usable() and game.player.position.distance_to(jeep.position)<jeep.REACH: game.hint.text = "[%s]  Sēsties pie stūres" % key("interact")
		elif not game.player.post.is_empty(): game.hint.text = "[%s]  Pamest šaušanas vietu" % key("interact")
		else:
			var firing: Dictionary = game.landscape.post_near(game.player.position)
			if not firing.is_empty(): game.hint.text = "[%s]  %s" % [key("interact"),"Uzkāpt bēniņos pie atveres" if firing.kind=="attic" else "Ielīst pagrabā pie loga"]
	if game.playing() and phase==2 and not game.documents and game.player.position.distance_to(game.FARM)<2.5: game.hint.text = "[%s]  Paņemt ciema padomes dokumentus" % key("interact")

func result_title(won: bool, reason: String) -> String:
	return "AKCIJA IZDEVUSIES" if won else "GRUPA SAKAUTA" if reason=="dead" else "AKCIJA IZGĀZUSIES"

# Spēlētāja vieta slēpnī uz Zaubes ceļa: pēdējā brīvā slēpņa vieta nostāk no ceļa (pārējās ieņem biedri).
# Spēlētāja grupa un, ceļu nosegšanas grupā, kuru ceļu viņš sedz — paziņojumiem.
func role_place() -> String:
	var title: String = GROUP_TITLES.get(role_group,role_group)
	if role_group!="Ceļu nosegšana": return title
	return title+", ceļš no Zaubes puses"

func own_post() -> Vector3:
	var mates: int = members("Ceļu nosegšana").size()
	return west_spots[mini(mates,west_spots.size()-1)] if not west_spots.is_empty() else posts.west

# Nomaina sarga ieroci (modelis un veids; guard.gd pēc veida nosaka uguns veidu).
func arm(guard: Node, kind: String) -> void:
	var gun: Node3D = guard.model.get_node("Torso/Weapon")
	if gun.get_meta("weapon_kind","")==kind: return
	for child in gun.get_children(): child.free()
	gun.set_meta("weapon_kind",kind)
	game.art.weapon_model(gun,false)
	guard.refill_ammo()

func enemy_total() -> int:
	return game.guards.size()-SPARE.size()

func jeep_data() -> Variant:
	if not is_instance_valid(jeep): return null
	return {"position":game.vector_data(jeep.position),"heading":jeep.heading,"health":jeep.health,"wrecked":jeep.wrecked or jeep.burning,"loaded":jeep.loaded,"stuck":jeep.stuck}

func dead_animals() -> Array:
	var out: Array = []
	for index in range(game.landscape.animals.size()):
		if game.landscape.animals[index].dead: out.append(index)
	return out

func result_body(won: bool, reason: String) -> String:
	if won: return "Ciema padome un veikals ieņemti, grupa atgājusi uz savākšanās vietu."+(" Preces atvestas ar sagrābto mašīnu." if cargo_delivered else "")
	if reason=="friendly": return "Tu iešāvi savējam („%s”). Par to misija ir izgāzta." % friendly
	if reason=="surrender": return "Tu noliki ieroci un padevies."
	if reason=="dead": return "Neviena izvēlama kaujinieka vairs nav." if possessable().is_empty() else "Tu atteicies turpināt pēc sava kaujinieka nāves."
	return "Laiks beidzies: ciemā drīkstēja uzturēties ne ilgāk par pavēlē noteikto."

func report(won: bool, reason: String) -> String:
	var debrief = game.debrief
	var titles := ["novērot ciemu","nosegt ceļus","ieņemt ciema padomi un veikalu","atiet uz savākšanās vietu"]
	var done: Array = []
	for index in range(4): done.append("%s — %s" % [titles[index],"jā" if steps[index] else "nē"])
	var lines: Array = ["MISIJAS ATSKAITE","","Iznākums: %s" % result_title(won,reason).to_lower()]
	lines.append("Soļi pēc pavēles 3.b punkta: "+"; ".join(done))
	if reinforced: lines.append("Slēpnis pret palīgspēkiem: %s" % ("palīgspēki ciemu nesasniedza" if not reinforcements_reached else "palīgspēki iekļuva ciemā"))
	lines.append("Ilgums: %s" % debrief.duration_text(debrief.elapsed))
	lines.append("Savējie: krituši %d no %d%s, gūstā 0" % [fallen.size(),TEAM," („"+"”, „".join(fallen)+"”)" if not fallen.is_empty() else ""])
	lines.append("Pretinieka zaudējumi: krituši %d no %d" % [debrief.enemy_dead(),enemy_total()])
	var ally_shots := 0
	for ally in allies:
		if is_instance_valid(ally): ally_shots += ally.shots
	lines.append("Izlietotā munīcija — tavi šāvieni: %d, granātas: %d; biedru šāvieni: %d; pretinieka izšautās patronas: %d" % [debrief.shots(),maxi(0,int(roster.get("granatas_katram",0))-game.throwables.count("grenade")),ally_shots,debrief.enemy_rounds()])
	var fines: Array = []
	for key in losses:
		if int(losses[key])>0: fines.append("%s %d × %d" % [LOSS_TITLES[key],losses[key],PENALTY[key]])
	lines.append("Soda punkti: %s" % ("nav" if fines.is_empty() else "−%d (%s)" % [penalty_points(),"; ".join(fines)]))
	var cargo := "+%d (preces ar sagrābto mašīnu aizvestas uz savākšanās vietu)" % CARGO_BONUS if cargo_delivered else "nav (piekrautā mašīna savākšanās vietu nesasniedza)" if is_instance_valid(jeep) and jeep.loaded else "nav"
	lines.append("Bonusa punkti: %s" % cargo)
	lines.append("Karogs pie ciema padomes: %s" % ("Latvijas karogs" if flag_raised else "palika sarkanais"))
	if residents.gifts>0: lines.append("Mājinieki pacienāja: %d mājās" % residents.gifts)
	lines.append("Tavs kaujinieks beigās: „%s”, %s · tēla maiņas: %d" % [role,"dzīvs" if game.combat.health>0 else "kritis",debrief.switches])
	lines.append("")
	var past: Dictionary = debrief.historical(ID)
	lines.append("Vēsturiski: %s" % past.get("iznakums",""))
	lines.append("Partizāni krituši: %s · gūstā: %s · pretinieka zaudējumi: %s · ilgums: %s" % [debrief.known(past.get("partizani_krituši")),debrief.known(past.get("partizani_gusta")),debrief.known(past.get("pretinieka_zaudejumi")),debrief.known(past.get("ilgums"))])
	lines.append("Ēku vietas, norise un pretinieka spēki ir spēles iecere; avotos zināms tikai datums, mērķi un iznākums.")
	return "\n".join(lines)

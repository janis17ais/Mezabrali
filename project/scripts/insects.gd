extends Node3D
# Vasaras kukaiņi un bišu stropi (0.99.16, lietotāja norāde). Tikai apvidū, kur ir vasara (site.gd summer()).
#
# Stropi: stāv dažu māju dārzos (site.gd hives). Tie dūc. Ja lode trāpa stropam (beehive.gd), bites izlido un dzeļ visus
# — spēlētāju, savējos, ciema ļaudis un čekistus — SWARM_RADIUS metru lokā: jo tuvāk stropam, jo vairāk. Bites nošaut nevar
# (daļiņām nav sadursmju). Pēc CALM_AFTER spēles sekundēm (weather.timestamp) tās nomierinās; jauns trāpījums laiku sāk no jauna.
#
# Skaņas (assets/audio, avoti un licences — ASSETU-LICENCES.md):
#  bees_hive — bišu spiets (YleArkisto, CC BY 3.0); bee_fly — kamene (soerena, publiskais domēns), tas pats ieraksts ar citu
#  toņa augstumu ir arī muša un lapsene (to ierakstu ar brīvu licenci neatradu); mosquito — ods (Muczek123, CC BY-SA 4.0);
#  grasshopper, roesel, bush_cricket, field_cricket, wood_cricket — Baudewijn Odé ieraksti (CC BY-SA 4.0).
# Skaņa, kuras faila nav, vienkārši neskan.
var game: Node3D
const Hive := preload("res://scripts/beehive.gd")

# --- Stropi. Skaitļi ir autora izvēle, izņemot rādiusu un stundu (lietotāja norāde). ---
const SWARM_RADIUS := 50.0
const STING_MAX := 3.0     # veselības punkti sekundē pie paša stropa; lineāri līdz 0 pie SWARM_RADIUS
const CALM_AFTER := 3600.0 # s spēles laika
# 0.99.18 (lietotāja norāde): bites neklūp virsū uzreiz — vispirms izlido no stropa (EXIT_TIME), tad lido pie upuriem; bišu
# „fronte” izplešas no stropa ar BEE_SPEED. Dzelšanai nav asas robežas: tās stiprums gar attālumu mazinās līdz SWARM_RADIUS,
# un bites, kas jau apsēdušas cilvēku, viņu vajā vēl kādu laiku arī ārpus loka (LINGER). Ciema ļaudis, kas ir tuvāk par
# SWARM_RADIUS no stropa, no kura bites izlidojušas, iemūk mājā vai aizmūk (scenario.gd flee_bees()), sargi skrien prom (guard.gd bee_step()).
const BEE_SPEED := 7.5     # m/s — bites lidojuma ātrums bez kravas, Wenner 1963 (BioNumbers 107550)
const EXIT_TIME := 3.0     # s, kamēr spiets izlido no stropa — autora izvēle
const RISE := 1.5          # s — cik ātri bites apsēž cilvēku, kad sasniegušas (laika konstante) — autora izvēle
const LINGER := 8.0        # s — cik ilgi bites vajā aizbēgušo (eksponenciāla rimšana) — autora izvēle
const SWARM_FADE := 0.05   # HP/s — zem šī bites vairs neseko
var swarm_on := {}         # upura instance_id -> pašreizējais dzelšanas stiprums HP/s (bites ap viņu)
var hives: Array = []      # {"at": Vector3, "body", "calm": CPUParticles3D, "angry": CPUParticles3D, "hum": AudioStreamPlayer3D, "mad": bool, "since": float — kopš kura weather.timestamp (1948. g. — negatīvs)}
var sting_debt := {}       # dzeltā instance_id -> vēl nepiemērotā veselības punkta daļa
var clouds := {}           # dzeltā instance_id -> CPUParticles3D bišu mākonis ap viņu
var stings := 0            # kopā piemērotie dzēlieni (punkti) — pārbaudēm
var buzz_near: AudioStreamPlayer # bišu dūkoņa spēlētājam pie ausīm, kamēr viņu dzeļ

# --- Fona kukaiņi ---
const CHOIR := 4           # vienlaikus skanošo sienāžu / circeņu skaits
const CHOIR_NEAR := 8.0
const CHOIR_FAR := 32.0
var choir: Array = []
var choir_timer := 2.0
var mosquito: AudioStreamPlayer3D
var mosquito_timer := 3.0
var mosquito_orbit := 0.0
var flyer: AudioStreamPlayer3D
var flyer_dot: MeshInstance3D
var flyer_from := Vector3.ZERO
var flyer_to := Vector3.ZERO
var flyer_left := 0.0
var flyer_time := 0.0
var flyer_timer := 8.0
var midges: CPUParticles3D # odi naktī / mušas dienā ap spēlētāju
var streams := {}
var on := false

func summer() -> bool:
	return game.landscape.has_method("summer") and game.landscape.summer()

func _ready() -> void:
	on = summer()
	for name in ["bees_hive","bee_fly","mosquito","grasshopper","roesel","bush_cricket","field_cricket","wood_cricket"]:
		var path := "res://assets/audio/%s.wav" % name
		if FileAccess.file_exists(path):
			var stream := AudioStreamWAV.load_from_file(path)
			if stream!=null: streams[name] = stream
	if not on: return
	for spot in game.landscape.get("hives") if game.landscape.get("hives") is Array else []:
		add_hive(spot.at,float(spot.turn))
	for i in range(CHOIR):
		var voice := AudioStreamPlayer3D.new()
		voice.bus = "Ambience"; voice.unit_size = 6; voice.max_distance = 45
		add_child(voice); choir.append(voice)
	mosquito = AudioStreamPlayer3D.new(); mosquito.bus = "Ambience"; mosquito.unit_size = 0.6; mosquito.max_distance = 6
	if streams.has("mosquito"): mosquito.stream = looped(streams.mosquito)
	add_child(mosquito)
	flyer = AudioStreamPlayer3D.new(); flyer.bus = "Ambience"; flyer.unit_size = 1.0; flyer.max_distance = 14
	if streams.has("bee_fly"): flyer.stream = looped(streams.bee_fly)
	add_child(flyer)
	flyer_dot = MeshInstance3D.new()
	var dot := SphereMesh.new(); dot.radius = 0.008; dot.height = 0.016; dot.radial_segments = 4; dot.rings = 2
	flyer_dot.mesh = dot; flyer_dot.material_override = speck(Color("1d1a14")); flyer_dot.hide()
	add_child(flyer_dot)
	midges = swarm(10,2.2,Color("16130f"),0.005)
	midges.emitting = false
	add_child(midges)
	buzz_near = AudioStreamPlayer.new(); buzz_near.bus = "Ambience"
	if streams.has("bees_hive"): buzz_near.stream = looped(streams.bees_hive)
	add_child(buzz_near)

func looped(stream: AudioStreamWAV) -> AudioStreamWAV:
	var copy: AudioStreamWAV = stream.duplicate()
	copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
	copy.loop_end = copy.data.size()/2 # 16 bitu mono
	return copy

func speck(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	return paint

# Daļiņu mākonis: amount kukaiņu radius metru lodē, katrs lido savu ceļu.
func swarm(amount: int, radius: float, color: Color, size: float) -> CPUParticles3D:
	var cloud := CPUParticles3D.new()
	cloud.amount = amount
	cloud.lifetime = 1.6
	cloud.preprocess = 1.6
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cloud.emission_sphere_radius = radius
	cloud.direction = Vector3.UP; cloud.spread = 180.0
	cloud.gravity = Vector3.ZERO
	cloud.initial_velocity_min = 0.6; cloud.initial_velocity_max = 2.2
	cloud.angular_velocity_min = -400; cloud.angular_velocity_max = 400
	cloud.orbit_velocity_min = -0.6; cloud.orbit_velocity_max = 0.6
	cloud.local_coords = true
	var dot := SphereMesh.new(); dot.radius = size; dot.height = size*1.6; dot.radial_segments = 4; dot.rings = 2
	dot.material = speck(color)
	cloud.mesh = dot
	return cloud

# Strops: koka kaste uz diviem klučiem ar divslīpju jumtiņu, skreja un nolaižamais dēlītis priekšā. Krāsa no 1940. gadu
# fotogrāfijām nav ņemta — gaiši krāsots koks, katram nedaudz cits tonis (autora izvēle).
const HIVE_PAINT := [Color("b9b39a"),Color("9fb0ad"),Color("c4b483"),Color("a39b86")]
func add_hive(at: Vector3, turn: float) -> void:
	var index := hives.size()
	var body := Hive.new()
	body.insects = self; body.index = index
	body.position = at
	body.rotation.y = turn
	body.collision_layer = 1
	add_child(body)
	var shape := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(0.62,1.15,0.6)
	shape.shape = box; shape.position.y = 0.58
	body.add_child(shape)
	var paint: Color = HIVE_PAINT[index%HIVE_PAINT.size()]
	for side in [-0.2,0.2]: game.box(body,Vector3(side,0.1,0),Vector3(0.14,0.2,0.62),Color("4f4a42"),false) # kluči
	game.box(body,Vector3(0,0.55,0),Vector3(0.52,0.7,0.5),paint,false) # korpuss
	game.box(body,Vector3(0,0.93,0),Vector3(0.56,0.06,0.54),paint.darkened(0.15),false) # vāka mala
	for side in [-1,1]: # jumtiņš
		var slope: MeshInstance3D = game.box(body,Vector3(side*0.16,1.04,0),Vector3(0.38,0.035,0.66),Color("5d5650"),false)
		slope.rotation.z = -side*0.42
	game.box(body,Vector3(0,0.26,0.255),Vector3(0.3,0.025,0.02),Color("16130f"),false) # skreja
	var board: MeshInstance3D = game.box(body,Vector3(0,0.23,0.31),Vector3(0.36,0.02,0.12),paint.darkened(0.1),false) # nolaižamais dēlītis
	board.rotation.x = 0.25
	var calm := swarm(16,0.45,Color("2b2214"),0.006)
	calm.position = Vector3(0,0.35,0.55); calm.initial_velocity_max = 1.2
	body.add_child(calm)
	var angry := swarm(320,1.6,Color("241a0b"),0.016) # īsta bite ~1,5 cm; mazākas tālumā nav saskatāmas
	angry.position = Vector3(0,1.3,0); angry.emitting = false
	angry.initial_velocity_min = 0.3; angry.initial_velocity_max = 1.1
	body.add_child(angry)
	var hum := AudioStreamPlayer3D.new()
	hum.bus = "Ambience"
	if streams.has("bees_hive"): hum.stream = looped(streams.bees_hive)
	hum.position = Vector3(0,0.5,0.3)
	body.add_child(hum)
	hives.append({"at":at,"body":body,"calm":calm,"angry":angry,"hum":hum,"mad":false,"since":0.0,"age":0.0})
	quiet(index)

func angry(index: int) -> bool:
	return index>=0 and index<hives.size() and bool(hives[index].mad)

func quiet(index: int) -> void:
	var hive: Dictionary = hives[index]
	hive.mad = false
	hive.angry.emitting = false
	hive.hum.volume_db = -16.0; hive.hum.unit_size = 1.5; hive.hum.max_distance = 16.0; hive.hum.pitch_scale = 1.0

func disturb(index: int) -> void:
	if index<0 or index>=hives.size(): return
	var hive: Dictionary = hives[index]
	if not angry(index):
		game.message("Lode trāpīja bišu stropam — bites izlido!")
		hive.age = 0.0
	hive.mad = true
	hive.since = game.weather.timestamp
	hive.angry.emitting = true
	hive.hum.volume_db = 4.0; hive.hum.unit_size = 14.0; hive.hum.max_distance = 140.0; hive.hum.pitch_scale = 1.12

# Dzēlienu daudzums sekundē distance metru attālumā no sakaitināta stropa.
func sting_rate(distance: float) -> float:
	if distance>=SWARM_RADIUS: return 0.0
	return STING_MAX*(1.0-distance/SWARM_RADIUS)

# Cik tālu no stropa bites jau aizlidojušas (m); 0 — vēl tikai izlido.
func front(index: int) -> float:
	return maxf(0.0,float(hives[index].age)-EXIT_TIME)*BEE_SPEED

# Vai pie vietas at ir bites no kāda sakaitināta stropa (jau izlidojušas un tuvāk par SWARM_RADIUS).
func bees_near(at: Vector3) -> bool:
	for index in range(hives.size()):
		if angry(index) and float(hives[index].age)>=EXIT_TIME and flat(at,hives[index].at)<SWARM_RADIUS: return true
	return false

# Visi, ko bites var dzelt: spēlētājs, savējie, ciema ļaudis, čekisti (bez paslēpušiem un aizbēgušiem — tie skaitās ārā).
func victims() -> Array:
	var all := []
	if game.started and game.combat.health>0: all.append(game.player)
	if game.scenario!=null and game.scenario.running():
		for ally in game.scenario.allies:
			if not ally.dead and not ally.riding: all.append(ally)
		for group in ["civilians","workers"]:
			var people: Variant = game.scenario.get(group)
			if people is Array:
				for person in people:
					if is_instance_valid(person) and not person.dead and person.visible: all.append(person)
		var residents: Variant = game.scenario.get("residents")
		if residents!=null:
			for person in residents.nodes():
				if not person.dead and person.visible: all.append(person)
	for guard in game.guards:
		if not guard.dead and guard.visible and not guard.riding: all.append(guard)
	return all

func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func sting(who: Node, points: int) -> void:
	stings += points
	if who==game.player:
		var combat = game.combat
		if not game.playing(): return
		combat.health = maxi(0,combat.health-points)
		if game.effects!=null: game.effects.hit(points)
		if combat.health<=0: game.finish(false,"dead")
	elif who in game.guards:
		who.health = maxi(0,who.health-points)
		if who.health==0:
			who.dead = true
			who.collision_layer = 0
			who.cone.hide()
	else:
		who.health = maxi(0,who.health-points)
		if who.health==0: who.take_damage(1) # nāves ceļš (ally.gd): kritušo skaita, kā parasti

func step_stings(delta: float) -> void:
	var any := false
	for index in range(hives.size()):
		if not angry(index): continue
		any = true
		hives[index].age = float(hives[index].age)+delta
		if game.weather.timestamp-float(hives[index].since)>=CALM_AFTER:
			quiet(index)
			if flat(game.player.position,hives[index].at)<SWARM_RADIUS*2.0: game.message("Bites nomierinājušās.")
		elif float(hives[index].age)>=EXIT_TIME:
			if game.scenario!=null and game.scenario.has_method("flee_bees"): game.scenario.flee_bees(hives[index].at,SWARM_RADIUS)
			for guard in game.guards:
				if not guard.dead and guard.visible and not guard.riding and not guard.routed and flat(guard.position,hives[index].at)<minf(front(index),SWARM_RADIUS): guard.bee_from = hives[index].at
	var near := {}
	var who_by_id := {}
	if any or not swarm_on.is_empty():
		for who in victims(): who_by_id[who.get_instance_id()] = who
	for id in who_by_id:
		var who: Node = who_by_id[id]
		var target := 0.0
		for index in range(hives.size()):
			if not angry(index): continue
			var gap := flat(who.position,hives[index].at)
			if gap<=front(index): target += sting_rate(gap)
		var level: float = float(swarm_on.get(id,0.0))
		if target>level: level += (target-level)*(1.0-exp(-delta/RISE)) # bites sasniegušas un apsēž
		else: level = maxf(target,level*exp(-delta/LINGER))            # vajā aizbēgušo, bet rimst
		if level<SWARM_FADE and target<=0.0:
			swarm_on.erase(id)
			continue
		swarm_on[id] = level
		near[id] = who
		var debt: float = float(sting_debt.get(id,0.0))+level*delta
		if debt>=1.0:
			sting(who,int(debt))
			debt -= int(debt)
		sting_debt[id] = debt
	for id in swarm_on.keys():
		if not near.has(id): swarm_on.erase(id)
	for id in sting_debt.keys():
		if not near.has(id): sting_debt.erase(id)
	# Bišu mākoņi ap dzeltajiem.
	for id in clouds.keys():
		if not near.has(id) or not is_instance_valid(clouds[id]):
			if is_instance_valid(clouds[id]): clouds[id].queue_free()
			clouds.erase(id)
	for id in near:
		if not clouds.has(id):
			var cloud := swarm(60,0.7,Color("241a0b"),0.012)
			cloud.initial_velocity_min = 0.3; cloud.initial_velocity_max = 0.9
			add_child(cloud); clouds[id] = cloud
		clouds[id].global_position = near[id].position+Vector3.UP*1.45
	var player_stung: bool = near.has(game.player.get_instance_id())
	if buzz_near!=null and buzz_near.stream!=null and not game.test_mode:
		if player_stung and not buzz_near.playing: buzz_near.play()
		elif not player_stung and buzz_near.playing: buzz_near.stop()
		buzz_near.volume_db = -2.0

func reset() -> void:
	for index in range(hives.size()): quiet(index)
	sting_debt.clear()
	swarm_on.clear()
	for id in clouds:
		if is_instance_valid(clouds[id]): clouds[id].queue_free()
	clouds.clear()
	stings = 0

# Katram stropam: null — mierīgs, skaitlis — sakaitināts kopš šī weather.timestamp.
func save_data() -> Array:
	return hives.map(func(hive): return float(hive.since) if hive.mad else null)

func valid_data(data: Variant) -> bool:
	if not data is Array or data.size()!=hives.size(): return false
	for value in data:
		if value!=null and not (value is float or value is int): return false
	return true

func restore(data: Variant) -> void:
	reset()
	if not valid_data(data): return
	for index in range(hives.size()):
		if data[index]!=null:
			disturb(index)
			hives[index].since = float(data[index])
			hives[index].age = EXIT_TIME+SWARM_RADIUS/BEE_SPEED # ielādējot bites jau ir ārā

# --- Fona kukaiņi ---
func day() -> bool:
	return game.weather.sun_alt>0.03

func open_ground(p: Vector3) -> bool:
	return not (game.landscape.has_method("in_forest") and game.landscape.in_forest(p))

# Sienāži un circeņi: ik pa brīdim kāds no CHOIR balsīm sāk dziedāt jaunā vietā zālē ap spēlētāju.
# Dienā — zāļu sienāži (Chorthippus) un Rēzeļa sienāzis atklātā vietā; vakarā un naktī — lielais zaļais sienāzis,
# lauka circenis un meža circenis (tas — mežā).
func step_choir(delta: float) -> void:
	choir_timer -= delta
	if choir_timer>0.0: return
	choir_timer = randf_range(3.0,8.0)
	if game.weather.rain>0.15: return
	var voice: AudioStreamPlayer3D = choir[randi()%choir.size()]
	if voice.playing: return
	var turn := randf()*TAU
	var spot: Vector3 = game.landscape.on_ground(game.player.position+Vector3(sin(turn),0,cos(turn))*randf_range(CHOIR_NEAR,CHOIR_FAR),0.15)
	var names: Array = (["grasshopper","grasshopper","roesel"] if day() else ["bush_cricket","field_cricket","roesel"]) if open_ground(spot) else (["roesel"] if day() else ["wood_cricket","bush_cricket"])
	names = names.filter(func(name): return streams.has(name))
	if names.is_empty(): return
	voice.stream = streams[names[randi()%names.size()]]
	voice.position = spot
	voice.volume_db = randf_range(-12.0,-5.0)
	voice.pitch_scale = randf_range(0.97,1.03)
	voice.play(randf()*maxf(0.0,voice.stream.get_length()-6.0))

# Ods naktī riņķo ap galvu (skan te vienā, te otrā ausī), ik pa brīdim pazūd. Dienā mežā retāk.
func step_mosquito(delta: float) -> void:
	if mosquito.stream==null: return
	var wanted: float = 1.0 if not day() else (0.3 if not open_ground(game.player.position) else 0.0)
	if game.weather.rain>0.15 or game.weather.temperature<8.0: wanted = 0.0
	mosquito_timer -= delta
	if mosquito_timer<=0.0:
		mosquito_timer = randf_range(4.0,12.0)
		if randf()<wanted: mosquito.play()
		else: mosquito.stop()
	mosquito_orbit += delta*randf_range(1.5,3.5)
	var reach: float = 0.35+0.5*(0.5+0.5*sin(mosquito_orbit*0.37))
	mosquito.global_position = game.player.position+Vector3(sin(mosquito_orbit)*reach,1.6+0.25*sin(mosquito_orbit*1.7),cos(mosquito_orbit)*reach)
	mosquito.volume_db = -14.0+6.0*(1.0-reach)

# Dienā garām aizlido muša, lapsene, bite vai kamene: viens kamenes ieraksts (pamattonis 166 Hz) ar citu toņa augstumu,
# maza tumša kustīga pika. Bitei — kā spieta ierakstā (233 Hz); mušai ~190 Hz; lapsenei — autora izvēle.
const FLYERS := {"muša":1.15,"lapsene":1.25,"bite":1.4,"kamene":1.0}
func step_flyer(delta: float) -> void:
	if flyer.stream==null: return
	if flyer_left>0.0:
		flyer_left -= delta
		var share: float = 1.0-flyer_left/flyer_time
		var wobble := Vector3(sin(share*19.0)*0.25,sin(share*13.0)*0.15,cos(share*17.0)*0.25)
		flyer.global_position = flyer_from.lerp(flyer_to,share)+wobble
		flyer_dot.global_position = flyer.global_position
		if flyer_left<=0.0: flyer.stop(); flyer_dot.hide()
		return
	flyer_timer -= delta
	if flyer_timer>0.0: return
	flyer_timer = randf_range(9.0,22.0)
	if not day() or game.weather.rain>0.15: return
	var kind: String = FLYERS.keys()[randi()%FLYERS.size()]
	var turn := randf()*TAU
	var side := Vector3(sin(turn),0,cos(turn))
	var head: Vector3 = game.player.position+Vector3.UP*1.5
	flyer_from = head+side*6.0+Vector3.UP*randf_range(-0.6,0.6)
	flyer_to = head-side*6.0+side.cross(Vector3.UP)*randf_range(-1.5,1.5)
	flyer_time = randf_range(2.5,4.5); flyer_left = flyer_time
	flyer.pitch_scale = float(FLYERS[kind])*randf_range(0.95,1.05)
	flyer.volume_db = -6.0
	flyer.global_position = flyer_from
	flyer.play(randf()*maxf(0.0,flyer.stream.get_length()-5.0))
	flyer_dot.show()

func _process(delta: float) -> void:
	if not on: return
	var running: bool = game.active()
	for hive in hives:
		hive.calm.emitting = day() and game.weather.rain<0.15 and not hive.angry.emitting
		hive.calm.speed_scale = 1.0 if running else 0.0
		hive.angry.speed_scale = 1.0 if running else 0.0
		if not game.test_mode and hive.hum.stream!=null:
			if running and not hive.hum.playing: hive.hum.play(randf()*hive.hum.stream.get_length())
			hive.hum.stream_paused = not running or game.sound.muted
	if not running:
		if buzz_near!=null: buzz_near.stream_paused = true
		return
	if buzz_near!=null: buzz_near.stream_paused = game.sound.muted
	step_stings(delta)
	if game.test_mode: return
	midges.global_position = game.player.position+Vector3.UP*1.5
	midges.emitting = game.weather.rain<0.15 and (not day() or not open_ground(game.player.position))
	step_choir(delta)
	step_mosquito(delta)
	step_flyer(delta)
	for node in [mosquito,flyer]+choir: node.stream_paused = game.sound.muted

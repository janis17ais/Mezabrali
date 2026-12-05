extends Node
var game: Node3D
var presence=preload("res://scripts/patrol_presence.gd").new()
var hostile := false
var engaged := false
var last_known := Vector3.ZERO
var report_age := 100.0
var commander := -1
var rallied := false
var mover := -1
var bound_timer := 0.0
var house_wait := 0.0
var last_mover := -1
# Šāviens no neredzamas vietas: patruļa zina tikai aptuvenu vietu, vēro to, tad pārmeklē un atgriežas maršrutā.
const WATCH_TIME := 45.0 # s vērošanas no aizsega pēc pēdējā ziņojuma
const SEARCH_TIME := 35.0 # s pēdējās zināmās vietas pārmeklēšanai
const BLIND_FIRE_TIME := 20.0 # s, kuru laikā šauj aptuvenā virzienā, šāvēju neredzot
const SHOT_EXACT_RANGE := 40.0 # m; tuvāk šāviena vieta ir zināma precīzi
const SHOT_ERROR_PER_M := 0.12 # kļūdas rādiuss uz katru metru virs SHOT_EXACT_RANGE
const SHOT_ERROR_MAX := 15.0
var quiet := 0.0 # s kopš pēdējā ziņojuma, kamēr patruļa ir naidīga
var calm := false # vērošana beigusies; patruļa meklē vai atgriežas maršrutā
var shot_alert := false # pēdējais ziņojums bija šāviens, kura šāvēju neviens neredz
var shot_sequence := 0

func reset() -> void:
	quiet = 0;calm = false;shot_alert = false;shot_sequence = 0
	presence.game=game;presence.reset()
	hostile = false
	engaged = false
	report_age = 100
	commander = -1
	rallied = false
	mover = -1
	bound_timer = 0
	house_wait = 0
	last_mover = -1

func report(observer: Node, target: Vector3, violence: bool = false) -> void:
	if violence and not hostile: game.sound.command("attack_command",observer.position,"В УКРЫТИЕ! ЖДАТЬ ПОДКРЕПЛЕНИЕ! ПРИКРОЙ МЕНЯ! — Aizsegā! Gaidīt papildspēku! Piesedz mani!")
	hostile = hostile or violence
	engaged = true
	last_known = target
	report_age = 0
	quiet = 0;calm = false;shot_alert = false
	if commander<0 or game.guards[commander].dead: commander = game.guards.find(observer)
	for guard in game.guards:
		if guard.dead or guard.position.distance_to(observer.position)>120: continue
		guard.last_seen = target
		guard.suspicion = 100
		if hostile:
			if guard.state not in ["COVER","REINFORCE","BOUND","HOUSE","FLANK","FALLBACK"]: set_role(guard,"COVER")
		else:
			guard.state = "CHALLENGE" if game.guards.find(guard)==commander else "CONTAIN"

	if hostile: coordinate(0.0)

func _physics_process(delta: float) -> void:
	if not game.active(): return
	presence.game=game;presence.tick(delta)
	report_age += delta
	if hostile:
		quiet += delta
		coordinate(delta)
		return
	if engaged and report_age>25:
		engaged = false
		for guard in game.guards:
			if not guard.dead:
				guard.state = "SEARCH"
				guard.suspicion = 50

func set_role(guard: Node, role: String) -> void:
	if guard.state!=role:
		guard.state = role
		guard.tactic_timer = 0
		guard.path_timer = 0

# Vieta, kur klausītājs domā esam šāvēju: tuvumā vai redzot — precīza, tālāk — ar kļūdu, kas aug ar attālumu.
func shot_estimate(listener: Node, origin: Vector3) -> Vector3:
	var distance: float = listener.position.distance_to(origin)
	if distance<=SHOT_EXACT_RANGE or listener.can_see_player(): return origin
	var radius := minf((distance-SHOT_EXACT_RANGE)*SHOT_ERROR_PER_M,SHOT_ERROR_MAX)
	shot_sequence += 1
	var angle := fmod(float(shot_sequence)*2.399963,TAU) # zelta leņķis: virzieni neatkārtojas un ir atkārtojami testos
	return origin+Vector3(cos(angle),0,sin(angle))*radius

# Cik tālu dzird šāvienu. Grupas misijā (ciems, lauki) attālumi nav lieli — šāvienu dzird visā kartē;
# demo misijā (viens kurjers mežā) paliek 240 m.
const SHOT_REACH := 240.0
const SHOT_REACH_OPEN := 2500.0
func shot_reach() -> float:
	return SHOT_REACH_OPEN if game.scenario!=null and game.scenario.running() else SHOT_REACH

func hear_shot(origin: Vector3) -> void:
	house_wait = 0
	for guard in game.guards:
		if not guard.dead and guard.position.distance_to(origin)<=shot_reach()*game.weather.propagation(origin,guard.position):
			report(guard,shot_estimate(guard,origin),true)
			shot_alert = not living().any(func(g): return g.can_see_player())
			for index in range(game.guards.size()):
				game.guards[index].blind_shots = 0
				game.guards[index].blind_timer = 2.0+0.6*float(index)
			return

func living() -> Array:
	return game.guards.filter(func(g): return not g.dead)

func coordinate(delta: float) -> void:
	var alive := living()
	if alive.is_empty(): return
	if quiet>WATCH_TIME:
		# Neviens šāvēju nav redzējis: beidz vērot, pārmeklē pēdējo zināmo vietu un atgriežas maršrutā.
		if not calm:
			calm = true;shot_alert = false;mover = -1;bound_timer = 0
			for guard in alive:
				guard.state = "SEARCH"
				guard.suspicion = 60
				guard.last_seen = last_known
				guard.colleague_search_left = SEARCH_TIME
		return
	# Vēsturiskajā misijā kaujas kārtību vada scenario.gd (guard_tactics()): sargi neskrien aizstāvēt demo sētu, bet izvēršas pret šāvēju.
	if game.scenario!=null and game.scenario.running(): return
	if not game.inside_defense(last_known):
		mover=-1;bound_timer=0
		for defender in alive:set_role(defender,"HOUSE")
		return
	if commander<0 or game.guards[commander].dead: commander = game.guards.find(alive[0])
	if commander==2 and alive.size()>1:
		for guard in alive:
			if game.guards.find(guard)!=2:
				commander = game.guards.find(guard)
				break
	if alive.size()==1:
		if house_wait>=45 and report_age>10:
			set_role(alive[0],"SEARCH")
			return
		set_role(alive[0],"HOUSE")
		mover = -1
		if alive[0].position.distance_to(alive[0].house_target())<1.2: house_wait += delta
		return
	var third: Node = game.guards[2]
	if not rallied:
		if third.dead or third==game.guards[commander] or third.position.distance_to(game.guards[commander].position)<8:
			rallied = true
		else:
			for guard in alive: set_role(guard,"REINFORCE" if guard==third else "COVER")
			return
	bound_timer += delta
	if mover>=0 and (game.guards[mover].dead or bound_timer>12 or (bound_timer>2 and game.guards[mover].position.distance_to(game.guards[mover].cover_target)<1)):
		last_mover = mover
		if not game.guards[mover].dead: set_role(game.guards[mover],"COVER")
		mover = -1
		bound_timer = 0
	if mover<0 and bound_timer>=1:
		# A stationary covering partner must exist before a single guard advances.
		for support in alive:
			if Vector2(support.velocity.x,support.velocity.z).length()>0.6: continue
			if not support.can_see_player(): continue
			for candidate in alive:
				if candidate==support: continue
				if game.guards.find(candidate)==last_mover: continue
				if candidate.position.distance_to(support.position)>35: continue
				mover = game.guards.find(candidate)
				break
			if mover>=0: break
		bound_timer = 0
	for guard in alive: set_role(guard,"BOUND" if game.guards.find(guard)==mover else "COVER")

func surrender() -> void:
	if engaged and game.active():
		if game.scenario!=null and game.scenario.running():
			game.finish(false,"surrender") # beigu tekstu dod scenārijs (scenario.gd, result_body())
			return
		game.finish(false)
		game.menu_title.text = "KURJERS PADEVĀS"
		game.menu_body.text = "Tu noliki ieroci un padevies patruļai.\nMisija pārtraukta. Vari ielādēt saglabājumu vai sākt no jauna."

func save_data() -> Dictionary:
	return {"hostile":hostile,"engaged":engaged,"last_known":game.vector_data(last_known),"report_age":report_age,"commander":commander,"rallied":rallied,"mover":mover,"bound_timer":bound_timer,"house_wait":house_wait,"last_mover":last_mover}

func valid_data(d: Variant) -> bool:
	return d is Dictionary and d.get("hostile") is bool and d.get("engaged") is bool and game.valid_vector(d.get("last_known")) and game.valid_number(d.get("report_age"),0,100000) and game.valid_number(d.get("commander"),-1,2) and game.valid_number(d.get("last_mover"),-1,2) and d.get("rallied") is bool and game.valid_number(d.get("mover"),-1,2) and game.valid_number(d.get("bound_timer"),0,100000) and game.valid_number(d.get("house_wait"),0,100000)

func restore(d: Dictionary) -> void:
	presence.game=game;presence.reset()
	quiet = 0;calm = false;shot_alert = false
	hostile = d.hostile
	engaged = d.engaged
	last_known = game.from_data(d.last_known)
	report_age = d.report_age
	commander = int(d.commander)

	rallied = d.rallied
	mover = int(d.mover)
	bound_timer = d.bound_timer
	house_wait = d.house_wait

	last_mover = int(d.last_mover)

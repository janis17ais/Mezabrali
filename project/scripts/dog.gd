extends CharacterBody3D
var game: Node3D
var handler: Node3D
var model: Node3D
var phase := 0.0
var bark_timer := 0.0
var tracking := false
var state := "FOLLOW"
var health := 65
var bite_timer := 0.0
var memory := 0.0
var last_known := Vector3.ZERO
var bark_count := 0
var path_points: Array[Vector3] = []
var path_timer := 0.0
var command_delay := -1.0
var latch_yaw := 0.0
var growl_timer := 0.0
var growl_count := 0
var fall_time := 0.0
var visual: Node3D

func latched() -> bool:
	return state=="LATCHED" and health>0

const SCENT_RANGE := 36.0

func reset() -> void:
	state = "FOLLOW"
	fall_time = 0
	health = 65
	memory = 0
	bite_timer = 0
	bark_timer = 0
	tracking = false
	growl_timer = 0
	command_delay = -1
	collision_layer = 12
	mourn = ""; mourn_step = -1; mourn_left = 0.0
	model.rotation = Vector3.ZERO
	model.position = Vector3.ZERO
	if visual!=null:
		visual.reaction = 0
		visual.animate(0,0,false,false)
	path_points.clear()

func take_damage(amount: int) -> void:
	if health>0 and amount>0:
		visual.reaction = 1.0
		game.sound.play_at("whimper",position,3)
		growl_timer = 0.8
	health = maxi(0,health-amount)
	if health==0:
		state = "DEAD"
		collision_layer = 0
		fall_time = 0.0

func hearing_range() -> float:
	if game.player.velocity.length()<0.15: return 0.0
	return (44.0 if game.player.running else 4.0 if game.player.prone else 12.0 if game.player.crouching else 26.0)*game.weather.propagation(game.player.position,position)

func alert_guards(investigate_at: Vector3=Vector3.INF) -> void:
	var point: Vector3=last_known if not investigate_at.is_finite() else investigate_at
	for guard in game.guards:
		if not guard.dead and guard.position.distance_to(position)<65 and guard.state in ["PATROL","SEARCH"]:
			guard.last_seen=point;guard.suspicion=maxf(guard.suspicion,40);guard.lost_time=0;guard.state="SEARCH"
			command_delay=0.9 if command_delay<0 else command_delay

func bark(source: Vector3=Vector3.INF) -> void:
	if health<=0 or latched() or bark_timer>0:return
	bark_timer=2.2;bark_count+=1
	game.sound.play_at(["bark","bark2","bark3"][(bark_count-1)%3],position,3)
	game.message("Suns rej! Patruļa pārbauda apkārtni.")
	# Guards cannot identify the cause from the bark; follow the dog's direction.
	var origin: Vector3=last_known if not source.is_finite() else source
	var investigation: Vector3=position+(origin-position).limit_length(12)
	alert_guards(investigation)

func growl() -> void:
	if health<=0 or growl_timer>0:return
	growl_count+=1;game.sound.play_at("growl",position,2)
	growl_timer=maxf(0.1,game.sound.streams.growl.get_length()-0.04)

func hear_wolf(origin: Vector3) -> void:
	if not game.active() or health<=0 or state in ["CHASE","LATCHED"]:return
	if position.distance_to(origin)>350*game.weather.propagation(origin,position):return
	bark(origin)

func sensed_deer() -> Variant:
	var nearest: Variant=null
	var best:=INF
	for animal in game.wildlife.animals:
		var at: Vector3=animal.node.position
		var distance:=position.distance_to(at)
		var hearing: float=42*game.weather.propagation(at,position)
		var scent: float=30*game.weather.propagation(at,position,true)
		if distance<maxf(hearing,scent) and distance<best:best=distance;nearest=at
	return nearest

const HANDLER_RADIUS:=25.0
# 0.99.11 (lietotāja norāde): suns pieder vienam čekistam (handler). Ja saimnieks krīt, suns nepāriet pie cita un nebēg —
# paliek sargāt viņu arī mirušu, BODY_RADIUS metru lokā ap ķermeni (rādiuss — autora izvēle).
const BODY_RADIUS := 10.0
func leash() -> float:
	return BODY_RADIUS if handler.dead else HANDLER_RADIUS
func handler_anchor() -> Vector3:
	return game.defense_point(handler.position,2)
func within_leash(point: Vector3) -> bool:
	var anchor:=handler_anchor()
	return game.inside_defense(point) and Vector2(point.x-anchor.x,point.z-anchor.z).length()<=leash()
func leash_point(point: Vector3) -> Vector3:
	var anchor:=handler_anchor()
	var offset:=Vector2(point.x-anchor.x,point.z-anchor.z).limit_length(leash()-2)
	return game.defense_point(Vector3(anchor.x+offset.x,point.y,anchor.z+offset.y),2)

func try_bite() -> bool:
	if health<=0 or bite_timer>0 or not game.active() or not within_leash(position) or not within_leash(game.player.position): return false
	if position.distance_to(game.player.position)>1.25: return false
	if not game.combat.ray(position+Vector3.UP*0.45,game.player.position+Vector3.UP*0.45,1).is_empty(): return false
	game.combat.hurt(12)
	if game.active():
		state = "LATCHED"
		latch_yaw = game.player.yaw
		game.combat.aiming = false
		game.combat.reload_left = 0
		game.message("Suns ieķēries! Atkārtoti spied peles kreiso pogu — aizstāvēties ar nazi.")
	bite_timer = 1.1
	game.sound.play_at("growl",position,2)
	growl_timer = game.sound.streams.growl.get_length()-0.04
	return true


# Sēras: kad apkārt nenotiek kauja un suns neko nav sajutis, tas pie kritušā saimnieka smilkst, laiza viņu, apsēžas un kauc.
# Secība un ilgumi (sekundēs) ir autora izvēle. Kaukšanai lietots vilka kauciena ieraksts (wolf.wav) — suņa kauciena ieraksta nav.
const MOURN := [["whine",6.0],["lick",7.0],["whine",4.0],["sit",5.0],["howl",9.0],["sit",4.0]]
const BODY_SIDE := 0.8 # tik tālu no ķermeņa stāv
var mourn := ""       # "", "whine", "lick", "sit", "howl"
var mourn_step := -1
var mourn_left := 0.0
var mourn_time := 0.0
var whine_left := 0.0

func body_spot() -> Vector3:
	var side: Vector3 = position-handler.position; side.y = 0
	if side.length()<0.1: side = Vector3(1,0,0)
	side = side.normalized()
	# Ja suņa pusē pie ķermeņa ir akmens, koks vai siena, stājas citā pusē.
	for turn in [0.0,0.8,-0.8,1.6,-1.6,2.4,-2.4,PI]:
		var spot: Vector3 = handler.position+side.rotated(Vector3.UP,turn)*BODY_SIDE
		if game.combat.ray(handler.position+Vector3.UP*0.3,spot+Vector3.UP*0.3+side.rotated(Vector3.UP,turn)*AHEAD*0.5,1).is_empty():
			return clear_of_boulders(game.landscape.on_ground(spot,0.02))
	return clear_of_boulders(game.landscape.on_ground(handler.position+side*BODY_SIDE,0.02))

# 0.99.13: suns iestrēga laukakmenī — ceļu tīkls (landscape.path()) akmeņus un kokus nepazīst, un, skrienot tieši virsū,
# suns atdūrās un bāza galvu akmenī. Tagad skatās AHEAD metrus uz priekšu un šķērsli apiet gar tā malu; ja tomēr
# iestrēgst (STUCK_TIME sekundes gandrīz nekustas), apiešanas pusi maina. Skaitļi ir autora izvēle.
const AHEAD := 1.3       # m: tik tālu uz priekšu tausta (suņa purns ir ~0,6 m priekšā tā viduspunktam)
const STUCK_TIME := 0.5
const DODGE_TIME := 1.2
var dodge_side := 1.0
var dodge_left := 0.0
var stuck_time := 0.0

func steer(movement: Vector3, speed: float, delta: float, target: Vector3) -> Vector3:
	if movement.length()<0.1:
		stuck_time = 0.0
		return movement
	# Iestrēdzis: grib kustēties, bet iepriekšējā kadrā gandrīz nepakustējās.
	if Vector2(get_real_velocity().x,get_real_velocity().z).length()<speed*0.2: stuck_time += delta
	else: stuck_time = 0.0
	dodge_left = maxf(0.0,dodge_left-delta)
	if stuck_time>STUCK_TIME:
		stuck_time = 0.0
		dodge_side = -dodge_side
		dodge_left = DODGE_TIME
	if dodge_left>0.0: movement = (movement+movement.cross(Vector3.UP)*dodge_side*1.5).normalized() # iestrēdzis — brīdi turas sāņus
	return around_boulders(movement,target)

# Laukakmeņus apiet pa loku: ja ceļš ved caur akmeni (ar rezervi suņa garumam), iet pa pieskari gar tā malu.
const BOULDER_MARGIN := 0.55 # m: akmens redzamajam rādiusam pieskaitāmā rezerve (suņa purns ir ~0,6 m priekšā viduspunktam)
func around_boulders(movement: Vector3, target: Vector3) -> Vector3:
	var land = game.landscape
	for index in range(land.boulders.size()):
		var to: Vector3 = land.boulders[index]-position; to.y = 0
		var reach: float = land.boulder_radius[index]+BOULDER_MARGIN
		var distance: float = to.length()
		if distance>reach+AHEAD or distance<0.01: continue
		if Vector2(target.x-land.boulders[index].x,target.z-land.boulders[index].z).length()<reach+0.3: continue # mērķis ir pie paša akmens — iet tieši
		var forward: float = movement.dot(to)
		if forward<=0.0 and distance>=reach: continue # akmens ir aiz muguras
		var miss: Vector3 = to-movement*forward # no ceļa līnijas līdz akmens centram
		if miss.length()>=reach and distance>=reach: continue # ceļš iet garām
		var tangent: Vector3 = to.cross(Vector3.UP).normalized()
		var side: float = dodge_side if miss.length()<0.05 else (1.0 if tangent.dot(miss)<0.0 else -1.0)
		tangent *= side
		if distance<reach: return (tangent-to/distance*clampf((reach-distance)/reach*4.0,0.3,1.5)).normalized() # par tuvu — arī prom
		return tangent
	return movement

# Vieta nedrīkst būt akmenī: izbīda to ārpus tuvākā akmens.
func clear_of_boulders(point: Vector3) -> Vector3:
	var land = game.landscape
	for index in range(land.boulders.size()):
		var from: Vector3 = point-land.boulders[index]; from.y = 0
		var reach: float = land.boulder_radius[index]+BOULDER_MARGIN
		if from.length()<reach:
			if from.length()<0.05: from = Vector3(1,0,0)
			return game.landscape.on_ground(land.boulders[index]+from.normalized()*reach,0.02)
	return point

func calm_around() -> bool:
	return handler.dead and health>0 and memory<=0 and not game.squad.hostile

# Atgriež true, ja suns šobrīd sēro (tad pārējā kustība nenotiek).
func mourning(delta: float) -> bool:
	if not calm_around() or Vector2(position.x-handler.position.x,position.z-handler.position.z).length()>BODY_SIDE+0.9:
		mourn = ""; mourn_left = 0.0
		return false
	mourn_left -= delta
	mourn_time += delta
	if mourn_left<=0.0:
		mourn_step = (mourn_step+1)%MOURN.size()
		mourn = MOURN[mourn_step][0]
		mourn_left = MOURN[mourn_step][1]
		mourn_time = 0.0
		whine_left = 0.5
		if mourn=="howl": game.sound.play_at("wolf",position,-3)
	if mourn in ["whine","lick"]:
		whine_left -= delta
		if whine_left<=0.0:
			game.sound.play_at("whimper",position,0 if mourn=="whine" else -8)
			whine_left = 3.0 if mourn=="whine" else 5.0
	var to_body: Vector3 = handler.position-position
	velocity = Vector3.ZERO
	model.rotation.y = atan2(-to_body.x,-to_body.z)
	model.position.y = 0.0
	visual.animate(phase,0,false,false,mourn,mourn_time)
	return true

func _ready() -> void:
	collision_layer = 12
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.22
	capsule.height = 0.65
	shape.shape = capsule
	shape.position.y = 0.32
	add_child(shape)
	model = Node3D.new()
	add_child(model)
	visual = preload("res://scripts/dog_visual.gd").new()
	visual.game = game
	model.add_child(visual)
	floor_snap_length = 0.6

func _physics_process(delta: float) -> void:
	if not game.active(): return
	if health<=0:
		fall_time = minf(0.5,fall_time+delta)
		var t := smoothstep(0,0.5,fall_time)
		model.rotation.z = t*PI/2
		model.position.y = t*0.22
		return
	bark_timer = maxf(0,bark_timer-delta)
	bite_timer = maxf(0,bite_timer-delta)
	growl_timer=maxf(0,growl_timer-delta)
	if latched() and (not within_leash(position) or not within_leash(game.player.position)):
		state="FOLLOW";memory=0;tracking=false
	if latched():
		growl()
		velocity = Vector3.ZERO
		var anchor: Vector3 = game.player.position+Vector3(-0.30,0,-0.68).rotated(Vector3.UP,latch_yaw)
		# Keep the dog on the reachable side; release instead of dragging through a wall.
		if position.distance_to(anchor)>2.5 or not game.combat.ray(position+Vector3.UP*0.45,game.player.position+Vector3.UP*0.45,1).is_empty():
			state = "TRACK"
			memory = 4
			return
		position = position.lerp(game.landscape.on_ground(anchor,0.02),1-exp(-delta*18))
		model.rotation.y = latch_yaw+PI
		phase += delta*8
		visual.animate(phase,0,true,false)
		if bite_timer<=0:
			game.combat.hurt(8)
			bite_timer = 1.1
		return
	memory = maxf(0,memory-delta)
	path_timer -= delta
	if command_delay>=0:
		command_delay -= delta
		if command_delay<0 and not handler.dead:
			game.sound.command("dog_command" if state=="CHASE" else "search_command",handler.position,"ФАС! ВЗЯТЬ ЕГО! — Fas! Saņemt viņu!" if state=="CHASE" else "СОБАКА ВЗЯЛА СЛЕД! ПРОВЕРЬТЕ ЛЕС! — Suns uzodis pēdas! Pārbaudiet mežu!")
	var distance := position.distance_to(game.player.position)
	var sight: bool = within_leash(position) and within_leash(game.player.position) and distance<18 and game.combat.ray(position+Vector3.UP*0.65,game.player.position+Vector3.UP*game.player.eye_height(),1).is_empty()
	var heard := distance<hearing_range()
	var scent: Variant = game.tracks.recent_scent(position,SCENT_RANGE)
	tracking = scent!=null
	var body_scent: bool = distance<24.0*game.weather.propagation(game.player.position,position,true)
	if body_scent and scent==null: scent = game.player.position
	tracking = scent!=null
	if sight or heard or tracking:
		last_known = game.player.position if sight or heard else scent
		memory = 10.0
		state = "CHASE" if sight else "TRACK"
		if sight:growl();alert_guards()
		else:bark()
	elif memory<=0: state = "FOLLOW"
	elif state=="CHASE":state="TRACK"
	if mourning(delta): return
	var target: Vector3 = last_known if memory>0 else (handler.position+Vector3(1,0,1) if not handler.dead else body_spot())
	if memory<=0 and game.wildlife!=null and not handler.dead: # no kritušā saimnieka pēc meža zvēriem neskrien
		var animal: Variant = sensed_deer()
		if animal!=null:
			target=animal
			bark(animal)
	var returning: bool=not within_leash(position) or not within_leash(target)
	if returning:
		state="FOLLOW";memory=0;tracking=false;target=handler_anchor()
	if state!="CHASE": target = clear_of_boulders(target)
	var previous:=position
	var offset := target-position
	offset.y = 0
	var stop := 0.7 if state=="CHASE" else 0.3 if handler.dead and memory<=0 else 1.2
	var movement := Vector3.ZERO
	if offset.length()>stop:
		if path_timer<=0:
			path_points = game.landscape.path(position,target)
			path_timer = 0.7
		while not path_points.is_empty() and position.distance_to(path_points[0])<0.9: path_points.pop_front()
		var direct_clear: bool = game.combat.ray(position+Vector3.UP*0.35,target+Vector3.UP*0.35,1).is_empty()
		var next: Vector3 = leash_point(target if direct_clear or path_points.is_empty() else path_points[0])
		movement = Vector3(next.x-position.x,0,next.z-position.z).normalized()
	var speed := 4.0 if returning else 6.0 if state=="CHASE" else 3.6 if state=="TRACK" else 2.4
	movement = steer(movement,speed,delta,target)
	velocity.x = movement.x*speed
	velocity.z = movement.z*speed
	velocity.y -= 20*delta
	move_and_slide()
	if within_leash(previous) and not within_leash(position):
		position=previous;velocity.x=0;velocity.z=0;path_timer=0
	if state=="CHASE": try_bite()
	if movement.length()>0.1:
		model.rotation.y = atan2(-movement.x,-movement.z)
		phase += delta*(9.0 if state=="CHASE" else 6.0)
	model.position.y = absf(sin(phase))*0.045*movement.length()
	visual.animate(phase,movement.length()*(1.5 if state=="CHASE" else 1.0),false,bark_timer>0.4 or (state=="CHASE" and growl_timer>0))

func save_data() -> Dictionary:
	return {"health":health,"state":state,"memory":memory,"last_known":game.vector_data(last_known),"bite_timer":bite_timer,"bark_timer":bark_timer,"latch_yaw":latch_yaw,"mourn":mourn,"mourn_time":mourn_time}

func valid_data(d: Variant) -> bool:
	return d is Dictionary and game.valid_number(d.get("health"),0,65) and d.get("state") in ["FOLLOW","TRACK","CHASE","LATCHED","DEAD"] and game.valid_number(d.get("latch_yaw"),-10000,10000) and game.valid_number(d.get("memory"),0,10) and game.valid_vector(d.get("last_known")) and game.valid_number(d.get("bite_timer"),0,1.1) and game.valid_number(d.get("bark_timer"),0,2.2)

func restore(d: Dictionary) -> void:
	reset()
	health = int(d.health)
	state = d.state
	memory = d.memory
	last_known = game.from_data(d.last_known)
	bite_timer = d.bite_timer
	bark_timer = d.bark_timer
	latch_yaw = d.latch_yaw
	if health<=0:
		take_damage(0)
		fall_time = 0.5
		model.rotation.z = PI/2
		model.position.y = 0.22

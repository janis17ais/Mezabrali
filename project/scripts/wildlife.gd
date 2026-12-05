extends Node3D
var game: Node3D
var animals: Array = []
var deer_art=preload("res://scripts/deer.gd").new()
var last_hour := 0
var howl_count := 0
var herd_count := 0
func _ready() -> void:
	last_hour=int(floor(game.weather.timestamp/3600))
func deer(pos: Vector3, goal: Vector3) -> void:
	var root := Node3D.new();add_child(root);root.position=game.landscape.on_ground(pos)
	deer_art.game=game
	var visual: Dictionary=deer_art.build(root)
	animals.append({"node":root,"goal":goal,"legs":visual.legs,"visual":visual,"phase":float(animals.size())*0.23,"speed":0.0,"fear":0.0,"path":[],"timer":0.0})

func spawn_herd(hour: int) -> void:
	herd_count+=1
	var z := 85.0+posmod(hour,4)*65
	for i in range(4):deer(Vector3(-500+i*2,0,z+i*1.5),Vector3(65,0,z+45+i*2))
func check_hour() -> void:
	var hour := int(floor(game.weather.timestamp/3600))
	if hour<=last_hour:return
	last_hour=hour
	spawn_herd(hour)
	if game.weather.sun_alt< -3:
		howl_count+=1
		var origin: Vector3=game.player.position+Vector3(-60,3,40)
		game.sound.play_at("wolf",origin,-5)
		game.dog.hear_wolf(origin)
func nearest(pos: Vector3, reach: float) -> Variant:
	var best: Variant = null
	for a in animals:
		var distance: float = pos.distance_to(a.node.position)
		if distance<reach and game.combat.ray(pos+Vector3.UP*0.6,a.node.position+Vector3.UP*0.9,1).is_empty():reach=distance;best=a.node.position
	return best
func _physics_process(delta: float) -> void:
	if not game.active():return
	check_hour()
	for a in animals.duplicate():
		var pos: Vector3=a.node.position
		var flee := Vector3.ZERO
		var people: Array = [game.player,game.dog]+game.guards
		for person in people:
			if person==game.dog and game.dog.health<=0:continue
			if person!=game.player and person!=game.dog and person.dead:continue
			if pos.distance_to(person.position)<42 and game.combat.ray(pos+Vector3.UP,person.position+Vector3.UP,1).is_empty():flee+=(pos-person.position).normalized()
		if flee.length()>0:a.fear=7.0
		else:a.fear=maxf(0,a.fear-delta)
		var direction: Vector3 = (a.goal-pos).normalized()
		if flee.length()>0:direction=flee.normalized()
		var farm_offset: Vector3=pos-game.FARM;farm_offset.y=0
		if farm_offset.length()<65:direction=(direction+farm_offset.normalized()*3).normalized()
		direction.y=0
		var desired_speed := 7.0 if a.fear>0 else 1.2
		a.speed=move_toward(a.speed,desired_speed,delta*5)
		var speed: float=a.speed
		a.timer-=delta
		if a.timer<=0:
			a.path=game.landscape.path(pos,pos+direction*18);a.timer=1.0
		while not a.path.is_empty() and pos.distance_to(a.path[0])<1:a.path.pop_front()
		if not a.path.is_empty():direction=(a.path[0]-pos).normalized();direction.y=0
		a.node.position=game.landscape.on_ground(pos+direction*speed*delta)
		a.node.rotation.y=lerp_angle(a.node.rotation.y,atan2(-direction.x,-direction.z),delta*6)
		animate_deer(a,delta,speed)
		if a.node.position.x>68 or a.node.position.z>460 or a.node.position.z< -60 or a.node.position.x< -525 or a.node.position.distance_to(a.goal)<3:
			a.node.queue_free();animals.erase(a)
func reset() -> void:
	for a in animals:a.node.queue_free()
	animals.clear();last_hour=int(floor(game.weather.timestamp/3600))
func save_data() -> Dictionary:
	var positions: Array=[]
	for a in animals:positions.append({"position":game.vector_data(a.node.position),"goal":game.vector_data(a.goal),"fear":a.fear,"phase":a.phase,"speed":a.speed,"heading":a.node.rotation.y})
	return {"hour":last_hour,"animals":positions}
func valid_data(d: Variant) -> bool:
	if not d is Dictionary or not game.valid_number(d.get("hour"),-1000000,1000000) or not d.get("animals") is Array or d.animals.size()>128:return false
	for a in d.animals:
		if not a is Dictionary or not game.valid_vector(a.get("position")) or not game.valid_vector(a.get("goal")) or not game.valid_number(a.get("fear"),0,7):return false
		if a.has("phase") and not game.valid_number(a.phase,0,1):return false
		if a.has("heading") and not game.valid_number(a.heading,-100,100):return false
		if a.has("speed") and not game.valid_number(a.speed,0,12):return false
	return true
func restore(d: Dictionary) -> void:
	reset();last_hour=int(d.hour)
	for a in d.animals:deer(game.from_data(a.position),game.from_data(a.goal));animals[-1].fear=a.fear;animals[-1].phase=float(a.get("phase",0));animals[-1].speed=float(a.get("speed",0));animals[-1].node.rotation.y=float(a.get("heading",0));animate_deer(animals[-1],0,animals[-1].speed)

func animate_deer(a: Dictionary,delta: float,speed: float) -> void:
	deer_art.animate(a,delta,speed)

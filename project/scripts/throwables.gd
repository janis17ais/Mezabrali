extends Node3D
# Metamie: rokas granāta (sprāgst pēc degļa laika) un degmaisījuma pudele (saplīst pret pirmo virsmu un deg).
const KINDS := {"grenade":{"title":"Rokas granāta","weapon":5,"speed":15.0,"fuse":4.0},"molotov":{"title":"Degmaisījuma pudele","weapon":6,"speed":13.0}}
const START := {"grenade":2,"molotov":1}
const FALL := 14.0
const BLAST_LETHAL := 4.0
const BLAST_RANGE := 13.0
const FIRE_RADIUS := 2.6
const FIRE_TIME := 14.0
const FIRE_DAMAGE := 25 # sekundē
const FIRE_TICK := 0.5
const HOUSE_BURN := 75.0  # tik ilgi deg māja, līdz iebrūk jumts
const HOUSE_HEAT := 2.0   # tik tuvu degošas mājas sienām vēl apdedzina
const CAR_HEAT := 3.0     # tik tuvu degošai mašīnai apdedzina
var house_fires: Array = []
var heat_tick := 0.0
var game: Node3D
var counts := START.duplicate()
var flying: Array = []
var fires: Array = []
var blasts := 0

func reset() -> void:
	counts = START.duplicate()
	for item in flying:
		if is_instance_valid(item.node): item.node.queue_free()
	for fire in fires:
		if is_instance_valid(fire.node): fire.node.queue_free()
	for blaze in house_fires:
		if is_instance_valid(blaze.node): blaze.node.queue_free()
	house_fires.clear()
	for house in homes(): # jauna misija vai ielāde: ciems atkal ir vesels (nodegušās mājas ieliek restore())
		if house.has("holder"): game.landscape.rebuild_house(house)
	flying.clear()
	fires.clear()
	blasts = 0

func kind_of(weapon: int) -> String:
	for kind in KINDS:
		if KINDS[kind].weapon==weapon: return kind
	return ""

func count(kind: String) -> int:
	return int(counts.get(kind,0))

# Metiens skata virzienā, nedaudz uz augšu; tēla kustība pieskaitās.
func throw(kind: String) -> bool:
	if not game.playing() or count(kind)<=0: return false
	counts[kind] = count(kind)-1
	var camera: Camera3D = game.player.camera
	var forward := -camera.global_basis.z
	var direction := (forward+Vector3.UP*0.28).normalized()
	launch(kind,game.player.global_position+Vector3.UP*1.45+forward*0.5,direction*float(KINDS[kind].speed)+game.player.velocity*0.5)
	game.combat.cooldown = maxf(game.combat.cooldown,0.8)
	if count(kind)<=0: game.combat.switch_to(3)
	return true

func launch(kind: String, from: Vector3, velocity: Vector3) -> void:
	var node := MeshInstance3D.new()
	if kind=="grenade":
		var body := SphereMesh.new(); body.radius = 0.035; body.height = 0.09
		node.mesh = body
		node.material_override = game.material(Color("2e3327"))
	else:
		var bottle := CylinderMesh.new(); bottle.top_radius = 0.018; bottle.bottom_radius = 0.04; bottle.height = 0.26
		node.mesh = bottle
		node.material_override = game.material(Color("3d4f33"))
	game.add_child(node)
	node.global_position = from
	flying.append({"kind":kind,"node":node,"position":from,"velocity":velocity,"fuse":float(KINDS[kind].get("fuse",0.0))})

func _physics_process(delta: float) -> void:
	if game==null or not game.active(): return
	advance(delta)

func advance(delta: float) -> void:
	for item in flying.duplicate():
		item.velocity.y -= FALL*delta
		var next: Vector3 = item.position+item.velocity*delta
		var hit: Dictionary = game.combat.ray(item.position,next,1|4)
		if not hit.is_empty():
			if item.kind=="molotov":
				finish(item)
				ignite(hit.position)
				continue
			# Granāta atlec, zaudējot lielāko daļu ātruma.
			item.velocity = item.velocity.bounce(hit.normal)*0.32
			next = hit.position+hit.normal*0.05
		item.position = next
		item.node.global_position = next
		if item.kind=="grenade":
			item.fuse -= delta
			if item.fuse<=0.0:
				finish(item)
				explode(item.position)
	heat_tick -= delta
	if heat_tick<=0.0: # degoša mašīna un degošas mājas apdedzina visus, kas ir klāt
		heat_tick += FIRE_TICK
		for car in game.get_tree().get_nodes_in_group("blastable"):
			if car.get("burning")==true: scorch(func(point: Vector3) -> bool: return point.distance_to(car.global_position)<CAR_HEAT)
		for blaze in house_fires:
			scorch(func(point: Vector3) -> bool: return game.landscape.near_house(blaze.house,point,HOUSE_HEAT))
	for blaze in house_fires.duplicate():
		blaze.left -= delta
		if blaze.left<=0.0:
			if is_instance_valid(blaze.node): blaze.node.queue_free()
			house_fires.erase(blaze)
			game.landscape.burn_down(blaze.house)
			game.message("Māja nodegusi.")
	for fire in fires.duplicate():
		fire.left -= delta
		fire.tick -= delta
		if fire.tick<=0.0:
			fire.tick += FIRE_TICK
			burn(fire.position)
		if fire.left<=0.0:
			if is_instance_valid(fire.node): fire.node.queue_free()
			fires.erase(fire)

func finish(item: Dictionary) -> void:
	if is_instance_valid(item.node): item.node.queue_free()
	flying.erase(item)

# Vai no sprādziena vietas līdz mērķim nav sienas vai zemes.
func exposed(from: Vector3, to: Vector3) -> bool:
	return game.combat.ray(from+Vector3.UP*0.3,to,1).is_empty()

func blast_damage(distance: float) -> int:
	if distance>=BLAST_RANGE: return 0
	if distance<=BLAST_LETHAL: return 100
	return int(70.0*(1.0-(distance-BLAST_LETHAL)/(BLAST_RANGE-BLAST_LETHAL)))

func explode(at: Vector3) -> void:
	blasts += 1
	if game.scenario!=null and game.scenario.running() and game.scenario.has_method("blast"): game.scenario.blast(at) # Kabile: granāta pie pagastmājas
	game.sound.play_at("explosion",at,8)
	game.squad.hear_shot(at)
	for guard in game.guards:
		var harm := blast_damage(guard.position.distance_to(at))
		if not guard.dead and harm>0 and exposed(at,guard.position+Vector3.UP*1.0): guard.take_damage(harm)
	if game.dog.health>0:
		var dog_harm := blast_damage(game.dog.position.distance_to(at))
		if dog_harm>0 and exposed(at,game.dog.position+Vector3.UP*0.4): game.dog.take_damage(dog_harm)
	for target in game.get_tree().get_nodes_in_group("blastable"): # mašīnas: tuvs sprādziens tās iznīcina
		var wreck := blast_damage(target.global_position.distance_to(at))
		if wreck>0 and not target.is_queued_for_deletion(): target.take_damage(wreck*4)
	var own := blast_damage(game.player.position.distance_to(at))
	if own>0 and exposed(at,game.player.position+Vector3.UP*1.0): game.combat.hurt(own)
	for window in game.farm15.windows:
		if not window.broken and window.global_position.distance_to(at)<9.0: window.shatter()
	if game.test_mode: return
	var flash := OmniLight3D.new()
	flash.light_color = Color("ffcf8a"); flash.light_energy = 14.0; flash.omni_range = 16.0
	game.add_child(flash); flash.global_position = at+Vector3.UP*0.5
	var cloud := MeshInstance3D.new()
	var ball := SphereMesh.new(); ball.radius = 0.5; ball.height = 1.0
	cloud.mesh = ball
	var smoke := StandardMaterial3D.new()
	smoke.albedo_color = Color(0.22,0.2,0.18,0.75); smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; smoke.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloud.material_override = smoke
	game.add_child(cloud); cloud.global_position = at+Vector3.UP*0.4
	var tween := create_tween()
	tween.tween_property(cloud,"scale",Vector3.ONE*7.0,0.9)
	tween.parallel().tween_property(smoke,"albedo_color:a",0.0,1.4)
	tween.parallel().tween_property(flash,"light_energy",0.0,0.25)
	tween.tween_callback(func(): cloud.queue_free(); flash.queue_free())

func homes() -> Array:
	var list: Variant = game.landscape.get("houses") if game.landscape!=null else null
	return list if list is Array else []

func ignite(at: Vector3) -> void:
	game.sound.play_at("glass",at,4)
	game.squad.hear_shot(at)
	light(at,FIRE_TIME)
	var house: Dictionary = game.landscape.house_at(at)
	if not house.is_empty(): burn_house(house)

# Uguns laukums vietā at, kas degs vēl left sekundes (arī ielādējot saglabājumu).
func light(at: Vector3, left: float) -> void:
	var node := Node3D.new()
	game.add_child(node)
	node.global_position = at
	if not game.test_mode:
		var glow := OmniLight3D.new()
		glow.light_color = Color("ff8a2a"); glow.light_energy = 5.0; glow.omni_range = 9.0; glow.position.y = 0.6
		node.add_child(glow)
		var flames := CPUParticles3D.new()
		flames.amount = 90; flames.lifetime = 0.9
		flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; flames.emission_sphere_radius = FIRE_RADIUS*0.7
		flames.direction = Vector3.UP; flames.spread = 12.0; flames.gravity = Vector3(0,1.5,0)
		flames.initial_velocity_min = 0.8; flames.initial_velocity_max = 2.2
		flames.scale_amount_min = 0.25; flames.scale_amount_max = 0.6
		var quad := QuadMesh.new(); quad.size = Vector2(0.6,0.9)
		var hot := StandardMaterial3D.new()
		hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; hot.albedo_color = Color(1.0,0.55,0.12,0.8)
		hot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; hot.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; hot.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		quad.material = hot
		flames.mesh = quad
		node.add_child(flames)
	fires.append({"position":at,"left":left,"tick":0.0,"node":node})

# Pudele iemesta mājā (pa logu, durvīm vai bēniņos): aizdegas visa māja un pēc HOUSE_BURN sekundēm ir nodegusi.
func burn_house(house: Dictionary, left: float = HOUSE_BURN, announce: bool = true) -> void:
	if house.get("burnt",false) or house.get("burning",false): return
	house["burning"] = true
	var node := Node3D.new()
	house.holder.add_child(node)
	if not game.test_mode:
		var spots := maxi(2,int(house.size.x/3.0))
		for index in range(spots):
			var x: float = lerpf(-house.size.x*0.5+1.0,house.size.x*0.5-1.0,float(index)/float(spots-1))
			var flames := CPUParticles3D.new()
			flames.amount = 70; flames.lifetime = 1.4
			flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; flames.emission_box_extents = Vector3(1.5,1.2,house.size.y*0.5)
			flames.direction = Vector3.UP; flames.spread = 14.0; flames.gravity = Vector3(0,2.5,0)
			flames.initial_velocity_min = 1.5; flames.initial_velocity_max = 4.0
			flames.scale_amount_min = 0.6; flames.scale_amount_max = 1.5
			var quad := QuadMesh.new(); quad.size = Vector2(0.9,1.4)
			var hot := StandardMaterial3D.new()
			hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; hot.albedo_color = Color(1.0,0.5,0.1,0.75)
			hot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; hot.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; hot.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			quad.material = hot
			flames.mesh = quad
			flames.position = Vector3(x,2.4,0)
			node.add_child(flames)
		var glow := OmniLight3D.new()
		glow.light_color = Color("ff8a2a"); glow.light_energy = 9.0; glow.omni_range = 26.0; glow.position.y = 4.0
		node.add_child(glow)
	house_fires.append({"house":house,"left":left,"node":node})
	if announce: game.message("Māja deg!")

# Uguns bojājums visiem, kuru vieta atbilst pārbaudei inside (spēlētājs, sargi, suns, savējie un ciema ļaudis).
func scorch(inside: Callable) -> void:
	var harm := int(FIRE_DAMAGE*FIRE_TICK)
	for guard in game.guards:
		if not guard.dead and inside.call(guard.global_position): guard.take_damage(harm)
	if game.dog.health>0 and inside.call(game.dog.global_position): game.dog.take_damage(harm)
	if game.combat.health>0 and inside.call(game.player.global_position): game.combat.hurt(harm)
	for person in game.get_tree().get_nodes_in_group("burnable"):
		if is_instance_valid(person) and not person.dead and inside.call(person.global_position): person.take_damage(harm)

# Uguns laukumā visi saņem bojājumu — arī pats metējs.
func burn(at: Vector3) -> void:
	var harm := int(FIRE_DAMAGE*FIRE_TICK)
	for guard in game.guards:
		if not guard.dead and guard.position.distance_to(at)<FIRE_RADIUS: guard.take_damage(harm)
	if game.dog.health>0 and game.dog.position.distance_to(at)<FIRE_RADIUS: game.dog.take_damage(harm)
	if game.player.position.distance_to(at)<FIRE_RADIUS: game.combat.hurt(harm)

# Saglabā arī uguni: degošos laukumus, degošās mājas (ar atlikušo laiku) un nodegušās mājas (pēc numura landscape.houses).
func save_data() -> Dictionary:
	var list := homes()
	var burnt: Array = []
	for index in range(list.size()):
		if list[index].get("burnt",false): burnt.append(index)
	return {"grenade":count("grenade"),"molotov":count("molotov"),
		"fires":fires.map(func(fire): return {"position":game.vector_data(fire.position),"left":fire.left}),
		"house_fires":house_fires.map(func(blaze): return {"house":list.find(blaze.house),"left":blaze.left}),
		"burnt":burnt}

func valid_data(data: Variant) -> bool:
	if not data is Dictionary: return false
	for kind in KINDS:
		if not game.valid_number(data.get(kind),0,20) or float(data[kind])!=floorf(float(data[kind])): return false
	var count_homes := homes().size() # vecākā saglabājumā uguns nav
	if not data.get("fires",[]) is Array or not data.get("house_fires",[]) is Array or not data.get("burnt",[]) is Array: return false
	if data.get("fires",[]).size()>64: return false
	for fire in data.get("fires",[]):
		if not fire is Dictionary or not game.valid_vector(fire.get("position")) or not game.valid_number(fire.get("left"),0,FIRE_TIME): return false
	for blaze in data.get("house_fires",[]):
		if not blaze is Dictionary or not game.valid_number(blaze.get("house"),0,count_homes-1) or not game.valid_number(blaze.get("left"),0,HOUSE_BURN): return false
	for index in data.get("burnt",[]):
		if not game.valid_number(index,0,count_homes-1): return false
	return true

func restore(data: Dictionary) -> void:
	reset()
	for kind in KINDS: counts[kind] = int(data[kind])
	var list := homes()
	for index in data.get("burnt",[]): game.landscape.burn_down(list[int(index)])
	for blaze in data.get("house_fires",[]): burn_house(list[int(blaze.house)],float(blaze.left),false)
	for fire in data.get("fires",[]): light(game.from_data(fire.position),float(fire.left))

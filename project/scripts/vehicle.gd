extends StaticBody3D
# Automašīna (Willys): brauc pēc scenārija vai spēlētāja vadībā, ir sašaujama un uzspridzināma, pēc tam deg.
# Vadība: pie stūres iesēžas ar darbības taustiņu (game.gd, interact()); uz priekšu/atpakaļ — gāze, pa kreisi/pa labi — stūre.
const HEALTH := 260          # ap pieciem šautenes šāvieniem; granāta blakus iznīcina uzreiz
const TOP_SPEED := 12.0      # m/s (ap 43 km/h) pa ceļu
const FIELD_SPEED := 6.0     # ārpus ceļa
const REVERSE_SPEED := 3.5
const FUSE := 5.0            # sekundes no aizdegšanās līdz sprādzienam
const BURN_TIME := 90.0
const REACH := 2.4           # no cik metriem var iesēsties
var game: Node3D
var health := HEALTH
var burning := false
var wrecked := false
var scripted := false        # brauc scenārijs (palīgspēki), nevis spēlētājs
var driven := false          # pie stūres ir spēlētājs
var speed := 0.0
var heading := 0.0           # virziens: priekša ir (-sin, 0, -cos)
var fuse_left := 0.0
var stuck := false           # iestrēgusi ūdenī: vairs neizbrauc
const STUCK_DEPTH := 0.35    # dziļāk par šo motors noslāpst un riteņi grimst
const RAM_SPEED := 3.0       # ar vismaz šādu ātrumu uzbraucot notriec
var burn_left := 0.0
var rammed := 0
var loaded := false          # kravas vietā ir veikala preces (scenario.gd: load_car())
var engine: AudioStreamPlayer3D
var fire: Node3D
signal destroyed

func setup(owner_game: Node3D) -> void:
	game = owner_game
	name = "Willys"
	add_to_group("blastable") # throwables.gd: granātas sprādziens bojā arī mašīnu
	collision_layer = 4
	collision_mask = 0
	add_child(load("res://assets/models/willys.scn").instantiate())
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.5,1.2,3.3)
	shape.shape = box
	shape.position.y = 0.7
	add_child(shape)
	for side in [-1.0,1.0]: # sarkana zvaigzne uz abiem sāniem
		var star := MeshInstance3D.new()
		star.mesh = star_mesh(0.2)
		star.position = Vector3(side*0.775,0.78,0.95)
		star.rotation.y = side*PI*0.5
		add_child(star)
	engine = AudioStreamPlayer3D.new()
	var loop: AudioStreamWAV = game.sound.streams["engine"].duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = loop.data.size()/2
	engine.stream = loop
	engine.unit_size = 14.0
	engine.max_distance = 320.0
	engine.bus = "Effects"
	engine.position.y = 0.9
	add_child(engine)

func star_mesh(radius: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim: Array = []
	for index in range(10):
		var angle := PI*0.5+index*TAU/10.0
		rim.append(Vector3(cos(angle),sin(angle),0)*(radius if index%2==0 else radius*0.4))
	for index in range(10):
		for corner in [Vector3.ZERO,rim[index],rim[(index+1)%10]]:
			tool.set_normal(Vector3(0,0,1))
			tool.add_vertex(corner)
	var mesh := tool.commit()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("a3161a")
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.8
	mesh.surface_set_material(0,paint)
	return mesh

# Veikala preces kravas vietā: divas kastes un trīs maisi.
func unload_cargo() -> void:
	loaded = false
	if has_node("Cargo"):
		var cargo := get_node("Cargo")
		remove_child(cargo)
		cargo.queue_free()

func load_cargo() -> void:
	if loaded: return
	loaded = true
	var cargo := Node3D.new()
	cargo.name = "Cargo"
	cargo.position = Vector3(0,0.78,1.05)
	add_child(cargo)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("7a6243"); wood.roughness = 0.9
	var sack := StandardMaterial3D.new()
	sack.albedo_color = Color("b9a57c"); sack.roughness = 1.0
	for spot in [Vector3(-0.3,0.16,-0.2),Vector3(0.3,0.14,-0.22)]:
		var crate := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.52,0.32 if spot.x<0.0 else 0.28,0.4)
		box.material = wood
		crate.mesh = box
		crate.position = spot
		cargo.add_child(crate)
	for spot in [Vector3(-0.28,0.13,0.3),Vector3(0.26,0.13,0.32),Vector3(0.0,0.4,0.28)]:
		var bag := MeshInstance3D.new()
		var round := CapsuleMesh.new()
		round.radius = 0.15; round.height = 0.6
		round.material = sack
		bag.mesh = round
		bag.position = spot
		bag.rotation = Vector3(0,0.3*spot.x,PI*0.5)
		cargo.add_child(bag)

func forward() -> Vector3:
	return Vector3(-sin(heading),0,-cos(heading))

func place(at: Vector3, yaw: float) -> void:
	heading = yaw
	position = game.landscape.on_ground(at,0.0)
	rotation.y = yaw

func usable() -> bool:
	return not wrecked and not burning and not scripted

# Sēdvietas (tēla pēdu vieta mašīnas koordinātēs): 0 — vadītājs, 1 — blakussēdētājs, 2 un 3 — aizmugures sols.
const SEATS := [Vector3(-0.33,0.06,0.3),Vector3(0.33,0.06,0.3),Vector3(-0.33,0.06,1.15),Vector3(0.33,0.06,1.15)]
const WHEEL := Vector3(-0.33,1.12,-0.2) # stūres centrs
var hit_from := Vector3.INF           # no kurienes pēdējoreiz trāpīts

func seat_point(index: int) -> Vector3:
	return global_position+global_basis*SEATS[index]

func wheel_point() -> Vector3:
	return global_position+global_basis*WHEEL

func seat() -> Vector3:
	return global_position+global_basis*Vector3(-0.35,0.45,0.25)

func take_damage(amount: int, _from: Vector3 = Vector3.INF) -> void:
	if wrecked: return
	hit_from = _from
	health = maxi(0,health-amount)
	if health==0 and not burning: ignite()

func ignite() -> void:
	burning = true
	fuse_left = FUSE
	burn_left = BURN_TIME
	speed = 0.0
	engine.stop()
	collision_layer = 1|4
	if driven: game.player.leave_vehicle()
	destroyed.emit()
	if game.test_mode: return
	fire = Node3D.new()
	fire.position = Vector3(0,0.9,-0.6)
	add_child(fire)
	for smoke in [false,true]:
		var puff := CPUParticles3D.new()
		puff.amount = 40 if smoke else 45
		puff.lifetime = 3.5 if smoke else 0.9
		puff.direction = Vector3.UP
		puff.spread = 18.0
		puff.gravity = Vector3(0,1.2 if smoke else 3.0,0)
		puff.initial_velocity_min = 1.0; puff.initial_velocity_max = 2.4
		puff.scale_amount_min = 0.4; puff.scale_amount_max = 1.5 if smoke else 0.7
		puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		puff.emission_box_extents = Vector3(0.5,0.1,0.9)
		var quad := QuadMesh.new()
		quad.size = Vector2(0.9,0.9) if smoke else Vector2(0.45,0.45)
		var look := StandardMaterial3D.new()
		look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.albedo_color = Color(0.08,0.08,0.08,0.55) if smoke else Color(1.0,0.5,0.1,0.35)
		if not smoke: look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		quad.material = look
		puff.mesh = quad
		fire.add_child(puff)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff9a3c"); glow.light_energy = 3.0; glow.omni_range = 9.0
	fire.add_child(glow)

func explode() -> void:
	wrecked = true
	game.throwables.explode(global_position+Vector3.UP*0.6)
	if game.test_mode: return
	for mesh in find_children("*","MeshInstance3D",true,false): # izdedzis vraks
		for surface in range(mesh.mesh.get_surface_count()):
			var burnt: Material = mesh.get_active_material(surface)
			if burnt is BaseMaterial3D:
				burnt = burnt.duplicate()
				burnt.albedo_color = Color(0.13,0.12,0.11)
				mesh.set_surface_override_material(surface,burnt)

# Vai mašīna var stāvēt vietā p: ne ēkā vai kokā, ne dziļā ūdenī, ne ārpus laukuma.
func passable(p: Vector3) -> bool:
	var land = game.landscape
	if p.x<game.WORLD_MIN.x+2.0 or p.x>game.WORLD_MAX.x-2.0 or p.z<game.WORLD_MIN.z+2.0 or p.z>game.WORLD_MAX.z-2.0: return false
	var spot: Vector2i = land.cell(p)
	return not land.nav.is_in_boundsv(spot) or not land.nav.is_point_solid(spot)

func drive(delta: float) -> void:
	if stuck:
		speed = 0.0
		return
	var input := Input.get_vector("left","right","forward","back")
	var on_road: bool = game.landscape.has_method("road_edge") and game.landscape.road_edge(position.x,position.z)<1.0
	var top: float = (TOP_SPEED if on_road else FIELD_SPEED)*float(game.landscape.deadwood_slow(position)) # pāri kritalām tikai lēnām
	var wanted := -input.y*top if input.y<0.0 else -input.y*REVERSE_SPEED
	speed = move_toward(speed,wanted,(5.0 if absf(wanted)<absf(speed) or wanted*speed<0.0 else 2.5)*delta)
	heading -= input.x*clampf(speed/4.0,-1.0,1.0)*1.1*delta
	var next: Vector3 = position+forward()*speed*delta
	if passable(next+forward()*signf(speed)*1.6): place(next,heading)
	else: speed = 0.0
	rotation.y = heading
	if game.landscape.has_method("water_depth") and game.landscape.water_depth(position.x,position.z)>STUCK_DEPTH:
		stuck = true
		speed = 0.0
		game.message("Mašīna iestrēgusi ūdenī.")
	if absf(speed)>=RAM_SPEED: ram()

# Notriec visus, kas ir tieši mašīnas priekšā (vai aizmugurē, braucot atpakaļ): pretiniekus, dzīvniekus, arī savējos un ciema iedzīvotājus.
func ram() -> void:
	var nose: Vector3 = position+forward()*signf(speed)*1.5
	var hits := 0
	for guard in game.guards:
		if not guard.dead and guard.visible and Vector2(guard.position.x-nose.x,guard.position.z-nose.z).length()<1.2:
			guard.take_damage(100,position)
			hits += 1
	if game.landscape.get("animals")!=null:
		for animal in game.landscape.animals:
			if not animal.dead and Vector2(animal.position.x-nose.x,animal.position.z-nose.z).length()<1.2:
				animal.take_damage(999)
				hits += 1
	if game.scenario!=null and game.scenario.running():
		for person in game.scenario.allies+game.scenario.civilians+game.scenario.residents.nodes():
			if not person.dead and person.visible and person.get("riding")!=true and Vector2(person.position.x-nose.x,person.position.z-nose.z).length()<1.2: # braucēji pašā mašīnā nav notriecami
				person.shot_by_player(100)
				hits += 1
	if hits>0:
		rammed += hits
		speed *= 0.6

func _physics_process(delta: float) -> void:
	if game==null or not game.active(): return
	if burning:
		burn_left -= delta
		if not wrecked:
			fuse_left -= delta
			if fuse_left<=0.0: explode()
		if burn_left<=0.0 and is_instance_valid(fire):
			fire.queue_free()
			burning = false
		return
	if driven: drive(delta)
	var running: bool = (driven or scripted) and not wrecked and not stuck
	if running and not engine.playing and not game.test_mode: engine.play()
	if not running and engine.playing: engine.stop()
	engine.pitch_scale = 0.8+absf(speed)/TOP_SPEED*0.9

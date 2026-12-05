extends CharacterBody3D

var game: Node3D
var crouching := false
var crouch_latched := false # pietupies ar pārslēdzēju (C): paliek, līdz nospiež vēlreiz; Ctrl — tikai kamēr tur
var prone := false
var running := false
var yaw := 0.0
var pitch := -0.25
var model: Node3D
var pivot: Node3D
var arm: SpringArm3D
var camera: Camera3D
var collider: CollisionShape3D
var sight_weapon: Node3D
var step := 0.0
var foot_timer := 0.0
# Skats no tēla acīm (pārslēdz ar darbību "view"); kamera seko modeļa acīm, tēls pats nav redzams.
var first_person := false
var eye_now := Vector3.ZERO
var eye_offset := Vector3.INF
# Lēciens: parasts ~0,75 m; ja priekšā ir šķērslis līdz VAULT_MAX augstumam, tēls lec tik augstu, lai tiktu tam pāri.
const GRAVITY := 20.0
const JUMP_RISE := 0.75
const VAULT_MAX := 1.35
var airborne := false
const VAULT_SPEED := 3.2 # m/s uz priekšu, lecot pāri aploka žogam
var vault := Vector3.ZERO
# Elpa tēmējot: ierocis viegli šūpojas; ar skriešanas taustiņu elpu var aizturēt uz HOLD_TIME sekundēm.
const SWAY := 0.0035
const HOLD_TIME := 4.0
const RECOVER_TIME := 3.0
var breath := 1.0
var winded := 0.0
var exertion := 0.0
var holding_breath := false
var sway := Vector2.ZERO
var sway_clock := 0.0
# 0.99.23: ierocis skatā augstāk un tuvāk (bija 0,15; −0,19; −0,40) — lai redzamas abas plaukstas uz tā, kā FPS paraugos.
const READY_RIFLE := Transform3D(Basis(Vector3.UP,0.07)*Basis(Vector3.RIGHT,0.05),Vector3(0.13,-0.155,-0.34))
const READY_PISTOL := Transform3D(Basis(Vector3.UP,0.05),Vector3(0.17,-0.20,-0.46))

# Spēle sākas ar skatu personāža acīm; kreisais Alt pārslēdz uz skatu no malas. Pārbaudēs paliek skats no malas.
func default_view() -> void:
	if not game.test_mode: set_first_person(true)

func _ready() -> void:
	call_deferred("default_view")
	floor_snap_length = 0.65
	collision_layer = 2
	collision_mask = 1|4
	collider = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.7
	collider.shape = capsule
	collider.position.y = 0.85
	add_child(collider)
	model = game.person(self, Color("69745b"))
	model.set_meta("controlled",true)
	pivot = Node3D.new()
	add_child(pivot)
	pivot.position = Vector3(0.65, 1.5, 0)
	arm = SpringArm3D.new()
	pivot.add_child(arm)
	arm.spring_length = 5.5
	arm.margin = 0.25
	arm.collision_mask = 1
	camera = Camera3D.new()
	arm.add_child(camera)
	camera.fov = 72
	camera.far = 230
	camera.current = true
	camera.near = 0.025
	sight_weapon = Node3D.new()
	sight_weapon.name = "SightWeapon"
	camera.add_child(sight_weapon)
	game.art.weapon_model(sight_weapon,false)
	sight_weapon.hide()
	apply_camera()

func apply_camera() -> void:
	pivot.rotation = Vector3(pitch+sway.y, yaw+sway.x, 0)
	model.rotation.y = yaw
	update_view()

# Acu viduspunkts spēlētāja telpā pēc modeļa skeleta pašreizējās pozas.
func eye_point() -> Vector3:
	var rig: Skeleton3D = model.get_meta("skeleton")
	var head := rig.find_bone("Head")
	if eye_offset==Vector3.INF:
		var centre := Vector3.ZERO
		var found := 0
		for title in ["Eyeball13_l","Eyeball13_r"]:
			var eye: MeshInstance3D = model.find_child(title,true,false)
			if eye!=null:
				centre += eye.transform*eye.mesh.get_aabb().get_center()
				found += 1
		eye_offset = rig.get_bone_global_rest(head).affine_inverse()*(centre/found) if found>0 else Vector3(0,0.1,0.09)
	return to_local(rig.global_transform*(rig.get_bone_global_pose(head)*eye_offset))

func set_first_person(value: bool) -> void:
	first_person = value
	eye_now = eye_point()
	pitch = clampf(pitch,-0.9,0.35 if not first_person else 1.1)
	apply_camera()

func update_view() -> void:
	var struggle: bool = game.combat!=null and (game.combat.grappling() or game.combat.knife_left>0)
	var ads: bool = game.combat!=null and game.combat.aiming and not struggle
	var eyes: bool = first_person and not struggle
	var inside: bool = ads or eyes
	var height := 0.6 if prone else 1.0 if crouching else 1.5
	if eyes:
		# Kamera seko acīm ar nelielu izlīdzināšanu, lai soļu animācija skatu neraustītu.
		eye_now = eye_now.lerp(eye_point(),0.35)
		pivot.position = eye_now
	else:
		pivot.position = Vector3(0,eye_height()+0.1,0) if ads else Vector3(0.9,height,0).rotated(Vector3.UP,yaw)
	arm.spring_length = 0.0 if inside else 3.0 if struggle else 4.0
	if struggle: pivot.rotation.x = -0.30
	model.visible = not inside and (arm.get_hit_length()>1.5 or arm.get_hit_length()==0)
	var armed: bool = game.combat!=null and game.combat.is_gun()
	# Ar optiku tēmējot redz tikai tēmēkļa attēlu (hud_effects.gd): ierocis paslēpts, skata leņķis sašaurināts palielinājuma reizes.
	var zoom: float = game.combat.scope() if ads else 0.0
	sight_weapon.visible = (ads or (eyes and armed)) and zoom==0.0 and not game.combat.shouldered()
	camera.fov = rad_to_deg(2.0*atan(tan(deg_to_rad(26.0))/zoom)) if zoom>0.0 else 52 if ads else get_node("/root/UserSettings").fov
	if game.effects!=null: game.effects.scoped = zoom>0.0
	if ads:
		var front: Vector3 = sight_weapon.get_meta("front_sight",Vector3(0,0.0925,-0.68))
		sight_weapon.basis = sight_weapon.get_meta("aim_basis",Basis.IDENTITY)
		var aligned: Vector3 = sight_weapon.basis*front
		# Laides gals paliek 0,13 m acs priekšā neatkarīgi no ieroča garuma (Kar98k: -0,50).
		var butt: Vector3 = sight_weapon.get_meta("butt",Vector3(0,0,0.372))
		sight_weapon.position = Vector3(-aligned.x,-aligned.y,-0.128-butt.z if not sight_weapon.get_meta("pistol",false) else -0.50)
		sight_weapon.position.z += game.combat.recoil*0.045
		sight_weapon.rotate_x(game.combat.recoil*0.02)
		game.art.pose_first_person_hands(sight_weapon,game.combat.recoil)
	elif eyes and armed:
		# Netēmējot ierocis ir nolaists skata labajā apakšējā malā.
		sight_weapon.transform = READY_PISTOL if game.combat.weapon==1 else READY_RIFLE
		# Pārlādējot ierocis skatā pagriežas pret strādājošo roku (reload_motion.gd); rokas — art.gd.
		var reload_t: float = 1.0-game.combat.reload_fraction() if game.combat.reload_left>0.0 else 0.0
		if reload_t>0.0: sight_weapon.transform = sight_weapon.transform*game.art.reload_view(sight_weapon,reload_t)
		game.art.pose_first_person_hands(sight_weapon,game.combat.recoil,reload_t)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("prone") and game.playing() and not game.combat.grappling(): set_prone(not prone)
	if event.is_action_pressed("crouch_toggle") and game.playing() and not game.combat.grappling():
		if prone: # no guļus — uzreiz pietupienā
			if set_prone(false): crouch_latched = true
		else: crouch_latched = not crouch_latched
	if event.is_action_pressed("view") and game.playing(): set_first_person(not first_person)
	if event.is_action_pressed("jump") and game.playing(): jump()
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and game.playing():
		# Caur optiku skats griežas lēnāk — tik reižu, cik liels palielinājums.
		var turn: float = get_node("/root/UserSettings").mouse_sensitivity/(game.combat.scope() if game.combat.aiming and game.combat.scope()>0.0 else 1.0)
		yaw -= event.relative.x * turn
		pitch = clampf(pitch - event.relative.y * turn, -0.9, 1.1 if first_person else 0.35)
		apply_camera()

func eye_height() -> float:
	return 0.32 if prone else 0.65 if crouching else 1.25

func can_stand() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.7
	query.shape = capsule
	query.transform = Transform3D(Basis.IDENTITY,global_position+Vector3.UP*0.91)
	query.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(query).is_empty()

# Šaušanas vieta ēkā (bēniņu atvere vai pagraba logs; site.gd, posts): spēlētājs tur nekustas, skatās un šauj
# tikai ārā pa atveri POST_ARC robežās; ēkas siena viņu daļēji sedz (combat.gd, hurt()).
const POST_ARC := deg_to_rad(65.0)
var ride_heading := 0.0
var post := {}
# Mašīna, pie kuras stūres spēlētājs sēž (vehicle.gd); null — kājām.
var vehicle: Node3D
func enter_vehicle(car: Node3D) -> void:
	vehicle = car
	car.driven = true
	prone = false
	velocity = Vector3.ZERO
	yaw = car.heading
	ride_heading = car.heading
	set_first_person(true)

func leave_vehicle() -> void:
	if vehicle==null: return
	vehicle.driven = false
	vehicle.speed = 0.0
	position = game.landscape.on_ground(vehicle.global_position+vehicle.global_basis*Vector3(-1.7,0,0.2),0.1)
	vehicle = null

func enter_post(spot: Dictionary) -> void:
	post = spot
	position = spot.at
	velocity = Vector3.ZERO
	yaw = float(spot.yaw)
	pitch = 0.0
	prone = spot.kind=="cellar"
	set_first_person(true)

func leave_post() -> void:
	if post.is_empty(): return
	position = post.entry
	prone = false
	post = {}

func set_prone(value: bool) -> bool:
	if not value and not can_stand(): return false
	prone = value
	crouch_latched = false
	set_crouch(false)
	return true

# Šķēršļa augšas augstums virs pēdām 0,75 m priekšā (0, ja nekā nav). Lopu aploka kārtis ir par tievu šim staram,
# tāpēc žogu atrod landscape.fence_ahead() (site.gd, paddock()).
func ledge_ahead() -> float:
	var top := global_position+Vector3(0,1.6,-0.75).rotated(Vector3.UP,yaw)
	var hit: Dictionary = game.combat.ray(top,top-Vector3.UP*1.45,1)
	return 0.0 if hit.is_empty() else float(hit.position.y)-global_position.y

func jump() -> bool:
	if airborne or not is_on_floor() or prone or game.combat.grappling() or game.combat.knife_left>0: return false
	if crouching and not can_stand(): return false
	var ahead := Vector3(0,0,-1).rotated(Vector3.UP,yaw)
	var fence: float = game.landscape.fence_ahead(position,ahead)
	var ledge := maxf(ledge_ahead(),fence)
	vault = ahead*VAULT_SPEED if fence>0.0 else Vector3.ZERO # pāri žogam metas ar ieskrējienu, lai nepaliktu uz kārts
	var rise := ledge+0.18 if ledge>0.3 and ledge<=VAULT_MAX else JUMP_RISE
	velocity.y = sqrt(2.0*GRAVITY*rise)
	airborne = true
	game.sound.play_at("step",position,-8)
	return true

# Gaisā tēls ir sarāvies; nolaižoties atskan solis. Lecot cauri veselam logam, stikls izbirst.
func update_jump() -> void:
	if not airborne: return
	for window in game.farm15.windows:
		if not window.broken and window.global_position.distance_to(global_position+Vector3.UP*0.6)<0.9: window.shatter()
	if is_on_floor() and velocity.y<=0.01:
		airborne = false
		vault = Vector3.ZERO
		game.sound.play_at("step",position,-2)
		game.tracks.stamp(position,yaw)

# Ieroča šūpošanās tēmējot. Skrējiens elpu paātrina; aizturēta elpa šūpošanos gandrīz aptur, pēc tam jāatgūstas.
func update_breath(delta: float) -> void:
	var aiming: bool = game.combat.aiming
	exertion = clampf(exertion+(delta/6.0 if running else -delta/8.0),0,1)
	winded = maxf(0.0,winded-delta)
	holding_breath = aiming and Input.is_action_pressed("run") and breath>0.0 and winded<=0.0
	if holding_breath:
		breath = maxf(0.0,breath-delta/HOLD_TIME)
		if breath<=0.0: winded = RECOVER_TIME
	else:
		breath = minf(1.0,breath+delta/RECOVER_TIME)
	sway_clock += delta
	var amount := SWAY*(0.15 if holding_breath else 1.0)*(1.0+1.5*exertion)*(1.8 if winded>0.0 else 1.0)*(0.35 if prone else 0.6 if crouching else 1.0)
	if game.combat.aim_spread()>0.0: amount *= 6.0 # ložmetējs rokās: stobrs staigā
	sway = Vector2(sin(sway_clock*0.9)+0.5*sin(sway_clock*2.3),sin(sway_clock*1.3+1.0)+0.4*sin(sway_clock*2.9))*amount if aiming else Vector2.ZERO

func set_crouch(value: bool) -> void:
	if prone:
		crouching = false
		(collider.shape as CapsuleShape3D).radius = 0.25
		(collider.shape as CapsuleShape3D).height = 1.65
		collider.basis = Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,PI/2)
		collider.position = Vector3(0,0.28,-0.5).rotated(Vector3.UP,yaw)
		pivot.position.y = 0.6
	else:
		crouching = value or (crouching and not can_stand())
		collider.basis = Basis.IDENTITY
		(collider.shape as CapsuleShape3D).radius = 0.32
		(collider.shape as CapsuleShape3D).height = 1.0 if crouching or airborne else 1.7
		collider.position = Vector3(0,0.5 if crouching or airborne else 0.85,0)
		pivot.position.y = 1.0 if crouching else 1.5

# Pakāpieni (pagastmājas akmens pakāpiens 11 cm, slieksnis, kāpņu malas): kapsula pret malu apstājas, tāpēc, ja priekšā ir
# siena, bet STEP_HEIGHT augstāk ceļš brīvs, tēlu paceļ un pabīda uz priekšu (lietotājs: „kāpēc spēlētājs nevar ienākt ēkā”).
# 0,35 m — augstāk par parastu pakāpienu (~0,15–0,20 m), zemāk par sētu un logu palodzi (spēles iecere).
const STEP_HEIGHT := 0.35
const STEP_AHEAD := 0.12
func step_up(movement: Vector3) -> void:
	if airborne or not is_on_wall() or movement.length()<0.1: return
	var rise := Vector3.UP*STEP_HEIGHT
	var ahead := Vector3(movement.x,0,movement.z).normalized()*STEP_AHEAD
	if test_move(global_transform,rise): return
	var lifted := global_transform.translated(rise)
	if test_move(lifted,ahead): return
	# Nolaiž atpakaļ līdz pakāpiena virsmai (lai tēls nelido).
	var landed := lifted.translated(ahead)
	var drop := PhysicsTestMotionResult3D.new()
	var params := PhysicsTestMotionParameters3D.new()
	params.from = landed
	params.motion = -rise
	if PhysicsServer3D.body_test_motion(get_rid(),params,drop): landed = landed.translated(drop.get_travel())
	else: return # zem kājām nekā nav — tā nav pakāpiens
	if landed.origin.y-global_position.y<0.02: return
	global_position = landed.origin

func _physics_process(delta: float) -> void:
	if not game.active():
		return
	# Vērošanas laikā kritušais tēls guļ, kur nokritis.
	if game.spectating():
		model.set_meta("gait_speed",0.0)
		game.art.animate(model,step,0,false,false,0,0,true,delta)
		return
	var struggle: bool = game.combat.grappling()
	if struggle: yaw = game.dog.latch_yaw
	yaw += (0.0 if struggle else 1.0)*Input.get_axis("turn_right", "turn_left") * deg_to_rad(110.0) * delta
	update_breath(delta)
	apply_camera()
	set_crouch(crouch_latched or Input.is_action_pressed("crouch"))
	update_view()
	if vehicle!=null: # sēž pie stūres: brauc mašīna (vehicle.gd), spēlētājs tikai skatās apkārt
		var turned: float = vehicle.heading-ride_heading
		ride_heading = vehicle.heading
		yaw += turned
		position = vehicle.seat_point(0)
		velocity = Vector3.ZERO
		# Sēž: kājas saliektas, rokas uz stūres (art.gd, sit()).
		model.rotation.y = vehicle.heading
		model.set_meta("prone",false)
		model.set_meta("gait_speed",0.0)
		game.art.animate(model,step,0,false,false,0,0,false,delta)
		game.art.sit(model,vehicle.wheel_point())
		return
	if not post.is_empty():
		position = post.at
		velocity = Vector3.ZERO
		yaw = float(post.yaw)+clampf(wrapf(yaw-float(post.yaw),-PI,PI),-POST_ARC,POST_ARC)
		prone = post.kind=="cellar"
		return
	var direction := Input.get_vector("left", "right", "forward", "back")
	var movement := Vector3(direction.x, 0, direction.y).rotated(Vector3.UP, yaw)
	if struggle: movement = Vector3.ZERO
	running = Input.is_action_pressed("run") and not crouching and not prone and movement.length() > 0.1 and not game.combat.aiming
	# Ātrumi m/s: iešana ap 5 km/h, skriešana ap 10 km/h (ar ieroci un ekipējumu, pa lauku un mežu).
	var speed := 0.45 if prone else 0.9 if crouching else (2.8 if running else 1.4)
	# Ūdenī brien lēnāk: līdz jostasvietai — uz pusi.
	if game.landscape.has_method("water_depth"): speed *= 1.0-0.5*clampf(game.landscape.water_depth(position.x,position.z)/0.8,0.0,1.0)
	# Kritalām (guļošiem stumbriem, stumbeņiem) kāpj pāri lēnāk; lēcienā tās nekavē.
	if not airborne: speed *= game.landscape.deadwood_slow(position)
	# Mugursomas svars palēnina.
	if game.kit!=null: speed *= game.kit.speed_factor()
	velocity.x = movement.x * speed
	velocity.z = movement.z * speed
	if airborne and vault!=Vector3.ZERO:
		velocity.x = vault.x
		velocity.z = vault.z
	velocity.y -= GRAVITY * delta
	move_and_slide()
	step_up(movement)
	update_jump()
	position.x = clampf(position.x, game.WORLD_MIN.x + 1, game.WORLD_MAX.x - 1)
	position.z = clampf(position.z, game.WORLD_MIN.z + 1, game.WORLD_MAX.z - 1)
	# Soļa fāze un animācija seko faktiskajam ātrumam (pret sienu atspiedies tēls nesoļo).
	var pace := Vector2(velocity.x,velocity.z).length() if movement.length() > 0.1 else 0.0
	if movement.length() > 0.1:
		step += delta * pace * TAU / game.art.Gait.cycle(pace,crouching,prone)
		foot_timer -= delta
		if foot_timer <= 0 and is_on_floor():
			foot_timer = 0.32 if running else (0.65 if crouching else 0.46)
			game.sound.play_at("step", position, -22 if prone else -15 if crouching else -5)
			game.tracks.stamp(position,yaw)
	model.set_meta("knife_mode",(struggle and game.combat.knife_drawn) or game.combat.knife_left>0)
	model.set_meta("grapple",struggle)
	model.set_meta("knife_variant",game.combat.knife_variant)
	model.set_meta("knife_progress",1.0-game.combat.knife_left/game.combat.KNIFE_DURATION if game.combat.knife_left>0 else 0.0)
	model.set_meta("prone",prone)
	model.set_meta("airborne",airborne)
	model.set_meta("move_local",Vector3(direction.x,0,direction.y))
	model.set_meta("gait_speed",pace)
	game.art.animate(model, step, movement.length() * (1.5 if running else 1), crouching, game.combat.aiming, game.combat.recoil, game.combat.reload_fraction(), false, delta)
	if game.combat.shouldered(): model.get_node("Torso/Weapon").transform = preload("res://scripts/ally.gd").SHOULDER # ložmetējs gājienā uz pleca

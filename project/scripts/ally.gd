extends CharacterBody3D
# Savējais kaujinieks, ko vada misijas scenārijs: iet uz norādīto punktu, tur pozīciju un, kad atļauts, šauj uz redzamiem pretiniekiem.
const Gait := preload("res://scripts/gait.gd")
const Woman := preload("res://scripts/woman.gd")
const Ballistics := preload("res://scripts/ballistics.gd")
# Ieroči pēc sastāva (roster) kodiem. kind — modelis rokās; range — tālākais attālums, kurā šauj.
# MG 34 un MP 40 modeļi ir vienkāršotas ģeometriskas formas (tests/bake_weapons.gd).
const WEAPONS := {
	# range — iedarbīgais šaušanas tālums metros pēc avotiem (0.99.7; līdz tam tālumi bija 45–160 m un izdomāti):
	#  • Mosina šautene 500 m ar atklāto tēmēkli — https://en.wikipedia.org/wiki/Mosin%E2%80%93Nagant
	#  • PPŠ-41 150–200 m — https://en.wikipedia.org/wiki/PPSh-41
	#  • MP 40: tēmēklis 100 un 200 m, iedarbīgi 200 jardi — https://lonesentry.com/manuals/german-infantry-weapons/mp40-machine-pistol.html
	#  • StG 44: 300 m kārtām (600 m pa vienam) — https://en.wikipedia.org/wiki/StG_44
	#  • MG 34 no divkājas 600–800 jardi (550–730 m) — https://lonesentry.com/manuals/tme30/ch7sec2sub6.html
	#  • Mauser 98k ar optiku 800 m (bez optikas 500 m) — https://en.wikipedia.org/wiki/Karabiner_98k
	#  • pistole P 38: tēmēklis 50 m — https://en.wikipedia.org/wiki/Walther_P38
	# Trāpījuma iespēja — ballistics.gd (mērīta šautenes līkne): skill — prasme un kārtas izkliede, stretch — ar cik reizina
	# attālumu (mašīnpistolei 200 m atbilst šautenes 400 m; optika un divkāja līkni izstiepj). Abi ir autora izvēle.
	# Uz šāvienu kaujā: šautene 100 m — 0,37, 200 m — 0,14, 500 m — 0,05; snaiperis 300 m — 0,19; mašīnpistole 50 m — 0,18,
	# 200 m — 0,04; MG 34 100 m — 0,08, 700 m — 0,01 (bet šauj kārtām).
	# Tālumā šauj tikai uz to, ko redz (sight.gd), tāpēc krūmos un mežā attālumu joprojām nosaka redzamība.
	"Mos":{"kind":"mosin","damage":100,"interval":2.6,"range":500.0,"skill":1.0,"stretch":1.0,"sound":"rifle"},
	"PPS":{"kind":"ppsh","damage":34,"interval":0.35,"range":200.0,"skill":0.5,"stretch":2.0,"sound":"ppsh"},
	"MP":{"kind":"mp40","damage":30,"interval":0.40,"range":200.0,"skill":0.5,"stretch":2.0,"sound":"ppsh"},
	"StG":{"kind":"stg44","damage":55,"interval":0.30,"range":300.0,"skill":0.6,"stretch":1.67,"sound":"stg44"},
	"MG34":{"kind":"mg34","damage":60,"interval":0.30,"range":700.0,"skill":0.22,"stretch":0.71,"sound":"rifle"},
	"Sn":{"kind":"kar98s","damage":100,"interval":4.0,"range":800.0,"skill":1.45,"stretch":0.625,"sound":"rifle"},
	# 0.99.23 (Kabile): Mauser 98k bez optikas — 500 m (https://en.wikipedia.org/wiki/Karabiner_98k), tāpat kā Mosina šautene.
	"K98":{"kind":"kar98","damage":100,"interval":2.6,"range":500.0,"skill":1.0,"stretch":1.0,"sound":"rifle"}}
var game: Node3D
var scenario: Node
var nickname := ""
var code := "Mos"
var group := ""
var selectable := false
var commander := false
var health := 100
var dead := false
var ammo := 60
var shots := 0
var model: Node3D
var goal := Vector3.INF
var pace := 3.0
var crouched := false      # šobrīd tup
var crouch_goal := false   # rīkojums: galapunktā notupties (ceļā iet stāvus)
const CROUCH_NEAR := 6.0   # tik tuvu galapunktam notupstas
var route: Array[Vector3] = []
var route_goal := Vector3.INF
const ROUTE_OFF := 6.0 # tik tālu no ceļa nākamā punkta — ceļš jāpārskata
var phase := 0.0
var facing := Vector3.FORWARD
var fire_timer := 1.0
var aiming := false
var stuck := 0.0
# Ložmetējnieks: ar MG 34 šauj tikai guļus no divkājas; tuvu pretinieku, kamēr nav apgūlies, atvaira ar pistoli.
const MG_SETUP := 1.2 # sekundes, līdz ložmetējs nolikts uz divkājas
const PISTOL := {"damage":45,"interval":0.8,"range":50.0,"skill":0.6,"stretch":10.0,"sound":"pistol"}
var down := 0.0 # cik ilgi ložmetējnieks jau guļ
const SHOULDER_AFTER := 3.0 # pēc tik sekunžu iešanas ložmetēju uzliek uz pleca
const SHOULDER := Transform3D(Basis(Vector3.RIGHT,1.9),Vector3(0.2,0.36,0.0)) # ložmetēja vieta uz labā pleca, stobrs uz augšu atpakaļ (pret Torso)
var carried := 0.0
# Šaušanas vieta ēkā (site.gd, posts): biedrs aiziet līdz ieejai, uzkāpj un šauj pa atveri; siena viņu daļēji sedz.
var post := {}
var posted := false
const CELLAR_BACK := 1.4
func take_post(spot: Dictionary) -> void:
	go(spot.entry,2.8)
	post = spot
var civilian := false # neapbruņots ciema iedzīvotājs
var last_shot := -99.0 # scenārija pulkstenis pēdējā šāviena brīdī: šāviens atklāj šāvēju (scenario.gd, shot_fired(), aware())
var riding := false    # sēž mašīnā (scenario.gd, seize_jeep()): vietu un virzienu dod scenārijs, pats neko nedara
var ride_seat := 0     # vehicle.SEATS numurs; 0 — pie stūres
var ride_wheel := Vector3.INF
var hiding := false   # lauku strādnieks ieraudzījis bruņotus vīrus un steidzas mājās (scenario.gd, tend_workers())
var woman := -1 # ciema sieviete: izskata numurs (woman.gd, LOOKS); -1 — vīrieša modelis
var clock := 0.0
var home := Vector3.ZERO
var relocate := 0.0 # snaiperis pēc šāviena maina vietu un pa to laiku nešauj
# Izkārtojums gājienā: neiet cits citam pakausī. Mežā — kolonna ar SPACING atstatumu; klajumā — SPACING pa diagonāli
# aiz priekšējā, vairāk par diviem — ķīlis (pāra un nepāra vietas uz pretējām pusēm). Vietu dod scenario.formation().
const SPACING := 5.0
const FORM_REACH := 30.0 # tālāk par šo no savas vietas kaujinieks iet pa parasto ceļu, līdz panāk
var form := {}
var form_clock := 0.0

# Vieta izkārtojumā attiecībā pret priekšējo (lead): mežā tieši aiz, klajumā pa diagonāli.
func form_spot(lead: Node3D, slot: int) -> Vector3:
	var back: Vector3 = -lead.facing
	var side := Vector3(-lead.facing.z,0,lead.facing.x)
	if not game.landscape.open_at(lead.position): return lead.position+back*SPACING*slot
	var row := (slot+1)/2
	return lead.position+(back+side*(1.0 if slot%2==1 else -1.0)).normalized()*SPACING*row

func _ready() -> void:
	add_to_group("burnable") # uguns (throwables.gd, scorch()) apdedzina arī savējos un ciema ļaudis
	collision_layer = 8
	collision_mask = 1
	floor_snap_length = 0.65
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	add_child(shape)
	if woman>=0: # sievietes modelis ar savu skeletu un pozām (woman.gd)
		model = Woman.build(self,woman)
		collision_layer = 8
		return
	model = game.person(self,Color("69745b"))
	var gun: Node3D = model.get_node("Torso/Weapon")
	if civilian:
		gun.hide()
		model.set_meta("equipment",3)
		collision_layer = 8 # ciema iedzīvotājam var trāpīt (par to soda punkti)
		return
	gun.set_meta("weapon_kind",WEAPONS[code].kind)
	game.art.weapon_model(gun,false)
	model.set_meta("equipment",0)

func spec() -> Dictionary:
	return WEAPONS[code]

# Rīkojums: iet uz punktu ar norādīto ātrumu (m/s).
# Vieta, ko slēpnī jānosedz (scenario.gd order_cover()): nonācis savā vietā, kaujinieks vienreiz pagriežas pret to —
# ložmetējnieks apguļas ar stobru pret ceļu, nevis tā, kā atnācis. Pēc tam virzienu drīkst mainīt redzētais un dzirdētais.
var watch := Vector3.INF
var watching := false
var feeding := false # ložmetēja pārinieks (scenario_kabile.gd feed_gun()): padod lentu, pats nešauj
var direct := false # ēkā (scenario_kabile.gd): iet pa dotajiem punktiem (route), nevis pa apvidus režģi, kas sienas nezina
# 0.99.36: uz pozīciju zogas — ceļš pa vietām, ko no sargājamās ēkas neredz (landscape.gd sneak_path()), un tuvu ēkai redzamās
# vietās iet noliecies. Ieslēdz scenārijs pēc go(); katrs jauns go() to izslēdz.
var sneak := false
var route_sneak := -1 # ar kuru redzamības kartes versiju ceļš plānots (gatava karte → pārplāno)
func go(to: Vector3, speed: float = 2.2, crouch: bool = false) -> void:
	direct = false
	sneak = false
	watch = Vector3.INF; watching = false
	if posted: position = post.entry # nokāpj no šaušanas vietas
	posted = false
	post = {}
	goal = to
	pace = speed
	crouch_goal = crouch
	crouched = crouch and arrived(CROUCH_NEAR)

func arrived(radius: float = 2.5) -> bool:
	return goal==Vector3.INF or Vector2(position.x-goal.x,position.z-goal.z).length()<radius

func eye() -> Vector3:
	return global_position+Vector3.UP*(1.0 if crouched else 1.55)

# Ieraksta atskaņošana (replay.gd, apply_site()): noliek tēlu ierakstītajā stāvoklī un pozā; pats tēls tikmēr nedarbojas.
func replay_pose(at: Vector3, look: Vector3, life: int, flags: int, step: float, speed: float, wheel: Vector3) -> void:
	position = at
	if look.length()>0.01: facing = look.normalized()
	health = life
	dead = flags&1!=0
	visible = flags&2==0
	crouched = flags&4!=0
	aiming = flags&8!=0
	riding = flags&16!=0
	phase = step
	model.rotation.y = atan2(-facing.x,-facing.z)
	if woman>=0:
		Woman.animate(model,phase,speed,false,dead,clock)
		return
	model.set_meta("prone",flags&64!=0 and not riding)
	model.set_meta("gait_speed",0.0 if riding or dead else speed)
	game.art.animate(model,phase,0.0 if riding or dead else minf(1.0,speed),crouched and not riding,aiming and not riding,0,0,dead,0.1)
	if riding and not dead: game.art.sit(model,wheel)
	else: model.get_node("Torso/Weapon").show()

func sees(point: Vector3) -> bool:
	return game.combat.ray(eye(),point,1).is_empty()

# Trāpījusi spēlētāja lode: ciema iedzīvotājam — soda punkti, savējam — misija izgāzta (scenario.gd).
func shot_by_player(amount: int) -> void:
	if dead or not visible: return
	take_damage(amount)
	if civilian: scenario.civilian_shot(self)
	else: scenario.friendly_fire(self)

func take_damage(amount: int) -> void:
	if posted: amount = int(ceil(amount*game.combat.POST_COVER))
	if dead: return
	health = maxi(0,health-amount)
	game.sound.play_at("hit",position)
	if health>0 and model!=null: model.set_meta("hit_flinch",1.0) # 0.99.34: satrūkstas (art.gd animate())
	if health<=0:
		dead = true
		collision_layer = 0
		velocity = Vector3.ZERO
		if not civilian: scenario.ally_fell(self)

# 0.99.30: mērķa meklēšana (scenario.target_for — redzamība pret visiem pretiniekiem) katram biedram katrā fizikas solī bija
# lielākā daļa no biedru ~8 ms kadrā. Tagad — ik TARGET_EVERY s (≈5 reizes sekundē; spēles iecere, cilvēka reakcija ~0,2 s);
# starplaikā tas pats mērķis, ja vien tas nav kritis vai pazudis.
const TARGET_EVERY := 0.2
var target_clock := 0.0
var target_cache: Node3D = null
func seek_target(delta: float) -> Node3D:
	target_clock -= delta
	if target_cache!=null and (not is_instance_valid(target_cache) or target_cache.get("dead")==true or not target_cache.visible): target_cache = null; target_clock = 0.0
	if target_clock<=0.0 or game.test_mode:
		target_clock = TARGET_EVERY*(0.8+0.4*fposmod(float(get_instance_id())*0.618034,1.0)) # nobīde pēc tēla, ne scenario.rng (tas ir kopīgs — trāpījumi u. c.)
		target_cache = scenario.target_for(self)
	return target_cache

var think_wait := 0.0 # 0.99.33: laiks, kas uzkrājies izlaistajos domāšanas soļos (art.gd think_skip())
func _physics_process(delta: float) -> void:
	if game!=null and game.art.think_skip(self):
		think_wait += delta
		if not (dead or riding or posted): game.art.think_glide(self,delta)
		return
	var step := delta+think_wait
	think_wait = 0.0
	think(step)

func think(delta: float) -> void:
	if game==null or not game.active(): return
	game.art.pose_due(model,delta)
	if dead:
		if woman>=0:
			Woman.animate(model,phase,0.0,false,true,clock)
			return
		model.set_meta("gait_speed",0.0)
		model.rotation.y = atan2(-facing.x,-facing.z)
		game.art.animate(model,phase,0,false,false,0,0,true,delta)
		return
	if riding:
		velocity = Vector3.ZERO
		aiming = false
		model.rotation.y = atan2(-facing.x,-facing.z)
		model.set_meta("prone",false)
		model.set_meta("gait_speed",0.0)
		game.art.animate(model,phase,0,false,false,0,0,false,delta)
		game.art.sit(model,ride_wheel)
		return
	relocate = maxf(0.0,relocate-delta)
	if watch!=Vector3.INF and not watching and goal!=Vector3.INF and arrived(1.2):
		watching = true
		var toward_watch: Vector3 = watch-position; toward_watch.y = 0
		if toward_watch.length_squared()>0.01: facing = toward_watch.normalized()
	if not post.is_empty() and not posted and arrived(1.4): posted = true
	if posted:
		var out := Vector3(-sin(float(post.yaw)),0,-cos(float(post.yaw)))
		position = post.at-out*(0.15 if post.kind=="attic" else 0.9) # bēniņos — iekšpusē pie loga; pagrabā — aiz pamata malas
		velocity = Vector3.ZERO
		var foe: Node3D = seek_target(delta)
		aiming = foe!=null
		facing = out
		if aiming:
			var aim: Vector3 = foe.position-position; aim.y = 0
			if aim.length_squared()>0.01: facing = aim.normalized()
			down = MG_SETUP+1.0 # atverē ložmetējs ir atbalstīts
			shoot(foe,delta)
		model.rotation.y = atan2(-facing.x,-facing.z)
		model.set_meta("prone",post.kind=="cellar")
		model.set_meta("gait_speed",0.0)
		game.art.animate(model,phase,0,post.kind!="cellar",aiming,0,0,false,delta)
		# Pagrabā guļus tēlu (ap 1,6 m garš, art.gd to pabīda uz priekšu) atvelk CELLAR_BACK m dziļāk, lai pa lodziņu nelīstu ārā pleci.
		# Pārvieto tikai attēlu: šaušanas un redzes vieta paliek pie lodziņa.
		if post.kind=="cellar": model.position -= out*CELLAR_BACK*float(model.get_meta("prone_weight",0.0))
		return
	var target: Node3D = null if civilian or relocate>0.0 else seek_target(delta)
	aiming = target!=null
	var gunner := code=="MG34" and not civilian
	if gunner:
		var still: bool = aiming or (goal!=Vector3.INF and arrived(1.2)) # bez rīkojuma (sākumā) stāv ar ložmetēju rokās, nevis guļ zālē
		model.set_meta("prone",still)
		down = down+delta if still else 0.0
	crouched = crouch_goal and arrived(CROUCH_NEAR) # uz pozīciju iet stāvus, notupstas tikai pie tās
	if sneak and not arrived(1.2) and game.landscape.sneak_crouch(position): crouched = true # zogas pa klaju tuvu ēkai
	var speed := 0.0
	var cover_at: Vector3 = scenario.suppress_point(self) if gunner and target==null and down>=MG_SETUP and scenario.has_method("suppress_point") else Vector3.INF
	if cover_at!=Vector3.INF: # segugune uz vietu, kur ir pretinieks, lai arī tas nav redzams
		var toward_cover: Vector3 = cover_at-position; toward_cover.y = 0
		if toward_cover.length_squared()>0.01: facing = toward_cover.normalized()
		suppress(cover_at,delta)
		velocity.x = 0; velocity.z = 0
	elif aiming:
		var toward: Vector3 = target.position-position; toward.y = 0
		if toward.length_squared()>0.01: facing = toward.normalized()
		shoot(target,delta)
		velocity.x = 0; velocity.z = 0
	elif not arrived(1.2):
		if not direct and (route_goal!=goal or route.is_empty() or (sneak and route_sneak!=game.landscape.sneak_version)):
			route = game.landscape.sneak_path(position,goal) if sneak else game.landscape.path(position,goal)
			route_goal = goal
			route_sneak = game.landscape.sneak_version
		while not route.is_empty() and Vector2(position.x-route[0].x,position.z-route[0].z).length()<1.6: route.remove_at(0)
		# Kas gājis ierindā aiz priekšējā (nevis pa savu ceļu), tam ceļa sākums ir palicis aiz muguras: nomet visu līdz tuvākajam
		# ceļa punktam, citādi viņš ietu atpakaļ uz ceļa sākumu (tā ložmetējnieks slēpnī nonāca vairākas minūtes par vēlu).
		if route.size()>1 and Vector2(position.x-route[0].x,position.z-route[0].z).length()>ROUTE_OFF:
			var nearest := 0
			for index in range(route.size()):
				if Vector2(position.x-route[index].x,position.z-route[index].z).length_squared()<Vector2(position.x-route[nearest].x,position.z-route[nearest].z).length_squared(): nearest = index
			route = route.slice(nearest)
		var next: Vector3 = route[0] if not route.is_empty() else goal
		var step: Vector3 = next-position; step.y = 0
		if step.length_squared()>0.01:
			facing = step.normalized()
			speed = pace*(0.55 if crouched else 1.0)
			# Izkārtojums: sekotājs tur savu vietu attiecībā pret priekšējo.
			form_clock -= delta
			if form_clock<=0.0:
				form_clock = 0.4
				form = scenario.formation(self) if not civilian and not direct and scenario.has_method("formation") else {} # ēkā un ap to — katrs pa savu ceļu
			var lead: Node3D = form.get("lead")
			if lead!=null and is_instance_valid(lead) and not lead.dead and not lead.aiming:
				var spot := form_spot(lead,int(form.slot))
				var gap := Vector3(spot.x-position.x,0,spot.z-position.z)
				if gap.length()<FORM_REACH:
					if gap.length()>1.5:
						facing = gap.normalized()
						speed *= 1.3 if gap.length()>3.0 else 1.15 # atpalicis panāk
						if gap.dot(lead.facing)<-1.0: speed *= 0.35 # aizsteidzies priekšā — piebremzē, nevis griežas atpakaļ
						if gap.dot(lead.facing)<-1.0: facing = lead.facing
					else:
						facing = lead.facing
						speed = Vector2(lead.velocity.x,lead.velocity.z).length()
			if game.landscape.has_method("water_depth"): speed *= 1.0-0.5*clampf(game.landscape.water_depth(position.x,position.z)/0.8,0.0,1.0) # ūdenī brien lēnāk
			speed *= game.landscape.deadwood_slow(position) # kritalām kāpj pāri lēnāk
		velocity.x = facing.x*speed; velocity.z = facing.z*speed
	else:
		velocity.x = 0; velocity.z = 0
	velocity.y -= 20.0*delta
	var from := position
	move_and_slide()
	# Drošības tīkls: ja sāņus solis stāvā nogāzē (gravā) iestumj zem zemes virsmas, kaujinieks krīt bezgalīgi — uzceļ atpakaļ.
	var floor_y: float = game.landscape.height_at(position.x,position.z)
	if position.y<floor_y-0.6:
		position.y = floor_y+0.05
		velocity.y = 0.0
	# Ja kaujinieks iet, bet netiek uz priekšu (koks, stūris), viņš pakāpjas sāņus un meklē ceļu no jauna.
	stuck = stuck+delta if speed>0.5 and Vector2(position.x-from.x,position.z-from.z).length()<speed*delta*0.3 else 0.0
	if stuck>0.8:
		stuck = 0.0
		position += Vector3(-facing.z,0,facing.x)*(0.25 if direct else 0.7)*(1.0 if scenario.rng.randf()<0.5 else -1.0)
		if not direct: route.clear()
	var moved := Vector2(velocity.x,velocity.z).length()
	phase += delta*moved*TAU/Gait.cycle(moved,crouched)
	# 0.99.34: pagriežas plūstoši (tēmējot ātrāk), nevis uzreiz; guļus slīpumu neskaita līdzi (art.gd facing_yaw()).
	model.rotation.y = lerp_angle(game.art.facing_yaw(model),atan2(-facing.x,-facing.z),minf(1.0,delta*(10.0 if aiming else 6.5)))
	if woman>=0:
		clock += delta
		var flag: Node3D = get_meta("flag") if has_meta("flag") else null # get_meta() ar noklusējumu null katrā kadrā raksta kļūdu žurnālā
		Woman.animate(model,phase,moved,flag!=null and flag.visible,false,clock)
		if civilian and (scenario.alarm or hiding) and goal!=Vector3.INF and arrived(2.0): hide()
		return
	model.set_meta("gait_speed",moved)
	model.set_meta("move_local",Vector3.FORWARD)
	game.art.animate(model,phase,1.5 if moved>2.0 else minf(1,moved),crouched,aiming,0,0,false,delta)
	if gunner: # garākā gājienā ložmetējs ir uz pleca; apstājoties vai tēmējot — atkal rokās
		carried = carried+delta if moved>0.5 and not aiming else 0.0
		if carried>SHOULDER_AFTER: model.get_node("Torso/Weapon").transform = SHOULDER
	# Mājās nonācis iedzīvotājs paslēpjas.
	if civilian and (scenario.alarm or hiding) and goal!=Vector3.INF and arrived(2.0): hide()

# Ložmetējs šauj kārtām gandrīz bez pārtraukuma — tā uzdevums ir segugune: MG_BURST šāvieni ik pa MG_GAP sekundēm.
const MG_BURST := Vector2i(8,14)
const MG_GAP := Vector2(0.4,0.8)
const MG_RATE := 0.1
const MG_KEEP := 80      # tik patronu paliek tēmētai ugunij; segugunij tās netērē
const MG_PIN := 6.0      # tik tuvu trāpījuma vietai pretinieks piespiežas pie zemes un pats šauj retāk
var burst := 0
func burst_wait() -> float:
	burst -= 1
	if burst>0: return MG_RATE
	burst = scenario.rng.randi_range(MG_BURST.x,MG_BURST.y)
	return scenario.rng.randf_range(MG_GAP.x,MG_GAP.y)

# Segugune: ja mērķis nav redzams, ložmetējnieks šauj uz vietu, kur ir pretinieks (scenario.gd, suppress_point()).
func suppress(at: Vector3, delta: float) -> void:
	fire_timer -= delta
	if fire_timer>0.0 or ammo<=MG_KEEP: return
	fire_timer = burst_wait()
	ammo -= 1
	shots += 1
	var gun: Node3D = model.get_node("Torso/Weapon")
	var muzzle: Vector3 = gun.to_global(gun.get_meta("muzzle",Vector3(0,0,-0.7)))
	var aim: Vector3 = at+Vector3(scenario.rng.randf_range(-2.5,2.5),scenario.rng.randf_range(0.2,1.6),scenario.rng.randf_range(-2.5,2.5))
	var hit: Dictionary = game.combat.ray(muzzle,aim,1)
	var landed: Vector3 = hit.position if not hit.is_empty() else aim
	for guard in game.guards:
		if not guard.dead and guard.visible and guard.position.distance_to(landed)<MG_PIN:
			guard.fire_timer = maxf(guard.fire_timer,1.2)
			guard.kneel_left = maxf(guard.kneel_left,2.0)
	game.sound.play_at("rifle",muzzle,-4)
	game.combat.trace(muzzle,landed)
	scenario.shot_fired(self)

func shoot(target: Node3D, delta: float) -> void:
	fire_timer -= delta
	if fire_timer>0.0 or ammo<=0: return
	var data := spec()
	if code=="MG34" and down<MG_SETUP:
		if position.distance_to(target.position)>float(PISTOL.range): return # vēl apguļas; tālāk par pistoles attālumu nešauj
		data = PISTOL
	fire_timer = float(data.interval)*scenario.rng.randf_range(0.8,1.3)
	if code=="MG34" and data!=PISTOL: fire_timer = burst_wait()
	if data!=PISTOL: ammo -= 1 # pistoles šāvieni ložmetēja lenti netērē
	shots += 1
	var gun: Node3D = model.get_node("Torso/Weapon")
	var muzzle: Vector3 = gun.to_global(gun.get_meta("muzzle",Vector3(0,0,-0.7)))
	var chest: Vector3 = target.position+Vector3.UP*1.2
	var distance := position.distance_to(target.position)
	var chance: float = Ballistics.chance(data,distance)
	var hit: bool = scenario.rng.randf()<chance
	if hit: target.take_damage(int(data.damage),global_position)
	else: chest += Vector3(scenario.rng.randf_range(-1.2,1.2),scenario.rng.randf_range(-0.6,0.8),scenario.rng.randf_range(-1.2,1.2))
	game.sound.play_at(data.sound,muzzle,-4)
	game.combat.trace(muzzle,chest)
	scenario.shot_fired(self)
	# Novērotājs ar snaiperšauteni pēc katra šāviena pāriet 10–14 m sāņus (pavēlē: „pēc katra šāviena maina vietu”).
	if code=="Sn":
		relocate = 6.0
		go(scenario.free_spot(position+Vector3(-facing.z,0,facing.x)*scenario.rng.randf_range(10.0,14.0)*(1.0 if shots%2==0 else -1.0)),1.6,true)

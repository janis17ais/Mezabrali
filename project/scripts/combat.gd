extends Node
var game: Node3D
var weapon := 0 # Internal: 0 rifle, 1 pistol, 2 knife, 3 empty hands, 4 trophy long gun, 5 grenade, 6 petrol bottle.
# Šaujamieroču dati pēc tipa. Trofeju ierocis (4) ir kritušajam paņemts garais ierocis; tā tips ir trophy_kind.
const GUNS := {
	"kar98":{"title":"Šautene","capacity":5,"damage":100,"cooldown":1.0,"auto":false,"sound":"rifle"},
	"p38":{"title":"Pistole","capacity":8,"damage":45,"cooldown":0.32,"auto":false,"sound":"pistol"},
	"mosin":{"title":"Mosina šautene","capacity":5,"damage":100,"cooldown":1.1,"auto":false,"sound":"rifle"},
	"ppsh":{"title":"PPŠ","capacity":71,"damage":34,"cooldown":0.075,"auto":true,"sound":"ppsh"},
	"mp40":{"title":"MP 40","capacity":32,"damage":30,"cooldown":0.12,"auto":true,"sound":"ppsh"},
	"stg44":{"title":"StG 44","capacity":30,"damage":55,"cooldown":0.11,"auto":true,"sound":"stg44"}, # MP 40 un StG 44 modeļi: tests/import_models.gd
	# DP-27 (0.99.15): kritušā čekistu ložmetējnieka ierocis; līdz tam tā šeit nebija, un to nevarēja pacelt. 47 patronu disks,
	# ap 550 šāv./min (cooldown 0,11); postījums kā MG 34 — autora izvēle.
	"dp27":{"title":"DP-27","capacity":47,"damage":60,"cooldown":0.11,"auto":true,"sound":"rifle"},
	"mg34":{"title":"MG 34","capacity":50,"damage":60,"cooldown":0.075,"auto":true,"sound":"rifle"}, # rokas ložmetējs ar 50 patronu lentes bungu
	# Snaiperšautene: Kar 98k ar optiku — atsūtītais modelis (tests/import_models.gd, kar98s); 4x palielinājums ir spēles pieņēmums.
	"kar98s":{"title":"Snaiperšautene","capacity":5,"damage":100,"cooldown":1.1,"auto":false,"sound":"rifle","scope":4.0}}
const RELOAD_TIME := 1.8
var spread_warned := false # brīdinājums par ložmetēja šaušanu stāvus jau parādīts
var primary_kind := "kar98" # spēlētāja paša garais ierocis (0); vēsturiskā misijā — izvēlētā kaujinieka ierocis
var trophy_kind := ""
var trophy_magazine := 0
var trophy_reserve := 0
var reload_from_pack := false
var has_pistol := true
var stealth_target: Node3D
var magazines := [5, 8]
var reserves := [25, 32]
var health := 100
var cooldown := 0.0
var reload_left := 0.0
var reload_total := 0.0 # šīs pārlādēšanas pilnais ilgums (reload_fraction())
var recoil := 0.0
var aiming := false
var shot_count := 0
var knife_left := 0.0
var knife_pending := false
var knife_hits := 0
var knife_drawn := false
var knife_variant := 0
const KNIFE_DURATION := 0.6

# Suns, kas ieķēries spēlētājam: demonstrācijas čekistu suns (dog.gd) vai sētas suns (animal.gd, 0.99.18); citādi null.
func gripper() -> Node:
	if game.dog!=null and game.dog.latched(): return game.dog
	var farm: Variant = game.landscape.get("dogs") if game.landscape!=null else null
	if farm is Array:
		for dog in farm:
			if dog.gripping==game.player and not dog.dead: return dog
	return null

func grappling() -> bool:
	return gripper()!=null

func knife_attack() -> bool:
	stealth_target=null
	if not game.playing() or not grappling() or knife_left>0: return false
	aiming = false
	reload_left = 0
	knife_drawn = true
	knife_variant = knife_hits%3
	knife_left = KNIFE_DURATION
	knife_pending = true
	game.sound.play_at("reload",game.player.position,-10)
	return true

const CAPACITY := [5, 8]
const DAMAGE := [100, 45]

# 0.99.23: pārlādēšanas ilgums pēc ieroča (reload_motion.gd TIMES; līdz tam visiem 1,8 s — RELOAD_TIME).
const ReloadMotion := preload("res://scripts/reload_motion.gd")
func reload_time() -> float:
	return ReloadMotion.duration("pistol" if gun_kind()=="p38" else gun_kind())

# Cik no pārlādēšanas vēl atlicis (1 — tikko sākta, 0 — nav vai beigusies).
func reload_fraction() -> float:
	return clampf(reload_left/reload_total,0.0,1.0) if reload_total>0.0 and reload_left>0.0 else 0.0

func gun_kind(value: int = -1) -> String:
	if value<0: value = weapon
	return primary_kind if value==0 else "p38" if value==1 else trophy_kind if value==4 else ""

# Rokās esošā ieroča optikas palielinājums (0 — optikas nav).
func scope() -> float:
	var kind := gun_kind()
	return float(GUNS[kind].get("scope",0.0)) if not kind.is_empty() else 0.0

# Ložmetējs bez atbalsta nav noturams: stāvus vai no ceļa stobrs „staigā”, mērķēta uguns iespējama tikai guļus no divkājas.
# Atgriež lielāko novirzi grādos rokās esošajam ierocim pašreizējā stājā (0 — novirzes nav).
const MG_SPREAD_STANDING := 6.0
const MG_SPREAD_CROUCHED := 4.0
# Rokas ložmetēji (MG 34, DP-27): izkliede bez divkājas, sakaršana, nešana uz pleca.
func machine_gun() -> bool:
	return gun_kind() in ["mg34","dp27"]

func aim_spread() -> float:
	if not machine_gun(): return 0.0
	var hot := clampf((heat-HEAT_HOT)/(1.0-HEAT_HOT),0.0,1.0)*HEAT_SPREAD # pārkarsis stobrs izkliedē arī no divkājas
	if game.player.prone: return hot
	return (MG_SPREAD_CROUCHED if game.player.crouching else MG_SPREAD_STANDING)+hot

# Stobra sakaršana: ilga uguns bez pauzēm stobru pārkarsē — aug izkliede un ložmetējs var ieķerties (tad jāpārlādē).
# Skaitļi ir spēles pieņēmums: ap 105 šāvieni pēc kārtas līdz „karsts”, pilnīga atdzišana 45 sekundēs.
const HEAT_SHOT := 1.0/150.0
const HEAT_COOL := 1.0/45.0
const HEAT_HOT := 0.7
const HEAT_SPREAD := 4.0
const JAM_CHANCE := 0.3 # varbūtība uz šāvienu pie pilnīgi pārkarsuša stobra
var heat := 0.0
const POST_COVER := 0.4 # tik liela daļa bojājuma tiek cauri, ja spēlētājs ir šaušanas vietā ēkā
# Ložmetējs gājienā: pēc SHOULDER_AFTER sekundēm iešanas tas ir uz pleca; noņemšana prasa SHOULDER_DOWN sekundes.
const SHOULDER_AFTER := 3.0
const SHOULDER_DOWN := 0.7
var carry := 0.0
func shouldered() -> bool:
	return carry>SHOULDER_AFTER and machine_gun()
var jammed := false

func is_gun(value: int = -1) -> bool:
	return not gun_kind(value).is_empty()

# Patronas ierocī un uzkabē norādītajam ierocim.
func rounds(value: int = -1) -> int:
	if value<0: value = weapon
	return trophy_magazine if value==4 else int(magazines[value]) if value<2 else 0

func spare(value: int = -1) -> int:
	if value<0: value = weapon
	return trophy_reserve if value==4 else int(reserves[value]) if value<2 else 0

func set_rounds(value: int, amount: int) -> void:
	if value==4: trophy_magazine = amount
	elif value<2: magazines[value] = amount

func set_spare(value: int, amount: int) -> void:
	if value==4: trophy_reserve = amount
	elif value<2: reserves[value] = amount

# Pieliek patronas uzkabē ierocim ar šādu tipu (ja spēlētājam tāds ir).
func add_spare(kind: String, amount: int) -> void:
	for value in [0,1,4]:
		if gun_kind(value)==kind:
			set_spare(value,spare(value)+amount)
			return

func throw_kind(value: int = -1) -> String:
	return "" if game.throwables==null else game.throwables.kind_of(weapon if value<0 else value)

func reset() -> void:
	stealth_target=null;has_pistol=true
	trophy_kind = ""; trophy_magazine = 0; trophy_reserve = 0; reload_from_pack = false
	primary_kind = "kar98"
	if game.kit!=null: game.kit.reset()
	if game.throwables!=null: game.throwables.reset()
	if game.debrief!=null: game.debrief.reset()
	weapon = 0
	magazines = [5, 8]
	reserves = [25, 32]
	health = 100
	cooldown = 0
	reload_left = 0
	recoil = 0
	aiming = false
	knife_left = 0
	knife_pending = false
	knife_hits = 0
	knife_drawn = false
	update_model()

func update_model() -> void:
	# Modeļa tips: rokās esošais garais ierocis; pistolei un pārējam paliek kurjera paša komplekts.
	var kind: String = GUNS[gun_kind()].get("model",gun_kind()) if weapon==4 else GUNS[primary_kind].get("model",primary_kind)
	for holder in [game.player.model.get_node("Torso/Weapon"),game.player.sight_weapon]:
		holder.set_meta("weapon_kind",kind)
		game.art.weapon_model(holder, weapon == 1)
	# Animācijai trofeju ierocis ir garais ierocis rokās (0), metamie — tukšas rokas (3).
	game.player.model.set_meta("equipment",0 if weapon==4 else 3 if weapon>=5 else weapon)
	game.art.ensure_back_rifle(game.player.model)
	update_back()
	aiming=false

# Neizmantotie garie ieroči karājas uz muguras: paša šautene uz labā pleca, trofeja — uz kreisā.
func update_back() -> void:
	var model: Node3D = game.player.model
	model.set_meta("back_primary",weapon!=0)
	# Uz labā pleca karājas paša garais ierocis — tā modelis atbilst primary_kind.
	var own: Node3D = model.get_node_or_null("BackRifle")
	var own_kind: String = GUNS[primary_kind].get("model",primary_kind)
	if own!=null and own.get_meta("kind","kar98")!=primary_kind:
		for child in own.get_children(): child.free()
		own.add_child(load("res://assets/models/"+own_kind+".scn").instantiate())
		own.set_meta("kind",primary_kind)
	var back: Node3D = model.get_node_or_null("BackTrophy")
	if back!=null and back.get_meta("kind","")!=trophy_kind:
		back.free()
		back = null
	if back==null and not trophy_kind.is_empty():
		back = Node3D.new(); back.name = "BackTrophy"; back.set_meta("kind",trophy_kind)
		model.add_child(back)
		back.add_child(load("res://assets/models/"+str(GUNS[trophy_kind].get("model",trophy_kind))+".scn").instantiate())
		back.position = Vector3(-0.09,1.08,0.24); back.rotation = Vector3(PI/2,0,-0.25)
	if back!=null: back.visible = weapon!=4

func _unhandled_input(event: InputEvent) -> void:
	if not game.playing(): return
	if event.is_action_pressed("unarmed"): switch_to(3)
	if event.is_action_pressed("knife"): switch_to(2)
	if event.is_action_pressed("rifle"): switch_to(0)
	if event.is_action_pressed("pistol"): switch_to(1)
	if event.is_action_pressed("trophy"): switch_to(4)
	if event.is_action_pressed("grenade"): switch_to(5)
	if event.is_action_pressed("molotov"): switch_to(6)
	if event.is_action_pressed("reload"): reload_weapon()
	if event.is_action_pressed("fire"): fire()

func switch_to(value: int) -> void:
	if value<0 or value>6 or (value==1 and not has_pistol):return
	if value==4 and trophy_kind.is_empty(): return
	if value>=5 and (game.throwables==null or game.throwables.count(game.throwables.kind_of(value))<=0): return
	if reload_left > 0 or grappling() or knife_left>0: return
	weapon = value
	cooldown = maxf(cooldown, 0.25)
	update_model()

func reload_weapon() -> bool:
	if not is_gun() or grappling() or knife_left>0: return false
	if not game.playing() or reload_left > 0 or (rounds() == int(GUNS[gun_kind()].capacity) and not jammed): return false
	jammed = false # pārlādējot ieķērušos patronu izņem
	# Ja uzkabē patronu vairs nav, tās ņem no mugursomas — tas prasa divreiz ilgāku laiku.
	reload_from_pack = spare()<=0
	if reload_from_pack and (game.kit==null or game.kit.pack_has(gun_kind())<=0): return false
	reload_total = reload_time()*(2.0 if reload_from_pack else 1.0)
	reload_left = reload_total
	game.sound.play_at("reload", game.player.position)
	return true

func advance(delta: float) -> void:
	if not game.playing(): return
	if knife_left>0:
		knife_left = maxf(0,knife_left-delta)
		if knife_pending and knife_left<=0.3:
			knife_pending = false
			if is_instance_valid(stealth_target):
				if can_backstab(stealth_target):
					stealth_target.restore_health(0);game.sound.play_at("hit",stealth_target.position,-18)
				stealth_target=null
			elif grappling():
				var dog: Node = gripper()
				if dog.position.distance_to(game.player.position)<1.8 and game.combat.ray(game.player.position+Vector3.UP*0.45,dog.position+Vector3.UP*0.45,1).is_empty():
					game.sound.play_at("hit",dog.position,-8)
					knife_hits += 1
					dog.take_damage(25)
					if dog==game.dog and dog.health==0: game.message("Tu atbrīvojies no suņa satvēriena.")
	if not grappling() and knife_left<=0: knife_drawn = false
	cooldown = maxf(0, cooldown - delta)
	recoil = maxf(0, recoil - delta * 6)
	if reload_left > 0:
		reload_left = maxf(0, reload_left - delta)
		if reload_left == 0:
			var room: int = int(GUNS[gun_kind()].capacity)-rounds()
			if reload_from_pack: set_spare(weapon,spare()+game.kit.pack_take(gun_kind(),room))
			var amount: int = mini(room, spare())
			set_rounds(weapon,rounds()+amount)
			set_spare(weapon,spare()-amount)
			reload_from_pack = false

func _physics_process(delta: float) -> void:
	if not game.playing(): return
	heat = maxf(0.0,heat-HEAT_COOL*delta)
	advance(delta)
	var marching: bool = machine_gun() and Vector2(game.player.velocity.x,game.player.velocity.z).length()>0.5 and reload_left<=0.0
	if shouldered() and (not marching or Input.is_action_pressed("aim")): cooldown = maxf(cooldown,SHOULDER_DOWN)
	carry = carry+delta if marching and not Input.is_action_pressed("aim") else 0.0
	aiming = is_gun() and Input.is_action_pressed("aim") and not grappling() and knife_left<=0 and (game.kit==null or game.kit.busy<=0.0)
	if is_gun() and GUNS[gun_kind()].auto and Input.is_action_pressed("fire") and cooldown<=0.0: fire()
	game.player.update_view()
	game.reticle.visible = not aiming and not grappling() and knife_left<=0

func ray(from: Vector3, to: Vector3, mask: int, exclude: Array[RID] = []) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, mask, exclude)
	return game.get_world_3d().direct_space_state.intersect_ray(query)

func fire() -> bool:
	if grappling(): return knife_attack()
	if weapon==3:return false
	if weapon==2:return backstab()
	if knife_left>0: return false
	if not game.playing() or cooldown > 0 or reload_left > 0: return false
	if weapon>=5: return game.throwables.throw(throw_kind())
	if not is_gun(): return false
	if game.player.vehicle!=null: return false # pie stūres nešauj
	if shouldered(): # vispirms jānoņem no pleca
		carry = 0.0
		cooldown = SHOULDER_DOWN
		return false
	if jammed and machine_gun():
		game.sound.play_at("empty", game.player.position)
		game.message("Ložmetējs ieķēries — pārlādē.")
		cooldown = 0.4
		return false
	if rounds() <= 0:
		game.sound.play_at("empty", game.player.position)
		cooldown = 0.3
		return false
	var gun: Dictionary = GUNS[gun_kind()]
	set_rounds(weapon,rounds()-1)
	shot_count += 1
	cooldown = gun.cooldown
	recoil = 1.0
	var camera: Camera3D = game.player.camera
	var center := game.get_viewport().get_visible_rect().size / 2
	var origin := camera.project_ray_origin(center)
	var aim_line := camera.project_ray_normal(center)
	var spread := aim_spread()
	if spread>0.0:
		aim_line = aim_line.rotated(camera.global_basis.y,deg_to_rad(randf_range(-spread,spread))).rotated(camera.global_basis.x,deg_to_rad(randf_range(-spread,spread)*0.7))
		if not spread_warned:
			spread_warned = true
			game.message("Ložmetējs rokās nav noturams — apgulies, lai šautu no divkājas, vai ņem pistoli.")
	var far := origin + aim_line * 150
	var sight := ray(origin, far, 1 | 4)
	var target: Vector3 = sight.get("position", far)
	# Trase sākas no tā ieroča stobra, kuru spēlētājs redz: skatā no acīm tas ir SightWeapon arī netēmējot.
	var held: Node3D = game.player.sight_weapon if aiming or (game.player.first_person and game.player.sight_weapon.visible) else game.player.model.get_node("Torso/Weapon")
	if machine_gun():
		heat = minf(1.0,heat+HEAT_SHOT)
		if heat>HEAT_HOT and randf()<JAM_CHANCE*(heat-HEAT_HOT)/(1.0-HEAT_HOT):
			jammed = true
			game.message("Stobrs pārkarsis — ložmetējs ieķēries. Pārlādē un ļauj atdzist.")
		elif heat>HEAT_HOT and heat-HEAT_SHOT<=HEAT_HOT: game.message("Stobrs karsts — šauj īsām kārtām vai ļauj atdzist.")
	var muzzle := held.to_global(held.get_meta("muzzle",Vector3(0,0.025,-0.20)) if weapon!=1 else Vector3(0,0.025,-0.20))
	var hit := bullet_ray(muzzle, target + (target - muzzle).normalized() * 0.05, 1 | 4 | 8) # 8 — savējie un ciema iedzīvotāji
	var end: Vector3 = hit.get("position", target)
	if hit.has("collider") and hit.collider.has_method("shot_by_player"): hit.collider.shot_by_player(gun.damage)
	elif hit.has("collider") and hit.collider.has_method("take_damage"):
		hit.collider.take_damage(gun.damage)
	trace(muzzle, end)
	game.sound.play_at(gun.sound, muzzle)
	game.squad.hear_shot(game.player.position)
	return true

func trace(from: Vector3, to: Vector3) -> void:
	if game.replay!=null:game.replay.shot(from,to)
	if game.test_mode: return
	var flash := OmniLight3D.new()
	flash.position = from
	flash.light_color = Color("ffd289")
	flash.light_energy = 4.5
	flash.omni_range = 3
	game.add_child(flash)
	var burst := MeshInstance3D.new()
	var flame := SurfaceTool.new(); flame.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(16):
		var angle := i*TAU/16
		var next := (i+1)*TAU/16
		var radius := 0.13 if i%2==0 else 0.035
		var next_radius := 0.13 if i%2!=0 else 0.035
		flame.set_color(Color(1,0.95,0.72,1));flame.add_vertex(Vector3(0,0,-0.03))
		flame.set_color(Color(1,0.45,0.04,0));flame.add_vertex(Vector3(cos(angle)*radius,sin(angle)*radius,-0.09))
		flame.set_color(Color(1,0.5,0.06,0));flame.add_vertex(Vector3(cos(next)*next_radius,sin(next)*next_radius,-0.09))
	burst.mesh=flame.commit()
	var hot := StandardMaterial3D.new(); hot.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;hot.vertex_color_use_as_albedo=true;hot.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;hot.cull_mode=BaseMaterial3D.CULL_DISABLED;burst.material_override=hot
	game.add_child(burst);burst.position=from;burst.look_at(from+(to-from).normalized())
	get_tree().create_timer(0.085).timeout.connect(burst.queue_free)
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	mesh.surface_add_vertex(from)
	mesh.surface_add_vertex(to)
	mesh.surface_end()
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("e9d7a1")
	node.material_override = mat
	game.add_child(node)
	get_tree().create_timer(0.055).timeout.connect(func(): node.queue_free(); flash.queue_free())

func hurt(amount: int) -> void:
	if not game.playing(): return
	if not game.player.post.is_empty(): amount = int(ceil(amount*POST_COVER)) # ēkas siena sedz
	health = maxi(0, health - amount)
	if game.effects!=null: game.effects.hit(amount)
	game.sound.play_at("hit", game.player.position)
	if health>0 and game.player.model!=null: game.player.model.set_meta("hit_flinch",1.0) # 0.99.34: tēls satrūkstas (art.gd animate())
	if health <= 0: game.finish(false,"dead")

func status() -> String:
	if weapon==3 and not grappling():return "Bez ieroča · Veselība %d"%health
	if weapon==2 and not grappling():return "Nazis · Veselība %d"%health
	if grappling(): return "Nazis · Veselība %d · Suns %d/%d" % [health,gripper().health,65 if gripper()==game.dog else int(gripper().KINDS.dog.health)]
	if knife_left>0: return "Nazis · Veselība %d" % health
	if weapon>=5: return "%s × %d · Veselība %d" % [game.throwables.KINDS[throw_kind()].title,game.throwables.count(throw_kind()),health]
	if not is_gun(): return "Veselība %d" % health
	return "%s  %d / %d  ·  Veselība %d%s" % [GUNS[gun_kind()].title, rounds(), spare(), health, ("  ·  Pārlādē no mugursomas…" if reload_from_pack else "  ·  Pārlādē…") if reload_left > 0 else ""]

func save_data() -> Dictionary:
	return {"weapon": weapon, "has_pistol":has_pistol, "magazines": magazines.duplicate(), "reserves": reserves.duplicate(), "health": health,
		"trophy":{"kind":trophy_kind,"magazine":trophy_magazine,"reserve":trophy_reserve},"kit":game.kit.save_data(),"throwables":game.throwables.save_data(),"debrief":game.debrief.save_data()}

func valid_data(data: Variant) -> bool:
	if not data is Dictionary or not game.valid_number(data.get("weapon"), 0, 6) or not game.valid_number(data.get("health"), 1, 100): return false
	# Lauki no 0.41; vecākos saglabājumos to nav.
	if data.has("trophy"):
		var trophy: Variant = data.trophy
		if not trophy is Dictionary or not trophy.get("kind") is String or (not trophy.kind.is_empty() and not trophy.kind in ["mosin","ppsh"]): return false
		if not game.valid_number(trophy.get("magazine"),0,71) or not game.valid_number(trophy.get("reserve"),0,2000): return false
	if data.weapon==4 and str(data.get("trophy",{}).get("kind","")).is_empty(): return false
	if data.has("kit") and not game.kit.valid_data(data.kit): return false
	if data.has("throwables") and not game.throwables.valid_data(data.throwables): return false
	if data.has("debrief") and not game.debrief.valid_data(data.debrief): return false
	if data.weapon>=5 and (not data.has("throwables") or int(data.throwables.get(game.throwables.kind_of(int(data.weapon)),0))<=0): return false
	if data.has("has_pistol") and not data.has_pistol is bool:return false
	if data.weapon==1 and not data.get("has_pistol",true):return false
	if float(data.weapon) != floorf(data.weapon): return false
	for key in ["magazines", "reserves"]:
		if not data.get(key) is Array or data[key].size() != 2: return false
		for i in range(2):
			# Vēsturiskajā misijā galvenais ierocis var būt arī mašīnpistole: lielāka magazīna un krājums.
			var mission: bool = not game.site.is_empty()
			var limit: int = (71 if mission and i==0 else CAPACITY[i]) if key == "magazines" else (2000 if mission else 200)
			if not game.valid_number(data[key][i], 0, limit): return false
	return true

func restore(data: Dictionary) -> void:
	stealth_target=null
	has_pistol=data.get("has_pistol",true)
	var trophy: Dictionary = data.get("trophy",{"kind":"","magazine":0,"reserve":0})
	trophy_kind = trophy.kind; trophy_magazine = int(trophy.magazine); trophy_reserve = int(trophy.reserve)
	if data.has("kit"): game.kit.restore(data.kit)
	else: game.kit.reset()
	if data.has("throwables"): game.throwables.restore(data.throwables)
	else: game.throwables.reset()
	if data.has("debrief"): game.debrief.restore(data.debrief)
	else: game.debrief.reset()
	reload_from_pack = false
	weapon = int(data.weapon)
	magazines = [int(data.magazines[0]), int(data.magazines[1])]
	reserves = [int(data.reserves[0]), int(data.reserves[1])]
	health = int(data.health)
	reload_left = 0
	cooldown = 0
	recoil = 0
	knife_left = 0
	knife_pending = false
	aiming = false
	knife_drawn = false
	update_model()

func bullet_ray(from: Vector3, to: Vector3, mask: int) -> Dictionary:
	var excluded: Array[RID] = []
	for i in range(8):
		var hit := ray(from,to,mask|16,excluded)
		if hit.is_empty() or not hit.collider.has_method("shatter"):return hit
		hit.collider.shatter();excluded.append(hit.collider.get_rid())
	return ray(from,to,mask,excluded)

func can_backstab(guard: Node3D) -> bool:
	if guard.dead or game.player.position.distance_to(guard.position)>1.7:return false
	var offset: Vector3=game.player.position-guard.position;offset.y=0
	return guard.facing.dot(offset.normalized())< -0.45 and ray(game.player.position+Vector3.UP,guard.position+Vector3.UP,1).is_empty()
func backstab() -> bool:
	if not game.playing() or knife_left>0 or cooldown>0:return false
	for guard in game.guards:
		if can_backstab(guard):
			stealth_target=guard;knife_left=KNIFE_DURATION;knife_pending=true;knife_drawn=true;knife_variant=1;return true
	if game.dog.health>0 and game.dog.position.distance_to(game.player.position)<8:
		game.dog.last_known=game.player.position;game.dog.memory=10
		if game.dog.within_leash(game.player.position) and game.dog.within_leash(game.dog.position) and ray(game.dog.position+Vector3.UP*0.65,game.player.position+Vector3.UP*game.player.eye_height(),1).is_empty():
			game.dog.state="CHASE";game.dog.growl();game.dog.alert_guards()
		else:game.dog.state="TRACK";game.dog.bark()
	return false

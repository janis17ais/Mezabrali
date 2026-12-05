extends RefCounted
# Māju iedzīvotāji Kliģenes akcijā (scenario.gd): pa vienam katrā dzīvojamā mājā.
# Kamēr tuvumā ir bruņots pretinieks, viņi ir paslēpušies mājā (nav redzami). Kad pretinieka vairs nav, iznāk pie durvīm,
# sveic un tam, kas pienāk klāt, iedod ēdienu. Atiešanas laikā stāv pie durvīm ar sarkanbaltsarkanu karodziņu.
# Mājām iekštelpu nav: „ieiet mājā” nozīmē pieiet pie durvīm un nospiest darbības taustiņu.
const Ally := preload("res://scripts/ally.gd")
const QUIET_RANGE := 120.0 # tuvāk par šo dzīvs pretinieks — iedzīvotāji paliek mājā
const GIFT_REACH := 3.0
const GIFT_HEALTH := 25
const DOOR_REACH := 2.4
const SHOUT_RANGE := 45.0
const SHOW_RANGE := 150.0 # tālāk par šo iedzīvotāju nerāda
const FREE_RANGE := 300.0
const SHOUT := "Par brīvu Latviju!"
const WELCOME := "Sveiki, puiši!"
var game: Node3D
var scenario: Node
var people: Array = [] # {"node": Ally vai null, "door", "spot", "facing", "out", "safe", "gave", "dead", "flag", "label"}
var gifts := 0
var greeted := false
var time := 0.0

func setup(owner_game: Node3D, owner: Node) -> void:
	game = owner_game
	scenario = owner
	clear()
	gifts = 0; greeted = false; time = 0.0
	for house in game.landscape.houses:
		if not house.get("kind","") in ["seta","eka","muris"]: continue
		var basis := Basis(Vector3.UP,float(house.turn))
		people.append({"node":null,"door":game.landscape.on_ground(house.centre+basis*Vector3(0,0,house.size.y*0.5+1.7),0.1),
			"spot":game.landscape.on_ground(house.centre+basis*Vector3(1.3,0,house.size.y*0.5+2.2),0.1),"facing":basis*Vector3(0,0,1),
			"out":false,"gave":false,"dead":false,"flag":null,"label":null})

# Tēlu izveido tikai tad, kad iedzīvotājam pirmoreiz jāiznāk: paslēpies iedzīvotājs atmiņu neaizņem (viens tēls ir ap 10 MB).
func spawn(entry: Dictionary) -> void:
	var person := Ally.new()
	person.game = game
	person.scenario = scenario
	person.nickname = "mājas iedzīvotājs"
	person.civilian = true
	# Katrā otrajā mājā pretī iznāk sieviete: atsevišķs modelis ar blūzi, gariem svārkiem, priekšautu un lakatu (woman.gd).
	var number := people.find(entry)
	var woman := number%2==1
	entry["woman"] = woman
	if woman:
		person.nickname = "mājas iedzīvotāja"
		person.woman = number/2
	# Katrs trešais vīrietis — atsevišķs modelis (woman.gd, MEN), pārējie — kopējais vīrieša modelis ar zemnieka drēbēm.
	var modelled := not woman and (number/2)%3==1
	if modelled: person.woman = Ally.Woman.MAN_FROM+number/6
	game.add_child(person)
	person.position = entry.spot
	person.facing = entry.facing
	if not woman and not modelled: game.art.wardrobe.dress(person.model,game.art.wardrobe.VILLAGERS[(number/2)%game.art.wardrobe.VILLAGERS.size()])
	var flag := Node3D.new() # karodziņš labajā rokā
	if woman or modelled: # savam modelim — pie plaukstas kaula: kāts turpina apakšdelmu
		Ally.Woman.grip(person.model).add_child(flag)
		flag.position = Vector3(0,0.06,0)
		person.set_meta("flag",flag)
	else:
		flag.position = Vector3(0.34,1.0,-0.12)
		person.model.add_child(flag)
	game.cylinder(flag,Vector3(0,0.45,0),0.012,0.012,0.9,Color("7a6a50"))
	var cloth := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.44,0.22)
	plane.orientation = PlaneMesh.FACE_Z
	cloth.mesh = plane
	cloth.material_override = game.landscape.flag_material(true)
	cloth.position = Vector3(0.22,0.78,0)
	flag.add_child(cloth)
	flag.hide()
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 36; label.pixel_size = 0.006
	label.modulate = Color(0.95,0.93,0.86,0.9)
	label.outline_size = 8
	label.no_depth_test = true
	label.position = Vector3(0,2.15,0)
	person.add_child(label)
	label.hide()
	entry.node = person
	entry.flag = flag
	entry.label = label

func clear() -> void:
	for entry in people:
		if is_instance_valid(entry.node): entry.node.queue_free()
	people.clear()

func nodes() -> Array:
	return people.filter(func(entry): return is_instance_valid(entry.node)).map(func(entry): return entry.node)

func set_out(entry: Dictionary, out: bool, far: bool = false) -> void:
	if out and not is_instance_valid(entry.node): spawn(entry)
	if not out and far and is_instance_valid(entry.node): # tālu aiz muguras palikušu tēlu atbrīvo
		entry.node.queue_free()
		entry.node = null
	entry.out = out
	if not is_instance_valid(entry.node): return
	var person = entry.node
	person.visible = out
	person.collision_layer = 8 if out and not person.dead else 0
	person.set_physics_process(out)

func enemy_near(at: Vector3) -> bool:
	for index in range(game.guards.size()):
		var guard = game.guards[index]
		if index in scenario.SPARE or guard.dead or not guard.visible: continue
		if Vector2(guard.position.x-at.x,guard.position.z-at.z).length()<QUIET_RANGE: return true
	return false

func update(delta: float) -> void:
	time += delta
	var calm: bool = scenario.threat_gone()
	var leaving: bool = scenario.phase==3
	var player: Vector3 = game.player.position
	for index in range(people.size()):
		var entry: Dictionary = people[index]
		if is_instance_valid(entry.node) and entry.node.dead: entry.dead = true
		if entry.dead:
			if is_instance_valid(entry.label): entry.label.hide()
			continue
		var gap := Vector2(player.x-entry.spot.x,player.z-entry.spot.z).length()
		var safe: bool = calm or (leaving and not enemy_near(entry.door))
		if game.insects!=null and game.insects.bees_near(entry.door): safe = false # no bitēm iemūk mājā (insects.gd)
		entry.safe = safe
		set_out(entry,safe and gap<SHOW_RANGE,gap>FREE_RANGE)
		if not entry.out: continue
		var person = entry.node
		var away := Vector3(player.x-person.position.x,0,player.z-person.position.z)
		if away.length()>0.5: person.facing = away.normalized()
		entry.flag.visible = leaving
		entry.flag.rotation.z = sin(time*7.0+index)*0.4-0.15
		entry.label.visible = away.length()<SHOUT_RANGE
		entry.label.text = "„%s”" % (SHOUT if leaving else WELCOME)
		if leaving and not greeted and away.length()<SHOUT_RANGE:
			greeted = true
			game.message("Mājinieki iznākuši pie durvīm, vicina karodziņus un sauc: „%s”" % SHOUT)
		if calm and not entry.gave and away.length()<GIFT_REACH and game.combat.health>0:
			entry.gave = true
			gifts += 1
			game.combat.health = mini(100,game.combat.health+GIFT_HEALTH)
			game.sound.play_at("pickup",player)
			game.message("Mājinieki pateicas un iedod maizi, speķi un krūzi piena.")

# Māja, pie kuras durvīm spēlētājs stāv, kamēr tās iedzīvotājs ir paslēpies.
func door_near(at: Vector3) -> Dictionary:
	for entry in people:
		if not entry.get("safe",false) and not entry.dead and Vector2(at.x-entry.door.x,at.z-entry.door.z).length()<DOOR_REACH: return entry
	return {}

func knock() -> void:
	game.message("Tu ieej mājā. Istabā neviena nav — mājinieki paslēpušies, kamēr šauj. Kad pretinieka vairs nebūs, viņi iznāks.")

func save_data() -> Array:
	return people.map(func(entry): return {"gave":entry.gave,"dead":entry.dead})

func valid_data(data: Variant) -> bool:
	if not data is Array or data.size()>people.size(): return false
	return data.all(func(entry): return entry is Dictionary and entry.get("gave") is bool and entry.get("dead") is bool)

func restore(data: Array) -> void:
	gifts = 0
	for index in range(mini(people.size(),data.size())):
		people[index].gave = data[index].gave
		if data[index].gave: gifts += 1
		people[index].dead = data[index].dead

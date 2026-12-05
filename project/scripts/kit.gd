extends CanvasLayer
# Ekipējums: kritušā ieroča un patronu pacelšana (M4) un mugursoma (M12).
const REACH := 1.8
const PACK_TIME := 1.8
const PACK_LIMIT_KG := 20.0
const TROPHY_SPARE_MAX := 300
# Vienas patronas svars kg: Mauser un Mosina — no aptveres svara prasībās (0,143 un 0,121 kg uz 5); pistoļu patronas — pieņēmums.
# MP 40 (9×19), StG 44 (7,92×33) — apaļoti patronu svari; MG 34 un snaiperšautene šauj to pašu patronu, ko Mauser.
const ROUND_KG := {"kar98":0.0286,"mosin":0.0242,"p38":0.012,"ppsh":0.0107,"mp40":0.0125,"stg44":0.017,"mg34":0.0286,"kar98s":0.0286,"dp27":0.0242}
# Cik patronu vienā reizē pārliek no mugursomas uzkabē.
const BATCH := {"kar98":5,"mosin":5,"p38":8,"ppsh":35}
const PACK_START := {"kar98":15,"p38":16}
const PACK_ITEMS := [["Sausā pārtikas deva",0.9],["Pārsienamās paketes × 2",0.1],["Blašķe",1.0],["Telts pārklājs",1.4],["Zeķes un sīkumi",0.5]]
var game: Node3D
var pack_rounds := PACK_START.duplicate()
var extra_items: Array = [] # 0.99.35: misijas ekipējums [nosaukums, kg] (Kabilē vadu griezējiem — griezējs; scenario_kabile.gd)
var opened := false
var busy := 0.0
var pending := ""
var taken := {}   # sarga numurs -> true, ja viņa paša ierocis paņemts
var dropped := {} # sarga numurs -> {"kind","rounds"}: pie viņa atstātais spēlētāja iepriekšējais trofeju ierocis
var panel: PanelContainer
var text: Label

func _ready() -> void:
	layer = 3
	panel = PanelContainer.new()
	panel.position = Vector2(22,250)
	panel.custom_minimum_size = Vector2(380,0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06,0.10,0.09,0.92)
	style.set_content_margin_all(14)
	style.border_width_left = 3
	style.border_color = Color("c6ae73")
	panel.add_theme_stylebox_override("panel",style)
	text = Label.new()
	text.add_theme_font_size_override("font_size",14)
	text.add_theme_color_override("font_color",Color("e9e8d7"))
	panel.add_child(text)
	add_child(panel)
	panel.hide()

func reset() -> void:
	pack_rounds = PACK_START.duplicate()
	opened = false; busy = 0.0; pending = ""
	taken.clear(); dropped.clear()
	if panel!=null: panel.hide()

# --- Pacelšana ---

# Kritušie, no kuriem var paņemt ieroci: sargi pēc numura (0…), savējie kaujinieki — ALLY_BASE + skaitlis no iesaukas
# (kaujinieku saraksts mainās, kad spēlētājs pārņem citu tēlu, tāpēc numurs sarakstā neder).
const ALLY_BASE := 1000
const ALLY_SPAN := 1000000
func ally_key(ally: Node) -> int:
	return ALLY_BASE+str(ally.nickname).hash()%ALLY_SPAN

func corpse(index: int) -> Node:
	if index>=0 and index<game.guards.size(): return game.guards[index]
	if index>=ALLY_BASE and game.scenario!=null and game.scenario.running():
		for ally in game.scenario.allies:
			if is_instance_valid(ally) and not ally.civilian and ally_key(ally)==index: return ally
	return null

# Kur guļ ierocis: pie kritušā vai tur, kur bēglis to nometa.
func spot(body: Node) -> Vector3:
	var drop = body.get("drop_at")
	return drop if drop is Vector3 and drop!=Vector3.INF else body.position

func corpses() -> Array:
	var keys: Array = range(game.guards.size())
	if game.scenario!=null and game.scenario.running():
		for ally in game.scenario.allies:
			if is_instance_valid(ally) and not ally.civilian: keys.append(ally_key(ally))
	return keys

func valid_key(index: Variant) -> bool:
	return game.valid_number(index,0,game.guards.size()-1) or game.valid_number(index,ALLY_BASE,ALLY_BASE+ALLY_SPAN)

func gun_title(kind: String) -> String:
	return game.combat.GUNS[kind].title

# Kas pie šī kritušā sarga ir paņemams: {"kind","rounds"} vai tukšs.
func lying(index: int) -> Dictionary:
	var guard = corpse(index)
	if guard==null or not (guard.dead or guard.get("routed")==true): return {} # kritis vai nometis ieroci un bēg (guard.gd flee())
	if dropped.has(index): return dropped[index]
	if taken.get(index,false): return {}
	if index>=ALLY_BASE: return {"kind":str(guard.WEAPONS.get(guard.code,guard.WEAPONS["Mos"]).kind),"rounds":maxi(0,int(guard.ammo))} # kritušais savējais
	var gun: Node = guard.model.get_node_or_null("Torso/Weapon")
	return {"kind":gun.get_meta("weapon_kind","mosin") if gun!=null else "mosin","rounds":guard.ammo_left()}

func nearest_body() -> int:
	var best := -1
	var best_distance := REACH
	for index in corpses():
		var body := corpse(index)
		var distance: float = spot(body).distance_to(game.player.position)
		if (body.dead or body.get("routed")==true) and distance<best_distance and not offer(index).is_empty():
			best = index; best_distance = distance
	return best

# Ko spēlētājs ar atradumu var darīt: "take" (ierocis), "ammo" (tikai patronas tam pašam tipam), "swap" (apmaiņa).
func offer(index: int) -> Dictionary:
	var found := lying(index)
	if found.is_empty(): return {}
	var mine: String = game.combat.trophy_kind
	# Tāds pats ierocis kā paša garais: paņem tikai patronas pie tā.
	if found.kind==game.combat.primary_kind:
		return {} if int(found.rounds)<=0 else {"action":"ammo","kind":found.kind,"rounds":found.rounds,"own":true}
	if mine==found.kind:
		return {} if int(found.rounds)<=0 else {"action":"ammo","kind":found.kind,"rounds":found.rounds}
	return {"action":"take" if mine.is_empty() else "swap","kind":found.kind,"rounds":found.rounds}

func offer_text(index: int) -> String:
	var deal := offer(index)
	if deal.is_empty(): return ""
	if deal.action=="ammo": return "Paņemt %d patronas (%s)" % [deal.rounds,gun_title(deal.kind)]
	if deal.action=="swap": return "Apmainīt %s pret %s (%d patronas)" % [gun_title(game.combat.trophy_kind),gun_title(deal.kind),deal.rounds]
	return "Paņemt %s (%d patronas)" % [gun_title(deal.kind),deal.rounds]

func pick_up(index: int) -> bool:
	var deal := offer(index)
	if deal.is_empty() or game.combat.reload_left>0 or game.combat.grappling() or game.combat.knife_left>0: return false
	var combat = game.combat
	var guard = corpse(index)
	var own := not dropped.has(index)
	if deal.action=="ammo" and deal.get("own",false):
		combat.add_spare(deal.kind,int(deal.rounds))
		leave(index,own,deal.kind,0)
	elif deal.action=="ammo":
		var room: int = TROPHY_SPARE_MAX-combat.trophy_reserve
		var moved: int = mini(int(deal.rounds),room)
		combat.trophy_reserve += moved
		leave(index,own,deal.kind,int(deal.rounds)-moved)
	else:
		var old := {"kind":combat.trophy_kind,"rounds":combat.trophy_magazine+combat.trophy_reserve}
		var capacity: int = combat.GUNS[deal.kind].capacity
		combat.trophy_kind = deal.kind
		combat.trophy_magazine = mini(capacity,int(deal.rounds))
		combat.trophy_reserve = int(deal.rounds)-combat.trophy_magazine
		if own:
			taken[index] = true
			guard.ammo = 0
		else: dropped.erase(index)
		if deal.action=="swap": dropped[index] = old
		if combat.weapon==4: combat.update_model()
		else: combat.update_back()
	game.sound.play_at("pickup",game.player.position)
	game.message("Paņemts: %s, %d patronas." % [gun_title(deal.kind),deal.rounds])
	return true

# Pēc patronu paņemšanas ierocis paliek guļam ar atlikumu.
func leave(index: int, own: bool, kind: String, rounds: int) -> void:
	if own: corpse(index).ammo = rounds
	else: dropped[index] = {"kind":kind,"rounds":rounds}

# --- Mugursoma ---

func pack_weight() -> float:
	var total := 0.0
	for kind in pack_rounds: total += float(pack_rounds[kind])*float(ROUND_KG[kind])
	for item in PACK_ITEMS+extra_items: total += float(item[1])
	return total

# Pilna (20 kg) mugursoma palēnina par 15 % un padara soļus par 30 % tālāk dzirdamus.
func speed_factor() -> float:
	return 1.0-0.15*clampf(pack_weight()/PACK_LIMIT_KG,0,1)

func noise_factor() -> float:
	return 1.0+0.30*clampf(pack_weight()/PACK_LIMIT_KG,0,1)

func pack_has(kind: String) -> int:
	return int(pack_rounds.get(kind,0))

# Izņem no mugursomas līdz amount patronām; atgriež, cik izņemts.
func pack_take(kind: String, amount: int) -> int:
	var moved := mini(amount,pack_has(kind))
	if moved>0: pack_rounds[kind] = pack_has(kind)-moved
	return moved

func pack_kinds() -> Array:
	var kinds: Array = []
	for kind in pack_rounds:
		if pack_has(kind)>0: kinds.append(kind)
	return kinds

# Mugursomas noņemšana un katra lietas paņemšana ilgst PACK_TIME; pa to laiku šaut nevar.
func toggle_pack() -> bool:
	if not game.playing() or game.combat.grappling() or game.combat.knife_left>0: return false
	if opened or pending=="open":
		close_pack()
		return true
	if busy>0.0: return false
	start("open")
	return true

func close_pack() -> void:
	opened = false; pending = ""; busy = 0.0
	panel.hide()

func start(action: String) -> void:
	pending = action
	busy = PACK_TIME
	game.combat.cooldown = maxf(game.combat.cooldown,PACK_TIME)
	game.combat.aiming = false

# Pārliek vienu porciju patronu no mugursomas uzkabē.
func move_to_webbing(kind: String) -> bool:
	if not opened or busy>0.0 or pack_has(kind)<=0: return false
	start("move:"+kind)
	return true

func advance(delta: float) -> void:
	if busy<=0.0: return
	busy = maxf(0.0,busy-delta)
	if busy>0.0: return
	if pending=="open": opened = true
	elif pending.begins_with("move:"):
		var kind := pending.trim_prefix("move:")
		game.combat.add_spare(kind,pack_take(kind,int(BATCH[kind])))
		game.sound.play_at("pickup",game.player.position,-6)
	pending = ""

func _physics_process(delta: float) -> void:
	if game==null or not game.playing(): return
	# Ar noņemtu mugursomu nevar iet: kustība to aizver.
	if (opened or pending=="open") and Vector2(game.player.velocity.x,game.player.velocity.z).length()>0.5: close_pack()
	advance(delta)

func _process(_delta: float) -> void:
	if game==null or game.player==null or game.combat==null: return
	panel.visible = game.started and game.result.is_empty() and (opened or pending=="open")
	if panel.visible: text.text = pack_text()
	if game.playing() and game.hint.text.is_empty():
		var body := nearest_body()
		if body>=0: game.hint.text = "[%s]  %s" % [game.get_node("/root/UserSettings").binding_text("interact"),offer_text(body)]

func pack_text() -> String:
	if not opened: return "Noņem mugursomu…"
	var lines: Array = ["MUGURSOMA  ·  %.1f kg no %d kg" % [pack_weight(),int(PACK_LIMIT_KG)],""]
	var kinds := pack_kinds()
	for i in range(kinds.size()):
		lines.append("[%d]  %s: %d patronas — pārlikt uzkabē %d" % [i+1,gun_title(kinds[i]),pack_has(kinds[i]),mini(int(BATCH[kinds[i]]),pack_has(kinds[i]))])
	if kinds.is_empty(): lines.append("Patronu nav.")
	lines.append("")
	for item in extra_items+PACK_ITEMS: lines.append("%s  ·  %.1f kg" % [item[0],item[1]])
	lines.append("")
	lines.append("Pārliek…" if busy>0.0 else "[%s] — uzlikt mugursomu" % game.get_node("/root/UserSettings").binding_text("backpack"))
	return "\n".join(lines)

func _unhandled_input(event: InputEvent) -> void:
	if game==null or not game.playing() or (game.replay!=null and game.replay.playing): return
	if event.is_action_pressed("backpack"): toggle_pack()
	elif event.is_action_pressed("interact"):
		var body := nearest_body()
		if body>=0: pick_up(body)
	elif opened and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode>=KEY_1 and event.physical_keycode<=KEY_9:
		var kinds := pack_kinds()
		var choice: int = event.physical_keycode-KEY_1
		if choice<kinds.size(): move_to_webbing(kinds[choice])
		get_viewport().set_input_as_handled()

func save_data() -> Dictionary:
	var left := {}
	for index in dropped: left[str(index)] = dropped[index]
	var gone: Array = []
	for index in taken: gone.append(index)
	return {"pack":pack_rounds.duplicate(),"taken":gone,"dropped":left}

func valid_data(data: Variant) -> bool:
	if not data is Dictionary or not data.get("pack") is Dictionary or not data.get("taken") is Array or not data.get("dropped") is Dictionary: return false
	for kind in data.pack:
		if not ROUND_KG.has(kind) or not game.valid_number(data.pack[kind],0,2000): return false
	for index in data.taken:
		if not valid_key(index): return false
	for key in data.dropped:
		var item: Variant = data.dropped[key]
		if not str(key).is_valid_int() or not valid_key(int(key)) or not item is Dictionary or not ROUND_KG.has(item.get("kind","")) or not game.valid_number(item.get("rounds"),0,2000): return false
	return true

func restore(data: Dictionary) -> void:
	reset()
	for kind in data.pack: pack_rounds[kind] = int(data.pack[kind])
	for kind in PACK_START:
		if not data.pack.has(kind): pack_rounds[kind] = 0
	for index in data.taken: taken[int(index)] = true
	for key in data.dropped: dropped[int(key)] = {"kind":data.dropped[key].kind,"rounds":int(data.dropped[key].rounds)}

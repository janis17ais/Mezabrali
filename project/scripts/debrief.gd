extends Node
# Misijas atskaite (M8): kā bija vēsturiski un kā sanāca spēlētājam.
# Skaita misijas gaitā: ilgumu, šāvienus, metamos, pretinieka zaudējumus un izšauto, paņemtos ieročus, tēla maiņas.
var game: Node3D
var mission := "demo"
var elapsed := 0.0
var shots_base := 0
var switches := 0

func reset() -> void:
	elapsed = 0.0
	switches = 0
	shots_base = game.combat.shot_count if game.combat!=null else 0

func _physics_process(delta: float) -> void:
	if game!=null and game.playing(): elapsed += delta

func shots() -> int:
	return maxi(0,game.combat.shot_count-shots_base)

func thrown(kind: String) -> int:
	return maxi(0,int(game.throwables.START[kind])-game.throwables.count(kind))

func enemy_dead() -> int:
	return game.guards.filter(func(guard): return guard.dead).size()

func enemy_rounds() -> int:
	var total := 0
	for guard in game.guards: total += guard.ammo_capacity()-guard.ammo_left()
	return total

func duration_text(seconds: float) -> String:
	var whole := int(seconds)
	return "%d min %02d s" % [whole/60,whole%60] if whole>=60 else "%d s" % whole

# Vēsturiskais iznākums no missions.json (lauks debrief); demo misijai tāda nav.
func historical(mission_id: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/history/missions.json"))
	if parsed is Array:
		for entry in parsed:
			if entry is Dictionary and entry.get("id","")==mission_id and entry.get("debrief") is Dictionary: return entry.debrief.get("vesturiski",{})
	return {}

func known(value: Variant) -> String:
	return "avotos nav" if value==null else str(value)

func report(won: bool, reason: String) -> String:
	if game.scenario!=null and game.scenario.running(): return game.scenario.report(won,reason)
	var lines: Array = ["MISIJAS ATSKAITE",""]
	lines.append("Iznākums: %s" % ("dokumenti nogādāti" if won else "kurjers kritis" if reason=="dead" else "kurjers aizturēts" if reason=="captured" else "uzdevums nav izpildīts"))
	lines.append("Uzdevuma soļi: dokumenti saņemti — %s; nogādāti bunkurā — %s" % ["jā" if game.documents or won else "nē","jā" if won else "nē"])
	lines.append("Ilgums: %s" % duration_text(elapsed))
	lines.append("Savējie: krituši %d no 1, gūstā %d" % [1 if reason=="dead" and not won else 0,1 if reason=="captured" and not won else 0])
	lines.append("Pretinieka zaudējumi: krituši %d no %d sargiem%s" % [enemy_dead(),game.guards.size(),"; suns nogalināts" if game.dog.health<=0 else ""])
	lines.append("Izlietotā munīcija — šāvieni: %d, granātas: %d, pudeles: %d; pretinieka izšautās patronas: %d" % [shots(),thrown("grenade"),thrown("molotov"),enemy_rounds()])
	lines.append("Paņemti ieroči: %d · veselība beigās: %d · tēla maiņas: %d" % [game.kit.taken.size(),game.combat.health,switches])
	lines.append("")
	var past := historical(mission)
	if past.is_empty():
		lines.append("Vēsturiski: šī misija ir izdomāta, tāpēc vēsturiska iznākuma, ar ko salīdzināt, nav.")
	else:
		lines.append("Vēsturiski: %s" % past.get("iznakums",""))
		lines.append("Partizāni krituši: %s · gūstā: %s · pretinieka zaudējumi: %s · ilgums: %s" % [known(past.get("partizani_krituši")),known(past.get("partizani_gusta")),known(past.get("pretinieka_zaudejumi")),known(past.get("ilgums"))])
	return "\n".join(lines)

func save_data() -> Dictionary:
	return {"elapsed":elapsed,"shots":shots(),"switches":switches}

func valid_data(data: Variant) -> bool:
	return data is Dictionary and game.valid_number(data.get("elapsed"),0,10000000) and game.valid_number(data.get("shots"),0,100000) and game.valid_number(data.get("switches"),0,1000)

func restore(data: Dictionary) -> void:
	elapsed = float(data.elapsed)
	shots_base = game.combat.shot_count-int(data.shots)
	switches = int(data.switches)

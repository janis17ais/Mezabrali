extends RefCounted
# Kliģenes akcijas izvēlne: poga un kaujinieku saraksts. Pati misija — tests/site_checks.gd (Kliģenes apvidū).
func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func run(test: Node, game: Node3D) -> void:
	var scenario = game.scenario
	# Misiju izvēlne: poga un kaujinieku saraksts.
	var browser = preload("res://scripts/mission_browser.gd").new()
	game.add_child(browser)
	var at: int = -1
	for index in range(browser.entries.size()):
		if browser.entries[index].id=="kligene": at = index
	browser.select(at)
	var choices: Array = browser.role_choices(browser.entries[at])
	var names: Array = choices.map(func(item): return item.iesauka)
	test.check(at>=0 and browser.scenario_button.visible and browser.start.disabled and not browser.start.visible and browser.links[at].text.begins_with("▶ SPĒLĒJAMA") and browser.date_label.text.contains("SPĒLĒJAMA MISIJA"),"Kligene is plainly marked as playable in the list, the heading and its own play button")
	test.check(names==["Asaris","Rubenis","Mednis","Irbe","Līdaka"],"rank-and-file fighters can be chosen, the commander cannot: %s" % str(names))
	var asked: Array = []
	browser.mission_requested.connect(func(id: String, role: String, moment: String): asked.append([id,role,moment]))
	browser.open_roles()
	var buttons: Array = browser.roles.find_children("*","Button",true,false)
	var leaders: Array = buttons.filter(func(button): return button.disabled).map(func(button): return str(button.name))
	var columns: Array = browser.roles.find_children("*","Label",true,false).map(func(label): return label.text).filter(func(words): return words.begins_with("NOVĒROTĀJS") or words.begins_with("CEĻU NOSEGŠANA") or words.begins_with("TRIECIENGRUPA"))
	test.check(buttons.size()==12 and buttons[0].toggle_mode and buttons[1].button_pressed and leaders==["Role_Dzērve","Role_Gulbis","Role_Mauriņš"] and columns.size()==3,"role screen offers three hours of the day, the whole unit by group (three leaders shown but not selectable, five fighters) and a way back")
	var place_of := func(name: String) -> String: return str(browser.roles.find_child("Role_"+name,true,false).text)
	test.check(place_of.call("Asaris").contains("Vieta: ceļš no Zaubes puses") and place_of.call("Gulbis").contains("Vieta: ceļš no Zaubes puses") and place_of.call("Rubenis").contains("Vieta: ceļš no Zaubes puses") and place_of.call("Dzērve").contains("ceļš no Taurupes puses") and not place_of.call("Līdaka").contains("Vieta:") and not place_of.call("Irbe").contains("Vieta:"),"the role screen says who holds which road: the cover group the Zaube road, the observer the Taurupe road")
	buttons[0].pressed.emit()
	browser.roles.find_child("Role_Irbe",true,false).pressed.emit()
	var waited: bool = asked.is_empty() and browser.roles!=null # pēc kaujinieka izvēles vispirms rāda pavēli
	browser.roles.find_child("StartMission",true,false).pressed.emit()
	test.check(waited and asked==[["kligene","Irbe","diena"]],"choosing an hour and a fighter shows the order; its start button asks for the mission with both")
	browser.chosen_moment = "kresla"
	browser.select(0)
	test.check(not browser.scenario_button.visible and browser.start.visible,"other missions have no play button")
	browser.queue_free()
	# Uz demo misijas apvidus Kliģenes akcija nesākas: tai vajag savu apvidu (tests/site_checks.gd).
	test.check(game.site.is_empty() and not scenario.start("Irbe") and not scenario.running(),"the Kligene action refuses to start on the demo terrain")

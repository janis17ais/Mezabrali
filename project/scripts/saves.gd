extends Node
# Saglabājumu saraksts. Katrs saglabājums ir atsevišķs JSON fails mapē folder(); nosaukumu glabā pašā failā (lauks "name"),
# tāpēc faila vārds no lietotāja teksta nav atkarīgs. Pēc noklusējuma nosaukums ir misijas nosaukums un saglabāšanas laiks;
# to var pārdēvēt sarakstā. Logu atver F5 (saglabāt) vai F9 (ielādēt) — game.gd, _unhandled_input().
# Rakstīšana ir atomāra: vispirms pagaidu fails, tad pārsaukšana (game.gd, save_game()).
# Ielādes logā ir VISU misiju saglabājumi (katrai misijai sava apakšmape); ja izvēlētais ir no citas misijas nekā ielādētā
# pasaule, boot.gd load_from() uzbūvē vajadzīgo apvidu un tad ielādē. To pašu logu rāda arī misiju izvēlne, kad spēles
# pasaules vēl nav (game == null, host — boot.gd). Saglabāšanas logā ir tikai pašreizējās misijas saglabājumi.
const NAME_LIMIT := 60
const KEEP_LIMIT := 200 # vairāk failu sarakstā nerāda (vecākie paliek diskā)
var game: Node3D
var host: Node # boot.gd, ja logs pieder misiju izvēlnei
const BASE := "user://kurjers_v8.json"
const MISSIONS := {"demo":"Slepenais kurjers","kligene":"Kliģenes akcija"}
var layer: CanvasLayer
var panel: PanelContainer
var heading: Label
var rows: VBoxContainer
var new_name: LineEdit
var new_row: HBoxContainer
var note: Label
var saving := false
var resume := false
var armed := "" # fails, kuram „Dzēst” nospiests vienreiz

func base() -> String:
	return game.save_path if game!=null else BASE

func store() -> String:
	return base().get_basename()+"-saves/"

func site() -> String:
	return game.site if game!=null else ""

func folder() -> String:
	return store()+("demo" if site().is_empty() else site())+"/"

func mission_title(of: String = "-") -> String:
	if of=="-": of = site()
	return str(MISSIONS.get("demo" if of.is_empty() else of,of))

func text_label(words: String, size: int) -> Label:
	var node := Label.new()
	node.text = words
	node.add_theme_font_size_override("font_size",size)
	node.add_theme_color_override("font_color",Color("e9e8d7"))
	return node

func number(v: Variant, low: float, high: float) -> bool:
	return (v is float or v is int) and is_finite(float(v)) and float(v)>=low and float(v)<=high

func stamp(unix: float) -> String:
	var bias: int = Time.get_time_zone_from_system().bias*60
	var when := Time.get_datetime_dict_from_unix_time(int(unix)+bias)
	return "%02d.%02d.%04d. %02d:%02d" % [when.day,when.month,when.year,when.hour,when.minute]

func default_name() -> String:
	return "%s, %s" % [mission_title(),stamp(Time.get_unix_time_from_system())]

func clean(text: String) -> String:
	var tidy := ""
	for symbol in text.strip_edges():
		if symbol.unicode_at(0)>=32: tidy += symbol
	return tidy.left(NAME_LIMIT)

# Saglabājumi, jaunākie pa priekšu: {"path", "name", "saved", "clock", "site"}. Bojātus failus izlaiž.
# everything — visu misiju saglabājumi (ielādes logam); citādi tikai pašreizējās misijas.
func entries(everything: bool = false) -> Array:
	var found: Array = []
	var places: Array = ["demo" if site().is_empty() else site()]
	if everything:
		for known in MISSIONS:
			if not known in places: places.append(known)
		if DirAccess.dir_exists_absolute(store()):
			for other in DirAccess.get_directories_at(store()):
				if not str(other) in places: places.append(str(other))
	var listed: Array = [] # [fails, apvidus]
	for place in places:
		var where: String = store()+str(place)+"/"
		var of: String = "" if place=="demo" else str(place)
		if DirAccess.dir_exists_absolute(where):
			for file in DirAccess.get_files_at(where):
				if str(file).ends_with(".json"): listed.append([where+str(file),of])
		var quick: String = base() if of.is_empty() else base().get_basename()+"-"+of+".json" # ātrais saglabājums no vecākām versijām
		if FileAccess.file_exists(quick): listed.append([quick,of])
	for item in listed:
		var path: String = item[0]
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(path))!=OK or not parser.data is Dictionary: continue
		var data: Dictionary = parser.data
		var saved: float = float(data.get("saved_unix",FileAccess.get_modified_time(path))) if number(data.get("saved_unix",0),0,1.0e11) else float(FileAccess.get_modified_time(path))
		var title: String = clean(str(data.get("name",""))) if data.get("name","") is String else ""
		if title.is_empty(): title = "%s, %s" % [mission_title(item[1]),stamp(saved)]
		found.append({"path":path,"site":item[1],"name":title,"saved":saved,"clock":str(data.get("game_clock","")).left(16) if data.get("game_clock","") is String else ""})
	found.sort_custom(func(a, b): return a.saved>b.saved)
	return found.slice(0,KEEP_LIMIT)

func create(title: String) -> String:
	DirAccess.make_dir_recursive_absolute(folder())
	var path := folder()+"%d.json" % int(Time.get_unix_time_from_system()*1000.0)
	while FileAccess.file_exists(path): path = path.get_basename()+"a.json"
	var named := clean(title)
	return path if game.save_game(path,named if not named.is_empty() else default_name()) else ""

func overwrite(path: String, title: String) -> bool:
	return game.save_game(path,clean(title))

# Pārdēvē: nolasa failu, nomaina nosaukumu un pārraksta atomāri.
func rename(path: String, title: String) -> bool:
	var named := clean(title)
	if named.is_empty(): return false
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))!=OK or not parser.data is Dictionary: return false
	var data: Dictionary = parser.data
	if data.get("name","")==named: return true
	data["name"] = named
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file==null: return false
	file.store_string(JSON.stringify(data))
	file.close()
	return DirAccess.rename_absolute(path+".tmp",path)==OK

func remove(path: String) -> bool:
	return FileAccess.file_exists(path) and DirAccess.remove_absolute(path)==OK

func build() -> void:
	layer = CanvasLayer.new()
	layer.layer = 40 if game!=null else 130 # misiju izvēlnes logs ir virs izvēlnes (100)
	add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(0,0,0,0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(centre)
	panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06,0.10,0.09,0.96)
	style.set_content_margin_all(16)
	style.border_width_left = 3
	style.border_color = Color("c6ae73")
	panel.add_theme_stylebox_override("panel",style)
	centre.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	panel.add_child(box)
	heading = text_label("SAGLABĀJUMI",26)
	box.add_child(heading)
	new_row = HBoxContainer.new()
	box.add_child(new_row)
	new_name = LineEdit.new()
	new_name.max_length = NAME_LIMIT
	new_name.custom_minimum_size.x = 520
	new_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_name.text_submitted.connect(func(_text): save_new())
	new_row.add_child(new_name)
	var add := Button.new()
	add.text = "Saglabāt kā jaunu"
	add.pressed.connect(save_new)
	new_row.add_child(add)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(900,330)
	box.add_child(scroll)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	note = text_label("",15)
	box.add_child(note)
	var shut := Button.new()
	shut.text = "Aizvērt (Esc)"
	shut.pressed.connect(close)
	box.add_child(shut)
	layer.hide()

func showing() -> bool:
	return layer!=null and layer.visible

# save_mode: true — saglabāšanas logs (F5), false — ielādes logs (F9, izvēlnes poga).
func open(save_mode: bool) -> void:
	if layer==null: build()
	saving = save_mode and game!=null and game.can_save()
	if save_mode and not saving:
		if game!=null: game.message("Šobrīd saglabāt nevar.")
		return
	if game!=null:
		if not showing(): resume = game.playing()
		game.paused = true
	if game==null or not game.test_mode: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	layer.show()
	heading.text = "SAGLABĀT MISIJU" if saving else "IELĀDĒT SAGLABĀJUMU — visas misijas"
	new_row.visible = saving
	new_name.text = default_name()
	armed = ""
	refresh("Nosaukumu var mainīt: ieraksti jaunu un nospied Enter." )
	if saving:
		new_name.grab_focus()
		new_name.select_all()

func close() -> void:
	if not showing(): return
	layer.hide()
	if resume and game!=null:
		game.paused = false
		if not game.test_mode: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	resume = false

func refresh(text: String = "") -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	var list := entries(not saving)
	for entry in list:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation",6)
		var title := LineEdit.new()
		title.text = entry.name
		title.max_length = NAME_LIMIT
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.tooltip_text = "Pārdēvēt: ieraksti jaunu nosaukumu un nospied Enter"
		title.text_submitted.connect(func(value): renamed(entry.path,value))
		title.focus_exited.connect(func(): # bez saraksta pārbūves, lai tajā pašā klikšķī nospiestā poga nepazustu
			if title.text!=entry.name and rename(entry.path,title.text):
				entry.name = clean(title.text)
				note.text = "Pārdēvēts.")
		line.add_child(title)
		var mission: Label = text_label(mission_title(entry.site),14)
		mission.custom_minimum_size.x = 150
		mission.add_theme_color_override("font_color",Color("c6ae73"))
		line.add_child(mission)
		var when: Label = text_label(stamp(entry.saved)+("  ·  spēlē "+entry.clock if entry.clock!="" else ""),14)
		line.add_child(when)
		var load := Button.new()
		load.text = "Ielādēt"
		load.pressed.connect(func(): load_entry(entry.path,entry.site))
		line.add_child(load)
		if saving:
			var over := Button.new()
			over.text = "Pārrakstīt"
			over.pressed.connect(func(): refresh("Saglabāts: „%s”." % title.text if overwrite(entry.path,title.text) else "Neizdevās saglabāt."))
			line.add_child(over)
		var drop := Button.new()
		drop.text = "Tiešām dzēst?" if armed==entry.path else "Dzēst"
		drop.pressed.connect(func(): delete_entry(entry.path,entry.name))
		line.add_child(drop)
		rows.add_child(line)
	if list.is_empty(): rows.add_child(text_label("Saglabājumu vēl nav.",16))
	note.text = text

func save_new() -> void:
	var path := create(new_name.text)
	new_name.text = default_name()
	refresh("Saglabāts." if path!="" else "Neizdevās saglabāt.")

func renamed(path: String, title: String) -> void:
	refresh("Pārdēvēts." if rename(path,title) else "Nosaukums nav mainīts (tukšs vai fails nav nolasāms).")

func delete_entry(path: String, title: String) -> void:
	if armed!=path: # pirmais klikšķis tikai pārjautā
		armed = path
		refresh("Dzēst „%s”? Nospied vēlreiz. Atjaunot nevarēs." % title)
		return
	armed = ""
	refresh("Izdzēsts." if remove(path) else "Neizdevās izdzēst.")

# of — apvidus, kuram saglabājums pieder ("" — demo misija); "-" — pašreizējais.
func load_entry(path: String, of: String = "-") -> void:
	if of=="-": of = site()
	if game!=null and of==game.site:
		resume = false
		layer.hide()
		if not game.load_game(path): open(false)
		return
	# Cita misija (vai pasaules vēl nav): apvidu uzbūvē boot.gd un tad ielādē.
	var boot: Node = host if host!=null else game.get_parent()
	if boot==null or not boot.has_method("load_from"):
		note.text = "Šo saglabājumu var ielādēt no misiju izvēlnes."
		return
	resume = false
	layer.hide()
	boot.load_from.call_deferred(of,path)

func _unhandled_input(event: InputEvent) -> void:
	if showing() and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()

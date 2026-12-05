extends Control
signal launch_requested(load_save: bool)
signal mission_requested(id: String, role: String, moment: String) # vēsturiska misija ar izvēlētu kaujinieku un diennakts brīdi
var chosen_moment := "kresla"
var scenario_button: Button
var roles: Control
var entries: Array
var selected := 0
var heading: Label
var date_label: Label
var story: Label
var order_box: VBoxContainer
var viewer: Control
var viewer_zoom := 1.0
const IMAGE_HEIGHT_SHARE := 0.62 # Karte vai grafiks aizņem ne vairāk kā šo loga augstuma daļu.
var schemes_box: VBoxContainer
var scheme_caption: Label
var plan_text: Label
var sky: TextureRect
var photo: TextureRect
var caption: Label
var location_label: Label
var map: Control
var start: Button
var source: LinkButton
var photo_source: LinkButton
var links: Array[Button] = []
func text(value: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",Color("e5dfcf"))
	return l
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	entries = JSON.parse_string(FileAccess.get_file_as_string("res://assets/history/missions.json"))
	entries.sort_custom(func(a,b):return bool(a.playable) if a.playable!=b.playable else a.sort_date < b.sort_date)
	var bg := ColorRect.new()
	bg.color = Color("111c19")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,28)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation",12)
	margin.add_child(page)
	var top := HBoxContainer.new()
	page.add_child(top)
	var logo := text("MEŽABRĀĻI",32)
	logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(logo)
	var recordings:=Button.new();recordings.text="Ieraksti";top.add_child(recordings);recordings.pressed.connect(func():get_tree().current_scene.open_recordings())
	top.add_child(text("SPĒLĒJAMAS MISIJAS: %d" % entries.filter(func(entry): return entry.playable or not str(entry.get("scenario","")).is_empty()).size(),14))
	page.add_child(HSeparator.new())
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation",26)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)
	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size.x = 310
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(list_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",6)
	list_scroll.add_child(list)
	for i in range(entries.size()):
		var button := Button.new()
		var mission: bool = not str(entries[i].get("scenario","")).is_empty() # vēsturiska misija, ko var spēlēt
		button.text = ("DEMO  " if entries[i].playable else "▶ SPĒLĒJAMA  " if mission else "%02d  " % i)+entries[i].title
		if mission or entries[i].playable: button.add_theme_color_override("font_color",Color("d8e6a8"))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(300,39)
		button.add_theme_font_size_override("font_size",15)
		button.tooltip_text = "Spēlējama" if entries[i].playable or mission else "Vēstures apraksts • demo versijā slēgta"
		button.pressed.connect(select.bind(i))
		links.append(button)
		list.add_child(button)
	var details_scroll := ScrollContainer.new()
	details_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(details_scroll)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation",10)
	details_scroll.add_child(details)
	details_scroll.resized.connect(func(): details.custom_minimum_size.x = details_scroll.size.x-16)
	heading = text("",28); details.add_child(heading)
	date_label = text("",16); details.add_child(date_label)
	var visuals := HBoxContainer.new()
	visuals.add_theme_constant_override("separation",12)
	details.add_child(visuals)
	photo = TextureRect.new()
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	photo.custom_minimum_size = Vector2(400,220)
	photo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	visuals.add_child(photo)
	map = preload("res://scripts/history_map.gd").new()
	map.custom_minimum_size = Vector2(265,220)
	map.entries = entries
	visuals.add_child(map)
	caption = text("",12); caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; details.add_child(caption)
	location_label = text("",13); location_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; details.add_child(location_label)
	story = text("",17); story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; details.add_child(story)
	order_box = VBoxContainer.new(); order_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL; order_box.add_theme_constant_override("separation",8); details.add_child(order_box)
	schemes_box = VBoxContainer.new(); schemes_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL; schemes_box.add_theme_constant_override("separation",8); details.add_child(schemes_box)
	scheme_caption = text("",12); scheme_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; details.add_child(scheme_caption)
	plan_text = text("",15); plan_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; details.add_child(plan_text)
	sky = scheme_rect(); details.add_child(sky)
	page.add_child(HSeparator.new())
	var footer := HBoxContainer.new(); footer.add_theme_constant_override("separation",14); page.add_child(footer)
	start = Button.new(); start.custom_minimum_size = Vector2(460,48); start.pressed.connect(launch_selected); footer.add_child(start)
	scenario_button = Button.new(); scenario_button.custom_minimum_size = Vector2(300,48); scenario_button.text = "▶  SPĒLĒT ŠO MISIJU — izvēlēties kaujinieku"; scenario_button.custom_minimum_size = Vector2(460,48); scenario_button.add_theme_color_override("font_color",Color("d8e6a8")); scenario_button.pressed.connect(open_roles); footer.add_child(scenario_button)
	var load_button := Button.new(); load_button.text = "Ielādēt saglabājumu"; load_button.tooltip_text = "Visu misiju saglabājumi vienā sarakstā"; load_button.pressed.connect(func(): launch_requested.emit(true)); footer.add_child(load_button)
	var settings:=Button.new();settings.text="Iestatījumi";footer.add_child(settings);settings.pressed.connect(func():get_node("/root/UserSettings").open())
	var spacer := Control.new(); spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL; footer.add_child(spacer)
	var quit := Button.new(); quit.text = "Iziet"; quit.pressed.connect(func(): get_tree().quit()); footer.add_child(quit)
	select(0)
func select(index: int) -> void:
	selected = clampi(index,0,entries.size()-1)
	var d: Dictionary = entries[selected]
	heading.text = d.title
	var mission: bool = not str(d.get("scenario","")).is_empty()
	date_label.text = d.date+"  •  "+("SPĒLĒJAMS DEMO" if d.playable else "SPĒLĒJAMA MISIJA" if mission else "PLĀNOTA MISIJA · DEMO VERSIJĀ SLĒGTA")
	photo.texture = load_photo(d.photo)
	caption.text = d.caption
	location_label.text = d.place # avots un koordinātes — missions.json "precision" un pavēles punktā „Vieta”
	story.text = d.summary+"\n\n"+d.get("details","")+"\n\n"+d.objective
	close_viewer()
	for old in order_box.get_children():
		order_box.remove_child(old); old.queue_free()
	# Vēsture un pavēle ir nodalītas: šajā lapā vēsturisko izziņu rāda kā stāstu par notikušo (history_story() no pavēles datu
	# pielikumiem A–H). Spēlējamai misijai pavēli rāda atsevišķi un īsi pēc kaujinieka izvēles (open_brief()); pārējām misijām
	# pilnā pavēle ir zem vēstures.
	var order: Array = d.get("order",[]) if d.get("order") is Array else []
	var cut := history_start(order)
	var storied: bool = d.get("story") is Array and not d.story.is_empty()
	if cut<order.size() or storied:
		var title := text("VĒSTURISKĀ IZZIŅA",21); title.add_theme_color_override("font_color",Color("edca92"))
		order_box.add_child(HSeparator.new()); order_box.add_child(title)
	for block in history_story(d,order,cut): add_order_block(block)
	if mission or d.playable: # spēlējamai misijai lapā no pavēles datiem paliek tikai norādes spēlētājam; pavēli rāda open_brief()
		var showing := false
		for item in order:
			if not item is Dictionary: continue
			if item.get("t","")=="h1": showing = str(item.get("text","")).begins_with("NORĀDES SPĒLĒTĀJAM")
			if showing: add_order_block(item)
	if not mission and not d.playable and cut>0:
		var title := text("PAVĒLE (spēles iecere)",21); title.add_theme_color_override("font_color",Color("edca92"))
		order_box.add_child(HSeparator.new()); order_box.add_child(title)
		for at in range(cut):
			if order[at] is Dictionary: add_order_block(order[at])
		for block in appendix(order,cut,"Kas pavēlē izdomāts"): add_order_block(block)
	for old in schemes_box.get_children():
		schemes_box.remove_child(old); old.queue_free()
	var scheme_list: Array = d.get("schemes",[]) if order.is_empty() or mission else []
	if scheme_list.is_empty() and d.has("scheme") and order.is_empty(): scheme_list = [{"image":d.scheme,"caption":""}]
	for item in scheme_list:
		var tex := load_photo(item.get("image",""))
		if tex==null: continue
		var rect := scheme_rect(); rect.texture = tex; rect.visible = true; schemes_box.add_child(rect)
		var note := text(item.get("caption",""),12); note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; schemes_box.add_child(note)
	scheme_caption.text = d.get("scheme_caption",""); scheme_caption.visible = schemes_box.get_child_count()>0
	sky.texture = load_photo(d.get("sky","")) if order.is_empty() else null; sky.visible = sky.texture!=null
	plan_text.text = d.get("plan_text","") if order.is_empty() else ""; plan_text.visible = not plan_text.text.is_empty()
	map.selected = selected; map.queue_redraw()
	start.disabled = not d.playable
	scenario_button.visible = mission
	start.visible = not mission # spēlējamai misijai rāda tikai tās pogu, nevis „nav pieejama”
	close_roles()
	start.text = "Sākt demo misiju" if d.playable else "Šī misija demo versijā nav pieejama"
	for i in range(links.size()): links[i].modulate = Color("edca92") if i==selected else Color.WHITE
# Pielikuma bloki pēc virsraksta daļas (bez paša „X pielikums. …” virsraksta); tukšs, ja tāda pielikuma nav.
func appendix(order: Array, cut: int, title: String) -> Array:
	var found: Array = []
	var inside := false
	for at in range(cut+1,order.size()):
		if not order[at] is Dictionary: continue
		if str(order[at].get("t",""))=="h2":
			inside = str(order[at].get("text","")).contains(title)
			continue
		if inside: found.append(order[at])
	return found

# Aizzīmes un numurēti punkti → viena rindkopa teikumos. Avota veida zīmes ([F] foto, [A] apraksts, [V] vispārzināms, [?] nav
# zināms) stāstā netiek rādītas. skip — rindas, kas satur kādu no šiem vārdiem, tiek izlaistas (spēles iecere nav vēsture).
func prose(body: String, skip: Array = [], drop: Array = []) -> String:
	var sentences: PackedStringArray = []
	var count := 1 # numerāciju („1. ”, „2. ” …) noņem tikai tad, ja skaitlis ir kārtas numurs — „1949. gada” paliek
	var tagged := RegEx.create_from_string("^\\[[A-Z?]\\]\\s*")
	for raw in body.split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("•"): line = line.substr(1).strip_edges()
		if line.begins_with("%d. " % count):
			line = line.substr(("%d. " % count).length())
			count += 1
		line = tagged.sub(line,"")
		if line.is_empty() or drop.has(line): continue
		var unwanted := false
		for word in skip:
			if line.contains(word): unwanted = true
		if unwanted: continue
		if not (line.ends_with(".") or line.ends_with("!") or line.ends_with("?") or line.ends_with(":")): line += "."
		sentences.append(line)
	return " ".join(sentences)

# Vēsturiskā izziņa kā stāsts: kas notika (spēki, norise, iznākums), kas par to vēl zināms, kas nav zināms, ko rāda
# fotogrāfijas un liecības; beigās uzziņai — laikapstākļi, kartes, avoti. Teksts ir tas pats, kas pavēles datu pielikumos A–G
# (nekas nav pielikts klāt), tikai bez pavēles formas; pielikums H („Kas pavēlē izdomāts”) uz vēsturi neattiecas.
const NOT_HISTORY := ["(iecere)","spēles iecere","Skat. kopīgās"]
const NO_NEWS := ["Nav zināmi.","Nav.","Publicētajos avotos ziņu nav."]
func history_story(d: Dictionary, order: Array, cut: int) -> Array:
	var blocks: Array = []
	if cut>=order.size() and not (d.get("story") is Array and not d.story.is_empty()): return blocks
	# Ja misijai ir uzrakstīts pilns stāstījums (missions.json "story" — rindkopas pēc avotiem, tools/stories.py), rāda to;
	# no pielikumiem tad paliek tikai fotogrāfiju liecības un uzziņas. Citādi — fakti no pielikumiem, salikti teikumos.
	var written: Array = d.get("story",[]) if d.get("story") is Array else []
	if not written.is_empty():
		for paragraph in written: blocks.append({"t":"text","text":str(paragraph)})
		var named: PackedStringArray = []
		for source in d.get("story_sources",[]):
			if source is Dictionary: named.append("• %s — %s" % [str(source.get("title","")),str(source.get("url",""))])
		if not named.is_empty():
			blocks.append({"t":"h3","text":"Stāstījuma avoti"})
			blocks.append({"t":"text","text":"\n".join(named)})
		blocks.append_array(history_reference(order,cut))
		return blocks
	var happened: PackedStringArray = []
	for part in appendix(order,cut,"Vēsturiskie spēki un dalībnieki"):
		if str(part.get("t",""))=="h3": break # tālāk — sīkāk pa tēmām
		if str(part.get("t",""))=="text": happened.append(prose(str(part.text),NOT_HISTORY))
	for part in appendix(order,cut,"Vēsturiskā norise un iznākums"):
		if str(part.get("t",""))=="text": happened.append(prose(str(part.text),NOT_HISTORY))
	var outcome := str(d.get("debrief",{}).get("vesturiski",{}).get("iznakums","")) if d.get("debrief") is Dictionary else ""
	if not outcome.is_empty(): happened.append(prose(outcome))
	blocks.append({"t":"h2","text":"Kas notika"})
	for paragraph in happened:
		if not paragraph.is_empty(): blocks.append({"t":"text","text":paragraph})
	var details: Array = []
	var deeper := false
	var heading := ""
	for part in appendix(order,cut,"Vēsturiskie spēki un dalībnieki"):
		if str(part.get("t",""))=="h3":
			deeper = true
			heading = str(part.text)
		elif deeper and str(part.get("t",""))=="text":
			var paragraph := prose(str(part.text),NOT_HISTORY,NO_NEWS)
			if paragraph.is_empty(): continue
			if heading.begins_with("Iecere"): paragraph = "Partizānu iecere, spriežot pēc notikumu gaitas: "+paragraph.replace(" Formulēts pēc notikumu gaitas.","")
			details.append({"t":"text","text":paragraph})
	if not details.is_empty():
		blocks.append({"t":"h2","text":"Kas par to vēl zināms"})
		blocks.append_array(details)
	var unknown: PackedStringArray = []
	for part in appendix(order,cut,"Avotu raksturs un nezināmais"):
		if str(part.get("t",""))=="text": unknown.append(prose(str(part.text),["Skat. kopīgās"]))
	if not "".join(unknown).is_empty():
		blocks.append({"t":"h2","text":"Kas nav zināms"})
		for paragraph in unknown:
			if not paragraph.is_empty(): blocks.append({"t":"text","text":paragraph})
	blocks.append_array(history_reference(order,cut))
	return blocks

# Uzziņu daļa zem stāsta: ko rāda fotogrāfijas un liecības (apģērbs, bruņojums), laikapstākļi, kartes, avoti.
func history_reference(order: Array, cut: int) -> Array:
	var blocks: Array = []
	var seen: Array = []
	var topic := ""
	for part in appendix(order,cut,"Apģērbs un bruņojums"):
		if str(part.get("t",""))=="h3": topic = str(part.text)
		elif str(part.get("t",""))=="text":
			var paragraph := prose(str(part.text))
			if not paragraph.is_empty(): seen.append({"t":"text","text":(topic+": " if not topic.is_empty() else "")+paragraph})
	if not seen.is_empty():
		blocks.append({"t":"h2","text":"Ko rāda fotogrāfijas un liecības"})
		blocks.append_array(seen)
	for pair in [["Laikapstākļi un debess","Laikapstākļi un debess tajās dienās"],["Vēsturiskās kartes un fotogrāfijas","Kartes un fotogrāfijas"],["pielikums. Avoti","Avoti"]]:
		var parts := appendix(order,cut,pair[0])
		if parts.is_empty(): continue
		blocks.append({"t":"h2","text":pair[1]})
		blocks.append_array(parts)
	return blocks

# Kur pavēles blokos sākas vēsturiskā daļa (virsraksts „PIELIKUMI”); ja tādas nav — viss ir pavēle.
func history_start(order: Array) -> int:
	for index in range(order.size()):
		if order[index] is Dictionary and order[index].get("t","")=="h1" and str(order[index].get("text","")).begins_with("PIELIKUMI"): return index
	return order.size()

func entry_by_id(id: String) -> Dictionary:
	for entry in entries:
		if entry.get("id","")==id or entry.get("scenario","")==id: return entry
	return {}

# --- Pavēles bloki (missions.json lauks "order") ---
func add_order_block(block: Dictionary, target: Control = null) -> void:
	if target==null: target = order_box
	var kind := str(block.get("t",""))
	if kind=="h1":
		target.add_child(HSeparator.new())
		var h := text(str(block.get("text","")),21); h.add_theme_color_override("font_color",Color("edca92")); target.add_child(h)
	elif kind=="h2":
		var h2 := text(str(block.get("text","")),17); h2.add_theme_color_override("font_color",Color("f3eee0")); h2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; target.add_child(h2)
	elif kind=="h3":
		var h3 := text(str(block.get("text","")).to_upper(),12); h3.add_theme_color_override("font_color",Color("a9b2a4")); target.add_child(h3)
	elif kind=="text":
		var body := text(str(block.get("text","")),15); body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; target.add_child(body)
	elif kind=="image":
		var tex := load_photo(str(block.get("image","")))
		if tex==null: return
		var note := str(block.get("caption",""))
		target.add_child(fitted_rect(tex,note))
		var label := text(note+"  ·  klikšķis atver lielāku",12); label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; target.add_child(label)
	elif kind=="steps" and block.get("frames") is Array:
		var player := steps_player(block.frames)
		if player!=null: target.add_child(player)

func max_image_height() -> float:
	return maxf(240.0,get_viewport_rect().size.y*IMAGE_HEIGHT_SHARE)

# Attēls, kas ietilpst loga augstumā; klikšķis atver pilnu izmēru.
func fitted_rect(tex: Texture2D, title: String) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	var available := order_box.size.x if order_box.size.x>320.0 else maxf(320.0,get_viewport_rect().size.x-420.0)
	var aspect := float(tex.get_width())/float(maxi(tex.get_height(),1))
	var height := minf(max_image_height(),available/aspect)
	r.custom_minimum_size = Vector2(height*aspect,height)
	r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	r.tooltip_text = "Klikšķis — atvērt lielāku"
	r.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT: open_viewer(r.texture,title))
	return r

# Izpildes soļi: kadri pa vienam ar parakstu; atskaņošana ar taimeri.
func steps_player(frames: Array) -> Control:
	var valid: Array = frames.filter(func(f): return f is Dictionary and FileAccess.file_exists(str(f.get("image",""))))
	if valid.is_empty(): return null
	var first := load_photo(str(valid[0].image))
	if first==null: return null
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",6)
	var rect := fitted_rect(first,"Izpildes soļi")
	box.add_child(rect)
	var bar := HBoxContainer.new(); bar.add_theme_constant_override("separation",8); box.add_child(bar)
	var prev := Button.new(); prev.text = "◀"; prev.tooltip_text = "Iepriekšējais solis"; prev.custom_minimum_size = Vector2(44,36); bar.add_child(prev)
	var play := Button.new(); play.text = "▶ Atskaņot"; play.custom_minimum_size = Vector2(130,36); bar.add_child(play)
	var next := Button.new(); next.text = "▶"; next.tooltip_text = "Nākamais solis"; next.custom_minimum_size = Vector2(44,36); bar.add_child(next)
	var counter := text("",13); bar.add_child(counter)
	var title := text("",17); title.add_theme_color_override("font_color",Color("edca92")); title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; box.add_child(title)
	var note := text("",15); note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; box.add_child(note)
	var timer := Timer.new(); timer.wait_time = 2.6; box.add_child(timer)
	var state := {"i":0,"cache":{0:first}}
	var show_frame := func(index: int, fade: bool):
		state.i = clampi(index,0,valid.size()-1)
		if not state.cache.has(state.i): state.cache[state.i] = load_photo(str(valid[state.i].image))
		if state.cache[state.i]!=null: rect.texture = state.cache[state.i]
		title.text = str(valid[state.i].get("title",""))
		note.text = str(valid[state.i].get("text",""))
		counter.text = "%d / %d" % [state.i,valid.size()-1]
		if fade:
			rect.modulate.a = 0.35
			rect.create_tween().tween_property(rect,"modulate:a",1.0,0.45)
	var halt := func():
		timer.stop(); play.text = "▶ Atskaņot"
	prev.pressed.connect(func(): halt.call(); show_frame.call(state.i-1,false))
	next.pressed.connect(func(): halt.call(); show_frame.call(state.i+1,true))
	play.pressed.connect(func():
		if not timer.is_stopped(): halt.call(); return
		if state.i>=valid.size()-1: show_frame.call(0,false)
		play.text = "❚❚ Pauze"; timer.start())
	timer.timeout.connect(func():
		if state.i>=valid.size()-1: halt.call()
		else: show_frame.call(state.i+1,true))
	show_frame.call(0,false)
	return box

# Pilna izmēra skatītājs: ritināšana, vilkšana ar peli, tālummaiņa; Esc aizver.
func open_viewer(tex: Texture2D, title: String) -> void:
	close_viewer()
	if tex==null: return
	viewer_zoom = 1.0
	viewer = Control.new()
	viewer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewer.mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new(); shade.color = Color(0.04,0.07,0.06,0.97); shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); viewer.add_child(shade)
	var margin := MarginContainer.new(); margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,16)
	viewer.add_child(margin)
	var column := VBoxContainer.new(); column.add_theme_constant_override("separation",8); margin.add_child(column)
	var bar := HBoxContainer.new(); bar.add_theme_constant_override("separation",8); column.add_child(bar)
	var label := text(title,14); label.size_flags_horizontal = Control.SIZE_EXPAND_FILL; label.clip_text = true; bar.add_child(label)
	var smaller := Button.new(); smaller.text = "−"; smaller.tooltip_text = "Samazināt"; smaller.custom_minimum_size = Vector2(40,34); bar.add_child(smaller)
	var bigger := Button.new(); bigger.text = "+"; bigger.tooltip_text = "Palielināt"; bigger.custom_minimum_size = Vector2(40,34); bar.add_child(bigger)
	var close := Button.new(); close.text = "Aizvērt (Esc)"; bar.add_child(close)
	var scroll := ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL; column.add_child(scroll)
	var big := TextureRect.new(); big.texture = tex; big.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; big.stretch_mode = TextureRect.STRETCH_SCALE
	big.custom_minimum_size = Vector2(tex.get_size()); big.mouse_filter = Control.MOUSE_FILTER_PASS; big.mouse_default_cursor_shape = Control.CURSOR_DRAG
	scroll.add_child(big)
	var rescale := func(factor: float):
		viewer_zoom = clampf(viewer_zoom*factor,0.4,3.0)
		big.custom_minimum_size = Vector2(tex.get_size())*viewer_zoom
	smaller.pressed.connect(func(): rescale.call(0.8))
	bigger.pressed.connect(func(): rescale.call(1.25))
	close.pressed.connect(close_viewer)
	big.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			scroll.scroll_horizontal -= int(event.relative.x); scroll.scroll_vertical -= int(event.relative.y))
	add_child(viewer)

func close_viewer() -> void:
	if is_instance_valid(viewer): viewer.queue_free()
	viewer = null

func _input(event: InputEvent) -> void:
	if is_instance_valid(viewer) and event.is_action_pressed("ui_cancel"):
		close_viewer()
		get_viewport().set_input_as_handled()

# Demo misija: vispirms pavēle, misiju sāk tās poga „Sākt misiju”.
func launch_selected() -> void:
	if entries[selected].playable: open_brief(entries[selected],{})

# Kaujinieki, kurus šajā misijā drīkst izvēlēties (roster, izvelams=true): [{"iesauka","ierocis","grupa"}].
func role_choices(d: Dictionary) -> Array:
	var list: Array = []
	var roster: Dictionary = d.get("roster",{}) if d.get("roster") is Dictionary else {}
	for unit in roster.get("grupas",[]):
		for member in unit.get("dalibnieki",[]):
			if member.get("izvelams",false): list.append({"iesauka":member.iesauka,"ierocis":roster.get("ierocu_nosaukumi",{}).get(member.ieroci[0],member.ieroci[0]),"grupa":unit.nosaukums})
	return list

# Tēla izvēle pirms misijas: spēlētājs ir ierindas kaujinieks, komandieri nav izvēlami.
func open_roles() -> void:
	close_roles()
	var d: Dictionary = entries[selected]
	var choices := role_choices(d)
	if choices.is_empty(): return
	roles = Control.new()
	roles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	roles.mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new(); shade.color = Color(0.04,0.07,0.06,0.94); shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); roles.add_child(shade)
	# Ritināms, ja sastāvs neietilpst ekrānā (Kabilē 6 grupas, 20 vīru); ja ietilpst — centrā.
	var scroll := ScrollContainer.new(); scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; roles.add_child(scroll)
	var centre := CenterContainer.new(); centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL; centre.size_flags_vertical = Control.SIZE_EXPAND_FILL; scroll.add_child(centre)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",10); centre.add_child(box)
	box.add_child(text(d.title+" — kurš tu būsi?",26))
	var kabile := str(d.get("scenario",""))=="kabile"
	var note := text("Tu esi ierindas kaujinieks, nevis komandieris. Ja tavs kaujinieks krīt, vari turpināt cita izvēlama kaujinieka vietā.\n"+("Apvidus: Kabile pēc 1945. g. kartes un mūsdienu ēku kontūrām. Līdz pagastmājai no sākuma vietas ir ap 300 m. Saglabāšanas vēl nav." if kabile else "Apvidus: Kliģene pēc mūsdienu kartes. Līdz ciemam no sākuma vietas ir ap 650 m."),14)
	box.add_child(note)
	# Diennakts brīdis: stunda avotos nav minēta, tāpēc izvēlas spēlētājs. Debess un laikapstākļi — tās dienas vēsturiskie.
	box.add_child(text("Sākums: avotos — „agrs rīts”; 05.40 ir spēles pieņēmums." if kabile else "Kad sākt? Akcijas stunda avotos nav minēta — zināms tikai datums, 1949. gada 20. augusts.",14))
	var times := HBoxContainer.new(); times.add_theme_constant_override("separation",8); box.add_child(times)
	var moments: Dictionary = moments_for(d)
	if not moments.has(chosen_moment): chosen_moment = str(moments.keys()[0])
	var group := ButtonGroup.new()
	for key in moments:
		var pick := Button.new()
		pick.toggle_mode = true
		pick.button_group = group
		pick.text = moments[key].title
		pick.button_pressed = key==chosen_moment
		pick.custom_minimum_size = Vector2(180,36)
		pick.pressed.connect(func(): chosen_moment = key)
		times.add_child(pick)
	# Pilns vienības sastāvs pa grupām: katrai grupai sava sleja ar uzdevumu; komandieri ir redzami, bet nav izvēlami.
	var roster: Dictionary = d.get("roster",{}) if d.get("roster") is Dictionary else {}
	var gun_names: Dictionary = roster.get("ierocu_nosaukumi",{})
	box.add_child(text("VIENĪBAS SASTĀVS — izvēlies savu kaujinieku",15))
	# Daudz grupu (Kabilē seši): šaurākas slejas, kas pārnesas nākamajā rindā (HFlowContainer).
	var groups: Array = roster.get("grupas",[])
	var wide := 380.0 if groups.size()<=3 else 300.0
	var columns := HFlowContainer.new(); columns.add_theme_constant_override("h_separation",14); columns.add_theme_constant_override("v_separation",10); box.add_child(columns)
	columns.custom_minimum_size.x = minf(get_viewport_rect().size.x-80.0,groups.size()*(wide+14.0))
	for unit in groups:
		var column := VBoxContainer.new(); column.custom_minimum_size.x = wide; column.add_theme_constant_override("separation",6); columns.add_child(column)
		var head := text("%s (%d)" % [str(unit.nosaukums).to_upper(),unit.get("dalibnieki",[]).size()],18 if groups.size()<=3 else 15); head.add_theme_color_override("font_color",Color("edca92")); head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; head.custom_minimum_size.x = wide; column.add_child(head)
		var task := text(str(unit.uzdevums).left(1).to_upper()+str(unit.uzdevums).substr(1)+".",12); task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; task.custom_minimum_size = Vector2(wide,84 if groups.size()<=3 else 64); task.modulate = Color(1,1,1,0.75); column.add_child(task)
		for member in unit.get("dalibnieki",[]):
			var guns := " un ".join(member.ieroci.map(func(code): return str(gun_names.get(code,code))))
			if not member.get("ekipejums",[]).is_empty(): guns += " + "+", ".join(member.ekipejums) # 0.99.35: piem., vadu griezējs
			var rank := "vienības komandieris" if member.iesauka==roster.get("komandieris","") else "grupas vecākais" if member.iesauka==unit.vecakais else "kaujinieks"
			var button := Button.new()
			button.name = "Role_"+str(member.iesauka)
			button.custom_minimum_size = Vector2(wide,52 if groups.size()<=3 else 46)
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			if member.get("izvelams",false):
				button.text = "▶ „%s” — %s\n     %s" % [member.iesauka,rank,guns]
				if member.has("vieta"): # kuru ceļu šis kaujinieks sedz (roster "vieta"; scenario.gd, COVER_SIDE)
					button.text += "\n     Vieta: %s" % member.vieta
					button.custom_minimum_size.y = 72
				var choice := {"iesauka":member.iesauka,"ierocis":gun_names.get(member.ieroci[0],member.ieroci[0]),"grupa":unit.nosaukums}
				button.pressed.connect(func(): open_brief(d,choice))
			else:
				button.text = "„%s” — %s · nav izvēlams\n     %s" % [member.iesauka,rank,guns]
				if member.has("vieta"):
					button.text += "\n     Vieta: %s" % member.vieta
					button.custom_minimum_size.y = 72
				button.disabled = true
			column.add_child(button)
	var back := Button.new(); back.text = "Atpakaļ"; back.pressed.connect(close_roles); box.add_child(back)
	add_child(roles)

# Pavēle pirms kaujas piecos punktos (uzbūve pēc STANAG 2014; pašā pavēlē tas nav minēts): 1. Situācija, 2. Uzdevums, 3. Izpilde, 4. Nodrošinājums,
# 5. Vadība un sakari — ar manevru shēmām un soļu kartēm. Bloki ir missions.json laukā "order" no virsraksta „1. SITUĀCIJA”
# līdz „PIELIKUMI” (vēsturiskā daļa un atsauces paliek misijas lapā). Šeit tikai pielāgo: kartes parakstam nogriež norādi uz
# pamatni, sākuma laiku ieliek pēc izvēlētā brīža un pie uzdevumiem apakšvienībām pieliek rindu par izvēlēto kaujinieku.
# choice ir izvēlētais kaujinieks vai {} misijai bez kaujinieku izvēles.
func brief_blocks(d: Dictionary, choice: Dictionary, moment_title: String) -> Array:
	var order: Array = d.get("order",[]) if d.get("order") is Array else []
	var roster: Dictionary = d.get("roster",{}) if d.get("roster") is Dictionary else {}
	var names: Dictionary = roster.get("ierocu_nosaukumi",{})
	var blocks: Array = []
	var inside := false
	var tasks := false
	for item in order:
		if not item is Dictionary: continue
		var block: Dictionary = item.duplicate(true)
		var kind := str(block.get("t",""))
		var words := str(block.get("text",""))
		if kind=="h1" and words.begins_with("1. SITU"): inside = true
		if kind=="h1" and words.begins_with("PIELIKUMI"): break
		if not inside: continue
		if kind=="image": block.caption = str(block.get("caption","")).get_slice(" Pamatne",0)
		if kind=="text" and words.begins_with("• Sākums") and not moment_title.is_empty():
			block.text = "• Sākums: %s.%s" % [moment_title,words.substr(words.find("\n")) if words.contains("\n") else ""]
		blocks.append(block)
		if kind=="h2": tasks = words.contains("Uzdevumi apakšvienībām")
		elif kind=="text" and tasks and not choice.is_empty():
			tasks = false
			for unit in roster.get("grupas",[]):
				for member in unit.get("dalibnieki",[]):
					if member.iesauka!=choice.iesauka: continue
					var own := "TU — „%s”, %s; ierocis: %s." % [choice.iesauka,str(unit.nosaukums).to_lower()," un ".join(member.ieroci.map(func(code): return str(names.get(code,code))))]
					if not member.get("ekipejums",[]).is_empty(): own += " Ekipējumā: %s." % ", ".join(member.ekipejums)
					var note := str(member.get("piezime",""))
					if not note.is_empty(): own += " "+note.left(1).to_upper()+note.substr(1)+"."
					blocks.append({"t":"h2","text":own})
	return blocks

# Diennakts brīži pēc misijas scenārija (Kabilē viens — scenario_kabile.gd TIMES).
func moments_for(d: Dictionary) -> Dictionary:
	if str(d.get("scenario",""))=="kabile": return preload("res://scripts/scenario_kabile.gd").TIMES
	return preload("res://scripts/scenario.gd").MOMENTS

func open_brief(d: Dictionary, choice: Dictionary) -> void:
	close_roles()
	var moments: Dictionary = moments_for(d)
	if not moments.has(chosen_moment): chosen_moment = str(moments.keys()[0])
	roles = Control.new()
	roles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	roles.mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new(); shade.color = Color(0.04,0.07,0.06,0.97); shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); roles.add_child(shade)
	var margin := MarginContainer.new(); margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right"]: margin.add_theme_constant_override("margin_"+edge,90)
	for edge in ["top","bottom"]: margin.add_theme_constant_override("margin_"+edge,22)
	roles.add_child(margin)
	var box := VBoxContainer.new(); box.add_theme_constant_override("separation",8); margin.add_child(box)
	box.add_child(text("PAVĒLE",30))
	box.add_child(text("%s · %s · %s" % [d.title,d.date,d.place],15))
	box.add_child(HSeparator.new())
	var scroll := ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; box.add_child(scroll)
	var page := VBoxContainer.new(); page.size_flags_horizontal = Control.SIZE_EXPAND_FILL; page.add_theme_constant_override("separation",3); scroll.add_child(page)
	var mission: bool = not str(d.get("scenario","")).is_empty()
	for block in brief_blocks(d,choice,str(moments[chosen_moment].title).get_slice(" (",0) if mission else ""): add_order_block(block,page)
	var note := str(d.get("brief",{}).get("piezime","")) if d.get("brief") is Dictionary else ""
	if not note.is_empty():
		var small := text(note,12); small.modulate = Color(1,1,1,0.6); small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; box.add_child(small)
	box.add_child(HSeparator.new())
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation",14); box.add_child(row)
	var go := Button.new(); go.name = "StartMission"; go.text = "Sākt misiju"; go.custom_minimum_size = Vector2(360,48); go.add_theme_color_override("font_color",Color("d8e6a8"))
	go.pressed.connect(func():
		close_roles()
		if mission: mission_requested.emit(str(d.scenario),str(choice.iesauka),chosen_moment)
		else: launch_requested.emit(false))
	row.add_child(go)
	var back := Button.new(); back.text = "Atpakaļ — izvēlēties citu kaujinieku" if mission else "Atpakaļ"; back.custom_minimum_size.y = 48; back.pressed.connect(open_roles if mission else close_roles); row.add_child(back)
	add_child(roles)
	go.grab_focus()

func close_roles() -> void:
	if is_instance_valid(roles): roles.queue_free()
	roles = null
static func scheme_rect() -> TextureRect:
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_FIT_HEIGHT_PROPORTIONAL
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.visible = false
	return r
static func load_photo(path: String) -> Texture2D:
	if path.is_empty() or not FileAccess.file_exists(path): return null
	var im := Image.new()
	if im.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))!=OK: return null
	return ImageTexture.create_from_image(im)

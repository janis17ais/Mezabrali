extends Node
var browser: Control
var loading: Control
var status: Label
var progress: ProgressBar
var game: Node3D
var busy := false
var music: AudioStreamPlayer
var load_photo: TextureRect # ielādes ekrāna foto, apakšvirsraksts un paraksts — pēc ielādējamās misijas (show_loading())
var load_sub: Label
var load_credit: Label
var menu_saves: Node # saglabājumu logs misiju izvēlnē (saves.gd bez spēles pasaules)
func _ready() -> void:
	get_window().title = "Mežabrāļi · Demo "+preload("res://scripts/version.gd").NUMBER
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--export-replay="): export_video(value.trim_prefix("--export-replay=")); return
	music=AudioStreamPlayer.new();music.name="MenuMusic";add_child(music)
	var song:=AudioStreamOggVorbis.load_from_file("res://assets/audio/vilki_bunkurs13.ogg")
	if song!=null:song.loop=true;music.stream=song;music.volume_db=-12;music.play()
	var layer := CanvasLayer.new(); layer.layer = 100; add_child(layer)
	browser = preload("res://scripts/mission_browser.gd").new(); layer.add_child(browser)
	menu_saves = preload("res://scripts/saves.gd").new(); menu_saves.host = self; add_child(menu_saves)
	# Izvēlnes poga „Ielādēt saglabājumu”: visu misiju saglabājumu saraksts; pasauli būvē tikai pēc izvēles (load_from()).
	browser.launch_requested.connect(func(load_save: bool):
		if load_save: menu_saves.open(false)
		else: launch(false))
	browser.mission_requested.connect(func(id: String, role: String, moment: String): launch(false,id,role,moment))
	loading = Control.new(); loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); layer.add_child(loading)
	var bg := ColorRect.new(); bg.color = Color("111513"); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); loading.add_child(bg)
	var photo := TextureRect.new(); photo.texture = browser.load_photo("res://assets/history/apuznieki.jpg")
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); photo.modulate = Color(0.44,0.42,0.35,1); loading.add_child(photo); load_photo = photo
	var title := Label.new(); title.text = "MEŽABRĀĻI"; title.add_theme_font_size_override("font_size",82); title.position = Vector2(65,390); loading.add_child(title)
	var sub := Label.new(); sub.text = "MISIJU IZVĒLNE"; sub.add_theme_font_size_override("font_size",22); sub.position = Vector2(72,490); loading.add_child(sub); load_sub = sub
	status = Label.new(); status.position = Vector2(72,566); status.text = "Atver vēstures arhīvu…"; loading.add_child(status)
	progress = ProgressBar.new(); progress.position = Vector2(72,603); progress.size = Vector2(480,5); progress.show_percentage = false; loading.add_child(progress)
	var credit := Label.new(); credit.position = Vector2(72,646); credit.text = "Kabiles grupas nometne, 1945./1946. gada ziema. TSDC / LNPA."; credit.add_theme_font_size_override("font_size",13); credit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; credit.custom_minimum_size.x = 900; loading.add_child(credit); load_credit = credit
	await get_tree().process_frame
	await get_tree().process_frame
	if "--capture" in OS.get_cmdline_user_args() and not "--no-shots" in OS.get_cmdline_user_args(): # --no-shots: bez ekrānuzņēmumiem (headless simulācijas)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://title-preview.png")
		loading.hide()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://missions-preview.png")
		browser.select(9)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://history-preview.png")
	if "--test" in OS.get_cmdline_user_args() or "--capture" in OS.get_cmdline_user_args(): launch(false)
	else:
		loading.hide()
		# Izstrādes pārbaudei: --load-save=<apvidus>|<fails> uzreiz ielādē saglabājumu (tas pats ceļš, ko sauc saraksta poga „Ielādēt”).
		if "--open-saves" in OS.get_cmdline_user_args(): menu_saves.open(false) # izstrādes kadram
		# 0.99.19: --view-site=kabile — Kabiles apvidus apskate bez akcijas (Kabile-apskate.cmd), kamēr akcija nav gatava.
		if "--view-site=kabile" in OS.get_cmdline_user_args(): launch(false,"kabile-skats")
		for value in OS.get_cmdline_user_args():
			if value.begins_with("--load-save="): load_from(value.trim_prefix("--load-save=").get_slice("|",0),value.trim_prefix("--load-save=").get_slice("|",1))
# Video veidošanas process (video_export.gd): bez izvēlnes un mūzikas ielādē pasauli, atskaņo ierakstu un aizveras.
# Izejas kods 3 — ieraksts neder šai versijai vai misijai. Pasauli ielādē uzreiz, lai video sākumā būtu tikai daži melni kadri.
func export_video(path: String) -> void:
	get_window().title = "Mežabrāļi — top video, neaizver šo logu"
	var layer := CanvasLayer.new(); layer.layer = 200; add_child(layer)
	var black := ColorRect.new(); black.color = Color.BLACK; black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); layer.add_child(black)
	var options := {"view":0,"camera":[],"role":"","moment":""}
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--export-view="): options.view = clampi(int(value.get_slice("=",1)),0,4)
		elif value.begins_with("--export-role="): options.role = value.get_slice("=",1)
		elif value.begins_with("--export-moment="): options.moment = value.get_slice("=",1)
		elif value.begins_with("--export-camera="):
			for part in value.get_slice("=",1).split(","):
				if part.is_valid_float(): options.camera.append(float(part))
	game = load("res://main.tscn").instantiate(); add_child(game) # apvidu spēle nolasa pati no --site=
	await get_tree().process_frame
	var fine := true
	if not game.site.is_empty():
		if not options.moment.is_empty(): game.scenario.moment = options.moment
		fine = game.scenario.start(options.role)
	if fine: game.started = true; fine = game.replay.load_recording(path)
	if not fine: get_tree().quit(3); return
	game.replay.begin_export(options.view,options.camera)
	black.queue_free()

func show_missions() -> void:
	if busy: return
	if game!=null: game.paused = true; game.menu.hide()
	browser.show(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
# Ielādē saglabājumu no jebkuras misijas: uzbūvē tās apvidu (ja ielādēts cits vai nav neviena) un tad ielādē failu.
func load_from(site: String, path: String) -> void:
	await launch(false,site,"","",path)

func launch(load_save: bool, mission: String = "", role: String = "", moment: String = "", save_file: String = "") -> void:
	if busy: return
	busy = true; browser.hide(); show_loading(mission); status.text = "Ielādē misijas modeļus…"; progress.value = 10
	await get_tree().process_frame
	await get_tree().process_frame
	# Katrai misijai savs apvidus: ja ielādēts cits, pasaule jābūvē no jauna.
	var wanted := "kligene" if mission=="kligene" else "kabile" if mission in ["kabile","kabile-skats"] else ""
	if game!=null and game.site!=wanted:
		game.queue_free()
		game = null
		await get_tree().process_frame
	if game==null:
		ResourceLoader.load_threaded_request("res://main.tscn")
		var values := []
		while ResourceLoader.load_threaded_get_status("res://main.tscn",values)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if not values.is_empty(): progress.value = 10+values[0]*60
			await get_tree().process_frame
		var scene = ResourceLoader.load_threaded_get("res://main.tscn")
		status.text = "Veido mežu, reljefu un patruļas…"; progress.value = 75
		await get_tree().process_frame
		await get_tree().process_frame
		game = scene.instantiate(); game.site = wanted; add_child(game)
	else:
		if not load_save and mission.is_empty() and save_file.is_empty(): game.reset_mission()
	progress.value = 100
	if not game.test_mode and not "--capture" in OS.get_cmdline_user_args():
		if not save_file.is_empty():
			status.text = "Ielādē saglabājumu…"
			await get_tree().process_frame
			await get_tree().process_frame
			var loaded: bool = game.load_game(save_file)
			print("LOAD_FROM ",mission," ",loaded," site=",game.site," paused=",game.paused," role=",game.scenario.role if not game.site.is_empty() else "-")
			if not loaded: game.saves.open(false)
		elif load_save: game.saves.open(false)
		elif mission=="kabile-skats": game.start_or_resume()
		elif not mission.is_empty():
			# Vēsturiskā misija: savējo kaujinieku modeļu izveide aizņem dažas sekundes.
			status.text = "Sagatavo misijas kaujiniekus…"
			await get_tree().process_frame
			await get_tree().process_frame
			if not moment.is_empty(): game.scenario.moment = moment
			if game.scenario.start(role): game.start_or_resume()
			else: game.reset_mission(); game.start_or_resume()
		else: game.start_or_resume()
	loading.hide(); busy = false

# Ielādes ekrāns rāda to misiju, ko ielādē: nosaukums, datums, tās foto un foto paraksts (missions.json).
func show_loading(mission: String) -> void:
	var entry: Dictionary = browser.entry_by_id("demo" if mission.is_empty() else mission)
	if not entry.is_empty():
		load_sub.text = "%s  /  %s" % [str(entry.title).to_upper(),str(entry.date)]
		load_credit.text = str(entry.caption)
		var picture: Texture2D = browser.load_photo(str(entry.photo))
		if picture!=null: load_photo.texture = picture
	loading.show()

func open_recordings() -> void:
	if game==null:await launch(false)
	else:browser.hide()
	game.paused=true;game.menu.show();game.replay.show_library()

func _process(_delta: float) -> void:
	if music==null:return
	var audible: bool=busy or game==null or browser.visible or (game.paused and game.menu.visible)
	music.stream_paused=not audible
	if AudioServer.get_bus_index("Music")>=0:music.bus="Music"

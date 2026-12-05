extends Node3D

const VERSION = preload("res://scripts/version.gd").NUMBER
var result_gate = preload("res://scripts/mission_result.gd").new()

const Player = preload("res://scripts/player.gd")
const Guard = preload("res://scripts/guard.gd")
const FARM := Vector3(22, 0, -18)
const BUNKER := FARM + (Vector3(-27, 0, 24) - FARM) * 10.0
# Spēles laukuma robežas; vēsturiskās misijas apvidus (site.gd) iestata savas.
var WORLD_MIN := Vector3(-530, -5, -70)
var WORLD_MAX := Vector3(75, 50, 470)
var nested := false # otra pasaule pārbaužu laikā: pati pārbaudes nepalaiž
var site := "" # "" — demo misijas apvidus; "kligene" — Kliģenes apvidus (jāiestata pirms mezgla pievienošanas ainai)
const START := Vector3(-105, 0.1, 65)
var contacts = preload("res://scripts/contacts.gd").new()
var controls_label: Label
var replay: Node
var saves: Node # saglabājumu saraksts (saves.gd)
var effects: CanvasLayer
var kit: CanvasLayer
var throwables: Node3D
var debrief: Node
var spectator: Node3D
var scenario: Node
var contact_person: Node3D
var farm15 = preload("res://scripts/farm.gd").new()
var art = preload("res://scripts/art.gd").new()
var landscape = preload("res://scripts/landscape.gd").new()
var bunker_interior: Node3D
var wildlife: Node3D
var insects: Node3D # vasaras kukaiņi un bišu stropi (insects.gd)
var weather: Node3D
var squad: Node
var tracks: Node3D
var dog: CharacterBody3D
var weather_label: Label
var sound: Node
var combat: Node
var player: CharacterBody3D
var guards: Array = []
var bushes: Array[Vector3] = []
var doors: Array = []
var documents := false
var result := ""
var started := false
var paused := false
var show_cones := false
var test_mode := false
var save_path := "user://kurjers_v8.json"
var reticle: Label
var hud: Label
var hint: Label
var notice: Label
var notice_time := 0.0
# 0.99.35 (lietotājs: „nākamajam uzdevumam jābūt skaidri redzamam”): uzdevuma josla ekrāna augšā vidū — liels teksts,
# attālums un bulta uz mērķi (pret skata virzienu); jauns uzdevums uz brīdi izceļas.
var objective_panel: PanelContainer
var objective_label: Label
var objective_text := ""
var objective_flash := 0.0
const OBJECTIVE_FLASH := 4.0
const ARROWS := ["↑","↗","→","↘","↓","↙","←","↖"]
var suspicion_bar: ProgressBar
var menu: PanelContainer
var menu_title: Label
var menu_body: Label
var menu_scroll: ScrollContainer
var start_button: Button
var map: Control
var marker: Node3D

func _ready() -> void:
	test_mode = "--test" in OS.get_cmdline_user_args()
	# 0.99.33: lēnā datorā (Kabile, 43 tēli) kadrs ilga ~120 ms, un dzinējs tajā mēģināja panākt līdz 8 fizikas soļiem, kas
	# kadru vēl paildzināja („lavīna”). Ar 4 soļiem pēc ļoti lēna kadra spēle uz brīdi palēninās, nevis iestrēgst.
	if not test_mode: Engine.max_physics_steps_per_frame = 4
	if test_mode:
		save_path = "user://automated_test_save.json"
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--site="): site = value.get_slice("=",1) # izstrādes kadriem un pārbaudēm
	get_window().title = ("Mežabrāļi — Slepenais kurjers · " if site.is_empty() else "Mežabrāļi — Kabiles ieņemšana · " if site=="kabile" else "Mežabrāļi — Kliģenes akcija · ")+VERSION
	if site=="kligene": landscape = preload("res://scripts/site.gd").new()
	if site=="kabile": landscape = preload("res://scripts/site_kabile.gd").new() # 0.99.19: apvidus un pagastmāja (akcija — vēlāk)
	landscape.game = self
	if landscape.has_method("prepare"): landscape.prepare()
	contacts.game = self
	art.game = self
	farm15.game = self
	setup_input()
	build_world()
	player = Player.new()
	player.game = self
	add_child(player)
	player.position = landscape.on_ground(START,0.1)
	sound = preload("res://scripts/sound.gd").new()
	sound.game = self
	add_child(sound)
	combat = preload("res://scripts/combat.gd").new()
	combat.game = self
	add_child(combat)
	add_guard([Vector3(-19, 0, 16), Vector3(-9, 0, 16), Vector3(-9, 0, 26), Vector3(-19, 0, 26)])
	add_guard([Vector3(-8, 0, 3), Vector3(7, 0, 3), Vector3(7, 0, -7), Vector3(-8, 0, -7)])
	add_guard([Vector3(11, 0, -12), Vector3(11, 0, -27), Vector3(31, 0, -27), Vector3(31, 0, -12)])
	if not site.is_empty():
		# Vēsturiskajā misijā pretiniekam ir vairāk vīru: palīgspēku vads (scenario.gd tos novieto un izsauc).
		for extra in range(3): add_guard([Vector3(-30-4*extra, 0, 40), Vector3(-26-4*extra, 0, 44)])
	if site=="kabile":
		# Kabile (0.99.23): pagastmājā miliči (čekistu modelis milicijas formā) un iznīcinātāji (civilā); izvietojums — scenario_kabile.gd.
		for extra in range(scenario_kabile_guards()):
			guard_cast = preload("res://scripts/scenario_kabile.gd").EXTRA_CASTS[extra]
			add_guard([Vector3(-60-2*extra, 0, 60), Vector3(-58-2*extra, 0, 62)])
		guard_cast = ""
	squad = preload("res://scripts/squad.gd").new()
	squad.game = self
	add_child(squad)
	weather = preload("res://scripts/weather.gd").new()
	weather.game = self
	add_child(weather)
	if site=="kabile": # 1945. g. 24. decembris, 06.00 MSK (akcijas sākums — LNPA: agrs rīts); sniega sega — site_kabile.gd SNOW_COVER
		weather.load_mission("kabile")
		weather.restore({"timestamp":-758062800.0,"snow_cover":landscape.SNOW_COVER,"wetness":0.0,"time_scale":1.0})
	tracks = preload("res://scripts/tracks.gd").new()
	tracks.game = self
	add_child(tracks)
	dog = preload("res://scripts/dog.gd").new()
	dog.game = self
	dog.handler = guards[1]
	add_child(dog)
	dog.position = landscape.on_ground(guards[1].position+Vector3(1,0,1),0.1)
	wildlife = preload("res://scripts/wildlife.gd").new()
	wildlife.game = self
	add_child(wildlife)
	insects = preload("res://scripts/insects.gd").new()
	insects.game = self
	add_child(insects)
	if not site.is_empty():
		# Demo misijas stirnas, suns un sakarnieks šajā apvidū nedarbojas.
		if site=="kabile": # akcijas vēl nav — sargi nestaigā pa demo maršrutiem
			for guard in guards:
				guard.set_physics_process(false); guard.hide(); guard.collision_layer = 0
		wildlife.set_physics_process(false); wildlife.hide()
		dog.set_physics_process(false); dog.hide()
		contact_person.hide()
	build_ui()
	effects=preload("res://scripts/hud_effects.gd").new();effects.game=self;add_child(effects)
	kit=preload("res://scripts/kit.gd").new();kit.game=self;add_child(kit)
	throwables=preload("res://scripts/throwables.gd").new();throwables.game=self;add_child(throwables)
	debrief=preload("res://scripts/debrief.gd").new();debrief.game=self;add_child(debrief);debrief.reset()
	spectator=preload("res://scripts/spectator.gd").new();spectator.game=self;add_child(spectator)
	scenario=(preload("res://scripts/scenario_kabile.gd") if site=="kabile" else preload("res://scripts/scenario.gd")).new();scenario.game=self;add_child(scenario)
	replay=preload("res://scripts/replay.gd").new();replay.game=self;add_child(replay)
	saves = preload("res://scripts/saves.gd").new(); saves.game = self; add_child(saves)
	if test_mode and nested: pass
	elif test_mode:
		call_deferred("run_tests")
	elif "--capture" in OS.get_cmdline_user_args():
		call_deferred("capture_preview")

func setup_input() -> void:
	get_node("/root/UserSettings").setup_actions()

func material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	return mat

func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, solid: bool = true) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.material_override = material(color)
	mesh.position = pos
	if parent == self and size.y > 0.2 and color in [Color("776145"), Color("5c5942"), Color("514c36")]:
		mesh.material_override = art.pbr("weathered_brown_planks", 0.7)
	parent.add_child(mesh)
	if solid:
		var body := StaticBody3D.new()
		mesh.add_child(body)
		var collision := CollisionShape3D.new()
		var form := BoxShape3D.new()
		form.size = size
		collision.shape = form
		body.add_child(collision)
	return mesh

func cylinder(parent: Node3D, pos: Vector3, bottom: float, top: float, height: float, color: Color, solid: bool = false) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.height = height
	shape.radial_segments = 7
	mesh.mesh = shape
	mesh.material_override = material(color)
	mesh.position = pos
	parent.add_child(mesh)
	if solid:
		var body := StaticBody3D.new()
		mesh.add_child(body)
		var collision := CollisionShape3D.new()
		var form := CylinderShape3D.new()
		form.radius = bottom
		form.height = height
		collision.shape = form
		body.add_child(collision)
	return mesh

func person(parent: Node3D, color: Color) -> Node3D:
	return art.person(parent, color)

func sign_at(pos: Vector3, title: String, color: Color) -> void:
	var label := Label3D.new()
	label.text = title
	label.position = pos
	label.font_size = 42
	label.pixel_size = 0.012
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)

func build_world() -> void:
	var environment := WorldEnvironment.new()
	environment.name = "WorldSky"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.background_color = Color("7d969b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b8c8cc")
	env.ambient_light_energy = 0.48
	env.fog_enabled = true
	env.fog_light_color = Color("889b96")
	env.fog_density = 0.0035
	get_node("/root/Quality").apply_environment(env)
	environment.environment = env
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-28, -32, 0)
	sun.light_color = Color("ffe9cf")
	sun.light_energy = 0.0
	sun.visible = false
	sun.directional_shadow_max_distance = 110
	sun.shadow_enabled = true
	get_node("/root/Quality").apply_sun(sun)
	add_child(sun)
	landscape.build_ground()
	landscape.build_road()
	landscape.build_pond()
	if site!="kabile": build_farmhouse() # Kabilē FARM vietā ir pagastmāja (site_kabile.gd, pagastmaja.gd)
	else:
		marker = Node3D.new()
		add_child(marker)
	# Log bunker, roof covered with soil; open south-facing entrance.
	box(self, BUNKER + Vector3(-2.5, 1, -1), Vector3(1, 2, 5), Color("514c36"))
	box(self, BUNKER + Vector3(2.5, 1, -1), Vector3(1, 2, 5), Color("514c36"))
	box(self, BUNKER + Vector3(0, 1, -3), Vector3(5, 2, 0.6), Color("514c36"))
	box(self, BUNKER + Vector3(0, 2.1, -1), Vector3(6, 0.5, 5), Color("3c4d31")).material_override = art.pbr("weathered_brown_planks",0.7)
	for i in range(7):
		box(self, BUNKER + Vector3(-2.3 + i * 0.75, 2.05, 1.5), Vector3(0.23, 0.3, 0.3), Color("8a7653"))
	for x in [-1.55,1.55]: box(self,BUNKER+Vector3(x,1,1.5),Vector3(1.7,2,0.3),Color("514c36"))
	add_door(BUNKER+Vector3(-0.7,0,1.5),1.4,1.95,"Bunkura durvis")
	var contact := person(self, Color("7a7155"))
	contact_person=contact
	art.sidearm_holster(contact)
	contact.position = BUNKER + Vector3(1.1, 0, -0.8)
	contact.rotation.y = PI
	contact.scale = Vector3.ONE*0.9
	var contact_body:=StaticBody3D.new();contact_body.name="PersonalSpace";contact.add_child(contact_body)
	var contact_shape:=CollisionShape3D.new();var contact_capsule:=CapsuleShape3D.new();contact_capsule.radius=0.4;contact_capsule.height=1.8
	contact_shape.shape=contact_capsule;contact_shape.position.y=0.9;contact_body.add_child(contact_shape)
	var contact_rig: Skeleton3D = contact.get_meta("skeleton")
	for side in ["L","R"]:
		art.fit_arm(contact_rig,side,contact.to_global(Vector3(-0.26 if side=="L" else 0.26,0.85,0)))
	contact.get_node("Torso/Weapon").hide()
	bunker_interior = preload("res://scripts/bunker_interior.gd").new()
	bunker_interior.game = self
	add_child(bunker_interior)
	bunker_interior.build()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1948
	landscape.build_forest()
	landscape.build_bunker_mound()
	art.details()
	if site!="kabile": farm15.build()
	for p in ([Vector3(-22, 0, 29), Vector3(-12, 0, 10), Vector3(-4, 0, -10), Vector3(7, 0, -14), Vector3(15, 0, -9), Vector3(28, 0, -8), Vector3(-16, 0, -18)] if site!="kabile" else []):
		bushes.append(p)
		for j in range(4):
			art.shrub(self, p + Vector3((j % 2) * 0.9 - 0.45, 0, (j / 2) * 0.8 - 0.4))
	for i in range(35 if site!="kabile" else 0):
		var p := Vector3(rng.randf_range(-46, 46), 0.16, rng.randf_range(-46, 46))
		art.stone(self,p,Vector3(0.8,0.4,0.7))


func build_farmhouse() -> void:
	add_door(Vector3(21.2,0,-15.5),1.6,2.6,"Mājas durvis")
	for x in [20.8,23.2]: box(self,Vector3(x,1.3,-15.5),Vector3(0.8,2.6,0.25),Color("776145"))
	farm15.side_walls()
	# Farmhouse has a real doorway and interior; pickup is inside.
	farm15.timber(Vector3(22, 0.035, -20), Vector3(10, 0.07, 9))
	box(self, Vector3(22, 1.6, -24.5), Vector3(10, 3.2, 0.3), Color("776145"))
	box(self, Vector3(18.7, 1.6, -15.5), Vector3(3.5, 3.2, 0.3), Color("776145"))
	box(self, Vector3(25.3, 1.6, -15.5), Vector3(3.5, 3.2, 0.3), Color("776145"))
	box(self, Vector3(22, 2.95, -15.5), Vector3(3, 0.5, 0.3), Color("776145"))
	for side in [-1, 1]:
		var roof := box(self, Vector3(22 + side * 2.8, 4.0, -20), Vector3(6.2, 0.2, 10.5), Color("443d35"))
		roof.rotation.z = side * -0.34
		roof.material_override = art.pbr("weathered_brown_planks",0.5)
	box(self, Vector3(23, 5, -22), Vector3(0.7, 2, 0.7), Color("69605a"))
	box(self, FARM + Vector3(0, 0.5, -0.3), Vector3(1.6, 1, 0.8), Color("5d4731"))
	marker = Node3D.new()
	add_child(marker)
	box(marker, FARM + Vector3(0, 1.04, -0.3), Vector3(0.6, 0.05, 0.4), Color("e7d8ab"), false)
	for i in range(6):
		box(self, Vector3(14 + i * 4, 0.7, -30), Vector3(0.23, 1.4, 0.23), Color("a18a63"))
	box(self, Vector3(24, 0.6, -30), Vector3(22, 0.14, 0.14), Color("a18a63"))
	box(self, Vector3(24, 1.1, -30), Vector3(22, 0.14, 0.14), Color("a18a63"))

var guard_cast := "" # art.gd person(): ja nav tukšs — šāds sarga modelis
func scenario_kabile_guards() -> int:
	return preload("res://scripts/scenario_kabile.gd").EXTRA_GUARDS

func add_guard(route: Array[Vector3]) -> void:
	var guard := Guard.new()
	guard.game = self
	guard.route = route
	add_child(guard)
	guard.position = route[0] + Vector3.UP * 0.1
	art.wardrobe.vary_guard(guard.model,guards.size()) # čekisti nav dvīņi: augums, miesasbūve, seja, mati
	guards.append(guard)

func label(text_value: String, size: int = 18) -> Label:
	var node := Label.new()
	node.text = text_value
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", Color("e9e8d7"))
	return node

func build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(root)
	var panel := PanelContainer.new()
	panel.name = "MissionHUD"
	panel.position = Vector2(22, 20)
	panel.custom_minimum_size = Vector2(270,0)
	root.add_child(panel)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.10, 0.09, 0.88)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	style.border_width_left = 3
	style.border_color = Color("c6ae73")
	panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	panel.add_child(column)
	column.add_theme_constant_override("separation",2)
	column.add_child(label("MEŽABRĀĻI", 13))
	column.add_child(label("Slepenais kurjers · Kurzeme, 1948" if site.is_empty() else "Kabiles ieņemšana · Kurzeme, 1945" if site=="kabile" else "Kliģenes akcija · Vidzeme, 1949", 10))
	hud = label("", 11)
	column.add_child(hud)
	suspicion_bar = ProgressBar.new()
	suspicion_bar.custom_minimum_size = Vector2(240, 4)
	suspicion_bar.show_percentage = false
	column.add_child(suspicion_bar)
	# Datums, laikapstākļi un termiņš — tajā pašā rāmī, nevis zem tā.
	weather_label = label("",10)
	weather_label.modulate = Color(1,1,1,0.85)
	column.add_child(weather_label)
	hint = label("", 20)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.position = Vector2(-420, -100)
	hint.size = Vector2(840, 44)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(hint)
	var controls := label("", 12)
	controls_label=controls
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	controls.position = Vector2(24, -68)
	root.add_child(controls)
	reticle = label("+", 25)
	reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	reticle.position = Vector2(-8, -18)
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(reticle)
	notice = label("", 18)
	notice.position = Vector2(24, 253)
	root.add_child(notice)
	objective_panel = PanelContainer.new()
	objective_panel.name = "ObjectiveBar"
	objective_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = Color(0.06,0.10,0.09,0.82)
	bar_style.set_content_margin_all(10)
	bar_style.content_margin_left = 18; bar_style.content_margin_right = 18
	bar_style.border_width_bottom = 3
	bar_style.border_color = Color("c6ae73")
	bar_style.set_corner_radius_all(3)
	objective_panel.add_theme_stylebox_override("panel",bar_style)
	objective_label = label("",22)
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_label.add_theme_color_override("font_outline_color",Color(0,0,0,0.8))
	objective_label.add_theme_constant_override("outline_size",4)
	objective_panel.add_child(objective_label)
	root.add_child(objective_panel)
	objective_panel.hide()
	map = Control.new()
	map.set_script(preload("res://scripts/map.gd"))
	map.game = self
	map.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	map.position = Vector2(-250, 24)
	map.size = Vector2(225, 225)
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(map)
	menu = PanelContainer.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu.position = Vector2(-335, -325)
	menu.size = Vector2(670, 650)
	menu.add_theme_stylebox_override("panel", style)
	root.add_child(menu)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	menu.add_child(content)
	menu_title = label("SLEPENAIS KURJERS" if site.is_empty() else "KABILES IEŅEMŠANA" if site=="kabile" else "KLIĢENES AKCIJA", 30)
	content.add_child(menu_title)
	menu_body = label("Kuldīgas apkārtne, 1948. gada 10. novembris.\n\nSaņem dokumentus lauku sētā un nogādā tos sakarniekam\nmeža bunkurā līdz pusnaktij (00:00).\nIzvairies no patruļām; ēkas un koki aizsedz skatu.\n\nIzdomāta demo misija vēsturiskā vidē. Versija %s." % VERSION, 16)
	if site=="kabile": menu_body.text = "Kabile, Kurzeme, 1945. gada 24. decembris.\n\nPagastmājas ieņemšana — izmēģinājuma versija (0.99.23): saglabāšanas vēl nav.\n\nVersija %s." % VERSION
	elif not site.is_empty(): menu_body.text = "Kliģene, Vidzeme, 1949. gada 20. augusts.\n\nP. Ābeles grupa ieņem ciema padomi un veikalu.\nPavēle un kaujinieka izvēle — misiju sarakstā.\n\nVersija %s." % VERSION
	# Garš teksts (misijas atskaite) ritinās, lai izvēlne nekad nav augstāka par ekrānu (fit_menu()).
	menu_scroll = ScrollContainer.new()
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_body.custom_minimum_size.x = 620
	menu_scroll.add_child(menu_body)
	content.add_child(menu_scroll)
	get_viewport().size_changed.connect(fit_menu)
	fit_menu.call_deferred()
	start_button = Button.new()
	start_button.text = "Sākt misiju"
	start_button.custom_minimum_size.y = 42
	start_button.pressed.connect(start_or_resume)
	content.add_child(start_button)
	var load_button := Button.new()
	load_button.text = "Ielādēt saglabāto misiju"
	load_button.pressed.connect(func(): saves.open(false))
	content.add_child(load_button)
	var save_button := Button.new()
	save_button.text = "Saglabāt misiju"
	save_button.pressed.connect(func(): saves.open(true))
	content.add_child(save_button)
	var missions_button := Button.new()
	missions_button.text = "Misiju izvēlne"
	missions_button.pressed.connect(func():
		if get_parent().has_method("show_missions"): get_parent().show_missions())
	content.add_child(missions_button)
	var settings_button:=Button.new();settings_button.text="Iestatījumi";content.add_child(settings_button);settings_button.pressed.connect(func():get_node("/root/UserSettings").open(self))
	var record_button:=Button.new();record_button.text="Sākt / apturēt ierakstu";content.add_child(record_button);record_button.pressed.connect(func():replay.toggle_recording())
	var replay_button:=Button.new();replay_button.text="Skatīties ierakstus";content.add_child(replay_button);replay_button.pressed.connect(func():replay.show_library())
	var quit_button := Button.new()
	quit_button.text = "Iziet"
	quit_button.pressed.connect(func():
		if replay.recording:replay.stop_recording()
		get_tree().quit())
	content.add_child(quit_button)
	start_button.grab_focus()

# Pasaule darbojas: misija iet vai pēc tēla nāves notiek vērošana.
func active() -> bool:
	return started and not paused and (result.is_empty() or spectating())

func spectating() -> bool:
	return spectator!=null and spectator.running

# Spēlētājs vada savu tēlu (vērošanas laikā — nē).
func playing() -> bool:
	return active() and not spectating()

func start_or_resume() -> void:
	if not result.is_empty():
		if scenario!=null and scenario.running(): scenario.restart()
		else: reset_mission()
	started = true
	paused = false
	menu.hide()
	if not test_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# Iemiesošanās citā savējā kaujiniekā (misijās ar vairākiem partizāniem).
func take_over(actor: Node) -> bool:
	return scenario!=null and scenario.take_over(actor)

func reset_mission() -> void:
	if scenario!=null and not scenario.starting: scenario.clear()
	bunker_interior.greeted = false
	bunker_interior.replied = false
	bunker_interior.reply_left = 0
	for door in doors: door.set_open(false,true)
	contacts.reset()
	if insects!=null: insects.reset()
	documents = false
	result = ""
	for window in farm15.windows: window.restore(false)
	player.position = landscape.on_ground(START,0.1)
	player.velocity = Vector3.ZERO
	combat.reset()
	player.set_prone(false)
	squad.reset()
	tracks.clear()
	objective_text = ""
	weather.restore({"timestamp":-667152000.0,"snow_cover":0.0,"wetness":0.6,"time_scale":1.0})
	wildlife.reset()
	dog.reset()
	dog.position = landscape.on_ground(guards[1].route[0]+Vector3(1,0,1),0.1)
	player.yaw = 0
	player.pitch = -0.25
	player.apply_camera()
	for guard in guards:
		guard.position = guard.route[0] + Vector3.UP * 0.1
		guard.waypoint = 0
		guard.state = "PATROL"
		guard.suspicion = 0
		guard.lost_time = 0
		guard.restore_health(100)
		guard.set_physics_process(true)
	marker.visible = true

func _unhandled_input(event: InputEvent) -> void:
	if replay!=null and replay.playing:return
	if event.is_action_pressed("pause") and started and result.is_empty():
		paused = not paused
		menu.visible = paused
		menu_title.text = "PAUZE"
		menu_body.text = "Misija apturēta.\n\nSaglabājumu saraksts: F5 (saglabāt) un F9 (ielādēt).\nKarte: M. Redzes lauku palīgs: V." if site.is_empty() else "Akcija apturēta.\n\nSaglabājumu saraksts: F5 (saglabāt) un F9 (ielādēt). Karte: M."
		fit_menu.call_deferred()
		start_button.text = "Turpināt"
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	if saves.showing(): return
	if event.is_action_pressed("load"):
		saves.open(false)
		return
	if not playing():
		return
	if event.is_action_pressed("surrender"): squad.surrender()
	if event.is_action_pressed("time_speed"):
		weather.time_scale = 60 if weather.time_scale == 1 else 600 if weather.time_scale == 60 else 1
	if event.is_action_pressed("mute"):
		sound.muted = not sound.muted
	if event.is_action_pressed("interact"):
		interact()
	if event.is_action_pressed("save"):
		saves.open(true)
		return
	if event.is_action_pressed("cones"):
		show_cones = not show_cones
	if event.is_action_pressed("map"):
		map.visible = not map.visible

func in_cover() -> bool:
	for bush in bushes:
		if player.position.distance_to(bush) < 2.0:
			return true
	return false

func nearby_door() -> Node3D:
	for door in doors:
		if player.position.distance_to(door.center())<1.4: return door
	return null

func add_door(at: Vector3, width_value: float, height_value: float, title: String) -> void:
	var door = preload("res://scripts/door.gd").new()
	door.game = self
	door.position = at
	door.width = width_value
	door.height = height_value
	door.title = title
	add_child(door)
	doors.append(door)

func interact() -> void:
	if not playing():
		return
	if player.vehicle!=null:
		player.leave_vehicle()
		return
	if not player.post.is_empty():
		player.leave_post()
		return
	for car in get_tree().get_nodes_in_group("blastable"):
		if not car.is_queued_for_deletion() and car.usable() and player.position.distance_to(car.global_position)<car.REACH:
			player.enter_vehicle(car)
			message("Tu esi pie stūres. Gāze un stūre — kustības taustiņi; izkāpt — darbības taustiņš.")
			return
	if landscape.has_method("post_near"):
		var spot: Dictionary = landscape.post_near(player.position)
		if not spot.is_empty():
			player.enter_post(spot)
			message("Tu esi bēniņos pie atveres zelminī." if spot.kind=="attic" else "Tu esi pagrabā pie loga.")
			return
	if scenario!=null and scenario.running() and scenario.interact(): return
	if landscape.get("hall")!=null and landscape.hall.window_action(player): return # Kabiles pagastmājas logi
	var door := nearby_door()
	if door!=null:
		if not door.set_open(not door.opened): message("Atkāpies no durvju ailes, lai tās aizvērtu.")
		return
	if not documents and player.position.distance_to(FARM) < 2.5 and combat.ray(player.position+Vector3.UP*player.eye_height(),FARM+Vector3(0,1.15,-0.3),1).is_empty():
		sound.play_at("pickup", player.position)
		documents = true
		marker.hide()
		message("Saņemti slepenie dokumenti. Atgriezies meža bunkurā." if site.is_empty() else "Ciema padomes dokumenti paņemti.")
	elif site.is_empty() and player.position.distance_to(BUNKER) < 2.5 and combat.ray(player.position+Vector3.UP*player.eye_height(),BUNKER+Vector3(0,1,-1.2),1).is_empty():
		if documents:
			finish(true)
		else:
			message("Sakarnieks: dokumenti gaida lauku sētā, ziemeļaustrumos.")

func finish(won: bool, reason: String="captured") -> void:
	if spectating(): return # misija jau beigusies; vērošanas laikā to nebeidz otrreiz
	# Misijā ar vairākiem partizāniem kaujinieka nāve akciju nebeidz, kamēr ir, kurā iemiesoties.
	if not won and reason=="dead" and scenario!=null and scenario.running() and scenario.player_fell(): return
	result_gate.finish(self,won,reason)

# Izvēlnes augstums pieskaņojas ekrānam: teksta laukam atstāj tik vietas, cik paliek pāri no pogām, un izvēlni nocentrē.
const MENU_REST := 330.0 # virsraksts, pogas un atstarpes zem teksta
func fit_menu() -> void:
	if not is_instance_valid(menu) or menu_scroll==null: return
	var view: Vector2 = get_viewport().get_visible_rect().size
	menu_scroll.custom_minimum_size = Vector2(630,clampf(menu_body.get_minimum_size().y,40.0,maxf(80.0,view.y-MENU_REST)))
	menu.reset_size()
	var over: float = menu.size.y-(view.y-16.0)
	if over>0.0: # pogas aizņem vairāk, nekā paredzēts: teksta lauku samazina tieši par pārsniegumu
		menu_scroll.custom_minimum_size.y = maxf(40.0,menu_scroll.custom_minimum_size.y-over)
		menu.reset_size()
	menu.position = ((view-menu.size)*0.5).max(Vector2(8,8))

# Uzdevuma josla: teksts, attālums un bulta (↑ — taisni uz priekšu). Jauns teksts — mirgo OBJECTIVE_FLASH s.
func show_objective(text: String, at: Vector3) -> void:
	if not is_instance_valid(objective_panel): return
	if text!=objective_text:
		objective_text = text
		objective_flash = OBJECTIVE_FLASH
	var gap := Vector3(at.x-player.position.x,0,at.z-player.position.z)
	var arrow := ""
	if gap.length()>3.0:
		var relative := wrapf(atan2(-gap.x,-gap.z)-player.yaw,-PI,PI)
		arrow = ARROWS[posmod(roundi(-relative/(PI/4.0)),8)]+"  "
	var line := "UZDEVUMS:  %s\n%s%d m" % [text,arrow,roundi(player.position.distance_to(at))]
	if objective_label.text!=line: objective_label.text = line # izkārtojums tikai, kad teksts mainās

func update_objective(delta: float) -> void:
	if not is_instance_valid(objective_panel): return
	objective_panel.visible = playing() and not objective_text.is_empty()
	if not objective_panel.visible: return
	objective_flash = maxf(0.0,objective_flash-delta)
	var glow := 0.5+0.5*sin(objective_flash*7.0) if objective_flash>0.0 else 0.0
	objective_label.add_theme_color_override("font_color",Color("e9e8d7").lerp(Color("ffd27a"),glow))
	if objective_panel.size!=objective_panel.get_combined_minimum_size(): objective_panel.reset_size()
	var view: Vector2 = get_viewport().get_visible_rect().size
	objective_panel.position = Vector2((view.x-objective_panel.size.x)*0.5,14.0)

func message(value: String) -> void:
	notice.text = value
	notice_time = 5

func _process(delta: float) -> void:
	result_gate.update(self,delta)
	if not is_instance_valid(hud):
		return
	var settings=get_node("/root/UserSettings")
	controls_label.text="%s / %s — kustība   %s / %s — sāniski   %s — pietupties (%s — turot)   %s — rāpus   %s — darbība"%[settings.binding_text("forward"),settings.binding_text("back"),settings.binding_text("left"),settings.binding_text("right"),settings.binding_text("crouch_toggle"),settings.binding_text("crouch"),settings.binding_text("prone"),settings.binding_text("interact")]
	controls_label.text+="\n%s — bez ieroča   %s — nazis   %s — pistole   %s — šautene   %s — pārlādēt   %s — skats no acīm   %s — karte   %s — izvēlne / iestatījumi"%[settings.binding_text("unarmed"),settings.binding_text("knife"),settings.binding_text("pistol"),settings.binding_text("rifle"),settings.binding_text("reload"),settings.binding_text("view"),settings.binding_text("map"),settings.binding_text("pause")]
	var peak := 0.0
	var alarm := false
	for guard in guards:
		if guard.dead: continue
		peak = maxf(peak, guard.suspicion)
		alarm = alarm or guard.state in ["CHALLENGE","CONTAIN","COVER","FLANK","REINFORCE","BOUND","HOUSE"]
	var objective := "Nogādā dokumentus bunkurā" if documents else "Saņem dokumentus lauku sētā"
	var target := BUNKER if documents else FARM
	var stance := "RĀPUS" if player.prone else "PIETUPIES" if player.crouching else "STĀVUS"
	if player.crouching and in_cover():
		stance = "KRŪMU AIZSEGĀ"
	var alert_text := ("KAUJA — meklē aizsegu!" if squad.hostile else "PADODIES [G] vai atkāpies") if alarm else ("AIZDOMAS" if peak > 18 else "NEPAMANĪTS")
	if dog.latched(): alert_text = "SUŅA SATVĒRIENS"
	hud.text = "%s · %d m\nInventārs: %s\n%s  /  %s" % [objective, player.position.distance_to(target), "Dokumenti × 1" if documents else "Tukšs", stance, alert_text]
	hud.text += "\n" + combat.status()
	if scenario==null or not scenario.running(): show_objective(objective,target)
	update_objective(delta)
	if replay!=null and replay.recording:hud.text+="\n● IERAKSTS  %02d:%02d"%[replay.frames.size()/600,(replay.frames.size()/10)%60]
	suspicion_bar.value = peak
	hint.text = ""
	if playing():
		if not documents and player.position.distance_to(FARM) < 2.5:
			hint.text = "[E]  Saņemt slepenos dokumentus"
		elif player.position.distance_to(BUNKER) < 2.5:
			hint.text = "[E]  Nodot dokumentus" if documents else "[E]  Runāt ar sakarnieku"
	if playing() and nearby_door()!=null:
		var door := nearby_door()
		hint.text = "[E] %s — %s" % ["Aizvērt" if door.opened else "Atvērt",door.title]
	if playing() and landscape.get("hall")!=null and not landscape.hall.window_hint(player.global_position).is_empty():
		hint.text = "[E]  %s" % landscape.hall.window_hint(player.global_position)
	if playing() and dog.latched():
		hint.text = "SUNS IEĶĒRIES!  Spied peles kreiso pogu atkārtoti — nazis"
	if notice_time > 0:
		notice_time -= delta
	else:
		notice.text = ""
	hint.text=hint.text.replace("[E]","["+settings.binding_text("interact")+"]")
	weather_label.text = weather.status()
	var frame: Control = weather_label.get_parent().get_parent()
	notice.position.y = frame.position.y+frame.size.y+10.0 # paziņojums vienmēr zem rāmja
	if active(): contacts.update()
	map.queue_redraw()

func vector_data(v: Vector3) -> Array:
	return [v.x, v.y, v.z]

func valid_vector(v: Variant) -> bool:
	if not v is Array or v.size() != 3:
		return false
	for n in v:
		if not (n is float or n is int) or not is_finite(float(n)) or absf(float(n)) > 1000:
			return false
	return true

func from_data(v: Array) -> Vector3:
	return Vector3(v[0], v[1], v[2])

# Saglabāt var arī tad, kad atvērts saglabājumu logs (spēle apturēta), bet ne pēc misijas beigām un ne vērošanas laikā.
func can_save() -> bool:
	return started and result.is_empty() and not spectating() and combat.health>0 and site!="kabile" # Kabilē saglabāšanas vēl nav (0.99.23)

# path — fails (tukšs: ātrais saglabājums slot_path()); title — nosaukums sarakstā (saves.gd).
func save_game(path: String = "", title: String = "") -> bool:
	if not can_save() or (path.is_empty() and not playing()):
		return false
	if path.is_empty(): path = slot_path()
	var patrols := []
	for g in guards:
		patrols.append({"position": vector_data(g.position), "waypoint": g.waypoint, "suspicion": g.suspicion, "state": "COVER" if g.routed else g.state, "last_seen": vector_data(g.last_seen), "lost_time": g.lost_time, "facing": vector_data(g.facing), "health": g.health, "ammo": g.ammo_left()})
		if g.routed: patrols[patrols.size()-1].merge({"routed":true,"fled":g.fled or g.cowering,"drop":vector_data(g.drop_at),"flee_left":g.flee_left,"hide":vector_data(g.hide_at) if g.hide_at!=Vector3.INF else [],"hide_kind":g.hide_kind}) # nometis ieroci un bēg (guard.gd)
	var data := {"version": 8, "contacts":contacts.save_data(), "wildlife":wildlife.save_data(), "glass":farm15.windows.map(func(w): return w.broken), "greeting": [bunker_interior.greeted,bunker_interior.replied,bunker_interior.reply_left], "doors":doors.map(func(d): return d.opened), "dog_state":dog.save_data(), "tracks":tracks.save_data(), "weather":weather.save_data(), "squad":squad.save_data(), "dog":vector_data(dog.position), "prone":player.prone, "combat": combat.save_data(), "position": vector_data(player.position), "yaw": player.yaw, "pitch": player.pitch, "documents": documents, "guards": patrols}
	if scenario!=null and scenario.running(): data["scenario"] = scenario.save_data()
	if insects!=null and not insects.hives.is_empty(): data["bees"] = insects.save_data() # 0.99.16: sakaitināto stropu laiki
	data["name"] = title
	data["saved_unix"] = Time.get_unix_time_from_system()
	data["game_clock"] = Time.get_datetime_string_from_unix_time(int(weather.timestamp+10800)).replace("T"," ").left(16)
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		message("Neizdevās saglabāt spēli.")
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	var error := DirAccess.rename_absolute(path + ".tmp", path)
	if error != OK:
		message("Neizdevās pabeigt saglabāšanu.")
		return false
	message("Spēle saglabāta: „%s”. Ielāde — F9." % title if not title.is_empty() else "Spēle saglabāta. Ielāde — F9.")
	return true

# Katram apvidum savs saglabājuma fails: demo misijai save_path, vēsturiskajai misijai — ar apvidus nosaukumu galā.
func slot_path() -> String:
	return save_path if site.is_empty() else save_path.get_basename()+"-"+site+".json"

func load_game(path: String = "") -> bool:
	if path.is_empty(): path = slot_path()
	if not FileAccess.file_exists(path):
		message("Saglabāta misija vēl nav izveidota.")
		return false
	var parser := JSON.new()
	var parse_error := parser.parse(FileAccess.get_file_as_string(path))
	var data: Variant = parser.data if parse_error == OK else null
	# Tikko uzbūvētā vēsturiskās misijas pasaulē (ielāde no misiju izvēlnes) misija vēl nav sākta: laikapstākļu rindas un
	# kaujinieki rodas tikai ar scenario.start(), un bez tiem saglabājumu nevar ne pārbaudīt, ne uzlikt. Tāpēc vispirms sāk
	# misiju ar saglabāto tēlu un diennakts brīdi.
	if not site.is_empty() and not scenario.running() and data is Dictionary and data.get("scenario") is Dictionary and data.scenario.get("role") is String:
		if data.scenario.get("moment") is String and scenario.MOMENTS.has(data.scenario.moment): scenario.moment = data.scenario.moment
		scenario.start(data.scenario.role)
	if not validate_save(data) or (not site.is_empty() and not scenario.valid_data(data.get("scenario"))):
		message("Saglabājums nav derīgs. Pašreizējā misija saglabāta.")
		return false
	# Vēsturiskā misija: vispirms uzbūvē misiju no jauna ar saglabāto tēlu, tad pārklāj saglabāto stāvokli.
	if not site.is_empty():
		result = ""
		scenario.moment = str(data.scenario.get("moment","kresla"))
		if not scenario.start(str(data.scenario.role)):
			message("Saglabājums nav derīgs. Pašreizējā misija saglabāta.")
			return false
	contacts.restore(data.get("contacts",{}))
	bunker_interior.greeted = data.greeting[0]
	bunker_interior.replied = data.greeting[1]
	bunker_interior.reply_left = data.greeting[2]
	for i in range(doors.size()): doors[i].set_open(data.doors[i] if i<data.doors.size() else false,true)
	for i in range(farm15.windows.size()): farm15.windows[i].restore(data.get("glass",[false,false,false,false])[i])
	player.position = from_data(data.position)
	player.velocity = Vector3.ZERO
	player.yaw = data.yaw
	player.pitch = data.pitch
	player.apply_camera()
	weather.restore(data.weather)
	if data.has("wildlife"): wildlife.restore(data.wildlife)
	if insects!=null: insects.restore(data.get("bees",[])) # vecākos saglabājumos nav — stropi mierīgi
	else: wildlife.reset()
	squad.restore(data.squad)
	dog.position = from_data(data.dog)
	dog.restore(data.dog_state)
	tracks.restore(data.tracks)
	player.prone = data.prone
	player.crouch_latched = false
	player.set_crouch(false)
	combat.restore(data.combat)
	documents = data.documents
	marker.visible = not documents
	for i in range(guards.size()):
		var g = guards[i]
		var saved = data.guards[i]
		g.position = from_data(saved.position)
		g.waypoint = int(saved.waypoint)
		g.suspicion = saved.suspicion
		g.state = saved.state
		g.last_seen = from_data(saved.last_seen)
		g.lost_time = saved.lost_time
		g.facing = from_data(saved.facing)
		g.restore_health(int(saved.health))
		if saved.has("ammo"): g.ammo = int(saved.ammo) # vecākos saglabājumos lauka nav — paliek pilns krājums
		if saved.get("routed",false)==true: g.restore_flight(from_data(saved.drop),float(saved.flee_left),saved.fled==true,from_data(saved.hide) if saved.get("hide",[]) is Array and saved.get("hide",[]).size()==3 else Vector3.INF,str(saved.get("hide_kind","")))
	if not site.is_empty(): scenario.restore(data.scenario)
	result = ""
	start_or_resume()
	weather.check_deadline()
	message("Saglabātā misija ielādēta.")
	return true

func valid_number(v: Variant, low: float, high: float) -> bool:
	return (v is float or v is int) and is_finite(float(v)) and float(v) >= low and float(v) <= high

func validate_save(data: Variant) -> bool:
	if not data is Dictionary or data.get("version") != 8:
		return false
	if data.has("contacts") and not contacts.valid_data(data.contacts): return false
	if data.has("wildlife") and not wildlife.valid_data(data.wildlife): return false
	if data.has("glass"):
		if not data.glass is Array or data.glass.size()!=4:return false
		for value in data.glass:
			if not value is bool:return false
	if not data.get("greeting") is Array or data.greeting.size()!=3: return false
	if not data.greeting[0] is bool or not data.greeting[1] is bool or not valid_number(data.greeting[2],-2,3): return false
	if not data.get("doors") is Array or data.doors.size() not in [2,doors.size()]: return false
	for value in data.doors:
		if not value is bool: return false
	if not dog.valid_data(data.get("dog_state")) or not tracks.valid_data(data.get("tracks")) or not weather.valid_data(data.get("weather")) or not squad.valid_data(data.get("squad")) or not valid_vector(data.get("dog")) or not data.get("prone") is bool:
		return false
	if not combat.valid_data(data.get("combat")):
		return false
	if not valid_vector(data.get("position")) or not data.get("documents") is bool:
		return false
	if not valid_number(data.get("yaw"), -10000, 10000) or not valid_number(data.get("pitch"), -0.9, 0.35):
		return false
	if not data.get("guards") is Array or data.guards.size() != guards.size():
		return false
	for g in data.guards:
		if not g is Dictionary:
			return false
		if not valid_vector(g.get("position")) or not valid_vector(g.get("last_seen")) or not valid_vector(g.get("facing")):
			return false
		if not valid_number(g.get("waypoint"), 0, 63) or float(g.waypoint) != floorf(float(g.waypoint)):
			return false
		if not valid_number(g.get("suspicion"), 0, 100) or not valid_number(g.get("lost_time"), 0, 100000):
			return false
		if not valid_number(g.get("health"), 0, 100):
			return false
		if g.has("ammo") and (not valid_number(g.get("ammo"), 0, 1000) or float(g.ammo) != floorf(float(g.ammo))):
			return false
		if g.has("routed") and (not g.routed is bool or not g.get("fled") is bool or not valid_vector(g.get("drop")) or not valid_number(g.get("flee_left"),-1,60) or (g.has("hide") and not (g.hide is Array and (g.hide.is_empty() or valid_vector(g.hide)))) or str(g.get("hide_kind","")) not in ["","bush","ditch","room"]):
			return false
		if g.get("state") not in ["PATROL", "SEARCH", "CHALLENGE", "CONTAIN", "COVER", "FLANK", "REINFORCE", "BOUND", "HOUSE"]:
			return false
	return true

func run_tests() -> void:
	var suite = load("res://tests/integration.gd").new()
	add_child(suite)
	if site.is_empty(): suite.run(self)
	else: suite.run_site(self)

func capture_preview() -> void:
	var script := "res://tests/capture_preview.gd"
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--capture-script="): script = value.get_slice("=",1)
	await load(script).new().run(self)

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and replay!=null and replay.recording:replay.stop_recording()

# The patrol protects this farm; distance is horizontal, independent of terrain height.
const DEFENSE_RADIUS:=100.0
func inside_defense(point: Vector3) -> bool:
	return Vector2(point.x-FARM.x,point.z-FARM.z).length()<=DEFENSE_RADIUS
func defense_point(point: Vector3, margin: float=3.0) -> Vector3:
	var offset:=Vector2(point.x-FARM.x,point.z-FARM.z).limit_length(DEFENSE_RADIUS-margin)
	return landscape.on_ground(Vector3(FARM.x+offset.x,0,FARM.z+offset.y),0.1)

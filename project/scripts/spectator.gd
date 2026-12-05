extends Node3D
# Pēc spēlētāja tēla nāves (M2): pasaule turpina darboties, un to var vērot cita dalībnieka acīm vai ar brīvu kameru.
# Iemiesoties var tikai savējā tēlā, kas nav komandieris (allies); demo misijā tādu nav.
const FREE_SPEED := 9.0
var game: Node3D
var running := false
var free := false
var index := 0
var camera: Camera3D
var label: Label
var hidden_model: Node3D
var allies: Array = [] # savējie tēli, kuros drīkst iemiesoties (piepilda misija ar vairākiem partizāniem)
var friends: Array = [] # visi savējie tēli, kuru acīm var skatīties

func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 72; camera.far = 230; camera.near = 0.05
	add_child(camera)
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	label = Label.new()
	label.add_theme_font_size_override("font_size",16)
	label.add_theme_color_override("font_color",Color("f0d9a0"))
	label.add_theme_color_override("font_outline_color",Color(0,0,0,0.8))
	label.add_theme_constant_override("outline_size",6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.position.y -= 90
	label.hide()
	layer.add_child(label)

# Vērot var tikai pēc tēla nāves.
func available() -> bool:
	return not running and game.started and game.combat.health<=0 and (game.result=="lost" or (game.scenario!=null and game.scenario.running() and game.result.is_empty()))

# Kuru acīm var skatīties: dzīvie savējie un pretinieki.
func actors() -> Array:
	var list: Array = []
	for ally in friends:
		if is_instance_valid(ally) and not ally.get("dead"): list.append(ally)
	for guard in game.guards:
		if not guard.dead: list.append(guard)
	return list

func start() -> bool:
	if not available(): return false
	running = true
	game.menu.hide()
	game.player.set_first_person(false)
	game.player.velocity = Vector3.ZERO
	game.player.model.show()
	game.player.sight_weapon.hide()
	index = 0
	free = actors().is_empty()
	camera.global_position = game.player.global_position+Vector3(0,3,5)
	camera.look_at(game.player.global_position+Vector3.UP)
	camera.current = true
	label.show()
	if not game.test_mode: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return true

# Beidz vērošanu; show_menu — parādīt misijas beigu izvēlni.
func stop(show_menu: bool = true) -> void:
	if not running: return
	running = false
	reveal()
	label.hide()
	game.player.camera.current = true
	if show_menu and game.result.is_empty() and game.scenario!=null and game.scenario.running():
		game.scenario.give_up() # atteikšanās turpināt pēc kaujinieka nāves beidz akciju
	elif show_menu:
		game.menu.show()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func reveal() -> void:
	if is_instance_valid(hidden_model): hidden_model.show()
	hidden_model = null

func step(direction: int) -> void:
	var count := actors().size()
	if count==0: return
	free = false
	index = posmod(index+direction,count)

func toggle_free() -> void:
	free = not free or actors().is_empty()
	if free: reveal()

# Iemiesošanās citā savējā tēlā; atgriež false, ja skatāmais tēls nav savējais.
func possess() -> bool:
	var list := actors()
	if free or list.is_empty() or not allies.has(list[index]):
		game.message("Šajā tēlā iemiesoties nevar (pretinieks vai komandieris)." if not allies.is_empty() else "Šajā misijā nav cita tēla, kurā iemiesoties.")
		return false
	return game.take_over(list[index]) if game.has_method("take_over") else false

func _process(delta: float) -> void:
	if not running: return
	# Jauna spēle, ielāde vai iemiesošanās vērošanu pārtrauc.
	if game.combat.health>0:
		stop(false)
		return
	var list := actors()
	if list.is_empty(): free = true
	if free:
		var move := Input.get_vector("left","right","forward","back")
		var lift := Input.get_axis("crouch","jump")
		camera.global_position += (camera.global_basis*Vector3(move.x,0,move.y)+Vector3.UP*lift)*FREE_SPEED*delta
		label.text = "BRĪVĀ KAMERA  ·  %s — tēla acis  ·  %s — beigt" % [key("view"),key("pause")]
		return
	index = clampi(index,0,list.size()-1)
	var actor: Node3D = list[index]
	if hidden_model!=actor.model:
		reveal()
		hidden_model = actor.model
		hidden_model.hide()
	var direction: Vector3 = game.art.head_direction(actor.model)
	camera.global_position = game.art.head_position(actor.model)+direction*0.12
	camera.look_at(camera.global_position+direction)
	var side: String = ("„%s”" % actor.nickname) if friends.has(actor) else "pretinieks"
	label.text = "VĒRO: %s %d no %d  ·  %s / %s — cits  ·  %s — brīvā kamera  ·  %s — iemiesoties  ·  %s — beigt" % [side,index+1,list.size(),key("left"),key("right"),key("view"),key("interact"),key("pause")]

func key(action: String) -> String:
	return game.get_node("/root/UserSettings").binding_text(action)

func _unhandled_input(event: InputEvent) -> void:
	if game==null or (game.replay!=null and game.replay.playing): return
	if not running:
		if event.is_action_pressed("view") and available(): start()
		return
	if event.is_action_pressed("pause"): stop()
	elif event.is_action_pressed("view"): toggle_free()
	elif event.is_action_pressed("left") and not free: step(-1)
	elif event.is_action_pressed("right") and not free: step(1)
	elif event.is_action_pressed("interact"): possess()
	elif event is InputEventMouseMotion and free:
		camera.rotation.y -= event.relative.x*0.003
		camera.rotation.x = clampf(camera.rotation.x-event.relative.y*0.003,-1.5,1.5)
	else: return
	get_viewport().set_input_as_handled()

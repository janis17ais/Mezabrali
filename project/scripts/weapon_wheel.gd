extends Control
# Ieroču aplis: kamēr tur taustiņu, spēle stāv; peles kustība izvēlas sektoru, atlaižot izvēle stājas spēkā.
const RADIUS := 150.0
const DEAD_ZONE := 28.0
# Sektori pulksteņa virzienā no augšas; value — combat.gd ieroča numurs.
const SLOTS := [{"title":"Šautene","value":0},{"title":"Pistole","value":1},{"title":"Granāta","value":5},{"title":"Nazis","value":2},{"title":"Pudele","value":6},{"title":"Bez ieroča","value":3},{"title":"Trofeja","value":4}]
var game: Node3D
var opened := false
var pick := 0
var pointer := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()

func available(slot: int) -> bool:
	var value: int = SLOTS[slot].value
	if value==1: return game.combat.has_pistol
	if value==4: return not game.combat.trophy_kind.is_empty()
	if value>=5: return game.throwables.count(game.throwables.kind_of(value))>0
	return true

# Sektora uzraksts: trofejai — ieroča nosaukums, metamajiem — skaits.
func title(slot: int) -> String:
	var value: int = SLOTS[slot].value
	if value==4 and not game.combat.trophy_kind.is_empty(): return game.combat.GUNS[game.combat.trophy_kind].title
	if value>=5: return "%s × %d" % [SLOTS[slot].title,game.throwables.count(game.throwables.kind_of(value))]
	return SLOTS[slot].title

func slot_of(value: int) -> int:
	for i in range(SLOTS.size()):
		if SLOTS[i].value==value: return i
	return 0

func can_open() -> bool:
	return game.playing() and not (game.replay!=null and game.replay.playing) and not game.combat.grappling() and game.combat.knife_left<=0 and game.combat.reload_left<=0

func open() -> bool:
	if opened or not can_open(): return false
	opened = true
	pick = slot_of(game.combat.weapon)
	pointer = Vector2.ZERO
	game.paused = true
	show()
	queue_redraw()
	return true

# Peles kustība kopš atvēršanas; virziens no centra nosaka sektoru.
func point(motion: Vector2) -> void:
	if not opened: return
	pointer = (pointer+motion).limit_length(RADIUS)
	if pointer.length()>DEAD_ZONE:
		var turn := fposmod(atan2(pointer.x,-pointer.y)+PI/SLOTS.size(),TAU)
		var slot := int(turn/(TAU/SLOTS.size()))%SLOTS.size()
		if available(slot): pick = slot
	queue_redraw()

func close(apply: bool = true) -> void:
	if not opened: return
	opened = false
	game.paused = false
	hide()
	if apply: game.combat.switch_to(SLOTS[pick].value)

func _input(event: InputEvent) -> void:
	if game==null: return
	if not opened:
		if event.is_action_pressed("wheel") and open(): get_viewport().set_input_as_handled()
		return
	if event.is_action_released("wheel"): close()
	elif event is InputEventMouseMotion: point(event.relative)
	elif event.is_action_pressed("pause"): close(false)
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT: close()
	else: return
	get_viewport().set_input_as_handled()

func _draw() -> void:
	if not opened: return
	var centre := size/2
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,0.45))
	var font := get_theme_default_font()
	var step := TAU/SLOTS.size()
	for i in range(SLOTS.size()):
		var middle := -PI/2+i*step
		var chosen: bool = i==pick
		var color := Color("c6ae73") if chosen else Color(0.06,0.10,0.09,0.9)
		if not available(i): color = Color(0.12,0.12,0.12,0.6)
		draw_arc(centre,RADIUS,middle-step/2+0.04,middle+step/2-0.04,24,color,58.0 if chosen else 50.0,true)
		var text := title(i)
		var at := centre+Vector2(cos(middle),sin(middle))*RADIUS
		var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
		draw_string(font,at+Vector2(-width/2,6),text,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("14110a") if chosen else Color("e9e8d7") if available(i) else Color(0.5,0.5,0.5))
	var value: int = SLOTS[pick].value
	var detail := "%d / %d" % [game.combat.rounds(value),game.combat.spare(value)] if game.combat.is_gun(value) else ""
	var detail_width := font.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	draw_string(font,centre+Vector2(-detail_width/2,8),detail,HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("e9e8d7"))
	draw_line(centre,centre+pointer*0.5,Color(1,1,1,0.25),2.0)

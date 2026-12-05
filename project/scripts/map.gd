extends Control
var game: Node3D

func point(v: Vector3) -> Vector2:
	# Laukums ietilpst loga iekšpusē (parastajā 225 punktu logā — 200 × 170), saglabājot malu attiecību.
	var span: Vector3 = game.WORLD_MAX-game.WORLD_MIN
	var scale := minf((size.x-25.0)/span.x,(size.y-55.0)/span.z)
	return Vector2(12, 30) + Vector2((v.x - game.WORLD_MIN.x) * scale, (v.z - game.WORLD_MIN.z) * scale)

func _draw() -> void:
	draw_style_box(style(), Rect2(Vector2.ZERO, size))
	if game.landscape.has_method("draw_map"):
		game.landscape.draw_map(self)
	else:
		for z in range(-70,466,6):
			draw_line(point(Vector3(game.landscape.road_x(z),0,z)),point(Vector3(game.landscape.road_x(z+6),0,z+6)),Color("8d805d"),1.5)
		draw_circle(point(game.landscape.POND),3,Color("526e78"))
		draw_rect(Rect2(point(game.FARM) - Vector2(4, 4), Vector2(8, 8)), Color("c6ae73"))
		draw_rect(Rect2(point(game.BUNKER) - Vector2(4, 4), Vector2(8, 8)), Color("9fb987"))
		for b in game.bushes:
			draw_circle(point(b), 1.1, Color("526c43"))
	for i in game.contacts.known:
		var contact: Dictionary=game.contacts.known[i]
		if contact.dead:continue
		var visible_now: bool=game.contacts.seen.has(i)
		draw_circle(point(game.from_data(contact.position)),2,Color("e08665") if visible_now else Color(0.7,0.5,0.4,0.32))
	draw_circle(point(game.player.position), 4, Color("f1f3da"))
	var forward := Vector2(-sin(game.player.yaw), -cos(game.player.yaw))
	draw_line(point(game.player.position), point(game.player.position) + forward * 12, Color.WHITE, 2)
	draw_string(ThemeDB.fallback_font, Vector2(10, 19), "Z ↑   TERITORIJAS KARTE", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("e5ddbe"))
	draw_string(ThemeDB.fallback_font, Vector2(10, size.y-7.0), "● Tu   ● Redzēts   ◦ Pēdējā vieta", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("e5ddbe"))

func style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.07, 0.12, 0.10, 0.9)
	s.border_color = Color("637052")
	s.set_border_width_all(1)
	return s

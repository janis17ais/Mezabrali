extends Control
var entries: Array = []
var selected := 0
var outline: Array = []
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var geo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/history/latvia.json"))
	outline = geo.coordinates if geo.type=="MultiPolygon" else [geo.coordinates]
func point(lon: float, lat: float) -> Vector2:
	var scale_value := minf((size.x-28)/4.14,(size.y-28)/2.6)
	var offset := (size-Vector2(4.14,2.6)*scale_value)*0.5
	return offset+Vector2((lon-20.8)*0.545,58.1-lat)*scale_value
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("192521"))
	for poly in outline:
		var pts := PackedVector2Array()
		for coord in poly[0]: pts.append(point(coord[0],coord[1]))
		if pts.size()>2:
			draw_colored_polygon(pts,Color("35483a"))
			draw_polyline(pts,Color("75816b"),1,true)
	for i in range(entries.size()):
		var p := point(entries[i].lon,entries[i].lat)
		draw_circle(p,6 if i==selected else 3,Color("e8c38c") if i==selected else Color("879381"))
		if i==selected: draw_arc(p,10,0,TAU,30,Color("e8c38c"),1,true)

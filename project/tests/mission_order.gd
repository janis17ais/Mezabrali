extends SceneTree
var launches:=0
func _initialize() -> void:call_deferred("run")
func run() -> void:
	root.size=Vector2i(1280,720)
	var browser=load("res://scripts/mission_browser.gd").new();root.add_child(browser)
	browser.launch_requested.connect(func(_load):launches+=1)
	var expected: Array=["demo","kureliesi","pikulevs","stompaki","tilza","kabile","apuznieki","gostini","zuri","usma","ile","izsutamie","kligene","cevers","indans"]
	var ok: bool=browser.entries.size()==expected.size()
	for i in range(browser.entries.size()):
		browser.select(i)
		var entry: Dictionary=browser.entries[i]
		ok=ok and entry.id==expected[i] and browser.start.disabled==not entry.playable and browser.map.selected==i
		ok=ok and browser.links[i].text.begins_with("DEMO")==bool(entry.playable)
		browser.launch_selected()
		if browser.roles!=null: # demo misijai vispirms pavēle; sāk tās poga
			browser.roles.find_child("StartMission",true,false).pressed.emit()
	ok=ok and launches==1
	browser.select(0)
	for i in range(4):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://missions-chronological.png")
	print("MISSION_ORDER_OK demo first; 10 chronological entries; only demo launches at index 0" if ok else "MISSION_ORDER_FAIL")
	browser.free();quit(0 if ok else 1)


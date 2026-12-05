extends RefCounted
func run(test: Node,game: Node3D) -> void:
	game.finish(false,"dead")
	test.check(game.menu_title.text=="KURJERS KRITIS","death is distinguished from capture")
	test.check(game.start_button.disabled,"death menu immediately blocks activation")
	game.result_gate.update(game,0.5)
	test.check(game.start_button.disabled,"death menu remains blocked during first second")
	var click:=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true
	Input.parse_input_event(click);Input.flush_buffered_events()
	game.result_gate.update(game,2)
	test.check(game.start_button.disabled,"held firing mouse button cannot activate death menu")
	click=click.duplicate();click.pressed=false;Input.parse_input_event(click);Input.flush_buffered_events()
	game.result_gate.update(game,0)
	test.check(not game.start_button.disabled,"menu unlocks only after delay and mouse release")
	game.finish(false,"captured")
	test.check(game.menu_title.text=="KURJERS AIZTURĒTS","surrender outcome is capture rather than death")
	var settings=game.get_node("/root/UserSettings")
	test.check(settings.panel.theme.get_stylebox("panel","PopupPanel").bg_color.a==1,"settings background is fully opaque")
	await settings.open(game)
	test.check(not game.menu.visible,"settings hide underlying result menu")
	settings.panel.hide()
	test.check(game.menu.visible,"closing settings restores underlying result menu")
	test.check(game.get_window().title.ends_with(game.VERSION),"runtime title uses central version")
	# Isolated fixture above the forest, using the actual player controller and
	# the same cylindrical trunk shape as the forest, without nearby obstacles.
	game.reset_mission();game.started=true;game.paused=false;game.menu.hide()
	game.player.set_physics_process(false)
	game.combat.set_physics_process(false)
	game.dog.set_physics_process(false)
	for guard in game.guards:guard.set_physics_process(false)
	game.box(game,Vector3(-100,99,100),Vector3(80,2,80),Color.GRAY,true)
	var trunk:=StaticBody3D.new();trunk.position=Vector3(-100,103,100);game.add_child(trunk)
	var col:=CollisionShape3D.new();var shape:=CylinderShape3D.new();shape.radius=0.4;shape.height=6;col.shape=shape;trunk.add_child(col)
	await game.get_tree().physics_frame
	game.player.yaw=0;game.player.position=Vector3(-99.4,100.1,103);game.player.velocity=Vector3.ZERO
	var key:=InputEventKey.new();key.physical_keycode=KEY_W;key.keycode=KEY_W;key.pressed=true
	Input.parse_input_event(key);Input.flush_buffered_events()
	for frame in range(860): # 16 m ar 1,4 m/s
		await game.get_tree().physics_frame
		game.player._physics_process(1.0/60)
	test.check(game.player.position.z<87,"glancing collision slides past cylindrical trunk with real player controller")
	print("TRUNK_GLANCING_END ",game.player.position)
	key=key.duplicate();key.pressed=false;Input.parse_input_event(key);Input.flush_buffered_events()
	game.player.position=Vector3(-100,100.1,103);game.player.velocity=Vector3.ZERO
	key=key.duplicate();key.pressed=true;Input.parse_input_event(key);Input.flush_buffered_events()
	for frame in range(120):
		await game.get_tree().physics_frame
		game.player._physics_process(1.0/60)
	test.check(game.player.position.z>100.6,"head-on tree collision blocks passage through trunk")
	key=key.duplicate();key.pressed=false;Input.parse_input_event(key);Input.flush_buffered_events()

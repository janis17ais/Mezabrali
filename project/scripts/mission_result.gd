extends RefCounted
var remaining := 0.0
var locked := false

func finish(game: Node3D, won: bool, reason: String) -> void:
	game.result = "won" if won else "lost"
	game.menu.show()
	game.menu_title.text = "DOKUMENTI NOGĀDĀTI" if won else "KURJERS KRITIS" if reason=="dead" else "KURJERS AIZTURĒTS"
	game.menu_body.text = "Misija izpildīta. Sakarnieks saņēmis dokumentus." if won else "Kurjers gājis bojā." if reason=="dead" else "Tu padevies patruļai un tiki aizturēts."
	if not game.site.is_empty(): # cits apvidus, bet misija nav palaista: demo misijas tekstus nerāda
		game.menu_title.text = "MISIJA BEIGUSIES"
		game.menu_body.text = ""
	if game.scenario!=null and game.scenario.running():
		game.menu_title.text = game.scenario.result_title(won,reason)
		game.menu_body.text = game.scenario.result_body(won,reason)
	if game.debrief!=null: game.menu_body.text += "\n\n"+game.debrief.report(won,reason)
	game.menu_body.text += "\n\nVari ielādēt saglabāto spēli vai sākt no jauna."
	if not won and reason=="dead" and game.spectator!=null:
		game.menu_body.text += "\n[%s] — vērot, kas notiek tālāk (citu acīm vai ar brīvu kameru)." % game.get_node("/root/UserSettings").binding_text("view")
	game.start_button.text = "Sākt no jauna"
	game.fit_menu.call_deferred()
	remaining = 1.0
	locked = true
	set_buttons(game,true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func set_buttons(game: Node3D, disabled: bool) -> void:
	for button in game.menu.find_children("*","BaseButton",true,false):
		button.disabled = disabled
		if disabled: button.release_focus()

func update(game: Node3D, delta: float) -> void:
	if not locked:return
	remaining = maxf(0,remaining-delta)
	if remaining>0 or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):return
	locked = false
	set_buttons(game,false)
	if game.menu.visible:game.start_button.grab_focus()

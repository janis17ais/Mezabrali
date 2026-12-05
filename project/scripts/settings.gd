extends CanvasLayer
const DEFAULTS={"forward":KEY_W,"back":KEY_S,"left":KEY_A,"right":KEY_D,"turn_left":KEY_LEFT,"turn_right":KEY_RIGHT,"crouch":KEY_CTRL,"crouch_toggle":KEY_C,"prone":KEY_Z,"run":KEY_SHIFT,"interact":KEY_E,"unarmed":KEY_0,"knife":KEY_1,"pistol":KEY_2,"rifle":KEY_3,"reload":KEY_R,"save":KEY_F5,"load":KEY_F9,"pause":KEY_ESCAPE,"map":KEY_M,"cones":KEY_V,"mute":KEY_F8,"surrender":KEY_G,"time_speed":KEY_F6,"view":KEY_ALT,"jump":KEY_SPACE,"wheel":KEY_TAB,"freeze":KEY_F7,"trophy":KEY_4,"grenade":KEY_5,"molotov":KEY_6,"backpack":KEY_N}
const LABELS={"forward":"Uz priekšu","back":"Atpakaļ","left":"Solis pa kreisi","right":"Solis pa labi","turn_left":"Pagriezties pa kreisi","turn_right":"Pagriezties pa labi","crouch":"Pietupties (turēt)","crouch_toggle":"Pietupties / piecelties","prone":"Rāpus","run":"Skriet","interact":"Darbība","unarmed":"Bez ieroča","knife":"Nazis","pistol":"Pistole","rifle":"Šautene","reload":"Pārlādēt","save":"Saglabāt","load":"Ielādēt","pause":"Pauze","map":"Karte","cones":"Redzes sektori","mute":"Izslēgt skaņu","surrender":"Padoties","time_speed":"Laika ātrums","view":"Skats no acīm","jump":"Lēciens","wheel":"Ieroču aplis (turēt)","freeze":"Pārbaude: apturēt sargus","trophy":"Paņemtais ierocis","grenade":"Rokas granāta","molotov":"Degmaisījuma pudele","backpack":"Mugursoma","fire":"Šaut / nazis","aim":"Tēmēt"}
var bindings: Dictionary={}
var mouse_sensitivity:=0.0025
var fov:=72.0
var values: Dictionary={"master":80.0,"effects":100.0,"ambience":80.0,"voices":100.0,"music":70.0,"resolution":0,"fullscreen":false,"vsync":true,"quality":0,"leaf_wind":0,"leaf_wind_card":"","leaf_wind_slow":false}
var panel: PopupPanel
var waiting:=""
var buttons: Dictionary={}
var note: Label
var restore_menu := false
var return_game: Node
var test_mode:=false
var wind_option: OptionButton
func _ready() -> void:
	layer=200;test_mode="--test" in OS.get_cmdline_user_args()
	for name in ["Effects","Ambience","Voices","Music"]:
		if AudioServer.get_bus_index(name)<0:AudioServer.add_bus();AudioServer.set_bus_name(AudioServer.bus_count-1,name)
	if not test_mode and not "--capture" in OS.get_cmdline_user_args():
		var file:=ConfigFile.new()
		if file.load("user://iestatijumi.cfg")==OK:
			var stored: Variant=file.get_value("game","bindings",{})
			if stored is Dictionary:
				for action in stored:
					var binding: Variant=stored[action]
					if LABELS.has(action) and binding is Dictionary and binding.get("kind") in ["key","mouse"] and binding.get("code") is int:bindings[action]=binding
			mouse_sensitivity=clampf(float(file.get_value("game","sensitivity",0.0025)),0.0005,0.008)
			fov=clampf(float(file.get_value("game","fov",72)),60,95)
			for key in values:
				var v: Variant=file.get_value("game",key,values[key])
				if typeof(v)==typeof(values[key]):values[key]=v
	setup_actions();apply_values();build_ui()
func setup_actions() -> void:
	for action in LABELS:
		if not InputMap.has_action(action):InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var data: Dictionary=bindings.get(action,{"kind":"mouse","code":1 if action=="fire" else 2} if action in ["fire","aim"] else {"kind":"key","code":DEFAULTS[action]})
		var event: InputEvent
		if data.kind=="mouse":event=InputEventMouseButton.new();event.button_index=data.code
		else:event=InputEventKey.new();event.physical_keycode=data.code
		# Noklusētais skata taustiņš ir tieši kreisais Alt: labais (AltGr) latviešu izkārtojumā reizē nospiež arī Ctrl.
		if action=="view" and not bindings.has(action):event.location=KEY_LOCATION_LEFT
		InputMap.action_add_event(action,event)
		if action=="pause":
			var pause_key:=InputEventKey.new();pause_key.physical_keycode=KEY_PAUSE;InputMap.action_add_event(action,pause_key)
func apply_values() -> void:
	for pair in [["Master","master"],["Effects","effects"],["Ambience","ambience"],["Voices","voices"],["Music","music"]]:
		var volume:=clampf(float(values[pair[1]]),0,100)/100
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(pair[0]),linear_to_db(maxf(volume,0.0001)))
	if test_mode:return
	var resolutions: Array[Vector2i]=[Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]
	var window:=get_window();window.mode=Window.MODE_FULLSCREEN if values.fullscreen else Window.MODE_WINDOWED
	if not values.fullscreen:window.size=resolutions[clampi(int(values.resolution),0,2)]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)
func binding_text(action: String) -> String:
	var texts: PackedStringArray=[]
	for e in InputMap.action_get_events(action):texts.append(("kreisais " if e is InputEventKey and e.location==KEY_LOCATION_LEFT else "")+e.as_text().replace(" (Physical)","").replace(" - Physical",""))
	return " / ".join(texts)
func rebind(action: String, event: InputEvent) -> bool:
	if not LABELS.has(action):return false
	var data: Dictionary
	if event is InputEventKey:data={"kind":"key","code":event.physical_keycode if event.physical_keycode!=0 else event.keycode}
	elif event is InputEventMouseButton:data={"kind":"mouse","code":event.button_index}
	else:return false
	for other in LABELS:
		if other==action:continue
		for existing in InputMap.action_get_events(other):
			if existing.is_match(event):return false
	bindings[action]=data;setup_actions()
	if buttons.has(action):buttons[action].text=binding_text(action)
	return true
func slider(parent: Control,title: String,value: float,low: float,high: float,step: float,callback: Callable) -> void:
	var line:=HBoxContainer.new();parent.add_child(line)
	var label:=Label.new();label.text=title;label.custom_minimum_size.x=260;line.add_child(label)
	var control:=HSlider.new();control.min_value=low;control.max_value=high;control.step=step;control.value=value;control.size_flags_horizontal=Control.SIZE_EXPAND_FILL;line.add_child(control);control.value_changed.connect(callback)
func build_ui() -> void:
	panel=PopupPanel.new();add_child(panel);panel.window_input.connect(_input)
	var opaque:=StyleBoxFlat.new();opaque.bg_color=Color("17221e")
	var panel_theme:=Theme.new();panel_theme.set_stylebox("panel","PopupPanel",opaque);panel.theme=panel_theme
	var margin:=MarginContainer.new();panel.add_child(margin)
	for edge in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+edge,20)
	var page:=VBoxContainer.new();margin.add_child(page);page.custom_minimum_size=Vector2(650,520)
	var heading:=Label.new();heading.text="IESTATĪJUMI";heading.add_theme_font_size_override("font_size",26);page.add_child(heading)
	var tabs:=TabContainer.new();tabs.size_flags_vertical=Control.SIZE_EXPAND_FILL;page.add_child(tabs)
	var sound:=VBoxContainer.new();sound.name="Skaņa un attēls";sound.add_theme_constant_override("separation",14);tabs.add_child(sound)
	for pair in [["Kopējais skaļums","master"],["Efekti","effects"],["Mežs un laikapstākļi","ambience"],["Balsis","voices"],["Izvēlnes mūzika","music"]]:
		slider(sound,pair[0],values[pair[1]],0,100,1,func(value):values[pair[1]]=value;apply_values())
	var resolution:=OptionButton.new();resolution.add_item("1280 × 720");resolution.add_item("1600 × 900");resolution.add_item("1920 × 1080");resolution.selected=clampi(int(values.resolution),0,2);sound.add_child(resolution);resolution.item_selected.connect(func(index):values.resolution=index;apply_values())
	var quality_line:=HBoxContainer.new();sound.add_child(quality_line)
	var quality_label:=Label.new();quality_label.text="Grafikas kvalitāte";quality_label.custom_minimum_size.x=260;quality_line.add_child(quality_label)
	var quality:=OptionButton.new();quality.name="Quality";quality.add_item("Zema — OpenGL, vecākām videokartēm");quality.add_item("Augsta — Forward+, jaudīgai videokartei");quality.selected=clampi(int(values.quality),0,1);quality.size_flags_horizontal=Control.SIZE_EXPAND_FILL;quality_line.add_child(quality)
	quality.item_selected.connect(func(index):values.quality=index;note.text=quality_note())
	var wind_line:=HBoxContainer.new();sound.add_child(wind_line)
	var wind_label:=Label.new();wind_label.text="Lapu kustība vējā";wind_label.custom_minimum_size.x=260;wind_line.add_child(wind_label)
	var wind:=OptionButton.new();wind.name="LeafWind";wind.add_item("Automātiski — izslēdzas, ja ar to spēle bremzē");wind.add_item("Ieslēgta");wind.add_item("Izslēgta — vājākām videokartēm");wind.selected=clampi(int(values.leaf_wind),0,2);wind.size_flags_horizontal=Control.SIZE_EXPAND_FILL;wind_line.add_child(wind)
	wind_option=wind
	wind.item_selected.connect(func(index):
		values.leaf_wind=index
		if is_instance_valid(return_game) and return_game.get("landscape")!=null:return_game.landscape.use_wind(leaf_wind_on()))
	for pair in [["Pilnekrāna režīms","fullscreen"],["Vertikālā sinhronizācija","vsync"]]:
		var check:=CheckButton.new();check.text=pair[0];check.button_pressed=values[pair[1]];sound.add_child(check);check.toggled.connect(func(on):values[pair[1]]=on;apply_values())
	slider(sound,"Peles jutība",mouse_sensitivity,0.0005,0.008,0.0001,func(value):mouse_sensitivity=value)
	slider(sound,"Skata leņķis",fov,60,95,1,func(value):fov=value)
	var scroll:=ScrollContainer.new();scroll.name="Vadība";tabs.add_child(scroll)
	var controls:=VBoxContainer.new();controls.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(controls)
	for action in LABELS:
		var row:=HBoxContainer.new();controls.add_child(row)
		var label:=Label.new();label.text=LABELS[action];label.custom_minimum_size.x=280;row.add_child(label)
		var button:=Button.new();button.text=binding_text(action);button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(button);buttons[action]=button
		button.pressed.connect(func():waiting=action;note.text="Nospied jauno taustiņu vai peles pogu. Esc — atcelt.")
	note=Label.new();note.text="Izmaiņas spēlē darbojas uzreiz. Saglabā, lai tās paliktu nākamajai reizei.";note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;page.add_child(note)
	var footer:=HBoxContainer.new();page.add_child(footer)
	var defaults:=Button.new();defaults.text="Atjaunot vadības pogas";footer.add_child(defaults);defaults.pressed.connect(func():bindings.clear();setup_actions();refresh_buttons())
	var save:=Button.new();save.text="Saglabāt un aizvērt";footer.add_child(save);save.pressed.connect(save_and_close)
	var close:=Button.new();close.text="Aizvērt";footer.add_child(close);close.pressed.connect(func():waiting="";panel.hide())
	panel.popup_hide.connect(close_panel)
# Renderi var nomainīt tikai palaišanas brīdī, tāpēc kvalitātes maiņa prasa pārstartēšanu.
# Lapu kustība vējā (landscape.gd use_wind(), leaf_wind.gd). leaf_wind: 0 — automātiski, 1 — ieslēgta, 2 — izslēgta.
# Automātiskajā režīmā leaf_wind_card ir videokarte, ar kuru mērījums jau veikts, leaf_wind_slow — tā iznākums.
func adapter() -> String:
	return RenderingServer.get_video_adapter_name()
func automated() -> bool:
	return test_mode or "--capture" in OS.get_cmdline_user_args() or "--write-movie" in OS.get_cmdline_args() or DisplayServer.get_name()=="headless"
func leaf_wind_on() -> bool:
	if int(values.leaf_wind)!=0:return int(values.leaf_wind)==1
	if values.leaf_wind_card==adapter() and not adapter().is_empty():return not values.leaf_wind_slow
	return automated() # pirms mērījuma spēlē kustība ir izslēgta; testos, kadru uzņemšanā un video — ieslēgta
func leaf_wind_trial() -> bool:
	return int(values.leaf_wind)==0 and not automated() and (values.leaf_wind_card!=adapter() or adapter().is_empty())
# Mērījuma iznākumu saglabā uzreiz, nemainot pārējos saglabātos iestatījumus.
func leaf_wind_result(slow: bool,path: String="user://iestatijumi.cfg") -> void:
	values.leaf_wind_card=adapter();values.leaf_wind_slow=slow
	if test_mode and path=="user://iestatijumi.cfg":return
	var file:=ConfigFile.new();file.load(path)
	file.set_value("game","leaf_wind_card",values.leaf_wind_card);file.set_value("game","leaf_wind_slow",slow);file.save(path)
func quality_note() -> String:
	var active:=1 if get_node("/root/Quality").high else 0
	if int(values.quality)==active:return "Izmaiņas spēlē darbojas uzreiz. Saglabā, lai tās paliktu nākamajai reizei."
	return "Grafikas kvalitāte mainīsies pēc „Saglabāt un aizvērt” un spēles pārstartēšanas."
func refresh_buttons() -> void:
	for action in buttons:buttons[action].text=binding_text(action)
func close_panel() -> void:
	waiting=""
	if restore_menu and is_instance_valid(return_game):return_game.menu.show()
	restore_menu=false
func open(game: Node=null) -> void:
	return_game=game
	restore_menu=game!=null and game.menu.visible
	if restore_menu:game.menu.hide()
	if game!=null:game.paused=true
	if values.leaf_wind_card==adapter() and not adapter().is_empty():wind_option.set_item_text(0,"Automātiski — šai videokartei izslēgta, jo bremzēja" if values.leaf_wind_slow else "Automātiski — šai videokartei ieslēgta")
	refresh_buttons();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;panel.popup_centered(Vector2i(700,600))
	var fallback: String=get_node("/root/Quality").notice
	note.text=fallback if not fallback.is_empty() else quality_note()
	await get_tree().process_frame
	await get_tree().process_frame
	panel.reset_size();panel.popup_centered(Vector2i(700,600))
func save_settings(path: String) -> bool:
	var file:=ConfigFile.new();file.set_value("game","bindings",bindings);file.set_value("game","sensitivity",mouse_sensitivity);file.set_value("game","fov",fov)
	for key in values:file.set_value("game",key,values[key])
	return file.save(path)==OK
func save_and_close() -> void:
	if not test_mode and not save_settings("user://iestatijumi.cfg"):
		note.text="Iestatījumus neizdevās saglabāt.";return
	waiting="";panel.hide()
func _input(event: InputEvent) -> void:
	if waiting.is_empty() or not panel.visible:return
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:waiting="";note.text="Pogas maiņa atcelta.";get_viewport().set_input_as_handled();return
	if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed):
		if rebind(waiting,event):waiting="";note.text="Poga mainīta."
		else:note.text="Šī poga jau piešķirta citai darbībai. Izvēlies citu."
		get_viewport().set_input_as_handled()

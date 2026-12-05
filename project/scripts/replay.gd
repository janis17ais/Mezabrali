extends Node
# Portable state recording at 10 Hz; no simulation or AI runs during playback.
const LIMIT=18000
const ACTOR_FIELDS=["position","rotation","velocity","phase","step","yaw","pitch","crouching","prone","running","health","dead","state","facing","last_seen","lost_time","suspicion","waypoint","fire_timer","burst_left","challenged","report_timer","tactic_timer","cover_target","path_goal","path_timer"]
var game: Node3D
var recording:=false
var playing:=false
var running:=true
var frames: Array=[]
var timer:=0.0
var cursor:=0.0
var rate:=1.0
var mode:=0
var free_look:=false
var camera: Camera3D
var overlay: CanvasLayer
var bar: HSlider
var clock_label: Label
var view_selector: OptionButton
var library: PopupPanel
var files: ItemList
var status: Label
var live: Dictionary={}
var live_extra: Dictionary={}
var pending_events: Array=[]
var pending_audio: Array=[]
var updating:=false
var last_frame:=-1
# Video saglabāšana (video_export.gd): meta — ieraksta faila ziņas par misiju; exporting — šis process raksta video.
var video: Node
var video_view: OptionButton
var current_path:=""
var meta: Dictionary={}
var exporting:=false
var export_tail:=0.0
const EXPORT_TAIL:=0.5
const VIEW_TITLES:=["Spēlētāja acis","1. sarga acis","2. sarga acis","3. sarga acis","Brīvā kamera"]
func _ready() -> void:
	video=preload("res://scripts/video_export.gd").new();video.game=game;add_child(video)
	video.changed.connect(func():
		if status!=null:status.text=video.note)
	camera=Camera3D.new();camera.near=0.05;camera.far=500;add_child(camera)
	overlay=CanvasLayer.new();overlay.layer=150;add_child(overlay)
	var panel:=PanelContainer.new();overlay.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE);panel.offset_top=-94
	var column:=VBoxContainer.new();panel.add_child(column)
	var row:=HBoxContainer.new();column.add_child(row)
	var toggle:=Button.new();toggle.text="Atskaņot / pauze";row.add_child(toggle);toggle.pressed.connect(toggle_pause)
	var views:=OptionButton.new();view_selector=views;row.add_child(views)
	for title in ["Spēlētāja acis","1. sarga acis","2. sarga acis","3. sarga acis","Brīvā kamera"]:views.add_item(title)
	views.item_selected.connect(set_view)
	var speed:=OptionButton.new();row.add_child(speed)
	for title in ["0,5×","1×","2×","4×"]:speed.add_item(title)
	speed.selected=1;speed.item_selected.connect(func(i):rate=[0.5,1.0,2.0,4.0][i])
	clock_label=Label.new();clock_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(clock_label)
	var film:=Button.new();film.text="Saglabāt kā video…";film.tooltip_text="Saglabā visu ierakstu video failā ar pašreiz izvēlēto skatu. Brīvā kamera video paliek tur, kur tā ir tagad.";row.add_child(film);film.pressed.connect(func():save_video(current_path,mode))
	var close:=Button.new();close.text="Beigt skatīties";row.add_child(close);close.pressed.connect(stop_playback)
	bar=HSlider.new();bar.step=0.01;column.add_child(bar);bar.value_changed.connect(func(value):
		if not updating:clear_audio();seek(value))
	var help:=Label.new();help.text="Esc / Pause — pauze vai turpināt. Brīvā kamera: WASD — kustība, Q/E — lejup/augšup, pele — skatiens, Shift — ātrāk, Tab — kursors / kamera.";column.add_child(help)
	overlay.hide()
	library=PopupPanel.new();add_child(library)
	var library_theme:=Theme.new();var library_style:=StyleBoxFlat.new();library_style.bg_color=Color("17221e");library_style.content_margin_left=16;library_style.content_margin_right=16;library_style.content_margin_top=16;library_style.content_margin_bottom=16;library_theme.set_stylebox("panel","PopupPanel",library_style);library.theme=library_theme
	var box:=VBoxContainer.new();box.custom_minimum_size=Vector2(650,380);library.add_child(box)
	status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.custom_minimum_size.x=620;status.add_theme_font_size_override("font_size",16);status.text="SPĒLES IERAKSTI";box.add_child(status)
	files=ItemList.new();files.custom_minimum_size.y=280;files.size_flags_vertical=Control.SIZE_EXPAND_FILL;box.add_child(files)
	var buttons:=HBoxContainer.new();box.add_child(buttons)
	var open:=Button.new();open.text="Skatīties izvēlēto";buttons.add_child(open);open.pressed.connect(func():
		var selected:=files.get_selected_items()
		if not selected.is_empty():
			if load_recording(files.get_item_metadata(selected[0])):library.hide()
			else:status.text="Ieraksts bojāts vai neatbilst šai versijai vai šai misijai.")
	var back:=Button.new();back.text="Aizvērt";buttons.add_child(back);back.pressed.connect(func():library.hide())
	var film_row:=HBoxContainer.new();box.add_child(film_row)
	var export:=Button.new();export.text="Saglabāt kā video…";film_row.add_child(export);export.pressed.connect(func():
		var selected:=files.get_selected_items()
		if selected.is_empty():status.text="Vispirms izvēlies ierakstu."
		else:save_video(files.get_item_metadata(selected[0]),video_view.selected))
	video_view=OptionButton.new();film_row.add_child(video_view)
	for i in range(4):video_view.add_item("Skats: "+VIEW_TITLES[i])
	var stop:=Button.new();stop.text="Atcelt video";film_row.add_child(stop);stop.pressed.connect(func():video.cancel())
	var kinds:=Label.new();kinds.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;kinds.custom_minimum_size.x=620;kinds.add_theme_font_size_override("font_size",12);box.add_child(kinds)
	kinds.text="Video formāti: AVI, OGV, MP4, WebM. 1280 × 720, 30 kadri sekundē, ar skaņu." if not video.encoder().is_empty() else "Video formāti: AVI un OGV, 1280 × 720, 30 kadri sekundē, ar skaņu. MP4 un WebM parādīsies, ja mapē „tools” blakus mapei „project” ieliksi ffmpeg.exe (vai tas būs sistēmas PATH)."
# Ieraksta faila ziņas bez kadru pārbaudes: garums un misija. Tukša vārdnīca — fails nav ieraksts.
func peek(path: String) -> Dictionary:
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>256000000:return {}
	var data: Variant=JSON.parse_string(file.get_as_text());file.close()
	if not data is Dictionary or data.get("version")!=17 or not data.get("frames") is Array or data.frames.is_empty() or data.frames.size()>LIMIT:return {}
	var info:={"seconds":(data.frames.size()-1)*0.1}
	for key in ["site","role","moment"]:
		if data.get(key) is String:info[key]=data[key]
	return info
# Vecākos ierakstos misijas ziņu nav — tad ņem pašreiz ielādēto misiju un tēlu.
func video_options(info: Dictionary,view: int) -> Dictionary:
	var acting: bool=game.scenario!=null and game.scenario.running()
	var options:={"view":clampi(view,0,4),"seconds":float(info.get("seconds",0)),"site":str(info.get("site",game.site)),"role":str(info.get("role",game.scenario.role if acting else "")),"moment":str(info.get("moment",game.scenario.moment if acting else ""))}
	if options.view==4:options.camera=[camera.position.x,camera.position.y,camera.position.z,camera.rotation.x,camera.rotation.y,camera.rotation.z]
	return options
func save_video(path: String,view: int) -> void:
	if path.is_empty():video.say("Šis ieraksts nav saglabāts failā — video no tā uztaisīt nevar.");return
	var info:=peek(path)
	if info.is_empty():video.say("Ieraksts bojāts vai neatbilst šai versijai.");return
	if playing and running:toggle_pause()
	video.ask(path,video_options(info,view))
# Bērna procesā (boot.gd export_video()): atskaņo ierakstu bez vadības joslas un beigās aizver programmu.
func begin_export(view: int,place: Array) -> void:
	exporting=true;export_tail=0.0;rate=1.0;running=true;overlay.hide();set_view(view)
	if mode==4:
		free_look=false;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		if place.size()==6:camera.position=Vector3(place[0],place[1],place[2]);camera.rotation=Vector3(place[3],place[4],place[5])
	seek(0)
func actor(node: Node) -> Dictionary:
	var data: Dictionary={};var names: Array=[]
	for property in node.get_property_list():names.append(property.name)
	for key in ACTOR_FIELDS:
		if key in names:
			var value: Variant=node.get(key)
			data[key]=game.vector_data(value) if value is Vector3 else value
	return data
func restore_actor(node: Node,data: Dictionary) -> void:
	for key in data:
		var value: Variant=data[key]
		node.set(key,game.from_data(value) if value is Array else value)
# --- Apvidus misijas (Kliģenes) stāvoklis kadrā ---
# Papildus spēlētājam un sargiem kadrā ir: savējie, ciema ļaudis un lauku strādnieki (katrs kā skaitļu rinda PERSON),
# mašīna, uguns (degošie laukumi, degošās un nodegušās mājas — throwables.save_data()), izkustējušies vai nošautie lopi,
# karogs. Demo misijā šīs daļas nav ("site" ir null), un vecāki ieraksti bez tās joprojām der.
# PERSON: [x, y, z, skata x, skata z, veselība, pazīmes, soļa fāze, ātrums]; pazīmes: 1 kritis, 2 paslēpts, 4 tup, 8 tēmē,
# 16 sēž mašīnā, 32 pie stūres.
const PERSON:=9
const PEOPLE_LIMIT:=64
var made_jeep:=false
var fire_mark:=""
var stirred: Dictionary={}
func person_row(person: Node) -> Array:
	var flags: int=(1 if person.dead else 0)|(0 if person.visible else 2)|(4 if person.crouched else 0)|(8 if person.aiming else 0)|(16 if person.riding else 0)|(32 if person.riding and person.ride_seat==0 else 0)|(64 if person.model.get_meta("prone",false) else 0)
	return [snappedf(person.position.x,0.01),snappedf(person.position.y,0.01),snappedf(person.position.z,0.01),snappedf(person.facing.x,0.01),snappedf(person.facing.z,0.01),person.health,flags,snappedf(person.phase,0.01),snappedf(Vector2(person.velocity.x,person.velocity.z).length(),0.01)]
func site_snapshot() -> Variant:
	var scenario=game.scenario
	if scenario==null or not scenario.running():return null
	var car: Variant=null
	if is_instance_valid(scenario.jeep):
		var jeep=scenario.jeep
		car={"at":game.vector_data(jeep.position),"heading":jeep.heading,"speed":jeep.speed,"loaded":jeep.loaded,"wrecked":jeep.wrecked,"burning":jeep.burning,"shown":jeep.visible}
	var beasts: Array=[]
	var herd: Array=game.landscape.animals
	for i in range(herd.size()):
		var beast=herd[i]
		if beast.dead or Vector2(beast.position.x-beast.home.x,beast.position.z-beast.home.z).length()>0.05:beasts.append([i,snappedf(beast.position.x,0.01),snappedf(beast.position.z,0.01),snappedf(beast.rotation.y,0.01),1 if beast.dead else 0])
	return {"allies":scenario.allies.filter(is_instance_valid).map(person_row),"civilians":scenario.civilians.filter(is_instance_valid).map(person_row),"workers":scenario.workers.filter(is_instance_valid).map(person_row),"jeep":car,"fire":game.throwables.save_data(),"animals":beasts,"flag":scenario.flag_raised}
func valid_site(part: Variant) -> bool:
	if part==null:return true
	if not part is Dictionary or game.scenario==null or not game.landscape.get("animals") is Array:return false
	for key in ["allies","civilians","workers"]:
		if not part.get(key) is Array or part[key].size()>PEOPLE_LIMIT:return false
		for row in part[key]:
			if not row is Array or row.size()!=PERSON:return false
			for value in row:
				if not game.valid_number(value,-100000,100000):return false
	var car: Variant=part.get("jeep")
	if car!=null:
		if not car is Dictionary or not game.valid_vector(car.get("at")) or not game.valid_number(car.get("heading"),-1000,1000) or not game.valid_number(car.get("speed"),-100,100):return false
		for key in ["loaded","wrecked","burning","shown"]:
			if not car.get(key) is bool:return false
	if not game.throwables.valid_data(part.get("fire")) or not part.get("flag") is bool or not part.get("animals") is Array:return false
	for row in part.animals:
		if not row is Array or row.size()!=5 or not game.valid_number(row[0],0,game.landscape.animals.size()-1):return false
		for value in row:
			if not game.valid_number(value,-100000,100000):return false
	return true
func pose_people(list: Array,rows: Array,wheel: Vector3) -> void:
	for i in range(list.size()):
		var person=list[i]
		if not is_instance_valid(person):continue
		if i>=rows.size():person.hide();continue
		var row: Array=rows[i]
		person.replay_pose(Vector3(row[0],row[1],row[2]),Vector3(row[3],0,row[4]),int(row[5]),int(row[6]),float(row[7]),float(row[8]),wheel if int(row[6])&32!=0 else Vector3.INF)
func apply_site(part: Variant) -> void:
	var scenario=game.scenario
	if part==null or scenario==null or not scenario.running():return
	var wheel:=Vector3.INF
	var car: Variant=part.jeep
	if car!=null and not is_instance_valid(scenario.jeep):scenario.build_jeep();made_jeep=true
	if is_instance_valid(scenario.jeep):
		var jeep=scenario.jeep
		jeep.visible=car!=null and bool(car.shown)
		if car!=null:
			jeep.place(game.from_data(car.at),float(car.heading));jeep.speed=float(car.speed)
			if bool(car.loaded)!=jeep.loaded:
				if car.loaded:jeep.load_cargo()
				else:jeep.unload_cargo()
			wheel=jeep.wheel_point()
	pose_people(scenario.allies,part.allies,wheel);pose_people(scenario.civilians,part.civilians,wheel);pose_people(scenario.workers,part.workers,wheel)
	var mark:=JSON.stringify([part.fire.get("fires",[]).map(func(fire):return fire.position),part.fire.get("house_fires",[]).map(func(blaze):return blaze.house),part.fire.get("burnt",[])])
	if mark!=fire_mark:fire_mark=mark;game.throwables.restore(part.fire)
	var herd: Array=game.landscape.animals
	var now: Dictionary={}
	for row in part.animals:
		var beast=herd[int(row[0])];now[int(row[0])]=true
		if int(row[4])==1 and not beast.dead:beast.fall()
		elif int(row[4])==0 and beast.dead:beast.revive()
		if not beast.dead:
			var to: Vector3=game.landscape.on_ground(Vector3(row[1],0,row[2]))
			beast.gait(Vector2(to.x-beast.position.x,to.z-beast.position.z).length()/0.1,0.1);beast.position=to;beast.rotation.y=float(row[3])
	for i in stirred:
		if not now.has(i):
			var beast=herd[i]
			if beast.dead:beast.revive()
			beast.position=beast.home;beast.gait(0.0,1.0)
	stirred=now
	if scenario.flag_raised!=bool(part.flag):scenario.flag_raised=bool(part.flag);game.landscape.set_flag(scenario.flag_raised)
# Starp diviem kadriem tēli un mašīna slīd vienmērīgi.
func blend_site(left: Variant,right: Variant,fraction: float) -> void:
	var scenario=game.scenario
	if left==null or right==null or scenario==null or not scenario.running():return
	if left.jeep!=null and right.jeep!=null and is_instance_valid(scenario.jeep):scenario.jeep.place(game.from_data(left.jeep.at).lerp(game.from_data(right.jeep.at),fraction),lerp_angle(float(left.jeep.heading),float(right.jeep.heading),fraction))
	for pair in [[scenario.allies,"allies"],[scenario.civilians,"civilians"],[scenario.workers,"workers"]]:
		var list: Array=pair[0];var a: Array=left[pair[1]];var b: Array=right[pair[1]]
		for i in range(mini(list.size(),mini(a.size(),b.size()))):
			if is_instance_valid(list[i]):list[i].position=Vector3(a[i][0],a[i][1],a[i][2]).lerp(Vector3(b[i][0],b[i][1],b[i][2]),fraction)
func snapshot() -> Dictionary:
	var patrols: Array=[]
	for guard in game.guards:patrols.append({"actor":actor(guard),"smoke":[guard.smoking.remaining,guard.smoking.elapsed,guard.smoking.next_pause],"shown":guard.visible,"ride":guard.riding})
	return {"site":site_snapshot(),"player":actor(game.player),"guards":patrols,"dog":actor(game.dog),"dog_rotation":game.vector_data(game.dog.model.rotation),"dog_state":game.dog.save_data(),"combat":game.combat.save_data(),"aim":game.combat.aiming,"knife":game.combat.knife_left,"weather":game.weather.save_data(),"doors":game.doors.map(func(d):return d.opened),"glass":game.farm15.windows.map(func(w):return w.broken),"wildlife":game.wildlife.save_data(),"documents":game.documents,"events":pending_events.duplicate(true),"audio":pending_audio.duplicate(true)}
func apply(frame: Dictionary) -> void:
	restore_actor(game.player,frame.player)
	if game.combat.weapon!=int(frame.combat.weapon):game.combat.weapon=int(frame.combat.weapon);game.combat.update_model()
	game.combat.health=int(frame.combat.health);game.combat.aiming=frame.aim
	game.player.model.set_meta("grapple",frame.dog_state.state=="LATCHED");game.player.model.set_meta("knife_variant",0);game.player.model.set_meta("prone",game.player.prone);game.player.model.set_meta("knife_mode",frame.knife>0)
	game.player.model.set_meta("knife_progress",1-float(frame.knife)/0.6)
	game.player.model.rotation.y=game.player.yaw
	game.player.model.set_meta("gait_speed",Vector2(game.player.velocity.x,game.player.velocity.z).length())
	game.art.animate(game.player.model,game.player.step,minf(1,game.player.velocity.length()),game.player.crouching,frame.aim,0,0,false,0.1)
	for i in range(game.guards.size()):
		var guard=game.guards[i];var data: Dictionary=frame.guards[i]
		restore_actor(guard,data.actor);guard.model.rotation.y=atan2(-guard.facing.x,-guard.facing.z)
		guard.visible=bool(data.get("shown",true));guard.riding=bool(data.get("ride",false))
		guard.model.set_meta("gait_speed",Vector2(guard.velocity.x,guard.velocity.z).length())
		game.art.animate(guard.model,guard.phase,minf(1,guard.velocity.length()),false,guard.state in ["CHALLENGE","COVER","HOUSE"],0,0,guard.dead,0.1)
		if guard.riding and not guard.dead:game.art.sit(guard.model,guard.ride_wheel)
		guard.smoking.cancel();guard.smoking.remaining=data.smoke[0];guard.smoking.elapsed=data.smoke[1];guard.smoking.next_pause=maxf(0,data.smoke[2]);guard.smoking.pose();guard.update_view_cone()
	restore_actor(game.dog,frame.dog);game.dog.state=frame.dog_state.state;game.dog.health=int(frame.dog_state.health)
	game.dog.model.rotation=game.from_data(frame.dog_rotation)
	game.dog.visual.animate(game.dog.phase,minf(1,game.dog.velocity.length()),game.dog.state=="LATCHED",false,str(frame.dog_state.get("mourn","")),float(frame.dog_state.get("mourn_time",0.0)))
	game.weather.restore(frame.weather)
	for i in range(game.doors.size()):game.doors[i].set_open(frame.doors[i],true)
	for i in range(game.farm15.windows.size()):game.farm15.windows[i].restore(frame.glass[i])
	if game.wildlife.animals.size()!=frame.wildlife.animals.size():game.wildlife.restore(frame.wildlife)
	else:
		game.wildlife.last_hour=int(frame.wildlife.hour)
		for i in range(game.wildlife.animals.size()):
			var animal: Dictionary=game.wildlife.animals[i];var saved: Dictionary=frame.wildlife.animals[i]
			animal.node.position=game.from_data(saved.position);animal.goal=game.from_data(saved.goal);animal.fear=saved.fear;animal.phase=float(saved.get("phase",0));animal.speed=float(saved.get("speed",0));animal.node.rotation.y=float(saved.get("heading",0));game.wildlife.animate_deer(animal,0,animal.speed)
	game.documents=frame.documents;game.marker.visible=not game.documents
	apply_site(frame.get("site"))
func start_recording() -> bool:
	if playing:return false
	frames.clear();pending_events.clear();pending_audio.clear();timer=0;recording=true;frames.append(snapshot());game.message("Ieraksts sākts. Apturēšana — pauzes izvēlnē.");return true
func stop_recording(path: String="") -> String:
	if not recording:return ""
	if frames.size()<LIMIT:frames.append(snapshot())
	recording=false
	if path.is_empty():
		DirAccess.make_dir_recursive_absolute("user://ieraksti")
		path="user://ieraksti/"+Time.get_datetime_string_from_system().replace(":","-")+".json"
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file==null:game.message("Ierakstu neizdevās saglabāt.");return ""
	var acting: bool=game.scenario!=null and game.scenario.running()
	file.store_string(JSON.stringify({"version":17,"interval":0.1,"site":game.site,"role":game.scenario.role if acting else "","moment":game.scenario.moment if acting else "","frames":frames}));file.close();game.message("Ieraksts saglabāts. Atver ‘Skatīties ierakstus’.");return path
func toggle_recording() -> void:
	if recording:stop_recording()
	else:start_recording()
func show_library() -> void:
	if recording:stop_recording()
	game.paused=true;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;files.clear()
	DirAccess.make_dir_recursive_absolute("user://ieraksti")
	var list:=DirAccess.get_files_at("user://ieraksti");list.reverse()
	for name in list:
		if name.ends_with(".json"):
			var i:=files.add_item(name.trim_suffix(".json"));files.set_item_metadata(i,"user://ieraksti/"+name)
	status.text="SPĒLES IERAKSTI — izvēlies ierakstu" if files.item_count>0 else "Ierakstu vēl nav. Pauzes izvēlnē izvēlies ‘Sākt / apturēt ierakstu’."
	library.popup_centered(Vector2i(700,450))
	await get_tree().process_frame
	await get_tree().process_frame
	library.reset_size();library.popup_centered(Vector2i(700,450))
func valid_frame(frame: Variant) -> bool:
	if not frame is Dictionary:return false
	for key in ["player","guards","dog","dog_rotation","dog_state","combat","aim","knife","weather","doors","glass","wildlife","documents","events","audio"]:
		if not frame.has(key):return false
	if not frame.player is Dictionary or not frame.dog is Dictionary or not frame.guards is Array or frame.guards.size()!=game.guards.size():return false
	if not valid_site(frame.get("site")):return false
	if not frame.combat is Dictionary:return false
	var combat_check: Dictionary=frame.combat.duplicate(true);combat_check.health=maxf(1,float(combat_check.get("health",-1)))
	if not game.valid_number(frame.combat.get("health"),0,100) or not game.valid_vector(frame.dog_rotation):return false
	if not game.combat.valid_data(combat_check) or not game.dog.valid_data(frame.dog_state) or not game.weather.valid_data(frame.weather):return false
	if not frame.doors is Array or frame.doors.size()!=game.doors.size() or not frame.glass is Array or frame.glass.size()!=game.farm15.windows.size():return false
	if not frame.aim is bool or not frame.documents is bool or not game.valid_number(frame.knife,0,0.6) or not frame.events is Array:return false
	for value in frame.doors+frame.glass:
		if not value is bool:return false
	var actors: Array=[frame.player,frame.dog]
	var templates: Array=[actor(game.player),actor(game.dog)]
	for guard in frame.guards:
		if not guard is Dictionary or not guard.get("actor") is Dictionary or not guard.get("smoke") is Array or guard.smoke.size()!=3 or not guard.get("shown",true) is bool or not guard.get("ride",false) is bool:return false
		for smoke_index in range(3):
			# Older recordings captured the countdown just after it crossed zero.
			if not game.valid_number(guard.smoke[smoke_index],-1.0 if smoke_index==2 else 0.0,1000):return false
		actors.append(guard.actor);templates.append(actor(game.guards[templates.size()-2]))
	for actor_index in range(actors.size()):
		var data: Dictionary=actors[actor_index]
		var template: Dictionary=templates[actor_index]
		if data.size()!=template.size():return false
		for key in template:
			if not data.has(key):return false
			if template[key] is Array:
				if not game.valid_vector(data[key]):return false
			elif template[key] is bool:
				if not data[key] is bool:return false
			elif template[key] is String:
				if not data[key] is String:return false
			elif not game.valid_number(data[key],-10000000,10000000):return false
		if not game.valid_vector(data.get("position")):return false
		for key in data:
			if not key in ACTOR_FIELDS:return false
			var value: Variant=data[key]
			if value is Array:
				if not game.valid_vector(value):return false
			elif not (value is bool or value is String or game.valid_number(value,-10000000,10000000)):return false
	for event in frame.events:
		if not event is Array or event.size()!=2 or not game.valid_vector(event[0]) or not game.valid_vector(event[1]):return false
	if not frame.audio is Array:return false
	for event in frame.audio:
		if not event is Array or event.size()!=3 or not event[0] is String or not game.sound.streams.has(event[0]) or not game.valid_vector(event[1]) or not game.valid_number(event[2],-80,24):return false
	return game.wildlife.valid_data(frame.wildlife)
func load_recording(path: String) -> bool:
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>256000000:return false
	var data: Variant=JSON.parse_string(file.get_as_text());file.close()
	if not data is Dictionary or data.get("version")!=17 or not data.get("frames") is Array or data.frames.is_empty() or data.frames.size()>LIMIT:return false
	if data.get("site") is String and data.site!=game.site:return false # ieraksts no citas misijas apvidus
	for frame in data.frames:
		if not valid_frame(frame):return false
	begin_playback(data.frames);current_path=path;meta={}
	for key in ["site","role","moment"]:
		if data.get(key) is String:meta[key]=data[key]
	return true
func begin_playback(data: Array) -> void:
	if recording:stop_recording()
	if playing:stop_playback()
	clear_audio();fire_mark="";stirred={};current_path="";meta={};live=snapshot();live_extra={"combat":game.combat.save_data(),"squad":game.squad.save_data(),"contacts":game.contacts.save_data(),"tracks":game.tracks.save_data(),"result":game.result,"started":game.started}
	live_extra.transient={}
	for key in ["reload_left","cooldown","recoil","knife_left","knife_pending","knife_drawn","knife_hits","knife_variant","stealth_target","aiming"]:live_extra.transient[key]=game.combat.get(key)
	live_extra.guard_paths=game.guards.map(func(g):return g.path_points.duplicate())
	live_extra.dog=game.dog.save_data();live_extra.player_visible=game.player.model.visible
	frames=data;playing=true;running=true;cursor=0;last_frame=-1;mode=0;view_selector.selected=0;game.paused=true;game.menu.hide();game.menu.get_parent().hide();game.player.sight_weapon.hide();overlay.show();camera.current=true;bar.max_value=maxf(0,(frames.size()-1)*0.1);Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;seek(0)
func set_view(value: int) -> void:
	mode=clampi(value,0,4);view_selector.selected=mode
	if mode==4:camera.position=game.player.position+Vector3(0,3,5);camera.look_at(game.player.position+Vector3.UP)
	free_look=mode==4
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if free_look else Input.MOUSE_MODE_VISIBLE
	update_camera()
func seek(seconds: float) -> void:
	if not playing:return
	cursor=clampf(seconds,0,(frames.size()-1)*0.1);last_frame=int(cursor*10);apply(frames[last_frame]);update_camera()
func update_camera() -> void:
	game.player.model.visible=mode!=0
	for i in range(game.guards.size()):game.guards[i].model.visible=mode!=i+1
	if mode==0:
		camera.position=game.player.position+Vector3.UP*game.player.eye_height();camera.rotation=Vector3(game.player.pitch,game.player.yaw,0)
	elif mode<4:
		var guard=game.guards[mode-1];var direction: Vector3=game.art.head_direction(guard.model)
		camera.position=game.art.head_position(guard.model)+direction*0.06
		camera.look_at(camera.position+direction,Vector3.FORWARD if absf(direction.dot(Vector3.UP))>0.99 else Vector3.UP)
func stop_playback() -> void:
	if not playing:return
	playing=false;free_look=false;clear_audio();overlay.hide();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	apply(live);game.combat.restore(live_extra.combat);game.squad.restore(live_extra.squad);game.contacts.restore(live_extra.contacts);game.tracks.restore(live_extra.tracks);game.result=live_extra.result;game.started=live_extra.started
	game.dog.restore(live_extra.dog)
	for key in live_extra.transient:game.combat.set(key,live_extra.transient[key])
	game.player.model.visible=live_extra.player_visible
	for i in range(game.guards.size()):game.guards[i].model.show();game.guards[i].path_points.assign(live_extra.guard_paths[i])
	if made_jeep and game.scenario!=null and is_instance_valid(game.scenario.jeep):game.scenario.jeep.queue_free();game.scenario.jeep=null
	made_jeep=false
	game.player.apply_camera();game.player.camera.current=true;game.paused=true;game.menu.get_parent().show();game.menu.show()
func clear_audio() -> void:
	for child in game.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop();child.queue_free()
func sound_event(name: String,pos: Vector3,volume: float) -> void:
	if recording:pending_audio.append([name,game.vector_data(pos),volume])
func shot(from: Vector3,to: Vector3) -> void:
	if recording:pending_events.append([game.vector_data(from),game.vector_data(to)])
func _process(delta: float) -> void:
	if recording and game.active():
		timer+=delta
		if timer>=0.1:
			timer=fmod(timer,0.1);frames.append(snapshot());pending_events.clear();pending_audio.clear()
			if frames.size()>=LIMIT:stop_recording()
	if not playing:return
	game.paused=true
	if exporting and cursor>=(frames.size()-1)*0.1:
		export_tail+=delta
		if export_tail>=EXPORT_TAIL:exporting=false;get_tree().quit(0)
	if running:cursor=minf(cursor+delta*rate,(frames.size()-1)*0.1)
	var index:=int(cursor*10)
	if index!=last_frame:
		apply(frames[index]);last_frame=index
		for event in frames[index].events:game.combat.trace(game.from_data(event[0]),game.from_data(event[1]))
		for event in frames[index].audio:game.sound.play_at(event[0],game.from_data(event[1]),event[2])
	if mode==4 and free_look:
		var direction:=Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_E))-float(Input.is_physical_key_pressed(KEY_Q)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		camera.position+=camera.basis*direction.normalized()*delta*(35 if Input.is_physical_key_pressed(KEY_SHIFT) else 8)
	var next_index:=mini(index+1,frames.size()-1)
	var fraction:=fposmod(cursor*10,1.0)
	for pair in [[game.player,"player"],[game.dog,"dog"]]:pair[0].position=game.from_data(frames[index][pair[1]].position).lerp(game.from_data(frames[next_index][pair[1]].position),fraction)
	for i in range(game.guards.size()):game.guards[i].position=game.from_data(frames[index].guards[i].actor.position).lerp(game.from_data(frames[next_index].guards[i].actor.position),fraction)
	if frames[index].wildlife.animals.size()==frames[next_index].wildlife.animals.size():
		for i in range(game.wildlife.animals.size()):
			var a: Dictionary=game.wildlife.animals[i];var left: Dictionary=frames[index].wildlife.animals[i];var right: Dictionary=frames[next_index].wildlife.animals[i]
			a.node.position=game.from_data(left.position).lerp(game.from_data(right.position),fraction)
			a.phase=fposmod(lerp_angle(float(left.get("phase",0))*TAU,float(right.get("phase",0))*TAU,fraction)/TAU,1.0)
			a.speed=lerpf(float(left.get("speed",0)),float(right.get("speed",0)),fraction)
			a.node.rotation.y=lerp_angle(float(left.get("heading",0)),float(right.get("heading",0)),fraction)
			game.wildlife.animate_deer(a,0,a.speed)
	blend_site(frames[index].get("site"),frames[next_index].get("site"),fraction)
	update_camera();updating=true;bar.value=cursor;updating=false;clock_label.text="IERAKSTS  %02d:%02d / %02d:%02d"%[int(cursor)/60,int(cursor)%60,int(bar.max_value)/60,int(bar.max_value)%60]
func _input(event: InputEvent) -> void:
	if not playing:return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_TAB and mode==4:
		free_look=not free_look;Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if free_look else Input.MOUSE_MODE_VISIBLE;get_viewport().set_input_as_handled();return
	if event is InputEventMouseMotion and mode==4 and free_look:camera.rotation.y-=event.relative.x*0.003;camera.rotation.x=clampf(camera.rotation.x-event.relative.y*0.003,-1.5,1.5)
	if event.is_action_pressed("pause") and not event.is_echo():toggle_pause();get_viewport().set_input_as_handled()

func toggle_pause() -> void:
	if not playing:return
	running=not running
	if not running:clear_audio()

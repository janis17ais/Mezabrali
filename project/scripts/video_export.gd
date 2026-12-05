extends Node
# Spēles ieraksta saglabāšana video failā lietotāja izvēlētā vietā.
# Kā tas strādā: ieraksts ir stāvokļu rinda (replay.gd), nevis attēli. Video top atsevišķā spēles procesā, ko palaiž ar
# dzinēja „Movie Maker” režīmu (--write-movie): tas atskaņo ierakstu un raksta katru kadru un skaņu failā ar nemainīgu
# kadru ātrumu neatkarīgi no datora ātruma. Dzinējs pats prot AVI (Motion JPEG) un OGV (Theora). MP4 un WebM top no AVI
# ar ārēju programmu „ffmpeg”, ja tā ir atrodama (encoder()); spēles komplektā tās nav.
# Fails vispirms top ar pagaidu vārdu („….dala.avi”) un mērķa vārdu saņem tikai pēc veiksmīgas pabeigšanas.
signal changed
const FPS := 30
# Attēla izmērs ir spēles pamatizmērs (project.godot, display/window/size/viewport_*): dzinējs video raksta tieši tādā,
# un komandrindas --resolution to nemaina (pārbaudīts 0.98 izstrādē).
const SIZE := Vector2i(1280,720)
const NATIVE := ["avi","ogv"]
const TITLES := {"avi":"AVI (Motion JPEG)","ogv":"OGV (Theora)","mp4":"MP4 (H.264, AAC)","webm":"WebM (VP9, Opus)"}
const CONVERT := {
	"mp4":["-c:v","libx264","-preset","medium","-crf","20","-pix_fmt","yuv420p","-c:a","aac","-b:a","160k","-movflags","+faststart"],
	"webm":["-c:v","libvpx-vp9","-crf","32","-b:v","0","-c:a","libopus","-b:a","128k"]}
const POLL := 0.5
const PART := ".dala"
const SETTINGS := "user://video.cfg"
# Aptuvens AVI lielums megabaitos uz ieraksta sekundi, 30 kadri/s — tikai brīdinājumam. Izstrādē mērīts 2,3 MB/s
# (krēsla, mežs); gaišā dienā attēls ir detalizētāks, tāpēc ņemts ar rezervi.
const AVI_RATE := 4.0
const AVI_LIMIT := 3500.0 # MB; AVI faila uzbūve virs ~4 GB nav droša
var game: Node3D
var dialog: FileDialog
var job: Dictionary = {}
var note := ""
var timer := 0.0
var found := ""
var searched := false
var pending: Dictionary = {}
var banner: Label
var banner_left := 0.0
const BANNER_KEEP := 15.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new(); layer.layer = 160; add_child(layer)
	banner = Label.new(); banner.position = Vector2(16,12); banner.add_theme_font_size_override("font_size",15); banner.add_theme_color_override("font_outline_color",Color.BLACK); banner.add_theme_constant_override("outline_size",5); layer.add_child(banner); banner.hide()

func busy() -> bool:
	return not job.is_empty()

func say(text: String) -> void:
	note = text; changed.emit()
	if banner!=null: banner.text = "VIDEO: "+text; banner.show(); banner_left = BANNER_KEEP

# Kur meklē ffmpeg: mape „tools” blakus projektam, blakus dzinēja programmai, tad sistēmas PATH.
func encoder() -> String:
	if searched: return found
	searched = true
	var name := "ffmpeg.exe" if OS.get_name()=="Windows" else "ffmpeg"
	for folder in [ProjectSettings.globalize_path("res://").path_join("../tools"),ProjectSettings.globalize_path("res://").path_join("../runtime"),OS.get_executable_path().get_base_dir()]:
		var candidate: String = folder.path_join(name).simplify_path()
		if FileAccess.file_exists(candidate): found = candidate; return found
	var output: Array = []
	if OS.execute("ffmpeg",["-version"],output)==0: found = "ffmpeg"
	return found

func formats() -> Array:
	return NATIVE+(CONVERT.keys() if not encoder().is_empty() else [])

# Kļūdas teksts vai "" — mērķa faila pārbaude pirms darba sākšanas.
func target_error(target: String) -> String:
	if not target.is_absolute_path(): return "Vajag pilnu ceļu uz failu."
	if not target.get_extension().to_lower() in formats(): return "Šādu formātu saglabāt nevar. Pieejami: %s." % ", ".join(formats())
	if target.get_file().get_basename().strip_edges().is_empty(): return "Failam vajag nosaukumu."
	if not DirAccess.dir_exists_absolute(target.get_base_dir()): return "Tādas mapes nav: %s" % target.get_base_dir()
	return ""

func part_path(target: String) -> String:
	var kind := target.get_extension().to_lower()
	return target.get_basename()+PART+"."+(kind if kind in NATIVE else "avi")

# Bērna procesa komandrinda. options: view (0–4), camera (6 skaitļi brīvajai kamerai), site, role, moment.
func command(recording: String,part: String,options: Dictionary) -> PackedStringArray:
	var args := PackedStringArray()
	if not OS.has_feature("template"): args.append_array(["--path",ProjectSettings.globalize_path("res://")])
	var given := OS.get_cmdline_args()
	for i in range(given.size()-1):
		if given[i] in ["--rendering-method","--rendering-driver"]: args.append_array([given[i],given[i+1]])
	args.append_array(["--write-movie",part,"--fixed-fps",str(FPS),"--disable-vsync","--resolution","%dx%d" % [SIZE.x,SIZE.y],"--"])
	args.append("--export-replay="+recording)
	args.append("--export-view=%d" % clampi(int(options.get("view",0)),0,4))
	if options.get("camera") is Array and options.camera.size()==6: args.append("--export-camera="+",".join(options.camera.map(func(v): return "%.3f" % float(v))))
	if not str(options.get("site","")).is_empty(): args.append("--site="+str(options.site))
	if not str(options.get("role","")).is_empty(): args.append("--export-role="+str(options.role))
	if not str(options.get("moment","")).is_empty(): args.append("--export-moment="+str(options.moment))
	return args

# Atver sistēmas „Saglabāt kā” logu; pēc izvēles sāk darbu.
func ask(recording: String,options: Dictionary) -> void:
	if busy(): say("Viens video jau top. Pagaidi vai atcel to."); return
	if recording.is_empty() or not FileAccess.file_exists(recording): say("Vispirms izvēlies ierakstu."); return
	pending = {"recording":recording,"options":options}
	if dialog==null:
		dialog = FileDialog.new(); dialog.use_native_dialog = true; dialog.access = FileDialog.ACCESS_FILESYSTEM
		dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE; dialog.title = "Saglabāt ierakstu kā video"; add_child(dialog)
		dialog.file_selected.connect(chosen)
	dialog.clear_filters()
	var kinds := formats()
	if "mp4" in kinds: kinds.erase("mp4"); kinds.push_front("mp4") # izplatītākais formāts pirmais, ja to var izveidot
	for kind in kinds: dialog.add_filter("*."+kind,TITLES[kind])
	var settings := ConfigFile.new(); settings.load(SETTINGS)
	var folder := str(settings.get_value("video","folder",OS.get_system_dir(OS.SYSTEM_DIR_MOVIES)))
	if not DirAccess.dir_exists_absolute(folder): folder = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	dialog.current_dir = folder; dialog.current_file = recording.get_file().get_basename()+"."+kinds[0]
	dialog.popup_centered(Vector2i(900,600))

func chosen(target: String) -> void:
	if not target.get_extension().to_lower() in TITLES: target += "."+("mp4" if "mp4" in formats() else "avi")
	var problem := start(str(pending.get("recording","")),target,pending.get("options",{}))
	if not problem.is_empty(): say(problem)

# Sāk video veidošanu; atgriež kļūdas tekstu vai "".
func start(recording: String,target: String,options: Dictionary) -> String:
	if busy(): return "Viens video jau top."
	var problem := target_error(target)
	if not problem.is_empty(): return problem
	if not FileAccess.file_exists(recording): return "Ieraksta fails nav atrodams."
	var kind := target.get_extension().to_lower()
	var seconds := float(options.get("seconds",0))
	if kind=="avi" and seconds*AVI_RATE>AVI_LIMIT:
		return "Šis ieraksts AVI formātā būtu ap %.1f GB — par lielu AVI failam. Izvēlies OGV%s." % [seconds*AVI_RATE/1000.0," vai MP4" if "mp4" in formats() else ""]
	var part := part_path(target)
	if FileAccess.file_exists(part) and DirAccess.remove_absolute(part)!=OK: return "Nevar pārrakstīt pagaidu failu: %s" % part
	var pid := OS.create_process(OS.get_executable_path(),command(ProjectSettings.globalize_path(recording),part,options))
	if pid<=0: return "Neizdevās palaist video veidošanas procesu."
	var settings := ConfigFile.new(); settings.load(SETTINGS); settings.set_value("video","folder",target.get_base_dir()); settings.save(SETTINGS)
	job = {"pid":pid,"stage":"render","part":part,"target":target,"kind":kind,"since":Time.get_ticks_msec()}
	timer = 0.0
	say("Video top atsevišķā logā — neaizver to. Fails: %s" % target)
	return ""

func cancel() -> void:
	if not busy(): return
	if OS.is_process_running(int(job.pid)): OS.kill(int(job.pid))
	for path in [job.part,str(job.get("made",""))]:
		if not str(path).is_empty() and FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	job = {}
	say("Video veidošana atcelta.")

func _process(delta: float) -> void:
	if not busy():
		if banner_left>0:
			banner_left -= delta
			if banner_left<=0: banner.hide()
		return
	timer += delta
	if timer<POLL: return
	timer = 0.0
	if OS.is_process_running(int(job.pid)):
		var passed := (Time.get_ticks_msec()-int(job.since))/1000
		say("%s  %02d:%02d — fails: %s" % ["Video top atsevišķā logā" if job.stage=="render" else "Pārveido uz "+str(job.kind).to_upper(),passed/60,passed%60,job.target])
		return
	var code := OS.get_process_exit_code(int(job.pid))
	if job.stage=="render": rendered(code)
	else: converted(code)

# Pagaidu fails kļūst par mērķa failu; vecu failu ar to pašu vārdu aizstāj (to lietotājs apstiprinājis saglabāšanas logā).
func place(from: String,to: String) -> bool:
	if FileAccess.file_exists(to) and DirAccess.remove_absolute(to)!=OK: return false
	return DirAccess.rename_absolute(from,to)==OK

func rendered(code: int) -> void:
	var part: String = job.part
	var file := FileAccess.open(part,FileAccess.READ)
	var length := 0 if file==null else file.get_length()
	if file!=null: file.close()
	if code!=0 or length<1024:
		if FileAccess.file_exists(part): DirAccess.remove_absolute(part)
		job = {}
		say("Video neizdevās: ieraksts neatbilst šai versijai vai misijai." if code==3 else "Video neizdevās (procesa izejas kods %d)." % code)
		return
	if job.kind in NATIVE:
		var target: String = job.target
		job = {}
		say("Video saglabāts: %s (%.1f MB)" % [target,length/1048576.0] if place(part,target) else "Video gatavs, bet nevar pārdēvēt. Tas ir šeit: %s" % part)
		return
	var made: String = str(job.target).get_basename()+PART+"."+str(job.kind)
	var args := PackedStringArray(["-y","-loglevel","error","-i",part])
	args.append_array(CONVERT[job.kind]); args.append(made)
	var pid := OS.create_process(encoder(),args)
	if pid<=0: keep_raw("ffmpeg neizdevās palaist"); return
	job.pid = pid; job.stage = "convert"; job.made = made; job.since = Time.get_ticks_msec()
	say("Pārveido uz %s…" % str(job.kind).to_upper())

func converted(code: int) -> void:
	var made: String = job.made
	var file := FileAccess.open(made,FileAccess.READ)
	var length := 0 if file==null else file.get_length()
	if file!=null: file.close()
	if code!=0 or length<1024:
		if FileAccess.file_exists(made): DirAccess.remove_absolute(made)
		keep_raw("ffmpeg nevarēja izveidot %s (izejas kods %d)" % [str(job.kind).to_upper(),code]); return
	var target: String = job.target
	var part: String = job.part
	job = {}
	if place(made,target):
		DirAccess.remove_absolute(part)
		say("Video saglabāts: %s (%.1f MB)" % [target,length/1048576.0])
	else: say("Video gatavs, bet nevar pārdēvēt. Tas ir šeit: %s" % made)

# Ja pārveidošana neizdodas, darbs nezūd: paliek AVI ar to pašu nosaukumu.
func keep_raw(reason: String) -> void:
	var raw: String = str(job.target).get_basename()+".avi"
	var part: String = job.part
	job = {}
	say("%s. Saglabāts AVI: %s" % [reason,raw] if place(part,raw) else "%s. AVI palika šeit: %s" % [reason,part])

extends Node
var streams := {}
var ambience: AudioStreamPlayer
var game: Node3D
var muted := false
var voice_until := 0
var whimper_index := 0
var bird_timer := 4.0
var bird_count := 0
var crow_timer := 28.0
var crow_count := 0
const COMMAND_DISTANCE := 45.0

func command(name: String, pos: Vector3, subtitle: String) -> void:
	if Time.get_ticks_msec()<voice_until: return
	voice_until = Time.get_ticks_msec()+int(streams[name].get_length()*1000)+600
	if game.player.global_position.distance_to(pos)<COMMAND_DISTANCE:
		game.message(subtitle)
	play_at(name,pos,9)


func _ready() -> void:
	if AudioServer.get_bus_effect_count(0)==0:
		AudioServer.add_bus_effect(0,AudioEffectLimiter.new())
	for name in ["rollcall_command","reply_command","missing_command","body_command","wolf","glass","ppsh","stg44","whimper2","whimper3","greeting","greeting_reply","rifle", "pistol", "step", "reload", "hit", "pickup", "empty", "explosion", "forest", "engine", "neigh", "geese", "moo", "moo2", "bleat", "bleat2", "hiss", "hiss2", "grunt", "rooster", "birds", "bark", "bark2", "bark3", "growl", "whimper", "crow", "command", "search_command", "attack_command", "dog_command"]:
		streams[name] = AudioStreamWAV.load_from_file("res://assets/audio/" + name + ".wav")
	var wind: AudioStreamWAV = streams.forest
	wind.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wind.loop_end = wind.data.size() / 2
	ambience = AudioStreamPlayer.new()
	ambience.bus="Ambience"
	ambience.stream = wind
	ambience.volume_db = -8
	add_child(ambience)
	if not game.test_mode: ambience.play()

func play_at(name: String, pos: Vector3, volume: float = 0.0) -> void:
	if game.replay!=null:game.replay.sound_event(name,pos,volume)
	if game.test_mode or muted: return
	if name in ["bark","bark2","bark3","growl","whimper"]:
		for child in get_children():
			if child is AudioStreamPlayer3D and child.stream in [streams.growl,streams.bark,streams.bark2,streams.bark3,streams.whimper,streams.whimper2,streams.whimper3]:
				child.stop()
				child.queue_free()
	if name=="whimper":
		name = ["whimper","whimper2","whimper3"][whimper_index%3]
		whimper_index += 1
	var sound := AudioStreamPlayer3D.new()
	sound.bus="Voices" if "command" in name or name in ["greeting","greeting_reply"] else "Ambience" if name in ["wolf","crow","birds","moo","moo2","bleat","bleat2","rooster","neigh","geese","grunt","hiss","hiss2"] else "Effects"
	sound.stream = streams[name]
	sound.position = pos
	sound.volume_db = volume
	if name=="grunt": sound.pitch_scale = randf_range(0.8,1.15) # viens ieraksts, katru reizi nedaudz cits tonis
	configure_distance(sound,name)
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()

func configure_distance(sound: AudioStreamPlayer3D,name: String) -> void:
	# Barking carries across the forest; speech and close-contact sounds do not.
	sound.max_distance = 350 if name=="wolf" else 260 if name in ["moo","moo2","bleat","bleat2","rooster","neigh","geese","grunt","hiss","hiss2"] else 90 if name=="birds" else 1500 if name in ["rifle","pistol","ppsh","stg44","explosion"] else 180 if name in ["bark","bark2","bark3"] else COMMAND_DISTANCE if "command" in name else 60 if name=="crow" else 30 if name=="growl" else 22
	sound.unit_size = 60 if name=="wolf" else 24 if name in ["moo","moo2","bleat","bleat2","rooster","neigh","geese","grunt","hiss","hiss2"] else 14 if name=="birds" else 22 if name in ["rifle","pistol","ppsh","stg44"] else 20 if name in ["bark","bark2","bark3"] else 6 if "command" in name else 12 if name=="crow" else 3

func _process(_delta: float) -> void:
	advance_crows(_delta)
	advance_birds(_delta)
	var audible: bool=game.active() or (game.replay!=null and game.replay.playing and game.replay.running)
	ambience.stream_paused = not audible or muted
	for child in get_children():
		if child is AudioStreamPlayer3D: child.stream_paused = not audible or muted

# Vasaras misijā dienas laikā kokos dzied putni: ik pa brīdim 30 s ieraksts atskan no tuva koka galotnes.
func advance_birds(delta: float) -> void:
	if not game.active() or muted or game.site=="": return
	bird_timer -= delta
	if bird_timer>0: return
	bird_timer = randf_range(18,40)
	if game.weather.sun_alt<=0: return
	var candidate: Variant = null
	var best := 45.0
	for p in game.landscape.tree_positions:
		var distance: float = p.distance_to(game.player.position)
		if distance>6 and distance<best:
			best = distance; candidate = p
	if candidate!=null:
		bird_count += 1
		play_at("birds",game.landscape.on_ground(candidate)+Vector3.UP*9,-4)

func advance_crows(delta: float) -> void:
	if not game.active() or muted:return
	crow_timer-=delta
	if crow_timer>0:return
	crow_timer=randf_range(65,140)
	if game.weather.sun_alt<=0:return
	var candidate: Variant=null
	var best:=55.0
	for p in game.landscape.tree_positions:
		var distance: float=p.distance_to(game.player.position)
		if distance>10 and distance<best and p.distance_to(game.FARM)>25:
			best=distance;candidate=p
	if candidate!=null:
		crow_count+=1;play_at("crow",game.landscape.on_ground(candidate)+Vector3.UP*8,-3)

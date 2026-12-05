extends Node3D
var game: Node3D
var rows: Array = []
const DEMO_SITE := "1948-11-kuldiga"
const DEMO_SKY := "demo"
const SKY_KEYS := ["sun_alt","sun_az","sun_alt_seen","moon_alt","moon_az","moon_alt_seen","moon_phase"]
var site := "" # Ielādētās vietas datu faila nosaukums mapē assets/data.
var sky_table: Dictionary = {} # 5 min Saules/Mēness tabula no assets/data/sky; tukša, ja faila nav vai tas nav derīgs.
var timestamp := -667152000.0 # 1948-11-10 08:00 UTC.
const DEADLINE := -667105200.0 # 1948-11-11 00:00 local MSK, 1948-11-10 21:00 UTC.
var deadline := DEADLINE # misijas termiņš; vēsturiskā misija iestata savu
var direct_visibility := 0.0
var time_scale := 1.0
var wind_from := 0.0
var wind_speed := 0.0
var rain := 0.0
var snowfall := 0.0
var cloud := 1.0
var temperature := 1.3
var snow_cover := 0.0 # Modeled, not an observed historical snow-depth measurement.
var wetness := 0.6
var sun_alt := 0.0
var moon_alt := 0.0
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var sky_mat: ShaderMaterial
var environment: Environment
var rain_particles: CPUParticles3D
var snow_particles: CPUParticles3D
var update_timer := 0.0
var rain_sound: AudioStreamPlayer

func _ready() -> void:
	load_site(DEMO_SITE,DEMO_SKY)
	environment = game.get_node("WorldSky").environment
	sun = game.get_node("Sun")
	moon = DirectionalLight3D.new()
	moon.light_color = Color("93adc9")
	add_child(moon)
	var sky := Sky.new()
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://scripts/sky.gdshader")
	sky.sky_material = sky_mat
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	rain_particles = particles(false)
	snow_particles = particles(true)
	rain_sound = AudioStreamPlayer.new()
	rain_sound.bus="Ambience"
	rain_sound.stream = AudioStreamWAV.load_from_file("res://assets/audio/rain.wav")
	rain_sound.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	rain_sound.stream.loop_end = rain_sound.stream.data.size()/2
	add_child(rain_sound)
	if not game.test_mode: rain_sound.play()
	update_sky()

func particles(is_snow: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 650 if is_snow else 1400
	p.lifetime = 5 if is_snow else 1.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(13,5,13)
	p.direction = Vector3(0.25,-1,0)
	p.spread = 10
	p.gravity = Vector3(0,-0.3,0) if is_snow else Vector3(0,-12,0)
	p.initial_velocity_min = 1 if is_snow else 14
	p.initial_velocity_max = 2 if is_snow else 19
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.035,0.035,0.035) if is_snow else Vector3(0.008,0.28,0.008)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("cbd8df") if is_snow else Color("748b9a")
	mesh.material = mat
	p.mesh = mesh
	p.emitting = false
	add_child(p)
	return p

# Ielādē vietas stundu laikapstākļus un, ja ir, 5 min debess tabulu. Neizdošanās gadījumā iepriekšējie dati paliek spēkā.
func load_site(data_name: String, sky_name: String) -> bool:
	var path := "res://assets/data/%s.json" % data_name
	if not data_name.is_valid_filename() or not FileAccess.file_exists(path): return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or not parsed.get("rows") is Array or parsed.rows.size()<2: return false
	rows = parsed.rows
	site = data_name
	sky_table = read_sky_table("res://assets/data/sky/%s.json" % sky_name) if sky_name.is_valid_filename() else {}
	return true

# Vēsturiskās misijas vieta: assets/data/<id>.json un assets/data/sky/<id>.json. Sākuma laiku (timestamp) iestata izsaucējs.
func load_mission(id: String) -> bool:
	return load_site(id,id)

static func read_sky_table(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or not parsed.has("start_unix"): return {}
	var count := int(parsed.get("count",0))
	if count<2 or float(parsed.get("step_s",0))<=0: return {}
	for key in SKY_KEYS:
		if not parsed.get(key) is Array or parsed[key].size()!=count: return {}
	return parsed

func sample(at: float) -> Dictionary:
	var index := clampi(int(floor((at-float(rows[0].unix))/3600)),0,rows.size()-2)
	var a: Dictionary = rows[index]
	var b: Dictionary = rows[index+1]
	var t := clampf((at-float(a.unix))/3600,0,1)
	var result := {}
	for key in ["rain","snowfall","cloud_cover","temperature_2m","wind_speed_10m","sun_alt","moon_alt"]:
		result[key] = lerpf(float(a[key]),float(b[key]),t)
	for key in ["sun_az","moon_az","wind_direction_10m"]: result[key] = rad_to_deg(lerp_angle(deg_to_rad(a[key]),deg_to_rad(b[key]),t))
	result["moon_phase"] = fposmod(rad_to_deg(lerp_angle(deg_to_rad(a.moon_phase),deg_to_rad(b.moon_phase),t)),360.0)
	result["sun_alt_seen"] = result.sun_alt # Bez tabulas refrakcija netiek modelēta.
	result["moon_alt_seen"] = result.moon_alt
	if sky_table.is_empty(): return result
	var pos := (at-float(sky_table.start_unix))/float(sky_table.step_s)
	var last := int(sky_table.count)-1
	if pos<0 or pos>float(last): return result
	var i := mini(int(floor(pos)),last-1)
	var f := pos-float(i)
	for key in ["sun_alt","moon_alt","sun_alt_seen","moon_alt_seen"]:
		result[key] = lerpf(float(sky_table[key][i]),float(sky_table[key][i+1]),f)
	for key in ["sun_az","moon_az","moon_phase"]:
		result[key] = fposmod(rad_to_deg(lerp_angle(deg_to_rad(sky_table[key][i]),deg_to_rad(sky_table[key][i+1]),f)),360.0)
	return result

func celestial_direction(alt: float, az: float) -> Vector3:
	var a := deg_to_rad(alt)
	var z := deg_to_rad(az)
	return Vector3(cos(a)*sin(z),sin(a),-cos(a)*cos(z))

func update_sky() -> void:
	var data := sample(timestamp)
	wind_from = data.wind_direction_10m
	wind_speed = data.wind_speed_10m
	rain = data.rain
	snowfall = data.snowfall
	cloud = data.cloud_cover/100.0
	temperature = data.temperature_2m
	sun_alt = data.sun_alt
	moon_alt = data.moon_alt
	var sun_direction := celestial_direction(data.sun_alt_seen,data.sun_az) # Redzamā vieta debesīs (ar refrakciju).
	var moon_direction := celestial_direction(data.moon_alt_seen,data.moon_az)
	sun.look_at_from_position(sun_direction*100,Vector3.ZERO)
	moon.look_at_from_position(moon_direction*100,Vector3.ZERO)
	direct_visibility = 0.0 if cloud>=0.55 else 1.0-smoothstep(0.15,0.55,cloud)
	sun.light_energy = maxf(0,sin(deg_to_rad(sun_alt))) * 1.5 * direct_visibility
	sun.visible = direct_visibility>0.01 and data.sun_alt_seen>-0.27 # Diska augšmala virs horizonta.
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	sun.shadow_enabled = sun.visible
	environment.fog_sun_scatter = 0.0
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if cloud>=0.55 else Environment.REFLECTION_SOURCE_SKY
	sky_mat.set_shader_parameter("direct_visibility",direct_visibility)
	moon.light_energy = 0.13 * maxf(0,moon_direction.y) * direct_visibility
	moon.visible = direct_visibility>0.01 and data.moon_alt_seen>-0.26
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	var day := smoothstep(-8,10,sun_alt)
	environment.ambient_light_energy = lerpf(0.08,0.55,day)
	environment.ambient_light_color = Color("8f9ca6")
	game.get_node("/root/Quality").set_sky_ambient(environment.ambient_light_color,environment.ambient_light_energy)
	environment.fog_light_color = Color("273746").lerp(Color("79858a"),day)
	environment.fog_light_energy = lerpf(0.35,0.7,day)
	environment.fog_density = 0.003 + cloud * 0.003 + minf(rain,3)*0.001
	sky_mat.set_shader_parameter("sun_direction",sun_direction)
	sky_mat.set_shader_parameter("moon_direction",moon_direction)
	sky_mat.set_shader_parameter("moon_phase",deg_to_rad(data.moon_phase))
	sky_mat.set_shader_parameter("moon_light_direction",celestial_direction(sun_alt,data.sun_az)) # Mēnesi apgaismo īstais Saules virziens: fāze un sirpja slīpums izriet no ģeometrijas.
	sky_mat.set_shader_parameter("cloud_cover",cloud)
	sky_mat.set_shader_parameter("daylight",day)
	sky_mat.set_shader_parameter("clock_seconds",float(fposmod(timestamp,86400)))
	game.landscape.ground_material.set_shader_parameter("snow_amount",clampf(snow_cover*25,0,1))
	game.landscape.snow_on_moss(clampf(snow_cover*25,0,1))
	game.landscape.ground_material.set_shader_parameter("wetness",wetness)
	game.landscape.road_material.set_shader_parameter("wetness",wetness)
	game.landscape.road_material.set_shader_parameter("snow_amount",clampf(snow_cover*25,0,1))
	game.landscape.grass_material.set_shader_parameter("wind_strength",clampf(data.wind_speed_10m/20,0.2,2.0))
	game.landscape.set_wind(clampf(data.wind_speed_10m/20,0.2,2.0),wind_flow())
	rain_particles.amount = 250 if rain<0.5 else 700 if rain<1.2 else 1400
	snow_particles.amount = 180 if snowfall<0.3 else 650
	rain_particles.emitting = rain>0.05 and not game.test_mode
	snow_particles.emitting = snowfall>0.03 and not game.test_mode
	rain_sound.volume_db = lerpf(-35,-9,clampf(rain/2,0,1))

func integrate_surface(seconds: float, snow_rate: float, heat: float, rain_rate: float) -> void:
	snow_cover = clampf(snow_cover + snow_rate/100 * seconds/3600 - maxf(0,heat)*0.0015*seconds/3600,0,0.2)
	wetness = clampf(wetness + rain_rate*seconds/7200 - maxf(0,heat)*seconds/100000,0,1)

var leaf_wind := preload("res://scripts/leaf_wind.gd").new()
func _process(delta: float) -> void:
	if not is_instance_valid(game.player): return
	leaf_wind.update(game,delta)
	position = game.player.position + Vector3.UP*5
	rain_sound.stream_paused = not game.active() or game.sound.muted
	rain_particles.speed_scale = 1 if game.active() else 0
	snow_particles.speed_scale = 1 if game.active() else 0
	if not game.active(): return
	var seconds := delta*time_scale
	timestamp = minf(timestamp+seconds,deadline)
	if check_deadline(): return
	integrate_surface(seconds,snowfall,temperature,rain)
	update_timer -= delta
	if update_timer<=0:
		update_timer = 0.4
		update_sky()

func check_deadline() -> bool:
	if timestamp>=deadline and game.playing():
		game.finish(false)
		if game.scenario!=null and game.scenario.running(): return true # beigu tekstu dod scenārijs
		game.menu_title.text = "PUSNAKTS — MISIJA IZGĀZUSIES"
		game.menu_body.text = "Dokumenti netika nogādāti līdz 1948. gada 11. novembra plkst. 00:00. Sakarnieks ir devies prom."
		return true
	return false

func status() -> String:
	var date := Time.get_datetime_string_from_unix_time(int(timestamp+10800)).replace("T"," ").left(16)
	var limit := Time.get_datetime_string_from_unix_time(int(deadline+10800)).substr(11,5)
	return "%s MSK · %.1f °C · %s · ×%d\nTermiņš %s · Vējš no %s %.1f m/s" % [date,temperature,"slapjš sniegs" if snowfall>0.1 else ("lietus" if rain>0.1 else "apmācies" if cloud>0.6 else "skaidrs"),time_scale,limit,["Z","ZA","A","DA","D","DR","R","ZR"][int(round(wind_from/45.0))%8],wind_speed/3.6]

func save_data() -> Dictionary:
	return {"timestamp":timestamp,"snow_cover":snow_cover,"wetness":wetness,"time_scale":time_scale}

func valid_data(data: Variant) -> bool:
	return data is Dictionary and game.valid_number(data.get("timestamp"),rows[0].unix,rows[-1].unix) and game.valid_number(data.get("snow_cover"),0,0.2) and game.valid_number(data.get("wetness"),0,1) and game.valid_number(data.get("time_scale"),1,600) and float(data.time_scale) in [1.0,60.0,600.0]

func restore(data: Dictionary) -> void:
	timestamp = data.timestamp
	snow_cover = data.snow_cover
	wetness = data.wetness
	time_scale = data.time_scale
	update_sky()

func wind_flow() -> Vector3:
	return Vector3(-sin(deg_to_rad(wind_from)),0,cos(deg_to_rad(wind_from)))
func propagation(source: Vector3, listener: Vector3, scent: bool = false) -> float:
	var direction := listener-source; direction.y=0
	var alignment := wind_flow().dot(direction.normalized())
	var strength := clampf(wind_speed/15.0,0,1)
	return clampf(1+alignment*strength*(1.2 if scent else 0.65),0.35,2.2)

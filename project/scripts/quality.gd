extends Node
# Grafikas kvalitātes režīmi.
# Zema  — OpenGL 3.3 (gl_compatibility): darbojas uz vecākām un integrētām videokartēm.
# Augsta — Forward+ (Vulkan / Direct3D 12): ēnojums spraugās, netiešā gaisma, ādas
#          zemvirsmas izkliede, mīkstākas ēnas. Renderi var izvēlēties tikai palaišanas brīdī,
#          tāpēc režīma maiņa stājas spēkā pēc spēles pārstartēšanas.
const SETTINGS_PATH := "user://iestatijumi.cfg"
const RESTART_FLAG := "--quality-restarted"
var wanted := 0
var high := false
var restarting := false
var notice := ""
var sky_ambient := Color.BLACK

func _enter_tree() -> void:
	high = RenderingServer.get_current_rendering_method()=="forward_plus"
	var user_args := OS.get_cmdline_user_args()
	var automated := "--test" in user_args or "--capture" in user_args or DisplayServer.get_name()=="headless"
	wanted = 1 if high else 0
	if not automated:
		var file := ConfigFile.new()
		if file.load(SETTINGS_PATH)==OK:
			var stored: Variant = file.get_value("game","quality",0)
			if stored is int: wanted = clampi(stored,0,1)
	if not automated and wanted==1 and not high:
		if RESTART_FLAG in user_args:
			notice = "Augstā kvalitāte šajā datorā nav pieejama (Vulkan / Direct3D 12 renderi neizdevās ieslēgt). Spēle darbojas zemajā režīmā."
		else:
			restarting = true
			OS.set_restart_on_exit(true,restart_arguments(OS.get_cmdline_args(),user_args))
			get_tree().quit()
			return
	RenderingServer.global_shader_parameter_set("quality_high",1.0 if high else 0.0)
	set_sky_ambient(Color("b8c8cc"),0.48)
	apply_viewport(get_viewport())

# Dzinēja argumenti bez iepriekšējās rendera izvēles + Forward+ + lietotāja argumenti.
func restart_arguments(engine_args: PackedStringArray, user_args: PackedStringArray) -> PackedStringArray:
	var result := PackedStringArray()
	var skip := false
	for value in engine_args:
		if skip: skip = false; continue
		if value=="--": break
		if value in ["--rendering-method","--rendering-driver"]: skip = true; continue
		if value in user_args: continue
		result.append(value)
	result.append("--rendering-method"); result.append("forward_plus")
	result.append("--")
	for value in user_args:
		if value!=RESTART_FLAG: result.append(value)
	result.append(RESTART_FLAG)
	return result

func set_sky_ambient(color: Color, energy: float) -> void:
	var c := color.srgb_to_linear()
	sky_ambient = Color(c.r*energy,c.g*energy,c.b*energy,1.0)
	RenderingServer.global_shader_parameter_set("sky_ambient",Vector4(sky_ambient.r,sky_ambient.g,sky_ambient.b,1.0))

func apply_viewport(viewport: Viewport) -> void:
	if viewport==null or not high: return
	# Ar MSAA dzinējs ekrāna telpas ēnojumu (SSAO) nepiemēro, tāpēc Augstajā režīmā
	# malas izlīdzina SMAA pēcapstrāde.
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	viewport.use_debanding = true
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	RenderingServer.directional_shadow_atlas_set_size(4096,true)
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM,true,0.5,2,50,300)
	RenderingServer.sub_surface_scattering_set_quality(RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_MEDIUM)

# Vides efekti, kas pieejami tikai Forward+ renderī. Apmākušā mežā nav spilgtu gaismas
# avotu, tāpēc mirdzums un netiešās gaismas pastiprinājums ainu tikai izbalina; paliek
# ēnojums spraugās un saskares vietās.
func apply_environment(env: Environment) -> void:
	if env==null or not high: return
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.6
	env.ssao_power = 1.3
	env.ssao_light_affect = 0.15

func apply_sun(sun: DirectionalLight3D) -> void:
	if sun==null or not high: return
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.light_angular_distance = 0.6

extends CanvasLayer
# Ekrāna efekti un palīgrīki virs spēles: bojājumu vinjete, kartes malas brīdinājums, elpas uzraksts,
# ieroču aplis (weapon_wheel.gd) un pārbaudes komanda, kas aptur sargus un suni.
const EDGE_WARN := 15.0
const VIGNETTE_FADE := 0.8
var game: Node3D
var vignette: ColorRect
var edge_shade: ColorRect
var scope_view: ColorRect
var scoped := false # spēlētājs tēmē caur optiku (iestata player.update_view)
var edge_label: Label
var breath_label: Label
var test_label: Label
var wheel: Control
var hit_strength := 0.0
var frozen := false

func _ready() -> void:
	layer = 2
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	edge_shade = ColorRect.new()
	edge_shade.color = Color(0.02,0.03,0.03,0.0)
	edge_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edge_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(edge_shade)
	vignette = ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\nuniform float strength = 0.0;\nvoid fragment(){\n\tfloat edge = smoothstep(0.35,0.95,length(UV-vec2(0.5))*1.35);\n\tCOLOR = vec4(0.55,0.03,0.02,edge*strength);\n}\n"
	var material := ShaderMaterial.new()
	material.shader = shader
	vignette.material = material
	root.add_child(vignette)
	# Optiskā tēmēkļa skats: melna maska ar apaļu logu un vācu tipa tīkliņu (smails stabiņš no apakšas, divi sānu stieņi).
	scope_view = ColorRect.new()
	scope_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scope_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lens := Shader.new()
	lens.code = "shader_type canvas_item;\nuniform float aspect = 1.778;\nvoid fragment(){\n\tvec2 p = (UV-vec2(0.5))*vec2(aspect,1.0);\n\tfloat r = length(p);\n\tfloat mask = smoothstep(0.425,0.44,r);\n\tfloat post = step(0.0,p.y)*step(abs(p.x),min(0.0045,p.y*0.35));\n\tfloat bars = step(abs(p.y),0.0035)*step(0.05,abs(p.x));\n\tfloat shade = smoothstep(0.30,0.44,r)*0.35;\n\tCOLOR = vec4(0.0,0.0,0.0,max(max(mask,shade),max(post,bars)*0.95));\n}\n"
	var lens_material := ShaderMaterial.new()
	lens_material.shader = lens
	scope_view.material = lens_material
	scope_view.hide()
	root.add_child(scope_view)
	edge_label = banner(root,-0.5,-120,24,Color("f0d9a0"))
	edge_label.text = "KARTES MALA — griezies atpakaļ"
	breath_label = banner(root,-0.5,70,15,Color("e9e8d7"))
	test_label = banner(root,-0.5,-200,15,Color("f0a060"))
	wheel = preload("res://scripts/weapon_wheel.gd").new()
	wheel.game = game
	root.add_child(wheel)

func banner(parent: Control, _side: float, offset_y: float, size: int, color: Color) -> Label:
	var node := Label.new()
	node.add_theme_font_size_override("font_size",size)
	node.add_theme_color_override("font_color",color)
	node.add_theme_color_override("font_outline_color",Color(0,0,0,0.8))
	node.add_theme_constant_override("outline_size",6)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	node.grow_horizontal = Control.GROW_DIRECTION_BOTH
	node.position.y += offset_y
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.visible = false
	parent.add_child(node)
	return node

# Saņemts bojājums: malas uz brīdi kļūst sarkanas, jo stiprāk, jo lielāks bojājums.
func hit(amount: int) -> void:
	hit_strength = minf(1.0,hit_strength+float(amount)/40.0)

# Cik metru līdz tuvākajai kartes malai, aiz kuras spēlētājs netiek.
func edge_distance() -> float:
	var at: Vector3 = game.player.position
	return minf(minf(at.x-game.WORLD_MIN.x,game.WORLD_MAX.x-at.x),minf(at.z-game.WORLD_MIN.z,game.WORLD_MAX.z-at.z))-1.0

# Vinjetes stiprums: nesens trāpījums un pastāvīgs fons, kad veselība zem puses.
func vignette_strength() -> float:
	var low: float = clampf((50.0-float(game.combat.health))/50.0,0,1)*0.35
	return clampf(hit_strength*0.85+low,0,1)

func _process(delta: float) -> void:
	if game==null or game.player==null or game.combat==null: return
	scope_view.visible = scoped and game.started and game.result.is_empty()
	if scope_view.visible:
		var view: Vector2 = get_viewport().get_visible_rect().size
		(scope_view.material as ShaderMaterial).set_shader_parameter("aspect",view.x/maxf(1.0,view.y))
	hit_strength = maxf(0.0,hit_strength-delta*VIGNETTE_FADE)
	(vignette.material as ShaderMaterial).set_shader_parameter("strength",vignette_strength() if game.started and game.result.is_empty() else 0.0)
	var near := clampf(1.0-edge_distance()/EDGE_WARN,0,1) if game.started else 0.0
	edge_shade.color.a = near*0.6
	edge_label.visible = near>0.0 and game.active()
	breath_label.visible = game.active() and game.combat.aiming and (game.player.holding_breath or game.player.winded>0.0)
	breath_label.text = "AIZTUR ELPU" if game.player.holding_breath else "ATGŪST ELPU"
	test_label.visible = frozen
	test_label.text = "PĀRBAUDE: sargi un suns apturēti [%s]" % game.get_node("/root/UserSettings").binding_text("freeze")
	if frozen: apply_freeze()

func apply_freeze() -> void:
	for guard in game.guards: guard.set_physics_process(not frozen)
	game.dog.set_physics_process(not frozen)

# Pārbaudes komanda: sargi un suns sastingst (neredz, nekustas), lai var mierīgi izmēģināt apvidu un izvēlnes.
func set_frozen(value: bool) -> void:
	frozen = value
	apply_freeze()
	game.message("Pārbaude: sargi un suns apturēti." if frozen else "Sargi un suns atkal darbojas.")

func _unhandled_input(event: InputEvent) -> void:
	if game.replay!=null and game.replay.playing: return
	if event.is_action_pressed("freeze") and game.active(): set_frozen(not frozen)

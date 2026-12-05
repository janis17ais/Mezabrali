extends RefCounted
# „Military Survivalist” tēls citām misijām (assets/models/survivalist.scn; sagatavo tests/import_survivor.gd).
# Šobrīd nevienā misijā nav izmantots. Ķermenis: adīts džemperis, bikses ar ceļu sargiem, zābaki, cepure; papildu daļas — GEAR.
# Animācijas ir modeļa pašas (CLIPS): tās spēlē AnimationPlayer „Animations”; saknes kustību klipos nav — tēlu pārvieto spēle.
const Scene := preload("res://assets/models/survivalist.scn")
const GEAR := {"vest":"SK_Military_Vest1","backpack":"SK_Military_Backpack1","gloves":"SK_Military_Male_Arms1_Gloves1","cap":"SK_Military_Cap1"}
const CLIPS := ["Idle","Walk","Run","CrouchWalk","Jump","Talk","Death","RiflePose"]
const HEIGHT := 1.88 # modeļa augums ar cepuri, m

# gear — kuras papildu daļas rādīt, piem. ["vest","backpack"]; cepure ir redzama, ja vien nav padots "bare".
static func build(parent: Node3D, gear: Array = [], height: float = 1.78) -> Node3D:
	var root: Node3D = Scene.instantiate()
	root.name = "Character"
	root.scale = Vector3.ONE*(height/HEIGHT)
	root.rotation.y = PI # modelis skatās uz +Z; spēlē tēli skatās uz -Z
	parent.add_child(root)
	for key in GEAR:
		var part := root.find_child(GEAR[key],true,false)
		if part==null: continue
		part.visible = (key=="cap" and not gear.has("bare")) or gear.has(key)
	if gear.has("gloves"): root.find_child("SK_Military_Male_Arms1",true,false).hide() # cimdotās rokas ir atsevišķs tīkls
	play(root,"Idle",1.0,0.0)
	return root

# Klips pēc nosaukuma (CLIPS); speed — atskaņošanas ātrums, blend — pārejas laiks no iepriekšējā klipa, s.
# Atgriež false, ja tāda klipa nav.
static func play(root: Node3D, clip: String, speed: float = 1.0, blend: float = 0.2) -> bool:
	var player: AnimationPlayer = root.get_node_or_null("Animations")
	if player==null or not player.has_animation(clip): return false
	if player.current_animation!=clip: player.play(clip,blend)
	player.speed_scale = speed
	return true

static func rig(root: Node3D) -> Skeleton3D:
	return root.find_children("*","Skeleton3D",true,false)[0]

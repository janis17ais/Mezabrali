extends Node3D
var game: Node3D
var opened := false
var width := 1.6
var height := 2.6
var title := "Mājas durvis"
var leaf: AnimatableBody3D
var angle := 0.0

func _ready() -> void:
	leaf = AnimatableBody3D.new()
	leaf.collision_layer = 1
	leaf.collision_mask = 0
	add_child(leaf)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(width,height,0.14)
	shape.shape = box_shape
	shape.position = Vector3(width/2,height/2,0)
	leaf.add_child(shape)
	var mesh = game.box(leaf,shape.position,box_shape.size,Color.WHITE,false)
	mesh.material_override = game.art.pbr("weathered_brown_planks",1.2)
	game.box(leaf,Vector3(width-0.15,1.0,0.11),Vector3(0.16,0.035,0.06),Color("3c3930"),false)
	for y in [0.35,height-0.35]: game.box(leaf,Vector3(width/2,y,-0.095),Vector3(width-0.1,0.12,0.08),Color("55452f"),false)

func center() -> Vector3:
	return to_global(Vector3(width/2,0,0)) if is_inside_tree() else global_position+Vector3(width/2,0,0) # ēkās ar pagriezienu (pagastmaja.gd) durvis ir pagrieztas

func set_open(value: bool, instant: bool = false) -> bool:
	if not instant and not value:
		var actors: Array = game.guards.duplicate()
		if is_instance_valid(game.player): actors.append(game.player)
		if is_instance_valid(game.dog): actors.append(game.dog)
		for actor in actors:
			var p := to_local(actor.global_position)
			if p.x>-.4 and p.x<width+.4 and p.z> -width-.4 and p.z<.5: return false
	opened = value
	if instant:
		angle = PI/2 if opened else 0.0
		leaf.rotation.y = angle
	return true

func _physics_process(delta: float) -> void:
	if not game.active(): return
	angle = move_toward(angle,PI/2 if opened else 0.0,delta*2.4)
	leaf.rotation.y = angle

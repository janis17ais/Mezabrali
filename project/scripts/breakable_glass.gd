extends StaticBody3D
var broken := false
var game: Node3D
func build() -> void:
	collision_layer=16; collision_mask=0
	var shape := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size=Vector3(0.035,1.1,1.25); shape.shape=box; add_child(shape)
	var pane := MeshInstance3D.new(); var mesh := BoxMesh.new(); mesh.size=box.size; pane.mesh=mesh
	var mat := StandardMaterial3D.new(); mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; mat.albedo_color=Color(0.6,0.8,0.85,0.22); mat.roughness=0.12; mat.cull_mode=BaseMaterial3D.CULL_DISABLED; pane.material_override=mat; add_child(pane)
func shatter() -> void:
	if broken:return
	broken=true; collision_layer=0
	for child in get_children():
		if child is MeshInstance3D:child.hide()
	if game.test_mode:return
	game.sound.play_at("glass",global_position,1)
	for i in range(12):
		var shard := MeshInstance3D.new(); var mesh := PrismMesh.new();mesh.size=Vector3(0.025,0.07,0.04);shard.mesh=mesh;shard.material_override=game.material(Color(0.65,0.8,0.85,0.7));game.add_child(shard);shard.global_position=global_position+Vector3(0,randf_range(-0.5,0.5),randf_range(-0.5,0.5))
		var tween := create_tween();tween.tween_property(shard,"position",shard.position+Vector3(randf_range(-0.6,0.6),-1.6,randf_range(-0.4,0.4)),0.45);tween.tween_callback(shard.queue_free)
func restore(value: bool) -> void:
	broken=value;collision_layer=0 if value else 16
	for child in get_children():
		if child is MeshInstance3D:child.visible=not value

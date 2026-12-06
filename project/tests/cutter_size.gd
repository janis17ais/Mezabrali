extends RefCounted
# Pārbaude (0.99.37): knaibļu garums pasaulē (lietotājs: „šķēres ne tuvu nav tik milzīgas, max 1 m”).
func run(game: Node3D) -> void:
	var sc = game.scenario
	if not sc.start(str(sc.selectable_roles()[0].iesauka)):
		game.get_tree().quit(2); return
	var holder: Node3D = sc.WireCutter.attach(game.player.model)
	await game.get_tree().process_frame
	var tool: Node3D = holder.get_node("Tool")
	var pts: Array = []
	for m in tool.find_children("*","MeshInstance3D",true,false):
		var rig: Skeleton3D = m.get_node(m.skeleton) if m.skin else null
		var arrays: Array = m.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones = arrays[Mesh.ARRAY_BONES]
		var step: int = bones.size()/verts.size() if bones!=null else 0
		for i in range(0,verts.size(),7):
			var p: Vector3 = verts[i]
			if rig!=null:
				var b: int = bones[i*step]
				var bone: int = m.skin.get_bind_bone(b) if m.skin.get_bind_bone(b)>=0 else rig.find_bone(m.skin.get_bind_name(b))
				p = rig.global_transform*(rig.get_bone_global_pose(bone)*(m.skin.get_bind_pose(b)*p))
			else: p = m.global_transform*p
			pts.append(p)
	var best := 0.0
	for a in pts.slice(0,400):
		for b in pts.slice(0,400): best = maxf(best,a.distance_to(b))
	print("CUTTER length %.2f m, holder scale %s" % [best, holder.global_basis.get_scale()])
	game.get_tree().quit(0)

func _bind(skin: Skin, bone: int) -> int:
	for i in range(skin.get_bind_count()):
		if skin.get_bind_bone(i)==bone: return i
	return 0

extends SceneTree
# Nolasa FBX animācijas (Godot FBXDocument) un izraksta animāciju garumus un izvēlēto kaulu/mezglu vietas ik pēc 1/20 s
# (ainas telpā, ķēdi saskaitot ar roku — bez ainas koka). Tikai mērījumiem: paraugu modeļi spēlē netiek ievesti.
const KEYS := ["hand","palm","wrist","mag","clip","bolt","slide","pump","handle","charg","shell","lever","weapon","release","base","camera","root","joint"]
func chain(node: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while node!=null and node is Node3D:
		t = (node as Node3D).transform*t
		node = node.get_parent()
	return t
func bone_global(sk: Skeleton3D, b: int) -> Transform3D:
	var t := Transform3D.IDENTITY
	while b>=0:
		t = sk.get_bone_pose(b)*t
		b = sk.get_bone_parent(b)
	return t
func _initialize() -> void:
	var out := {}
	for path in OS.get_cmdline_user_args():
		var doc := FBXDocument.new()
		var state := FBXState.new()
		if doc.append_from_file(path,state)!=OK: continue
		var scene: Node = doc.generate_scene(state)
		var players := scene.find_children("*","AnimationPlayer",true,false)
		var skeletons := scene.find_children("*","Skeleton3D",true,false)
		var watched := []
		for node in scene.find_children("*","Node3D",true,false):
			if node is Skeleton3D: continue
			var low := str(node.name).to_lower()
			if KEYS.any(func(k): return low.contains(k)): watched.append(node)
		var info := {"anims":{},"nodes":watched.map(func(n): return str(n.name))}
		for player in players:
			player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			for anim_name in player.get_animation_list():
				var anim: Animation = player.get_animation(anim_name)
				var samples := []
				player.play(anim_name)
				for s in range(int(ceil(anim.length*20.0))+1):
					var time := minf(anim.length,s/20.0)
					player.seek(time,true)
					var frame := {"t":snappedf(time,0.001)}
					for sk in skeletons:
						var base: Transform3D = chain(sk)
						for b in range(sk.get_bone_count()):
							var low: String = sk.get_bone_name(b).to_lower()
							if KEYS.any(func(k): return low.contains(k)) or low in ["l_hand","r_hand","hand_l","hand_r","l_ik","r_ik","ik_hand_cntrl_l","ik_hand_cntrl_r"]:
								var g: Transform3D = base*bone_global(sk,b)
								frame[sk.get_bone_name(b)] = [snappedf(g.origin.x,0.0001),snappedf(g.origin.y,0.0001),snappedf(g.origin.z,0.0001)]
					for node in watched:
						var g := chain(node)
						frame["N:"+str(node.name)] = [snappedf(g.origin.x,0.0001),snappedf(g.origin.y,0.0001),snappedf(g.origin.z,0.0001)]
					samples.append(frame)
				info.anims[anim_name] = {"length":anim.length,"samples":samples}
		out[path] = info
		scene.free()
	var f := FileAccess.open(OS.get_environment("DUMP_OUT"),FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("DUMP_OK")
	quit()

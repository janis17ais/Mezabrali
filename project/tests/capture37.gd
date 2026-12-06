extends RefCounted
# 0.99.37 pārbaudes kadri: knaibles pie sāna un rokās (izmērs), kāpšana stabā, kritušā griezēja knaibles.
# Runtime\Godot_v4.7.2-stable_win64_console.exe --path project -- --capture --no-shots --site=kabile --capture-script=res://tests/capture37.gd --perf-out=<mape>/x
var game: Node3D
var out := "user://"

func run(g: Node3D) -> void:
	game = g
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--perf-out="): out = value.get_slice("=",1).get_base_dir()+"/"
	var sc = game.scenario
	var role := ""
	for r in sc.selectable_roles():
		if r.get("grupa","")!="Vadu griezēji": role = str(r.iesauka); break
	if not sc.start(role):
		game.get_tree().quit(2); return
	game.start_or_resume()
	game.player.set_physics_process(false)
	await settle(30)
	var cutter: Node3D = sc.members("Vadu griezēji")[0]
	cutter.set_physics_process(false)
	var spot: Vector3 = game.landscape.on_ground(sc.hall.holder.global_position+sc.hall.holder.global_basis*Vector3(0,0,25),0.05)
	cutter.position = spot
	cutter.model.rotation.y = 0.0
	await settle(5)
	await view(spot+Vector3(2.2,1.4,0.3),spot+Vector3(0,1.0,0),"k1_pie_sana")
	var hand: Vector3 = cutter.model.to_global(sc.WireCutter.FRONT+Vector3(0,0.15,-0.35))
	sc.WireCutter.cut_pose(game,cutter.model,1.0,hand+Vector3(0,0.5,0))
	await view(spot+Vector3(2.2,1.4,0.3),spot+Vector3(0,1.1,0),"k2_rokas")
	sc.WireCutter.done(cutter.model)
	# Kāpšana: griezējs pie staba, scenārijs viņu ceļ (pose_cutters()).
	var line: String = sc.line_of(cutter)
	var pole: Vector3 = sc.phones.cut_pole(line)
	var post: Vector3 = sc.posts["wire_"+line]
	cutter.position = post
	var side: Vector3 = sc.phones.cut_side(line)
	var across := side.cross(Vector3.UP)
	var shots := {2.0:"k3_kapj",7.5:"k4_augsa"}
	var clock := 0.0
	for t in [2.0,7.5]:
		while sc.climbs.get(cutter.get_instance_id(),{}).get("h",0.0)<sc.climb_top(line,cutter)*(t/7.5)-0.01 and clock<20.0:
			await game.get_tree().process_frame
			clock += game.get_process_delta_time()
		var mid: Vector3 = cutter.model.global_position+Vector3.UP*1.0
		await view(mid+side*2.4+across*1.4+Vector3.UP*0.6,mid,shots[t])
	print("CLIMB h=%.2f top=%.2f on_top=%s" % [sc.climbs.get(cutter.get_instance_id(),{}).get("h",0.0),sc.climb_top(line,cutter),sc.on_top(line)])
	for i in range(int(sc.CUT_TIME*60)+30):
		sc.advance(1.0/60.0)
		if i%100==0: print("CLIMB i=%d h=%.2f clock=%.2f model_y=%.2f body_y=%.2f who=%s" % [i,sc.climbs.get(cutter.get_instance_id(),{}).get("h",-1.0),sc.cut_clock[line],cutter.model.global_position.y,cutter.global_position.y,sc.cutter_at(line)])
		if i==60: await view(cutter.model.global_position+Vector3.UP*1.3+side*2.0-across*1.2+Vector3.UP*0.5,cutter.model.global_position+Vector3.UP*1.3,"k5_griez")
		await game.get_tree().process_frame
	print("CLIMB cut=%s" % sc.cut[line])
	await view(pole+side*4.0+across*3.0+Vector3.UP*3.0,pole+Vector3.UP*3.0,"k6_pargriezts")
	# Kritušais griezējs: otrs griezējs krīt, spēlētājs paņem knaibles.
	var other: Node3D = sc.members("Vadu griezēji")[1]
	other.take_damage(999)
	await settle(30)
	game.player.position = other.position+Vector3(0.8,0,0)
	await settle(3)
	print("PICKUP near=%s hint=%s" % [sc.corpse_cutter_near()!=null,game.hint.text])
	var took: bool = sc.interact()
	print("PICKUP took=%s player_has=%s wire=%s objective=%s" % [took,sc.WireCutter.has(game.player.model),sc.player_wire(),sc.objective().text])
	game.get_tree().quit(0)

var cam: Camera3D
func view(eye: Vector3, look: Vector3, name: String) -> void:
	if cam==null:
		cam = Camera3D.new()
		cam.fov = 60.0
		game.add_child(cam)
	cam.global_position = eye
	cam.look_at(look,Vector3.UP)
	cam.make_current()
	await settle(6)
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png(out+name+".png")

func settle(frames: int) -> void:
	for n in range(frames): await game.get_tree().process_frame

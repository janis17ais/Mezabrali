extends RefCounted
func run(test: Node,game: Node3D) -> void:
	game.reset_mission();game.started=true;game.paused=false
	game.player.position=game.BUNKER
	for guard in game.guards:guard.set_physics_process(false)
	var p=game.squad.presence;p.game=game;p.reset()
	var a=game.guards[0];var b=game.guards[1]
	a.position=game.FARM+Vector3(0,100,40)
	b.position=a.position+Vector3(5,0,0)
	game.guards[2].position=a.position+Vector3(8,0,0)
	p.scan_timer=999;p.caller=a;p.target=b;p.waiting=2
	p.tick(0.1)
	test.check(p.target==null and a.state=="PATROL","living nearby colleague answers without false alarm")
	var last_post: Vector3=game.FARM+Vector3(-15,0,10)
	p.known[1]=last_post;b.restore_health(0)
	p.caller=a;p.target=b;p.waiting=0
	p.tick(0.1)
	test.check(a.state=="SEARCH" and a.colleague_search_left>30,"missing reply triggers sustained colleague search")
	test.check(a.last_seen.is_equal_approx(game.defense_point(last_post)) and not a.last_seen.is_equal_approx(game.player.position),"missing reply uses last known post and never player position")
	a.update_awareness(5,false,false)
	test.check(a.state=="SEARCH" and a.colleague_search_left>0,"colleague search does not decay immediately to patrol")
	for guard in game.guards:guard.state="PATROL"
	p.reset();p.timer=0;p.scan_timer=999;p.tick(0.1)
	test.check(p.target!=null and p.waiting==6 and p.caller.colleague_look_left>0,"periodic roll call looks towards colleague post")
	p.reset()
	var direction: Vector3=a.view_direction()
	b.position=a.position+direction*8
	await game.get_tree().physics_frame
	test.check(p.sees(a,b),"unobstructed corpse in head view is visible")
	var wall=game.box(game,a.position+direction*4+Vector3.UP,Vector3(4,4,4),Color.GRAY,true)
	await game.get_tree().physics_frame
	test.check(not p.sees(a,b),"wall hides corpse from colleague check")
	wall.free();await game.get_tree().physics_frame
	p.scan_timer=0;p.tick(0.1)
	test.check(p.discovered.has(1) and a.state=="SEARCH","visually discovered corpse triggers investigation")
	for name in ["rollcall_command","reply_command","missing_command","body_command"]:
		test.check(game.sound.streams.has(name) and game.sound.streams[name].get_length()>0.5,"Russian presence voice loaded: "+name)
	game.reset_mission()

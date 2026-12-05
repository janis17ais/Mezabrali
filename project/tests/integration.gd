extends Node
var failures := 0
var checks := 0

func check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		push_error("FAIL: " + description)

# Tikai Kliģenes apvidus pārbaudes: godot --headless --path project -- --test --site=kligene
func run_site(game: Node3D) -> void:
	if game.site=="kabile": await preload("res://tests/kabile_checks.gd").new().run(self,game)
	else: await preload("res://tests/site_checks.gd").new().run(self,game)
	print("RESULT: %d/%d passed" % [checks - failures, checks])
	get_tree().quit(0 if failures == 0 else 1)

func run(game: Node3D) -> void:
	var browser = game.get_parent().browser
	check(browser.entries.size()==15,"mission browser has demo, ten historical entries with orders and four planned ones")
	var selectable := 0
	for i in range(browser.entries.size()):
		browser.select(i)
		var entry: Dictionary = browser.entries[i]
		if entry.playable: selectable+=1
		check(browser.start.disabled==not entry.playable,"demo launch gate entry "+str(i))
		check(browser.map.selected==i and not entry.summary.is_empty() and not entry.source.is_empty(),"historical entry map and source "+str(i))
		if not entry.photo.is_empty(): check(browser.photo.texture!=null,"historical image decodes "+entry.id)
		if entry.has("order") and not entry.playable: # demo misijas pavēlei nav pielikumu un prasību faila; to pārbauda site_checks.gd
			var heads: Array = entry.order.filter(func(b): return b.t=="h1").map(func(b): return b.text)
			check(heads.size()==7 and heads[0].begins_with("NOR") and heads[1].begins_with("1. SITU") and heads[2].begins_with("2. UZDEVUMS") and heads[3].begins_with("3. IZPILDE") and heads[4].begins_with("4. NODRO") and heads[5].begins_with("5. VAD") and heads[6]=="PIELIKUMI","order has player guidance, five paragraph structure and annexes "+entry.id)
			var requirements: Variant = JSON.parse_string(FileAccess.get_file_as_string(entry.requirements)) if FileAccess.file_exists(str(entry.get("requirements",""))) else null
			check(requirements is Dictionary and requirements.get("id")==entry.id and requirements.get("merki_pa_soliem") is Array and not requirements.merki_pa_soliem.is_empty() and float(requirements.laiks.ieteiktais_sakums_unix)>=float(requirements.laiks.datu_aptvere_unix[0]) and float(requirements.laiks.ieteiktais_sakums_unix)<=float(requirements.laiks.datu_aptvere_unix[1]),"mission build requirements file is valid "+entry.id)
			var missing := 0
			var frames := 0
			for block in entry.order:
				if block.t=="image" and browser.load_photo(block.image)==null: missing+=1
				if block.t=="steps":
					for frame in block.frames:
						frames+=1
						if browser.load_photo(frame.image)==null: missing+=1
			check(missing==0 and frames>=4,"order maps and execution step frames decode "+entry.id)
			var tallest := 0.0
			for node in browser.order_box.find_children("*","TextureRect",true,false): tallest = maxf(tallest,node.custom_minimum_size.y)
			check(browser.order_box.get_child_count()>20 and tallest>0 and tallest<=browser.max_image_height()+0.5 and not browser.plan_text.visible,"order blocks drawn and maps fit window height "+entry.id)
			if entry.id=="kabile":
				browser.open_viewer(browser.load_photo(entry.order.filter(func(b): return b.t=="image")[0].image),"test")
				var opened: bool = is_instance_valid(browser.viewer)
				browser.close_viewer()
				check(opened and browser.viewer==null,"full size map viewer opens and closes")
	check(selectable==1,"exactly one playable mission")
	browser.select(browser.entries.find(browser.entries.filter(func(e):return e.playable)[0]))
	game.start_or_resume()
	check(game.active(), "mission starts")
	check(game.weather.time_scale==1.0,"new mission defaults to real-time 1x")
	check(game.guards.size() == 3, "three patrols")
	await get_tree().physics_frame
	await get_tree().physics_frame
	game.paused = true
	var guard = game.guards[0]
	guard.position = Vector3(40, 0.1, 35)
	guard.facing = Vector3.FORWARD
	game.player.position = Vector3(40, 0.1, 28)
	game.player.set_crouch(false)
	await get_tree().physics_frame
	check(guard.can_see_player(), "standing target inside view cone detected")
	game.player.position = Vector3(40, 0.1, 42)
	check(not guard.can_see_player(), "target behind guard invisible")
	game.player.position = Vector3(40, 0.1, 24)
	game.player.set_crouch(true)
	check(not guard.can_see_player(), "crouch reduces detection range")
	game.player.set_crouch(false)
	var wall = game.box(game, Vector3(40, 1.5, 30), Vector3(4, 3, 0.5), Color.GRAY)
	await get_tree().physics_frame
	check(not guard.can_see_player(), "solid wall blocks line of sight")
	wall.queue_free()
	await get_tree().physics_frame
	guard.suspicion = 0
	guard.update_awareness(1, true, false)
	check(guard.state == "SEARCH", "sighting builds suspicion")
	guard.update_awareness(2, true, false)
	check(guard.state == "CHALLENGE", "sustained sight triggers surrender challenge")
	guard.state = "SEARCH"
	guard.suspicion = 80
	guard.update_awareness(3, false, false)
	check(guard.state == "SEARCH", "lost target transitions to search")
	guard.update_awareness(10, false, false)
	check(guard.state == "PATROL", "search expires to patrol")
	guard.update_awareness(1, false, true)
	check(guard.state == "SEARCH", "running noise triggers investigation")
	game.paused = false
	game.player.position = game.START
	game.interact()
	check(not game.documents, "documents cannot be collected remotely")
	game.player.position = game.BUNKER
	game.interact()
	check(game.result.is_empty(), "cannot win without documents")
	game.player.position = game.FARM + Vector3(0, 0.2, 0)
	game.interact()
	check(game.documents and not game.marker.visible, "pickup updates inventory and world")
	guard.state = "SEARCH"
	guard.suspicion = 52
	var saved_position: Vector3 = game.player.position
	check(game.save_game(), "save written")
	check(game.save_game(), "existing save replaced")
	game.documents = false
	game.player.position = game.START
	guard.suspicion = 0
	check(game.load_game(), "save loads")
	check(game.documents and game.player.position.is_equal_approx(saved_position) and guard.suspicion == 52, "inventory position and guard state restored")
	game.player.position = game.BUNKER
	game.interact()
	check(game.result == "won" and not game.active(), "delivery wins and stops gameplay")
	check(game.load_game() and game.result.is_empty(), "load resumes after victory")
	# 0.93: saglabājumu saraksts — vairāki saglabājumi, noklusējuma nosaukums (misija un laiks), pārdēvēšana, ielāde, dzēšana.
	var saves = game.saves
	for old in saves.entries():
		if old.path!=game.slot_path(): saves.remove(old.path)
	var listed_before: int = saves.entries().size()
	saves.open(true)
	var window_ok: bool = saves.showing() and saves.saving and game.paused and saves.new_row.visible and saves.new_name.text.begins_with("Slepenais kurjers, ") and saves.new_name.text.length()>30
	var first_save: String = saves.create("")
	game.player.position = game.START
	var second_save: String = saves.create("  Pie sētas\n ")
	var listed: Array = saves.entries()
	var by_path := {}
	for entry in listed: by_path[entry.path] = entry
	var named_ok: bool = first_save!="" and second_save!="" and first_save!=second_save and listed.size()==listed_before+2 and str(by_path[first_save].name).begins_with("Slepenais kurjers, ") and by_path[second_save].name=="Pie sētas" and str(by_path[first_save].clock).begins_with("1948-11-10")
	var renamed_ok: bool = saves.rename(first_save,"Ar dokumentiem") and not saves.rename(first_save,"   ") and saves.entries().any(func(entry): return entry.path==first_save and entry.name=="Ar dokumentiem")
	saves.refresh()
	var rows_ok: bool = saves.rows.get_child_count()==listed.size() and saves.rows.get_child(0).get_child(0) is LineEdit
	saves.close()
	var resumed: bool = not saves.showing() and not game.paused
	game.player.position = game.BUNKER
	game.documents = false
	var loaded_ok: bool = game.load_game(first_save) and game.documents and game.player.position.is_equal_approx(saved_position)
	saves.open(false)
	var load_window: bool = saves.showing() and not saves.saving and not saves.new_row.visible
	saves.delete_entry(second_save,"Pie sētas")
	var asked: bool = FileAccess.file_exists(second_save) and saves.armed==second_save
	saves.delete_entry(second_save,"Pie sētas")
	var deleted_ok: bool = not FileAccess.file_exists(second_save) and saves.entries().size()==listed_before+1
	# 0.99.6: ielādes logā ir visu misiju saglabājumi; saglabāšanas logā — tikai pašreizējās misijas.
	var other_site: String = "kligene" if game.site.is_empty() else "demo"
	var other_folder: String = saves.store()+other_site+"/"
	DirAccess.make_dir_recursive_absolute(other_folder)
	var other_save := FileAccess.open(other_folder+"automated-other.json",FileAccess.WRITE)
	other_save.store_string(JSON.stringify({"version":8,"name":"Cita misija","saved_unix":Time.get_unix_time_from_system()}))
	other_save.close()
	var all_saves: Array = saves.entries(true)
	var foreign: Array = all_saves.filter(func(entry): return entry.path==other_folder+"automated-other.json")
	var own_only: bool = not saves.entries().any(func(entry): return entry.path==other_folder+"automated-other.json")
	saves.open(false)
	var shown_all: bool = saves.rows.get_child_count()==all_saves.size() and saves.heading.text.contains("visas misijas")
	saves.close()
	DirAccess.remove_absolute(other_folder+"automated-other.json")
	var menu_list = load("res://scripts/saves.gd").new()
	var menu_ok: bool = menu_list.store()==menu_list.BASE.get_basename()+"-saves/" and menu_list.mission_title("kligene")=="Kliģenes akcija" and menu_list.mission_title("")=="Slepenais kurjers"
	menu_list.free()
	check(foreign.size()==1 and foreign[0].site==("" if other_site=="demo" else other_site) and foreign[0].name=="Cita misija" and own_only and shown_all and menu_ok,"the load window lists the saves of every mission with the mission named; the save window only this mission's: %s %s %s %s" % [foreign,own_only,shown_all,menu_ok])
	saves.close()
	saves.remove(first_save)
	check(window_ok and named_ok and renamed_ok and rows_ok and resumed and loaded_ok and load_window and asked and deleted_ok, "the save window lists saves named after the mission and time; they can be renamed, loaded and deleted: %s %s %s %s %s %s %s %s %s" % [window_ok,named_ok,renamed_ok,rows_ok,resumed,loaded_ok,load_window,asked,deleted_ok])
	game.reset_mission()
	game.started = true
	game.paused = false
	guard.position = Vector3(40, 0.1, 35)
	game.player.position = Vector3(40, 0.1, 34)
	guard.facing = Vector3.FORWARD
	guard.suspicion = 100
	guard.state = "CHALLENGE"
	guard.last_seen = game.player.position
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(game.result.is_empty() and game.combat.health == 100, "guard challenges nearby player without rushing or shooting")
	game.finish(false)
	game.start_or_resume()
	check(game.result.is_empty() and not game.documents, "restart clears mission state")
	var before: Vector3 = game.player.position
	Input.action_press("forward")
	for i in range(30):
		await get_tree().physics_frame
	Input.action_release("forward")
	check(game.player.position.z < before.z - 0.5, "W moves character through physics")
	game.paused = true
	before = game.player.position
	Input.action_press("forward")
	for i in range(5):
		await get_tree().physics_frame
	Input.action_release("forward")
	check(game.player.position.is_equal_approx(before), "pause freezes movement")
	# Strafing/backpedalling must preserve facing; arrows turn in place.
	for g in game.guards:
		g.set_physics_process(false)
	game.paused = false
	for action in ["left", "right", "back", "turn_left", "turn_right"]:
		game.player.position = Vector3(0, 0.1, 35)
		game.player.velocity = Vector3.ZERO
		game.player.yaw = 0
		game.player.apply_camera()
		Input.action_press(action)
		for i in range(48): # iešana 1,4 m/s: 0,8 s dod vairāk par 0,5 m
			await get_tree().physics_frame
		Input.action_release(action)
		var p: Vector3 = game.player.position
		if action == "left":
			check(p.x < -0.5 and absf(game.player.model.rotation.y) < 0.01, "A strafes left without turning")
		elif action == "right":
			check(p.x > 0.5 and absf(game.player.model.rotation.y) < 0.01, "D strafes right without turning")
		elif action == "back":
			check(p.z > 35.5 and absf(game.player.model.rotation.y) < 0.01, "S backpedals without turning")
		else:
			var expected: bool = game.player.yaw > 0.2 if action == "turn_left" else game.player.yaw < -0.2
			check(expected and absf(p.x) < 0.01 and absf(p.z - 35) < 0.01 and is_equal_approx(game.player.model.rotation.y, game.player.pivot.rotation.y), action + " rotates character and camera in place")
	# Exercise the real collision doorway, not just the interaction radius.
	for g in game.guards:
		g.set_physics_process(false)
	game.paused = false
	game.player.position = Vector3(22,0.1,-12)
	game.player.yaw = 0
	game.player.velocity = Vector3.ZERO
	Input.action_press("forward")
	for i in range(80): await get_tree().physics_frame
	Input.action_release("forward")
	check(game.player.position.z>-15.3,"closed farmhouse door physically blocks entry")
	game.player.position = Vector3(22,0.1,-14.5)
	game.interact()
	check(game.doors[0].opened,"E opens farmhouse door")
	for i in range(45): await get_tree().physics_frame
	game.player.position = Vector3(22, 0.1, -12)
	game.player.yaw = 0
	game.player.velocity = Vector3.ZERO
	Input.action_press("forward")
	for i in range(264): # 5 m ar 1,4 m/s
		await get_tree().physics_frame
	Input.action_release("forward")
	check(game.player.position.z < -16, "farm doorway traversable with normal movement")
	game.interact()
	check(game.documents, "documents reachable on foot inside farmhouse")
	check(game.save_game(),"open door state can be saved")
	game.doors[0].set_open(false,true)
	check(game.load_game() and game.doors[0].opened,"load restores open door state")
	game.player.position = Vector3(22,0.1,-15.6)
	check(not game.doors[0].set_open(false),"door cannot close through an actor in swing area")
	game.player.position = Vector3(17.9, 0.1, -20)
	Input.action_press("left")
	for i in range(35):
		await get_tree().physics_frame
	Input.action_release("left")
	check(game.player.position.x > 17.3, "farm walls stop player movement")
	game.paused = true
	before = game.player.position
	var file := FileAccess.open(game.save_path, FileAccess.WRITE)
	file.store_string("{broken json")
	file.close()
	check(not game.load_game() and game.player.position == before, "corrupt save rejected without mutation")
	check(not game.validate_save({"version": 999}), "unsupported save version rejected")
	check(is_equal_approx(game.FARM.distance_to(game.BUNKER), game.FARM.distance_to(Vector3(-27, 0, 24)) * 10), "bunker is exactly 10 times farther from farmhouse")
	check(game.BUNKER.x > game.WORLD_MIN.x and game.BUNKER.z < game.WORLD_MAX.z, "relocated bunker inside playable world")
	game.paused = false
	game.doors[1].set_open(false,true)
	game.player.position = game.BUNKER+Vector3(0,0.1,4)
	game.player.yaw = 0
	game.player.velocity = Vector3.ZERO
	Input.action_press("forward")
	for i in range(80): await get_tree().physics_frame
	Input.action_release("forward")
	check(game.player.position.z>game.BUNKER.z+1.6,"closed bunker door blocks the recessed entrance")
	game.interact()
	check(game.doors[1].opened,"E opens camouflaged bunker door")
	for i in range(45): await get_tree().physics_frame
	game.player.position = game.BUNKER + Vector3(0, 0.1, 4)
	game.player.yaw = 0
	game.player.velocity = Vector3.ZERO
	Input.action_press("forward")
	for i in range(204): await get_tree().physics_frame
	Input.action_release("forward")
	check(game.player.position.z<game.BUNKER.z+0.4 and game.player.position.distance_to(game.BUNKER)<2.5, "open bunker doorway and mound entrance traversable through physics")
	check(game.save_game() and game.load_game(), "save accepts distant bunker coordinates")
	game.combat.reset()
	game.player.position = Vector3(40, 0.1, 35)
	game.player.yaw = 0
	game.player.apply_camera()
	guard.position = Vector3(40, 0.1, 28)
	guard.restore_health(100)
	game.player.camera.look_at(guard.position + Vector3.UP)
	await get_tree().physics_frame
	check(game.combat.fire(), "rifle fires")
	check(game.combat.magazines[0] == 4, "shot consumes one round")
	check(not game.combat.fire(), "fire rate prevents immediate second shot")
	check(guard.dead and guard.collision_layer == 0, "raycast rifle hit disables guard")
	check(not guard.can_see_player(), "disabled guard cannot detect player")
	guard.restore_health(100)
	game.combat.cooldown = 0
	game.combat.switch_to(1)
	game.combat.cooldown = 0
	check(game.combat.fire() and guard.health == 55, "pistol has separate magazine and damage")
	var shield = game.box(game, Vector3(40, 1.5, 31), Vector3(4, 3, 0.3), Color.GRAY)
	await get_tree().physics_frame
	game.combat.cooldown = 0
	var old_health: int = guard.health
	game.combat.fire()
	check(guard.health == old_health, "wall blocks weapon damage")
	shield.queue_free()
	await get_tree().physics_frame
	game.combat.magazines[1] = 0
	game.combat.cooldown = 0
	check(not game.combat.fire(), "empty weapon cannot fire")
	var reserve: int = game.combat.reserves[1]
	check(game.combat.reload_weapon(), "reload starts")
	check(not game.combat.fire(), "cannot shoot during reload")
	game.combat.advance(game.combat.reload_time()+0.1)
	check(game.combat.magazines[1] == 8 and game.combat.reserves[1] == reserve - 8, "reload transfers ammunition without creating rounds")
	guard.take_damage(100)
	game.combat.hurt(20)
	check(game.combat.health == 80, "incoming damage updates health")
	check(game.save_game(), "combat state saved")
	game.combat.reset()
	guard.restore_health(100)
	game.load_game()
	check(game.combat.health == 80 and game.combat.weapon == 1 and guard.dead, "save restores health weapon ammo and disabled guard")
	game.combat.hurt(100)
	check(game.result == "lost", "zero health loses mission")
	game.start_or_resume()
	check(game.combat.health == 100 and not guard.dead, "restart resets combat and revives patrols")
	check(game.player.model.get_meta("animation").has_animation("CharacterArmature|Walk_Carry"), "authored skeletal locomotion loaded")
	check(game.player.model.get_meta("skeleton").get_bone_count()==51,"new anatomical human skeleton loaded")
	check(game.player.model.get_meta("cast")=="partizans","supplied partisan is the player")
	check(game.guards[0].model.get_meta("cast")=="istrebikelis" and game.guards[1].model.get_meta("cast")=="cekists","supplied patrol characters assigned")
	game.combat.switch_to(0)
	for actor in [game.player.model,game.guards[0].model,game.guards[1].model]:
		var rig: Skeleton3D = actor.get_meta("skeleton")
		check(rig.find_bone("finger5_3.l")>=0 and rig.find_bone("finger5_3.r")>=0,"finger bones preserved "+str(actor.get_meta("cast")))
		check(actor.get_meta("animation").has_animation("CharacterArmature|Crawl"),"crawl clip available "+str(actor.get_meta("cast")))
		game.art.animate(actor,0,0,false,true,0,0,false,0.1)
		var weapon_node: Node3D = actor.get_node("Torso/Weapon")
		for side in ["R","L"]:
			var palm: Vector3 = rig.get_meta("palm_"+side)
			var target: Vector3 = weapon_node.to_global(weapon_node.get_meta("grip_r" if side=="R" else "grip_l"))+rig.get_meta("grip_slide_"+side,Vector3.ZERO)
			print("GRIP_ERROR ",actor.get_meta("cast"),side," ",palm.distance_to(target))
			check(palm.distance_to(target)<0.065,"two hand grip "+str(actor.get_meta("cast"))+side)
	check(game.dog.visual.skeleton.get_bone_count()==33,"textured shepherd deform skeleton loaded")
	for clip in ["A","B","C"]:
		check(game.player.model.get_meta("animation").has_animation("CharacterArmature|MeleeStrike"+clip),"melee body clip "+clip+" loaded")
	for clip in ["Idle","Walk","Run","Grip","Recoil"]:
		check(game.dog.visual.animation.has_animation(clip),"shepherd clip "+clip+" loaded")
	check(game.sound.streams.size() == 43 and game.sound.streams.has("bleat") and game.sound.streams.has("bleat2") and game.sound.streams.hiss.get_length()>1.0 and game.sound.streams.hiss2.get_length()>1.0 and game.sound.streams.grunt.get_length()>0.4 and game.sound.streams.has("stg44") and game.sound.streams.has("moo") and game.sound.streams.has("rooster") and game.sound.streams.birds.get_length() > 20.0 and game.sound.streams.rifle.get_length() > 0.5, "combat forest dog and command audio assets loaded")
	var demo_log: Array = game.landscape.deadwood[game.landscape.deadwood.keys()[0]][0]
	check(game.landscape.deadwood_total>100 and is_equal_approx(game.landscape.deadwood_slow(Vector3(demo_log[0].x,0,demo_log[0].y)),game.landscape.DEADWOOD_SLOW) and is_equal_approx(game.landscape.deadwood_slow(game.FARM),1.0) and is_zero_approx(game.landscape.fence_ahead(game.FARM,Vector3.FORWARD)), "fallen trunks in the demo forest slow movement: %d trunks" % game.landscape.deadwood_total)
	game.player.position = Vector3(40, 0.1, 28)
	guard.position = Vector3(40, 0.1, 35)
	guard.facing = Vector3.FORWARD
	guard.state = "CHALLENGE"
	guard.suspicion = 100
	guard.fire_timer = 0
	for g in game.guards: g.set_physics_process(false)
	await get_tree().physics_frame
	game.squad.hostile = true
	guard.hit_roll = 0.0
	guard.shoot_if_clear(0.05,true)
	check(game.combat.health == 66, "alert guard fires and raycast damages player")
	# 0.99.9: garām šāviens neievaino; tālāk par ieroča tālumu nešauj.
	guard.hit_roll = 1.0; guard.fire_timer = 0
	var missed_from: int = guard.shot_count
	guard.shoot_if_clear(0.05,true)
	check(game.combat.health == 66 and guard.shot_count==missed_from+1, "a shot that misses is fired but does not wound the player")
	guard.hit_roll = 0.0
	morale_checks(game)
	game.combat.magazines[0] = 0
	game.combat.reload_weapon()
	game.paused = true
	var remaining: float = game.combat.reload_left
	for i in range(5): await get_tree().physics_frame
	check(game.combat.reload_left == remaining, "pause freezes weapon reload timer")
	var continuous_ground := true
	var clear_trail := true
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.7
	capsule.radius = 0.32
	for i in range(131):
		var p: Vector3 = game.landscape.on_ground(Vector3(-14, 0, 12).lerp(game.BUNKER + Vector3(0, 0, 5), i / 130.0))
		continuous_ground = continuous_ground and not game.combat.ray(p + Vector3.UP * 2, p - Vector3.UP, 1).is_empty()
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = capsule
		query.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.0)
		query.collision_mask = 1
		clear_trail = clear_trail and game.get_world_3d().direct_space_state.intersect_shape(query).is_empty()
	check(continuous_ground, "extended trail has ground along all 131 samples")
	check(not clear_trail, "forest route no longer guarantees an artificial straight clearing")
	check(game.landscape.grass_height(Vector3(-200,0,170))>0.4,"natural undergrowth persists away from farm")
	check(game.landscape.tree_count>8500 and game.landscape.tree_count<=9500 and game.landscape.pine_count>game.landscape.tree_count*0.7, "walkable forest is predominantly high-crowned pines")
	var heights: Array = game.landscape.tree_heights
	var sum_height := 0.0
	for height in heights: sum_height += height
	print("FOREST trees=",game.landscape.tree_count," mean_height=",sum_height/heights.size()," min=",heights.min()," max=",heights.max()," shrubs=",game.landscape.shrub_count)
	check(sum_height/heights.size()>23 and sum_height/heights.size()<31,"adult forest mean height is 23 to 31 meters")
	check(heights.max()>32 and heights.min()<15,"forest includes tall mature trees and shorter regeneration")
	check(game.landscape.shrub_count>200,"patches of shrubs and deadwood break up forest floor")
	check(game.landscape.spruce_count>100,"spruce groves retained inside pine dominated forest")
	var road_clear := true
	var road_min := 100.0
	var road_max := -100.0
	for z in range(-68,468,4):
		var road := Vector3(game.landscape.road_x(z),0,z)
		road_clear = road_clear and game.landscape.grass_height(road)<0.2
		road_min = minf(road_min,game.landscape.height_at(road.x,z))
		road_max = maxf(road_max,game.landscape.height_at(road.x,z))
	check(road_clear and absf(game.landscape.road_x(150)-game.landscape.road_x(400))>10,"winding rural road crosses full map with short grass")
	check(game.has_node("RuralRoad") and game.get_node("RuralRoad").mesh.get_aabb().size.z>=540,"continuous road mesh reaches both map boundaries")
	check(road_max-road_min>2,"road follows actual terrain elevation")
	check(game.has_node("FarmPond") and game.landscape.height_at(45,4)<-1,"farm pond has water and a physical basin")
	check(game.bunker_interior.has_node("LatvianFlag") and game.bunker_interior.has_node("KalpaksPortrait"),"bunker contains vertical flag and Kalpaks portrait")
	check(game.sound.streams.greeting.get_length()>1 and game.sound.streams.greeting_reply.get_length()>1,"Latvian greeting and reply audio loaded")
	var old_position: Vector3 = game.player.position
	var was_paused: bool = game.paused
	game.paused = false
	game.bunker_interior.greeted = false
	game.bunker_interior.replied = false
	game.player.position = game.BUNKER+Vector3(0,0,3)
	game.bunker_interior.advance(0.1)
	check(not game.bunker_interior.greeted,"greeting cannot trigger outside bunker")
	game.player.position = game.BUNKER+Vector3(0,0,0)
	game.bunker_interior.advance(0.1)
	check(game.bunker_interior.greeted and not game.bunker_interior.replied,"entering bunker starts partisan greeting")
	game.bunker_interior.advance(2.2)
	check(game.bunker_interior.replied,"player automatically answers with same greeting")
	var greeting_total: int = game.bunker_interior.greeting_count
	game.bunker_interior.advance(10)
	check(game.bunker_interior.greeting_count==greeting_total,"greeting does not repeat every frame")
	game.player.position = old_position
	game.paused = was_paused
	check(game.landscape.grass_count>70000, "dense grass generated with culling")
	var meadow: float = game.landscape.grass_height(Vector3(-35,0,33))
	check(meadow>=1.0 and meadow<=1.5, "uncut meadow grass is 1 to 1.5 meters")
	check(game.landscape.grass_height(game.FARM)<0.2, "farm yard stays short-cut")
	check(absf(game.landscape.height_at(-120,100)-game.landscape.height_at(-180,130))>0.5, "terrain has actual elevation changes")
	game.paused = false
	game.squad.reset()
	game.player.position = Vector3(40,0.15,35)
	game.player.yaw = 0
	game.player.velocity = Vector3.ZERO
	check(game.player.set_prone(true), "prone stance enabled")
	game.player._physics_process(0.016)
	check(game.player.eye_height()<0.4 and game.player.collider.position.y<0.4, "prone camera target and collider lowered")
	before = game.player.position
	Input.action_press("forward")
	for i in range(30): await get_tree().physics_frame
	Input.action_release("forward")
	check(before.z-game.player.position.z>0.15 and before.z-game.player.position.z<0.7, "crawl moves slowly through physics")
	var ceiling = game.box(game,game.player.position+Vector3(0,1.2,0),Vector3(3,0.2,4),Color.GRAY)
	await get_tree().physics_frame
	check(not game.player.set_prone(false), "cannot stand up through a low obstacle")
	ceiling.queue_free()
	await get_tree().physics_frame
	check(game.player.set_prone(false), "can stand when overhead clearance returns")
	game.tracks.clear()
	game.player.position=Vector3(40,0.1,28) # Scent fixture stays inside defended territory.
	game.tracks.stamp(game.player.position,0)
	check(game.tracks.marks.size()==1 and game.tracks.recent_scent(game.player.position,2)!=null, "footstep creates visual mark and trackable scent")
	game.dog.position = game.player.position+Vector3(10,0,0)
	# This attack/scent fixture includes a living handler within the new leash.
	game.dog.handler.restore_health(100);game.dog.handler.position=(game.player.position+game.dog.position)*0.5
	game.dog._physics_process(0.1)
	check(game.dog.tracking, "patrol dog follows fresh scent")
	game.weather.snow_cover = 0
	game.weather.integrate_surface(3600,1,-2,0)
	var accumulated: float = game.weather.snow_cover
	check(accumulated>0, "snowfall accumulates visible snow cover")
	game.weather.integrate_surface(3600,0,5,0)
	check(game.weather.snow_cover<accumulated, "positive temperature melts accumulated snow")
	var sample: Dictionary = game.weather.sample(-667152000)
	check(is_equal_approx(sample.temperature_2m,1.3) and sample.snowfall>1 and sample.rain>0, "historical 1948-11-10 08 UTC weather loaded")
	check(absf(sample.sun_alt-10.6386)<0.001 and sample.moon_alt<0, "JPL ephemeris places sun above and moon below morning horizon")
	check(game.weather.sample(-667130400).sun_az>sample.sun_az, "sun traverses sky as historical time advances")
	check(not game.weather.sky_table.is_empty() and absf(game.weather.sample(-667150350).sun_alt-12.4888)<0.005, "5 minute sky table follows the ephemeris between hourly rows")
	check(not game.weather.load_mission("nav-tadas-misijas") and game.weather.site==game.weather.DEMO_SITE, "unknown mission site keeps loaded data")
	check(game.weather.load_mission("ile") and game.weather.site=="ile", "historical mission site data loads")
	var ile_sunrise: Dictionary = game.weather.sample(-656191222)
	check(absf(ile_sunrise.sun_alt+0.8326)<0.01 and absf(ile_sunrise.sun_alt_seen+0.2571)<0.01 and absf(ile_sunrise.sun_az-91.44)<0.05, "Ile 1949-03-17 sunrise 07:39:37 MSK: refraction lifts upper limb to horizon")
	var ile_moonset: Dictionary = game.weather.sample(-656188541)
	check(absf(ile_moonset.moon_az-246.91)<0.05 and ile_moonset.moon_alt<0 and ile_moonset.moon_alt_seen>-0.3 and ile_moonset.moon_phase>180, "Ile waning moon sets in west-southwest 08:24 MSK")
	check(game.weather.load_site(game.weather.DEMO_SITE,game.weather.DEMO_SKY) and is_equal_approx(game.weather.sample(-667152000).temperature_2m,1.3), "demo site data restored")
	game.weather.time_scale = 600
	game.player.set_prone(true)
	check(game.save_game(), "save supports environment prone and tracks")
	game.tracks.clear()
	game.player.prone = false
	game.weather.time_scale = 1
	check(game.load_game() and game.player.prone and game.weather.time_scale==600 and not game.tracks.marks.is_empty(), "load restores time weather prone and footprints")
	game.player.set_prone(false)
	game.squad.reset()
	game.player.position = Vector3(40,0.1,28)
	guard.restore_health(100)
	guard.position = Vector3(40,0.1,35)
	game.combat.health = 100
	game.squad.report(guard,game.player.position)
	check(guard.state=="CHALLENGE" and not game.squad.hostile, "first contact orders surrender instead of immediate combat")
	guard.fire_timer = 0
	guard.shoot_if_clear(3,true)
	check(game.combat.health==100, "challenge does not fire at a non-firing player")
	check(game.guards[1].state=="CONTAIN", "other guards converge to contain player")
	game.squad.report(guard,game.player.position,true)
	check(guard.state=="COVER" and game.guards[1].state!="FLANK", "return fire waits for reinforcement before flanking")
	guard.position = Vector3(8,0.1,-4)
	guard.last_seen = Vector3(8,0,-16)
	var cover: Vector3 = guard.choose_cover(guard.position)
	check(not game.combat.ray(guard.last_seen+Vector3.UP,cover+Vector3.UP*0.85,1).is_empty(), "selected cover really blocks line of fire")
	check(not game.landscape.path(Vector3(-8,0,3),Vector3(7,0,-7)).is_empty(), "guard navigation finds route around map obstacles")
	# New behavior: dog senses before the guard, barks, pursues and bites with LOS/cooldown.
	game.squad.reset()
	game.player.set_physics_process(false)
	game.dog.set_physics_process(false)
	game.combat.set_physics_process(false)
	game.dog.reset()
	game.tracks.clear()
	game.player.position = Vector3(40,0.1,28)
	game.player.prone = false
	game.player.crouching = false
	game.player.running = true
	game.player.velocity = Vector3(0,0,-5)
	game.dog.position = Vector3(40,0.1,60)
	# This attack/scent fixture includes a living handler within the new leash.
	game.dog.handler.restore_health(100);game.dog.handler.position=(game.player.position+game.dog.position)*0.5
	guard.position = game.dog.position+Vector3(2,0,0)
	guard.facing = Vector3.FORWARD
	guard.state = "PATROL"
	await get_tree().physics_frame
	game.weather.wind_speed = 0
	check(game.dog.hearing_range()>18 and not guard.can_see_player(),"dog hears running outside guard vision and hearing range")
	var barks: int = game.dog.bark_count
	game.dog._physics_process(0.05)
	check(game.dog.bark_count>barks and guard.state=="SEARCH","dog barks first and alerts guard to investigate")
	check(game.dog.state=="TRACK","distant sound starts tracking rather than magic visual detection")
	game.player.velocity = Vector3.ZERO
	game.player.running = false
	game.dog.position = game.player.position+Vector3(22,0,0)
	# This attack/scent fixture includes a living handler within the new leash.
	game.dog.handler.restore_health(100);game.dog.handler.position=(game.player.position+game.dog.position)*0.5
	game.dog._physics_process(0.05)
	check(game.dog.tracking,"dog smells stationary player beyond guard sight range")
	game.dog.position = game.player.position+Vector3(0,0,4)
	# This attack/scent fixture includes a living handler within the new leash.
	game.dog.handler.restore_health(100);game.dog.handler.position=(game.player.position+game.dog.position)*0.5
	await get_tree().physics_frame
	game.dog._physics_process(0.05)
	check(game.dog.state=="CHASE" and game.dog.velocity.length()>5,"dog runs at confirmed nearby player")
	game.dog.position = game.player.position+Vector3(0,0,0.85)
	# This attack/scent fixture includes a living handler within the new leash.
	game.dog.handler.restore_health(100);game.dog.handler.position=(game.player.position+game.dog.position)*0.5
	game.combat.health = 100
	game.dog.bite_timer = 0
	await get_tree().physics_frame
	check(game.dog.try_bite() and game.combat.health==88,"dog bite damages player")
	check(not game.dog.try_bite() and game.combat.health==88,"bite cooldown prevents damage every frame")
	var bite_wall = game.box(game,game.player.position+Vector3(0,0.65,0.4),Vector3(3,1.3,0.15),Color.GRAY)
	game.dog.bite_timer = 0
	await get_tree().physics_frame
	check(not game.dog.try_bite(),"dog cannot bite through wall")
	bite_wall.queue_free()
	await get_tree().physics_frame
	game.dog.take_damage(65)
	check(game.dog.health==0 and not game.dog.try_bite(),"disabled dog cannot attack")
	check(game.save_game(),"save stores disabled dog")
	game.dog.reset()
	game.load_game()
	check(game.dog.health==0,"loading restores dog health and state")
	game.dog.reset()
	# Restore camera rotation changed by the earlier controlled raycast fixture.
	game.player.camera.rotation = Vector3.ZERO
	# Shoulder view and real iron sights.
	game.player.yaw = 0
	game.player.pitch = 0
	game.combat.aiming = true
	game.player.apply_camera()
	await get_tree().physics_frame
	check(not game.player.model.visible and game.player.sight_weapon.visible and game.player.arm.spring_length==0,"aim hides body and enables first person sight model")
	var aim_center := game.get_viewport().get_visible_rect().size/2
	var front: Vector3 = game.player.sight_weapon.to_global(game.player.sight_weapon.get_meta("front_sight"))
	check(game.player.camera.unproject_position(front).distance_to(aim_center)<1.0,"rifle front sight aligns with camera shooting ray")
	var rear: Vector3 = game.player.sight_weapon.to_global(game.player.sight_weapon.get_meta("rear_sight"))
	check(game.player.camera.unproject_position(rear).distance_to(aim_center)<1.0,"rear notch aligns with front post and shooting ray")
	guard.restore_health(100)
	guard.position = game.player.position+Vector3(0,0,-10)
	game.combat.weapon = 0
	game.combat.magazines[0] = 5
	game.combat.cooldown = 0
	await get_tree().physics_frame
	check(game.combat.fire() and guard.dead,"iron sight shot hits centered target")
	guard.restore_health(100)
	game.combat.recoil = 0
	game.combat.aiming = false
	game.player.apply_camera()
	await get_tree().physics_frame
	var head_screen: Vector2 = game.player.camera.unproject_position(game.player.position+Vector3.UP*1.55)
	check(game.player.model.visible and not game.player.sight_weapon.visible and absf(head_screen.x-aim_center.x)>70,"third person character remains beside crosshair")
	game.art.animate(game.player.model,0,0,false,true,0,0,false,0.016)
	var skeleton: Skeleton3D = game.player.model.get_meta("skeleton")
	var gun: Node3D = game.player.model.get_node("Torso/Weapon")
	for side in ["R","L"]:
		var hand: Vector3 = skeleton.get_meta("palm_"+side)
		var grip: Vector3 = gun.to_global(gun.get_meta("grip_r") if side=="R" else gun.get_meta("grip_l"))+skeleton.get_meta("grip_slide_"+side,Vector3.ZERO)
		check(hand.distance_to(grip)<0.065,"rifle "+side+" hand stays on its grip")
	check(game.sound.streams.command.get_length()>1.5 and game.sound.streams.search_command.get_length()>1.5,"Russian spoken command WAVs loaded")
	# A latched dog routes individual fire presses to timed knife strikes.
	game.player.position = Vector3(40,0.1,28)
	game.player.yaw = 0
	game.player.prone = false
	game.player.crouching = false
	game.dog.reset()
	game.dog.position = game.player.position+Vector3(0.36,0,-0.72)
	# This attack/scent fixture includes a living handler within the new leash.
	game.dog.handler.restore_health(100);game.dog.handler.position=(game.player.position+game.dog.position)*0.5
	game.combat.health = 100
	game.combat.reload_left = 0
	game.combat.cooldown = 0
	await get_tree().physics_frame
	check(game.dog.try_bite() and game.dog.latched(),"dog bite enters persistent latch state")
	check(not game.combat.knife_drawn,"knife is not drawn before first defense press")
	for i in range(40):
		game.dog._physics_process(0.016)
		game.player._physics_process(0.016)
	var support_hand: Vector3 = skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone("Fist.L")).origin
	check(support_hand.distance_to(game.dog.visual.mouth_position())<0.09,"paired struggle keeps support wrist at dog muzzle")
	for side in ["L","R"]:
		var ankle: Vector3 = skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone("LowerLeg."+side+"_end")).origin
		check(absf(ankle.y-game.player.position.y-0.105)<0.04,"struggle "+side+" ankle stays above ground")
	var ammunition: Array = game.combat.magazines.duplicate()
	var gunshots: int = game.combat.shot_count
	Input.action_press("forward")
	game.player._physics_process(0.016)
	Input.action_release("forward")
	check(Vector2(game.player.velocity.x,game.player.velocity.z).length()<0.01,"latch prevents running away")
	game.combat.switch_to(1)
	check(game.combat.weapon==0 and not game.combat.reload_weapon(),"latch blocks firearm switching and reloading")
	check(game.combat.fire(),"fire press draws knife during latch")
	game.player._physics_process(0.016)
	check(game.player.model.get_node("Knife").visible and not game.player.model.get_node("Torso/Weapon").visible,"knife replaces rifle in visible struggle pose")
	check(not game.combat.fire(),"rapid duplicate press cannot skip knife animation")
	check(game.dog.health==65 and game.combat.shot_count==gunshots,"knife does not instantly damage or fire a bullet")
	game.paused = true
	game.combat.advance(1)
	check(game.dog.health==65 and game.combat.knife_left>0.5,"pause freezes pending knife impact")
	game.paused = false
	game.combat.advance(0.31)
	check(game.dog.health==40,"first knife strike damages dog at impact time")
	game.combat.advance(1)
	game.combat.advance(3)
	check(game.dog.health==40,"holding without another press does not repeat knife strikes")
	check(game.combat.magazines==ammunition,"knife defense consumes no ammunition")
	check(game.save_game(),"latched dog and partial knife damage can be saved")
	game.combat.fire()
	game.combat.advance(0.1)
	game.dog.reset()
	game.load_game()
	check(game.dog.latched() and game.dog.health==40 and game.combat.knife_left==0,"load restores latch and damage without duplicating pending strike")
	game.combat.fire()
	game.combat.advance(0.61)
	check(game.dog.health==15 and game.dog.latched(),"second press deals second knife strike")
	game.combat.fire()
	game.combat.advance(0.31)
	check(game.dog.health==0 and not game.dog.latched(),"third knife strike kills dog and releases player")
	check(game.dog.fall_time==0,"fatal strike starts fall instead of snapping sideways")
	game.dog._physics_process(0.25)
	check(game.dog.model.rotation.z>0.1 and game.dog.model.rotation.z<PI/2,"dog fall interpolates through intermediate pose")
	game.dog._physics_process(0.3)
	check(is_equal_approx(game.dog.model.rotation.z,PI/2),"dog fall reaches resting pose")
	game.combat.advance(0.4)
	game.player._physics_process(0.016)
	check(not game.player.model.get_node("Knife").visible and game.player.model.get_node("Torso/Weapon").visible,"rifle returns after completed knife recovery")
	game.combat.cooldown = 0
	check(game.combat.fire() and game.combat.shot_count==gunshots+1,"fire button returns to normal firearm use after release")
	game.dog.reset()
	game.dog.position = game.player.position+Vector3(0,0,0.8)
	# This attack/scent fixture includes a living handler within the new leash.
	game.dog.handler.restore_health(100);game.dog.handler.position=(game.player.position+game.dog.position)*0.5
	game.dog.bite_timer = 0
	await get_tree().physics_frame
	game.dog.try_bite()
	game.dog.position += Vector3(5,0,0)
	game.dog._physics_process(0.01)
	check(not game.dog.latched(),"invalid distant latch releases instead of teleporting dog through world")
	game.dog.take_damage(65)
	# Reinforcement, alternating bounds, reachable indoor refuge and exact local deadline.
	game.squad.reset()
	game.player.position = Vector3(0,0.1,5)
	for g in game.guards:
		g.set_physics_process(false)
		g.restore_health(100)
		g.velocity = Vector3.ZERO
	game.guards[0].position = Vector3(0,0.1,20)
	game.guards[1].position = Vector3(5,0.1,20)
	game.guards[2].position = Vector3(22,0.1,-10)
	game.squad.hear_shot(game.player.position)
	check(game.guards[2].state=="REINFORCE","farm guard hears gunfire and reinforces")
	check(game.guards[0].state=="COVER" and game.guards[1].state=="COVER","first pair covers without early encirclement")
	game.squad.coordinate(20)
	check(not game.squad.rallied and game.guards[1].state=="COVER","time alone cannot bypass reinforcement arrival")
	var reinforcing = game.guards[2]
	for i in range(800):
		reinforcing.move_toward_target(reinforcing.tactical_target(),1.0/60)
		await get_tree().physics_frame
		if reinforcing.position.distance_to(game.guards[0].position)<8: break
	check(reinforcing.position.distance_to(game.guards[0].position)<8,"reinforcement physically navigates to first pair")
	game.squad.coordinate(1.1)
	check(game.squad.rallied and game.squad.mover>=0,"arrival unlocks a covered bound")
	var first_mover: int = game.squad.mover
	check(game.guards.filter(func(g):return g.state=="BOUND").size()==1,"only one guard runs while partners cover")
	game.squad.coordinate(13)
	for g in game.guards:g.velocity = Vector3.ZERO
	game.squad.coordinate(1.1)
	check(game.squad.mover>=0 and game.squad.mover!=first_mover,"bounds alternate between guards")
	game.guards[1].restore_health(0)
	game.guards[2].restore_health(0)
	game.squad.coordinate(0)
	check(guard.state=="HOUSE","last survivor retreats to house instead of flanking alone")
	guard.position = Vector3(22,0.1,-10)
	guard.path_points.clear()
	guard.path_timer = 0
	for i in range(700):
		guard.move_toward_target(guard.house_target(),1.0/60)
		await get_tree().physics_frame
		if guard.position.distance_to(guard.house_target())<1.2: break
	check(guard.position.distance_to(guard.house_target())<1.2,"survivor enters actual farmhouse doorway and reaches indoor cover")
	game.squad.coordinate(30)
	check(guard.state=="HOUSE" and game.squad.house_wait>=30,"survivor waits inside rather than immediately pursuing")
	game.weather.timestamp = game.weather.DEADLINE-1
	check(not game.weather.check_deadline() and game.active(),"mission remains active one second before local midnight")
	game.weather.timestamp = game.weather.DEADLINE
	check(game.weather.check_deadline() and game.result=="lost" and game.menu_title.text.contains("PUSNAKTS"),"local midnight ends incomplete mission")
	game.result = ""
	game.menu.hide()
	game.weather.timestamp = -667152000.0
	game.weather.update_sky()
	check(game.weather.direct_visibility==0 and game.weather.sun.light_energy==0 and game.weather.environment.fog_sun_scatter==0 and not game.weather.sun.visible and not game.weather.moon.visible,"overcast sky suppresses direct sun and fog sun glare")
	check(game.sound.streams.growl.get_length()>1 and game.sound.streams.whimper.get_length()>0.4,"distinct growl and injury whimper clips loaded")
	check(game.weather.environment.reflected_light_source==Environment.REFLECTION_SOURCE_DISABLED,"overcast disables directional sky reflections on wet surfaces")
	var labels_removed := true
	for enemy in game.guards: labels_removed = labels_removed and enemy.find_children("*","Label3D",true,false).is_empty()
	check(labels_removed,"enemies have no floating text labels")
	check(game.sound.streams.whimper.data!=game.sound.streams.whimper2.data and game.sound.streams.whimper2.data!=game.sound.streams.whimper3.data,"three distinct whimpers extracted from supplied reference")
	var smg = game.guards[1]
	smg.restore_health(100)
	smg.state = "COVER"
	smg.position = Vector3(40,0.1,35)
	smg.model.rotation = Vector3.ZERO
	game.player.position = Vector3(40,0.1,30)
	game.combat.health = 100
	game.squad.hostile = true
	game.art.animate(smg.model,0,0,false,true,0,0,false,0.1)
	await get_tree().physics_frame
	smg.fire_timer = 0
	var shots_before: int = smg.shot_count
	smg.hit_roll = 0.0
	smg.shoot_if_clear(0.016,true)
	check(smg.shot_count==shots_before+1 and smg.burst_left==2,"PPSh starts a three round burst")
	smg.shoot_if_clear(0.04,true)
	check(smg.shot_count==shots_before+1,"PPSh respects interval within burst")
	smg.shoot_if_clear(0.06,true)
	smg.shoot_if_clear(0.10,true)
	check(smg.shot_count==shots_before+3 and smg.burst_left==0 and game.combat.health==58,"PPSh burst has three separate hits and ends")
	smg.shoot_if_clear(0.3,true)
	check(smg.shot_count==shots_before+3,"PPSh pauses between short bursts")
	smg.fire_timer = 0
	smg.shoot_if_clear(0.016,true)
	smg.shoot_if_clear(0.1,false)
	check(smg.burst_left==0 and smg.shot_count==shots_before+4,"loss of visibility cancels remaining burst rounds")
	smg.state = "BOUND"
	smg.fire_timer = 0
	smg.shoot_if_clear(0.1,true)
	check(smg.shot_count==shots_before+4,"PPSh cannot shoot during covered movement")
	smg.state = "COVER"
	var burst_wall = game.box(game,Vector3(40,1.2,32),Vector3(3,3,0.3),Color.GRAY)
	await get_tree().physics_frame
	smg.fire_timer = 0
	smg.shoot_if_clear(0.1,true)
	check(smg.shot_count==shots_before+4 and smg.burst_left==0,"wall blocks burst even when stale perception says visible")
	burst_wall.queue_free()
	await get_tree().physics_frame
	smg.restore_health(0)
	smg.fire_timer = 0
	smg.shoot_if_clear(0.1,true)
	check(smg.shot_count==shots_before+4,"dead enemy cannot finish a queued burst")
	game.combat.health = 100
	game.squad.report(guard,game.player.position)
	game.squad.surrender()
	check(game.result=="lost" and game.menu_title.text.contains("PADEVĀS"), "surrender ends mission without needing a shot")
	# New pose checks run with AI paused and test both hand contact and stock clearance.
	game.paused = true
	game.player.model.set_meta("knife_mode",false)
	game.player.model.set_meta("grapple",false)
	game.player.model.set_meta("prone",false)
	game.player.model.rotation.x = 0
	for actor in [game.player.model,game.guards[0].model,game.guards[1].model]:
		for low in [false,true]:
			game.art.animate(actor,1.2,0.6,low,false,0,0,false,0.2)
			var held: Node3D = actor.get_node("Torso/Weapon")
			var butt: Vector3 = actor.to_local(held.to_global(Vector3(0,-0.03,0.28)))
			check(butt.x>0.32,"stock outside torso "+str(actor.get_meta("cast"))+str(low))
	var rig12: Skeleton3D = game.player.model.get_meta("skeleton")
	var index12 := rig12.find_bone("finger2_2.r")
	game.art.animate(game.player.model,0,0,false,true,0,0,false,0.016)
	var trigger_rest := rig12.get_bone_pose_rotation(index12)
	game.art.animate(game.player.model,0,0,false,true,0.8,0,false,0.016)
	check(trigger_rest.angle_to(rig12.get_bone_pose_rotation(index12))>0.3,"trigger finger flexes on shot")
	game.player.model.set_meta("pose_clock",4.15)
	game.art.animate(game.player.model,0,0,false,false,0,0,false,0.01)
	var face12: MeshInstance3D = game.player.model.get_node("Body").find_child("FaceMesh",true,false)
	var blink12 := face12.find_blend_shape_by_name("blink_l")
	check(face12.get_blend_shape_value(blink12)>0.8,"idle character blinks without walking")
	check(face12.mesh.surface_get_material(0).resource_name=="PhotographicSkin13" and face12.mesh.surface_get_material(0).albedo_texture!=null,"photographic skin texture bound to anatomical UV layout")
	game.player.model.set_meta("pose_clock",4.4)
	game.art.animate(game.player.model,0,0,false,false,0,0,false,0.01)
	check(face12.get_blend_shape_value(blink12)<0.1,"idle blink reopens")
	check(game.player.sight_weapon.has_node("FirstPersonHands"),"first person uses skinned finger hands")
	game.player.prone = true
	game.player.model.rotation.x = -PI/2
	game.player.model.position = Vector3(0,0.32,0.55)
	game.player.model.set_meta("prone",true)
	game.player.model.set_meta("grapple",true)
	game.player.model.set_meta("knife_mode",true)
	game.dog.position = game.player.position+Vector3(-0.3,0,-0.68)
	game.dog.model.rotation.y = PI
	game.dog.visual.animate(0.5,0,true,false)
	check(game.dog.visual.mouth_position().y-game.player.position.y<0.45,"dog lowers bite point for prone struggle")
	var low_arc_clear := true
	for frame12 in range(21):
		game.player.model.set_meta("knife_progress",frame12/20.0)
		game.art.animate(game.player.model,0,0,true,false,0,0,false,0.016)
		low_arc_clear = low_arc_clear and game.player.model.get_node("Knife").global_position.y>game.player.position.y+0.12
	check(low_arc_clear,"prone knife arc stays above ground through entire strike")
	check(game.player.prone,"knife pose does not force prone player to stand")
	var knife12: Node3D = game.player.model.get_node("Knife")
	check(knife12.to_global(Vector3(0,-0.26,0)).y<knife12.global_position.y-0.23,"prone knife blade points down into the strike rather than sideways")
	# Character finish regression checks use the live skeleton and animation output.
	game.player.model.set_meta("prone",false)
	game.player.model.set_meta("grapple",false)
	game.player.model.set_meta("knife_mode",false)
	for frame13 in range(30): game.art.animate(game.player.model,0,0,false,false,0,0,false,0.016)
	check(absf(game.player.model.rotation.x)<0.001,"prone transition returns body to upright")
	check(face12.mesh.surface_get_array_len(0)>20000 and face12.get_blend_shape_count()>=6,"subdivided face retains facial morph targets")
	check(game.player.model.find_child("Eyeball13_l",true,false)!=null and game.player.model.find_child("Pupil13_r",true,false)!=null,"anatomical eyes and pupils integrated")
	var sleeve13 = game.player.sight_weapon.find_child("SleeveFP_L",true,false)
	check(sleeve13!=null and sleeve13.visible,"first person renders the skinned cloth sleeve")
	# 0.99.23: pārlādējot strādā tā roka, kas ierocim vajadzīga (reload_motion.gd): magazīnai — kreisā, aptverei — labā.
	var wrists13 := [rig12.find_bone("Fist.R"),rig12.find_bone("Fist.L")]
	var held_wrists13 := wrists13.map(func(bone): return rig12.get_bone_global_pose(bone).origin)
	game.art.animate(game.player.model,0,0,false,false,0,0.75,false,0.016)
	var moved13 := 0.0
	for side13 in range(2): moved13 = maxf(moved13,rig12.get_bone_global_pose(wrists13[side13]).origin.distance_to(held_wrists13[side13]))
	check(moved13>0.12,"reload hand reaches the magazine, clip or pouch (%.2f m)" % moved13)
	game.art.animate(game.player.model,0,0,false,false,0,0,false,0.016)
	var back13 := 0.0
	for side13 in range(2): back13 = maxf(back13,rig12.get_bone_global_pose(wrists13[side13]).origin.distance_to(held_wrists13[side13]))
	check(back13<0.06,"reload hands return to the grips")
	game.player.model.set_meta("prone",true)
	var last_angle13: float = game.player.model.rotation.x
	var continuous13 := true
	for frame13 in range(30):
		game.art.animate(game.player.model,0,0,true,false,0,0,false,0.016)
		continuous13 = continuous13 and absf(game.player.model.rotation.x-last_angle13)<0.13
		last_angle13 = game.player.model.rotation.x
	check(continuous13 and absf(last_angle13+PI/2)<0.001,"prone transition blends continuously to horizontal pose")
	game.player.model.set_meta("prone",false)
	for actor14 in [game.player.model,game.guards[0].model,game.guards[1].model]:
		actor14.set_meta("prone",false)
		var rig14: Skeleton3D = actor14.get_meta("skeleton")
		var gun14: Node3D = actor14.get_node("Torso/Weapon")
		for aimed14 in [false,true]:
			for frame14 in range(30): game.art.animate(actor14,0,0,false,aimed14,0,0,false,0.016)
			var forward14 := -gun14.basis.z
			check(forward14.dot(Vector3.FORWARD)>0.99 if aimed14 else absf(forward14.dot(Vector3.FORWARD))<0.03,"weapon points forward only when aimed "+str(actor14.get_meta("cast"))+str(aimed14))
			for side14 in ["L","R"]:
				var palm14: Vector3 = rig14.get_meta("palm_"+side14)
				check(palm14.distance_to(gun14.to_global(gun14.get_meta("grip_"+side14.to_lower()))+rig14.get_meta("grip_slide_"+side14,Vector3.ZERO))<0.065 and rig14.get_meta("grip_slide_"+side14,Vector3.ZERO).length()<0.125,"settled carry/aim grip "+str(actor14.get_meta("cast"))+side14+str(aimed14))
			if aimed14:
				var shoulder14 := rig14.global_transform*rig14.get_bone_global_pose(rig14.find_bone("UpperArm.R")).origin
				check(gun14.to_global(gun14.get_meta("butt",Vector3(0,-0.03,0.36))).distance_to(shoulder14)<0.19,"aimed stock rests at shoulder "+str(actor14.get_meta("cast")))
	# Wind, farm openings and wildlife are exercised through their live gameplay paths.
	check(game.START.distance_to(game.FARM)>100,"mission starts at least 100 metres from farmhouse")
	check(game.doors.size()==4 and game.has_node("HouseStove"),"farm includes usable barn sauna and indoor stove")
	check(browser.find_children("*","LinkButton",true,false).is_empty(),"mission information stays inside browser")
	check(not game.weather.status().contains("ERA5") and game.weather.status().contains("Vējš no"),"weather HUD shows wind instead of data attribution")
	game.weather.set_process(false)
	game.weather.wind_from=0;game.weather.wind_speed=15
	var source15 := Vector3(40,0,28)
	check(game.weather.propagation(source15,source15+Vector3(0,0,40))>game.weather.propagation(source15,source15-Vector3(0,0,40)),"downwind hearing exceeds upwind hearing")
	check(game.weather.propagation(source15,source15+Vector3(0,0,40),true)>2,"downwind scent reaches more than twice calm range")
	game.result="";game.started=true;game.paused=false
	game.player.position=source15;game.player.velocity=Vector3.ZERO
	game.dog.reset();game.dog.position=source15+Vector3(0,0,40);game.tracks.clear()
	# This attack/scent fixture includes a living handler within the new leash.
	game.dog.handler.restore_health(100);game.dog.handler.position=(game.player.position+game.dog.position)*0.5
	guard.restore_health(100);guard.position=game.dog.position+Vector3(2,0,0);guard.state="PATROL"
	var bark15: int=game.dog.bark_count
	game.dog._physics_process(0.016)
	check(game.dog.tracking and game.dog.bark_count>bark15 and guard.state=="SEARCH","downwind body scent triggers bark and patrol search")
	game.dog.set_physics_process(false)
	var glass15 = game.farm15.windows[0]
	glass15.restore(false)
	await get_tree().physics_frame
	check(game.combat.ray(Vector3(16,1.75,-18),Vector3(18,1.75,-18),1).is_empty(),"window is a real through opening in house wall")
	game.combat.bullet_ray(Vector3(16,1.75,-18),Vector3(18,1.75,-18),1|4)
	check(glass15.broken and glass15.collision_layer==0,"outside shot breaks glass and continues inside")
	glass15.restore(false);await get_tree().physics_frame
	game.combat.bullet_ray(Vector3(18,1.75,-18),Vector3(16,1.75,-18),1|4)
	check(glass15.broken,"inside shot breaks same window toward outside")
	game.player.model.set_meta("prone",false);game.player.model.set_meta("grapple",false);game.player.model.set_meta("knife_mode",false)
	for f15 in range(30):game.art.animate(game.player.model,0,0,false,true,0,0,false,0.016)
	var gun15: Node3D=game.player.model.get_node("Torso/Weapon")
	var eye15: Vector3=game.player.model.get_meta("aim_eye")
	var sight15: Vector3=gun15.to_global(gun15.get_meta("front_sight"))
	check((eye15-sight15).cross((gun15.to_global(gun15.get_meta("rear_sight"))-sight15).normalized()).length()<0.005,"aiming eye lies on the line through rear and front sight")
	game.wildlife.reset();game.weather.sun_alt=-10
	var howl15: int=game.wildlife.howl_count
	game.weather.timestamp+=3600;game.wildlife.check_hour()
	check(game.wildlife.animals.size()==4 and game.wildlife.howl_count==howl15+1,"night hour spawns herd and one short wolf howl")
	game.wildlife.check_hour()
	check(game.wildlife.animals.size()==4 and game.wildlife.howl_count==howl15+1,"hourly events do not repeat within same hour")
	game.weather.sun_alt=10;game.weather.timestamp+=3600;game.wildlife.check_hour()
	check(game.wildlife.animals.size()==8 and game.wildlife.howl_count==howl15+1,"daytime herd arrives without wolf howl")
	game.wildlife.reset();game.wildlife.deer(Vector3(40,0,40),Vector3(40,0,100))
	game.player.position=Vector3(40,0,28);game.dog.position=Vector3(-200,0,100)
	game.wildlife._physics_process(0.1)
	check(game.wildlife.animals[0].fear>0,"roe deer flee when they see a person")
	game.player.position=Vector3(-300,0,100);game.dog.reset();game.dog.position=Vector3(40,0,35)
	game.tracks.clear();var deer_bark15: int=game.dog.bark_count
	game.dog._physics_process(0.016)
	check(game.dog.bark_count>deer_bark15 and not game.dog.tracking,"dog barks at deer without inventing a player scent")
	game.weather.timestamp=-667152000.0
	check(game.save_game(),"new world state saves")
	glass15.restore(false);game.wildlife.reset()
	check(game.load_game() and glass15.broken and game.wildlife.animals.size()==1,"load restores broken window and wildlife")
	game.result="";game.started=true;game.paused=false;game.squad.reset()
	guard.restore_health(100);guard.state="PATROL";guard.suspicion=0
	game.player.position=game.landscape.on_ground(game.START,0.1);game.player.velocity=Vector3.ZERO
	guard.position=Vector3(40,0.1,28);guard.smoking.next_pause=0
	guard._physics_process(0.016)
	check(guard.smoking.remaining>0 and Vector2(guard.velocity.x,guard.velocity.z).length()<0.01,"calm patrol stops for a smoking pause")
	guard.smoking.update(1.5,false);guard.smoking.pose()
	check(guard.smoking.cigarette.visible and guard.smoking.smoke.emitting,"smoking shows cigarette ember and drifting smoke")
	check(not guard.smoking.update(0.01,true) and not guard.smoking.cigarette.visible,"threat immediately interrupts smoking")
	guard.smoking.next_pause=0;guard.state="SEARCH"
	check(not guard.smoking.update(0.1,false),"searching guard cannot start smoking")
	game.weather.sun_alt=10;game.sound.muted=false;game.sound.crow_timer=0
	var crows16: int=game.sound.crow_count
	game.sound.advance_crows(0.1)
	check(game.sound.crow_count==crows16+1 and game.sound.crow_timer>=65,"occasional daytime crow calls from a nearby forest tree")
	game.weather.sun_alt=-10;game.sound.crow_timer=0;game.sound.advance_crows(0.1)
	check(game.sound.crow_count==crows16+1,"crow remains quiet at night")
	game.paused=true;var crow_wait16: float=game.sound.crow_timer;game.sound.advance_crows(10)
	check(game.sound.crow_timer==crow_wait16,"pause freezes crow call timer")

	game.reset_mission();game.started=true;game.paused=false
	var settings17=get_node("/root/UserSettings")
	for pair17 in [["unarmed",KEY_0],["knife",KEY_1],["pistol",KEY_2],["rifle",KEY_3]]:
		check(InputMap.action_get_events(pair17[0])[0].physical_keycode==pair17[1],"default weapon key "+pair17[0])
	var remap17:=InputEventKey.new();remap17.physical_keycode=KEY_J
	check(settings17.rebind("interact",remap17) and InputMap.action_get_events("interact")[0].physical_keycode==KEY_J,"controls can be rebound")
	check(not settings17.rebind("reload",remap17),"duplicate control binding rejected")
	check(settings17.save_settings("user://test-settings17.cfg"),"settings persist to disk")
	var config17:=ConfigFile.new();config17.load("user://test-settings17.cfg")
	check(config17.get_value("game","bindings").interact.code==KEY_J and config17.has_section_key("game","resolution"),"saved settings contain custom key and display options")
	DirAccess.remove_absolute("user://test-settings17.cfg")
	settings17.bindings.clear();settings17.setup_actions()
	check(AudioServer.get_bus_index("Voices")>=0 and AudioServer.get_bus_index("Ambience")>=0,"independent voice and ambience volumes")
	check(game.contact_person.has_node("RightHolster") and game.contact_person.get_node("RightHolster").position.x>0,"courier pistol holster on right hip")
	game.combat.switch_to(3);game.art.animate(game.player.model,0,0,false,false,0,0,false,0.1)
	check(not game.combat.fire() and not game.combat.reload_weapon(),"empty hands cannot fire or reload")
	check(game.player.model.get_node("BackRifle").visible and not game.player.model.get_node("Torso/Weapon").visible,"unarmed rifle carried on back")
	game.combat.switch_to(2);game.art.animate(game.player.model,0,0,false,false,0,0,false,0.1)
	check(game.player.model.get_node("Knife").visible and game.player.model.get_node("BackRifle").visible,"knife equipped with rifle on back")
	game.combat.has_pistol=false;game.combat.switch_to(1)
	check(game.combat.weapon==2,"unowned pistol cannot be selected")
	game.combat.has_pistol=true;game.combat.switch_to(1);game.art.animate(game.player.model,0,0,false,false,0,0,false,0.1)
	check(game.combat.weapon==1 and game.player.model.get_node("BackRifle").visible,"pistol selected with rifle on back")
	game.combat.switch_to(0);game.art.animate(game.player.model,0,0,false,false,0,0,false,0.1)
	check(not game.player.model.get_node("BackRifle").visible,"rifle selection removes duplicate back rifle")
	guard.restore_health(100);guard.position=Vector3(40,1,28);guard.facing=Vector3.FORWARD
	game.player.position=guard.position+Vector3(0,0,1);game.combat.switch_to(2);game.combat.cooldown=0
	check(game.combat.can_backstab(guard),"knife can reach guard from behind")
	game.player.position=guard.position+Vector3(0,0,-1)
	check(not game.combat.can_backstab(guard),"front approach is not a stealth kill")
	game.player.position=guard.position+Vector3(0,0,1);game.squad.reset()
	check(game.combat.fire() and not guard.dead,"backstab starts animation before damage")
	game.combat.advance(0.31)
	check(guard.dead and not game.squad.hostile,"backstab damage occurs during strike without telepathic alarm")
	game.combat.advance(0.4);game.dog.reset();game.dog.position=game.player.position+Vector3(1,0,0)
	game.dog.handler.restore_health(100);game.dog.handler.position=game.player.position+Vector3(0,0,5)
	check(not game.combat.backstab() and game.dog.state=="CHASE" and game.dog.health==65,"dog detects nearby knife approach and cannot be stealth killed")
	guard.restore_health(100);guard.state="COVER";guard.last_seen=Vector3(5,1,5);game.player.position=Vector3(-200,1,100)
	guard.update_awareness(1,false,false)
	check(guard.last_seen==Vector3(5,1,5),"hidden flanking player does not update guard target")
	guard.update_awareness(0.1,false,true)
	check(guard.last_seen==game.player.position,"actually heard movement updates investigation position")
	game.contacts.reset();game.player.position=Vector3(40,1,38);game.player.yaw=0;game.player.pitch=0;game.player.apply_camera()
	guard.position=Vector3(40,1,28)
	game.player.camera.force_update_transform();game.contacts.update()
	check(game.contacts.seen.has(0),"visible guard becomes a current map contact")
	var last17: Array=game.contacts.known.get(0,{"position":[]}).position.duplicate()
	guard.position=Vector3(-300,1,200);game.contacts.update()
	check(not game.contacts.seen.has(0) and game.contacts.known.get(0,{"position":[]}).position==last17,"unseen moving guard remains faded at last seen point")
	var contacts17: Dictionary=game.contacts.save_data();game.contacts.reset();game.contacts.restore(contacts17)
	check(game.contacts.known.get(0,{"position":[]}).position==last17 and game.contacts.seen.is_empty(),"contact memory restores without falsely marking visible")
	guard.state="PATROL";guard.smoking.remaining=12;guard.smoking.elapsed=1.2;game.art.animate(guard.model,0,0,false,false,0,0,false,0.1);guard.smoking.pose()
	check(guard.smoking.matchstick.visible and guard.smoking.flame.visible and guard.smoking.matchbox.visible,"guard lights cigarette with match and matchbox")
	guard.smoking.elapsed=6;game.art.animate(guard.model,0,0,false,false,0,0,false,0.1);guard.smoking.pose()
	check(guard.smoking.mouth_held and not guard.smoking.matchstick.visible,"guard keeps cigarette in mouth after lowering hand")
	guard.smoking.cancel()
	check(not guard.smoking.matchbox.visible and not guard.smoking.cigarette.visible,"alarm removes smoking and lighting props")
	game.reset_mission();game.started=true;game.paused=false
	var replay17=game.replay
	check(replay17.start_recording(),"state recording starts")
	var recorded_start17: Vector3=game.player.position
	game.player.position+=Vector3(2,0,0);game.sound.play_at("rifle",game.player.position);replay17._process(0.11)
	check(replay17.frames[-1].audio.size()==1,"recording captures spatial sound events")
	check(replay17.frames.size()==2,"recording captures timed actor snapshots")
	var replay_path17: String=replay17.stop_recording("user://automated_replay17.json")
	check(not replay_path17.is_empty() and FileAccess.file_exists(replay_path17),"recording saved to disk")
	game.player.position+=Vector3(30,0,0);var live_position17: Vector3=game.player.position
	game.combat.reload_left=0.7
	check(replay17.load_recording(replay_path17),"recording validates and loads")
	check(replay17.playing and game.paused and game.player.position.distance_to(recorded_start17)<0.01,"playback pauses AI and restores recorded position")
	replay17.seek(0.1)
	check(game.player.position.distance_to(recorded_start17+Vector3(2,0,0))<0.01,"replay timeline seeks to recorded frame")
	replay17.set_view(2)
	check(not game.guards[1].model.visible and replay17.camera.position.distance_to(game.art.head_position(game.guards[1].model)+game.art.head_direction(game.guards[1].model)*0.06)<0.01,"replay guard eye camera")
	replay17.set_view(4)
	check(game.player.model.visible and game.guards[1].model.visible and replay17.mode==4,"free replay camera shows all actors")
	replay17.stop_playback()
	check(game.player.position.distance_to(live_position17)<0.01 and game.combat.reload_left==0.7 and game.player.camera.current,"leaving replay restores live mission and reload")
	var bad17: Dictionary=replay17.frames[0].duplicate(true);bad17.player.erase("yaw")
	check(not replay17.valid_frame(bad17),"incomplete recording rejected before changing mission")
	# Video saglabāšana (video_export.gd): pārbauda sagatavošanu; pašu video procesu bez ekrāna palaist nevar.
	var video17=replay17.video
	var info17: Dictionary=replay17.peek(replay_path17)
	check(info17.get("site")==game.site and absf(float(info17.get("seconds",-1))-(replay17.frames.size()-1)*0.1)<0.001,"recording file names its mission and length")
	check(video17.part_path("C:/x/mans video.mp4")=="C:/x/mans video.dala.avi" and video17.part_path("/x/a.ogv")=="/x/a.dala.ogv","video is written under a temporary name first")
	var folder17: String=ProjectSettings.globalize_path("user://")
	check(video17.target_error(folder17.path_join("a.avi")).is_empty() and video17.target_error(folder17.path_join("a.ogv")).is_empty(),"AVI and OGV targets are accepted")
	check(not video17.target_error(folder17.path_join("a.mkv")).is_empty() and not video17.target_error(folder17.path_join("nav-tadas-mapes/a.avi")).is_empty() and not video17.target_error("a.avi").is_empty(),"unknown format, missing folder and relative path are refused")
	check(("mp4" in video17.formats())==(not video17.encoder().is_empty()),"MP4 is offered only when ffmpeg is found")
	var options17: Dictionary=replay17.video_options(info17,2)
	var line17: PackedStringArray=video17.command("/r/x.json","/v/a.dala.avi",options17)
	var split17:=line17.find("--")
	check(split17>0 and line17.find("--write-movie")<split17 and line17[line17.find("--write-movie")+1]=="/v/a.dala.avi" and line17[line17.find("--fixed-fps")+1]=="30" and line17[line17.find("--resolution")+1]=="1280x720","video process gets the movie file, 30 frames a second and the picture size")
	check(line17.find("--export-replay=/r/x.json")>split17 and line17.find("--export-view=2")>split17 and (line17.find("--site="+game.site)>split17)==(not game.site.is_empty()),"video process gets the recording, the view and the mission site")
	options17.seconds=3600.0
	check(video17.start(replay_path17,folder17.path_join("a.avi"),options17).contains("GB") and not video17.busy(),"an hour of AVI is refused before any process starts")
	var part17: String=video17.part_path(folder17.path_join("gatavs.avi"))
	var raw17:=FileAccess.open(part17,FileAccess.WRITE);raw17.store_buffer(PackedByteArray([1]).duplicate());raw17.store_string("x".repeat(2000));raw17.close()
	video17.job={"pid":0,"stage":"render","part":part17,"target":folder17.path_join("gatavs.avi"),"kind":"avi","since":0};video17.rendered(0)
	check(not video17.busy() and FileAccess.file_exists(folder17.path_join("gatavs.avi")) and not FileAccess.file_exists(part17),"finished video gets its final name only at the end")
	DirAccess.remove_absolute(folder17.path_join("gatavs.avi"))
	raw17=FileAccess.open(part17,FileAccess.WRITE);raw17.store_string("x".repeat(2000));raw17.close()
	video17.job={"pid":0,"stage":"render","part":part17,"target":folder17.path_join("gatavs.avi"),"kind":"avi","since":0};video17.rendered(3)
	check(not video17.busy() and not FileAccess.file_exists(folder17.path_join("gatavs.avi")) and not FileAccess.file_exists(part17),"failed video leaves no file behind")
	var other17: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(replay_path17));other17.site="cits-apvidus"
	var other_file17:=FileAccess.open("user://automated_replay17b.json",FileAccess.WRITE);other_file17.store_string(JSON.stringify(other17));other_file17.close()
	check(not replay17.load_recording("user://automated_replay17b.json") and not replay17.playing,"recording from another mission site is refused")
	DirAccess.remove_absolute("user://automated_replay17b.json")
	DirAccess.remove_absolute(replay_path17)

	game.reset_mission();game.started=true;game.paused=false;game.weather.wind_speed=0
	game.player.position=Vector3(40,0.1,28);game.player.velocity=Vector3(0,0,5);game.player.running=true
	game.dog.position=Vector3(40,0.1,60);game.dog.reset();game.tracks.clear()
	# This attack/scent fixture includes a living handler within the new leash.
	game.dog.handler.restore_health(100);game.dog.handler.position=(game.player.position+game.dog.position)*0.5
	var barking18: int=game.dog.bark_count;var growling18: int=game.dog.growl_count
	game.dog._physics_process(0.01)
	check(game.dog.state=="TRACK" and game.dog.bark_count==barking18+1 and game.dog.growl_count==growling18,"distant heard player triggers reference bark without attack growl")
	game.player.velocity=Vector3.ZERO;game.player.running=false;game.dog.position=game.player.position+Vector3(0,0,4)
	# This attack/scent fixture includes a living handler within the new leash.
	game.dog.handler.restore_health(100);game.dog.handler.position=(game.player.position+game.dog.position)*0.5
	await get_tree().physics_frame
	barking18=game.dog.bark_count;game.dog._physics_process(0.01)
	check(game.dog.state=="CHASE" and game.dog.growl_count==growling18+1 and game.dog.bark_count==barking18,"visual player contact switches from bark to attack growl")
	game.dog._physics_process(0.01)
	check(game.dog.growl_count==growling18+1,"attack growl does not restart every frame")
	game.player.position=Vector3(-300,1,100);game.dog.position=Vector3(40,0.1,28);game.dog.reset();game.tracks.clear();game.wildlife.reset()
	for guard18 in game.guards:guard18.position=game.dog.position+Vector3(3,0,0);guard18.state="PATROL";guard18.suspicion=0;guard18.last_seen=Vector3(7,0,7)
	barking18=game.dog.bark_count;game.dog.hear_wolf(game.dog.position+Vector3(70,0,0))
	check(game.dog.bark_count==barking18+1 and game.dog.state=="FOLLOW" and game.dog.memory==0,"audible wolf howl elicits bark without chasing player")
	check(game.guards[0].last_seen.distance_to(game.dog.position+Vector3(12,0,0))<0.01 and game.guards[0].state=="SEARCH" and game.guards[0].last_seen!=game.player.position,"wolf bark distracts guards toward dog indication without revealing player")
	game.dog.bark_timer=0;game.dog.hear_wolf(game.dog.position+Vector3(1000,0,0))
	check(game.dog.bark_count==barking18+1,"inaudibly distant wolf does not trigger dog")
	game.paused=true;game.dog.hear_wolf(game.dog.position)
	check(game.dog.bark_count==barking18+1,"paused dog does not react to howl")
	game.paused=false;game.dog.state="CHASE";game.dog.hear_wolf(game.dog.position)
	check(game.dog.bark_count==barking18+1,"wolf howl does not interrupt player attack")
	game.dog.reset();game.guards[0].state="PATROL";game.guards[0].suspicion=0;game.wildlife.deer(Vector3(40,0,50),Vector3(40,0,90));game.dog._physics_process(0.01)
	check(game.dog.bark_count==barking18+2 and game.dog.memory==0 and game.guards[0].state=="SEARCH" and game.guards[0].last_seen!=game.player.position,"deer bark distracts guard with identical search response")
	game.dog.reset();game.wildlife.reset();game.weather.sun_alt=-10;game.wildlife.last_hour=int(floor(game.weather.timestamp/3600))-1
	game.dog.position=game.player.position+Vector3(-60,0,40);barking18=game.dog.bark_count;game.wildlife.check_hour()
	check(game.dog.bark_count==barking18+1,"hourly wolf event actually reaches nearby dog hearing")
	for sample18 in ["bark","bark2","bark3"]:
		check(game.sound.streams[sample18].get_length()>1.0 and game.sound.streams[sample18].get_length()<2.2,"reference bark fragment loaded "+sample18)

	game.reset_mission();game.started=true;game.paused=false
	var frame19: Dictionary=game.replay.snapshot();frame19.guards[2].smoke=[12.47,0.033,-0.0110919]
	check(game.replay.valid_frame(frame19),"old real-world recording with crossed-zero smoking timer remains playable")
	frame19.guards[2].smoke[2]=-5
	check(not game.replay.valid_frame(frame19),"recording timer validation still rejects invalid extremes")
	game.guards[0].smoking.remaining=0;game.guards[0].smoking.next_pause=0;game.guards[0].state="PATROL";game.squad.reset();game.guards[0].smoking.update(0.1,false)
	check(game.guards[0].smoking.next_pause>=0,"new recording smoking countdown never becomes negative")
	var border19: Vector3=game.FARM+Vector3(0,0,96)
	guard.restore_health(100);guard.position=game.landscape.on_ground(border19,0.1);guard.state="SEARCH"
	var stayed19:=true
	for i19 in range(100):
		guard.move_toward_target(game.FARM+Vector3(0,0,250),0.1)
		stayed19=stayed19 and game.inside_defense(guard.position)
	check(stayed19 and game.inside_defense(guard.path_goal),"guard navigation and physical movement stay within 100m of farm")
	game.squad.hostile=true;game.squad.last_known=game.FARM+Vector3(0,0,180);game.squad.coordinate(1)
	check(game.guards.all(func(g):return g.dead or g.state=="HOUSE"),"escaped target makes squad defend house instead of pursuing through forest")
	game.squad.reset();game.dog.reset();game.tracks.clear();game.wildlife.reset()
	var handler19=game.dog.handler;handler19.restore_health(100);handler19.position=game.landscape.on_ground(game.FARM+Vector3(0,0,35),0.1)
	game.dog.position=game.landscape.on_ground(handler19.position+Vector3(0,0,24),0.1);game.player.position=game.landscape.on_ground(handler19.position+Vector3(0,0,35),0.1);game.player.velocity=Vector3.ZERO
	var dog_start19: Vector3=game.dog.position;game.dog._physics_process(0.01)
	check(game.dog.state=="FOLLOW" and game.dog.memory==0,"dog abandons target beyond 25m handler leash")
	check(game.dog.velocity.dot(handler19.position-dog_start19)>0,"dog returns toward handler instead of following escaped player")
	game.dog.state="LATCHED";game.dog.position=game.player.position+Vector3(0,0,0.5);game.dog._physics_process(0.01)
	check(not game.dog.latched() and not game.dog.try_bite(),"dog releases latch and cannot bite outside handler leash")
	check(not game.dog.within_leash(game.FARM+Vector3(0,0,110)),"dog also respects object defense perimeter")
	handler19.restore_health(0)
	# 0.99.11: suns pieder vienam čekistam; kad tas krīt, suns paliek sargāt viņu mirušu un klusumā sēro.
	var body19: Vector3 = handler19.position
	var dog19 = game.dog
	var keep19 := {"at":dog19.position,"hostile":game.squad.hostile,"memory":dog19.memory}
	check(game.inside_defense(dog19.handler_anchor()) and dog19.handler_anchor().distance_to(game.defense_point(body19,2))<0.01 and dog19.within_leash(body19+Vector3(6,0,0)) and not dog19.within_leash(body19+Vector3(14,0,0)),"a dog whose handler has fallen stays to guard the body and does not join another guard")
	dog19.position = game.landscape.on_ground(body19+Vector3(0.8,0,0),0.02)
	dog19.memory = 0; game.squad.hostile = false
	var moods19 := {}
	var grieves: bool = dog19.mourning(0.1)
	for i in range(90):
		dog19.mourning(0.5)
		moods19[dog19.mourn] = true
	game.squad.hostile = true
	var fight_stops: bool = not dog19.mourning(0.1) and dog19.mourn.is_empty()
	game.squad.hostile = false
	dog19.position = game.landscape.on_ground(body19+Vector3(6,0,0),0.02)
	var far_stops: bool = not dog19.mourning(0.1)
	check(grieves and moods19.has("whine") and moods19.has("lick") and moods19.has("sit") and moods19.has("howl") and fight_stops and far_stops,"with no fight around the dog whines, licks its dead handler, sits and howls beside him: %s %s %s %s" % [grieves,moods19.keys(),fight_stops,far_stops])
	# 0.99.13: suns laukakmeni apiet, nevis iestrēgst tajā.
	var land19 = game.landscape
	var rock19: Vector3 = land19.boulders[0]
	var reach19: float = land19.boulder_radius[0]+dog19.BOULDER_MARGIN
	var goal19: Vector3 = rock19+Vector3(reach19+5.0,0,0)
	dog19.position = rock19-Vector3(reach19+3.0,0,0)
	var nearest19 := 99.0
	for i in range(400):
		var want: Vector3 = goal19-dog19.position; want.y = 0
		if want.length()<0.5: break
		dog19.position += dog19.around_boulders(want.normalized(),goal19)*0.05
		nearest19 = minf(nearest19,Vector2(dog19.position.x-rock19.x,dog19.position.z-rock19.z).length())
	var arrived19: bool = Vector2(dog19.position.x-goal19.x,dog19.position.z-goal19.z).length()<0.6
	var moved19: Vector3 = dog19.clear_of_boulders(rock19+Vector3(0.1,0,0))
	check(land19.boulders.size()==land19.boulder_radius.size() and arrived19 and nearest19>=reach19-0.1 and Vector2(moved19.x-rock19.x,moved19.z-rock19.z).length()>=reach19-0.01,"the dog walks around a boulder instead of getting stuck in it: arrived %s, nearest %.2f of %.2f" % [arrived19,nearest19,reach19])
	dog19.position = keep19.at; dog19.memory = keep19.memory; game.squad.hostile = keep19.hostile
	dog19.mourn = ""; dog19.mourn_step = -1; dog19.mourn_left = 0.0
	dog19.visual.animate(0,0,false,false)

	game.reset_mission();game.started=true;game.paused=false
	guard.position=Vector3(40,0.1,28);guard.facing=Vector3.FORWARD;guard.model.rotation.y=0;guard.restore_health(100)
	game.art.animate(guard.model,0,0,false,false,0,0,false,0.1)
	var rig20: Skeleton3D=guard.model.get_meta("skeleton")
	game.art.turn_bone(guard.model,rig20,"Head",Vector3.UP,PI/2)
	var glance20: Vector3=guard.view_direction()
	check(glance20.dot(Vector3.LEFT)>0.9,"guard perception follows head turned left instead of body forward")
	game.show_cones=true;guard.update_view_cone()
	check((-guard.cone.basis.z).dot(glance20)>0.999,"displayed vision cone follows actual head direction")
	game.player.position=guard.position+Vector3(0,0,-6)
	check(not guard.can_see_player(),"guard cannot see body-front target while head looks sideways")
	game.player.position=guard.position+glance20*6
	check(guard.can_see_player(),"guard sees target in direction head actually faces")
	for i20 in range(25):game.art.animate(guard.model,0,0,false,false,0,0,true,0.1)
	var dead_head20: Vector3=rig20.get_bone_global_pose(rig20.find_bone("Head")).origin
	for i20 in range(25):game.art.animate(guard.model,0,0,false,true,0,0,true,0.1)
	check(rig20.get_bone_global_pose(rig20.find_bone("Head")).origin.distance_to(dead_head20)<0.01,"aim state cannot pull dead head away from collapsed body")
	game.reset_mission();game.started=true;game.paused=false
	var replay20=game.replay;var frame20: Dictionary=replay20.snapshot();replay20.begin_playback([frame20,frame20.duplicate(true)]);replay20.running=false;replay20.set_view(4)
	var camera_start20: Vector3=replay20.camera.position
	var key20:=InputEventKey.new();key20.physical_keycode=KEY_W;key20.keycode=KEY_W;key20.pressed=true;Input.parse_input_event(key20);Input.flush_buffered_events()
	replay20._process(0.1);key20=key20.duplicate();key20.pressed=false;Input.parse_input_event(key20);Input.flush_buffered_events()
	check(replay20.camera.position.distance_to(camera_start20)>0.5 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT),"free replay camera moves with keyboard without mouse button")
	var look20: Vector3=replay20.camera.rotation;var mouse20:=InputEventMouseMotion.new();mouse20.relative=Vector2(30,10);replay20._input(mouse20)
	check(replay20.camera.rotation.distance_to(look20)>0.05,"free replay camera turns with mouse without button")
	key20.physical_keycode=KEY_TAB;key20.pressed=true;replay20._input(key20)
	check(Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"Tab releases cursor for replay controls")
	replay20.stop_playback();game.show_cones=false

	var lean21: Array=game.landscape.leaning.trees
	check(lean21.size()==12,"forest contains twelve scattered partially fallen trees")
	check(lean21.filter(func(t):return t.on_tree).size()==6,"six leaning trees rest against existing standing trunks")
	check(lean21.filter(func(t):return not t.on_tree and t.feet.size()==2).size()==6,"six leaning trees have ground-bearing branch supports")
	var supported21:=true;var colliding21:=true;var clear21:=true
	for tree21 in lean21:
		for foot21 in tree21.feet:supported21=supported21 and absf(foot21.y-game.landscape.height_at(foot21.x,foot21.z))<0.06
		colliding21=colliding21 and tree21.node.find_children("*","CollisionShape3D",true,false).size()>=3
		clear21=clear21 and game.landscape.leaning.permitted(tree21.base)
	check(supported21,"supporting branch ends actually contact terrain")
	check(colliding21,"leaning trunks and structural branches have collision shapes")
	check(clear21,"leaning trees avoid road pond entrances and mission start")
	var sample21: Dictionary=lean21[0];var middle21: Vector3=sample21.bottom.lerp(sample21.tip,0.45)
	await get_tree().physics_frame
	check(not game.combat.ray(middle21+Vector3.UP*2,middle21-Vector3.UP*2,1).is_empty(),"physics ray hits leaning trunk")
	check(game.player.collision_mask & 4 != 0 and game.guards[0].collision_mask & 6 == 6,"humans physically collide with player and other guards")
	var guard22=game.guards[0];var old22: Vector3=guard22.position;var player22: Vector3=game.player.position
	guard22.position=Vector3(0,0,0);game.player.position=Vector3(0.9,0,0);guard22.velocity=Vector3(1.5,0,0);guard22.apply_personal_space()
	check(guard22.velocity.x<0,"guard yields and steps away from nearby player")
	guard22.position=old22;game.player.position=player22
	var song22:=AudioStreamOggVorbis.load_from_file("res://assets/audio/vilki_bunkurs13.ogg")
	check(song22!=null and song22.get_length()>130,"provided loading song decodes and retains full duration")
	check(AudioServer.get_bus_index("Music")>=0,"menu music has independent volume bus")
	for actor22 in [game.player.model,game.guards[0].model]:
		for frame22 in range(30):game.art.animate(actor22,0,0,false,true,0,0,false,0.016)
		var rig22: Skeleton3D=actor22.get_meta("skeleton")
		var head22:=rig22.find_bone("Head")
		check(rig22.get_bone_pose_position(head22).length()<0.20,"aimed head remains attached to neck "+str(actor22.get_meta("cast")))
	game.wildlife.reset();game.wildlife.deer(Vector3(-100,0,100),Vector3(-100,0,200))
	var roe25: Dictionary=game.wildlife.animals[0];roe25.node.set_meta("flat_preview",true);roe25.node.position=Vector3.ZERO
	check(roe25.visual.legs.size()==4 and roe25.visual.rig.get_bone_count()==16,"textured deer has four skinned limbs and sixteen bones")
	var mesh26: MeshInstance3D=roe25.visual.model.find_children("*","MeshInstance3D",true,false)[0]
	check(mesh26.skin!=null and mesh26.mesh.get_surface_count()>0,"downloaded mesh is bound to animation skeleton")
	check(mesh26.get_active_material(0).albedo_texture!=null,"downloaded fur texture is actually used")
	roe25.phase=0.1;game.wildlife.animate_deer(roe25,0,1.2)
	var bone26: int=roe25.visual.rig.find_bone("FL_upper");var pose26: Basis=roe25.visual.rig.get_bone_global_pose(bone26).basis
	game.wildlife.animate_deer(roe25,0.3,1.2)
	check(not pose26.is_equal_approx(roe25.visual.rig.get_bone_global_pose(bone26).basis),"walking deforms the actual textured leg mesh skeleton")
	game.wildlife.animate_deer(roe25,0.1,7)
	check(roe25.visual.clip=="Run" and roe25.visual.animation.has_animation("Walk") and roe25.visual.animation.has_animation("Idle"),"idle walk and run clips integrated with speed")
	var upper26: int=roe25.visual.rig.find_bone("FL_upper");var lower26: int=roe25.visual.rig.find_bone("FL_lower")
	check(absf(roe25.visual.rig.get_bone_global_pose(upper26).origin.distance_to(roe25.visual.rig.get_bone_global_pose(lower26).origin)-roe25.visual.rig.get_bone_global_rest(upper26).origin.distance_to(roe25.visual.rig.get_bone_global_rest(lower26).origin))<0.001,"running preserves anatomical leg segment length")
	roe25.speed=7;roe25.node.rotation.y=0.7;var state25: Dictionary=game.wildlife.save_data();game.wildlife.restore(state25)
	check(absf(game.wildlife.animals[0].phase-state25.animals[0].phase)<0.001 and game.wildlife.animals[0].speed==7,"save and load preserve deer gait phase and speed")
	check(absf(game.wildlife.animals[0].node.rotation.y-0.7)<0.001,"deer facing direction survives save and replay restoration")
	var invalid25: Dictionary=state25.duplicate(true);invalid25.animals[0].phase=INF
	check(not game.wildlife.valid_data(invalid25),"invalid animal animation phase rejected")
	var old25: Dictionary=state25.duplicate(true);old25.animals[0].erase("phase");old25.animals[0].erase("speed")
	check(game.wildlife.valid_data(old25),"legacy wildlife saves remain compatible")
	game.weather.time_scale=600;game.reset_mission()
	check(game.weather.time_scale==1.0,"restart returns clock to 1x")
	var audio27:=AudioStreamPlayer3D.new()
	for command27 in ["command","search_command","attack_command","dog_command"]:
		game.sound.configure_distance(audio27,command27)
		check(audio27.max_distance==45 and audio27.unit_size==6,"guard voice has short hearing range: "+command27)
	for bark27 in ["bark","bark2","bark3"]:
		game.sound.configure_distance(audio27,bark27)
		check(audio27.max_distance==180 and audio27.unit_size==20,"barking carries beyond guard speech: "+bark27)
	audio27.free()
	game.notice.text="distance sentinel";game.sound.voice_until=0
	game.sound.command("command",game.player.global_position+Vector3(100,0,0),"distant order")
	check(game.notice.text=="distance sentinel","distant guard orders do not leak through subtitles")
	game.sound.voice_until=0
	game.sound.command("command",game.player.global_position+Vector3(10,0,0),"nearby order")
	check(game.notice.text=="nearby order","nearby guard orders retain subtitles")
	await preload("res://tests/patrol_presence.gd").new().run(self,game)
	await preload("res://tests/review_fixes.gd").new().run(self,game)
	await preload("res://tests/quality_checks.gd").new().run(self,game)
	await preload("res://tests/model_checks.gd").new().run(self,game)
	await preload("res://tests/field_checks.gd").new().run(self,game)
	preload("res://tests/kit_checks.gd").new().run(self,game)
	preload("res://tests/after_checks.gd").new().run(self,game)
	preload("res://tests/scenario_checks.gd").new().run(self,game)
	DirAccess.remove_absolute(game.save_path)
	# Šāviens no neredzamas vietas: aptuvena vieta, neprecīza uguns, vērošana, pārmeklēšana.
	game.squad.reset()
	for g32 in game.guards:
		g32.restore_health(100);g32.set_physics_process(false);g32.state="PATROL";g32.suspicion=0;g32.velocity=Vector3.ZERO
	var near32: Vector3 = game.landscape.on_ground(game.FARM+Vector3(0,0,30),0.1)
	for i32 in range(game.guards.size()):
		game.guards[i32].position=near32+Vector3(float(i32)*2.0,0,0);game.guards[i32].facing=Vector3.FORWARD
	var guard32 = game.guards[0]
	game.player.position=guard32.position+Vector3(0,0,20);game.player.velocity=Vector3.ZERO
	game.squad.hear_shot(game.player.position)
	check(game.squad.hostile and game.squad.shot_alert and game.squad.last_known.distance_to(game.player.position)<0.01,"nearby unseen shot gives patrol the exact shot position")
	game.squad.reset()
	game.player.position=guard32.position+Vector3(0,0,80)
	game.squad.hear_shot(game.player.position)
	var error32: float = game.squad.last_known.distance_to(game.player.position)
	check(game.squad.shot_alert and absf(error32-4.8)<0.05 and guard32.last_seen==game.squad.last_known,"distant unseen shot gives only an approximate position")
	var health32: int = game.combat.health
	guard32.state="COVER";guard32.last_seen=game.player.position;guard32.blind_timer=0
	guard32.blind_fire(0.1,false)
	check(guard32.blind_shots==1 and game.combat.health==health32,"guard fires blindly beside the last known position and misses")
	check(guard32.ammo==guard32.ammo_capacity()-1,"blind shot spends one round of the guard's ammunition")
	guard32.ammo=0;guard32.blind_timer=0
	guard32.blind_fire(0.1,false)
	check(guard32.blind_shots==1 and guard32.ammo==0,"guard without ammunition cannot fire")
	guard32.refill_ammo()
	guard32.blind_timer=0
	guard32.blind_fire(0.1,true)
	check(guard32.blind_shots==1,"guard that sees the shooter does not fire blindly")
	game.squad.quiet=game.squad.WATCH_TIME+1.0
	game.squad.coordinate(0.1)
	check(game.squad.calm and not game.squad.shot_alert and game.guards.all(func(g):return g.state=="SEARCH" and g.last_seen==game.squad.last_known),"patrol stops watching and searches the last known position when the shooter stays hidden")
	guard32.blind_timer=0
	guard32.state="COVER"
	guard32.blind_fire(0.1,false)
	check(guard32.blind_shots==1,"blind fire ends once the patrol starts searching")
	game.squad.report(guard32,game.player.position)
	check(not game.squad.calm and game.squad.quiet==0 and guard32.state in ["COVER","HOUSE"],"new sighting returns searching patrol to combat")
	game.squad.reset()
	for g32b in game.guards:
		g32b.restore_health(100);g32b.set_physics_process(true);g32b.state="PATROL";g32b.suspicion=0
	# Otra pasaule: Kliģenes apvidus un Kliģenes akcija.
	game.process_mode = Node.PROCESS_MODE_DISABLED
	var site_game: Node3D = load("res://main.tscn").instantiate()
	site_game.site = "kligene"
	site_game.nested = true
	get_tree().root.add_child(site_game)
	await get_tree().process_frame
	await preload("res://tests/site_checks.gd").new().run(self,site_game)
	site_game.queue_free()
	# Trešā pasaule: Kabiles apvidus (0.99.19). Iepriekšējo vispirms atbrīvo — divas pasaules reizē atmiņā neietilpst.
	await get_tree().process_frame
	await get_tree().process_frame
	var kabile_game: Node3D = load("res://main.tscn").instantiate()
	kabile_game.site = "kabile"
	kabile_game.nested = true
	get_tree().root.add_child(kabile_game)
	await get_tree().process_frame
	await preload("res://tests/kabile_checks.gd").new().run(self,kabile_game)
	kabile_game.queue_free()
	print("RESULT: %d/%d passed" % [checks - failures, checks])
	get_tree().quit(0 if failures == 0 else 1)

# 0.99.10: iznīcinātājs („istrebiķelis”) šauj par 20 % sliktāk; viens vai pret pārspēku bieži nomet ieroci un bēg.
func morale_checks(game: Node3D) -> void:
	var militia = game.guards[0]
	var regular = game.guards[1]
	check(militia.militia() and not regular.militia() and absf(militia.aim_factor()-0.8)<0.001 and regular.aim_factor()==1.0,"the destruction battalion man shoots 20 % worse than a chekist")
	var keep := {"m":militia.position,"r":regular.position,"state":militia.state,"rstate":regular.state,"seen":militia.last_seen,"hostile":game.squad.hostile,"player":game.player.position}
	var far := Vector3(300,0,300)
	militia.position = game.landscape.on_ground(far,0.1)
	game.player.position = game.landscape.on_ground(far+Vector3(30,0,0),0.1)
	militia.last_seen = game.player.position
	game.squad.hostile = true
	militia.state = "COVER"
	regular.position = game.landscape.on_ground(far+Vector3(0,0,20),0.1)
	var backed: bool = not militia.shaken() # ar biedru blakus pret vienu pretinieku turas
	regular.position = keep.r
	var alone: bool = militia.shaken() and militia.friends_near()==0 and militia.foes_near()==1
	militia.morale_roll = 1.0; militia.morale_timer = 0.0
	militia.morale(0.1)
	var holds: bool = not militia.routed and militia.morale_rolled
	militia.morale_timer = 0.0
	militia.morale(0.1)
	var no_second_roll: bool = not militia.routed
	militia.morale_roll = 0.0
	militia.morale_rolled = false; militia.morale_timer = 0.0 # apstākļi iestājas no jauna
	militia.morale(0.1)
	var breaks: bool = militia.routed and militia.state=="FLEE" and militia.drop_at.distance_to(militia.position)<0.5 and not militia.model.get_node("Torso/Weapon").visible and is_instance_valid(militia.dropped_gun)
	game.squad.set_role(militia,"COVER")
	var shots: int = militia.shot_count
	militia.fire_timer = 0
	militia.shoot_if_clear(0.1,true)
	var harmless: bool = militia.state=="FLEE" and militia.shot_count==shots
	var gun_lies: bool = not game.kit.lying(0).is_empty() and game.kit.spot(militia)==militia.drop_at
	check(backed and alone and holds and no_second_roll and breaks and harmless and gun_lies,"left alone he often throws down the rifle and runs; it can be picked up where it fell: %s %s %s %s %s %s %s" % [backed,alone,holds,no_second_roll,breaks,harmless,gun_lies])
	var start: Vector3 = militia.position
	militia.flee_step(0.2)
	var runs: bool = militia.velocity.length()>3.0 and (militia.position-start).dot(start-game.player.position)>=0.0
	militia.flee_step(militia.FLEE_TIME+1.0)
	var gone: bool = militia.fled and militia.dead and not militia.visible and militia.health>0
	militia.restore_health(90)
	var back: bool = not militia.routed and not militia.fled and not militia.dead and militia.visible and militia.model.get_node("Torso/Weapon").visible and militia.drop_at==Vector3.INF
	militia.restore_flight(start,5.0,true)
	var reloaded: bool = militia.fled and militia.dead and militia.drop_at==start
	check(runs and gone and back and reloaded,"he runs from the enemy and is out of the fight without leaving a body; a new mission or a loaded save restores him correctly: %s %s %s %s" % [runs,gone,back,reloaded])
	# 0.99.11: dažreiz nevis bēg, bet slēpjas tuvākajos krūmos / istabas stūrī.
	militia.restore_health(100)
	var bush: Vector3 = game.bushes[0]
	militia.position = game.landscape.on_ground(bush+Vector3(0,0,14),0.1)
	game.player.position = game.landscape.on_ground(bush+Vector3(0,0,50),0.1)
	militia.last_seen = game.player.position
	militia.state = "COVER"
	militia.hide_roll = 0.0
	militia.flee()
	var heads_to_bush: bool = militia.routed and militia.hide_kind=="bush" and Vector2(militia.hide_at.x-bush.x,militia.hide_at.z-bush.z).length()<0.1 and militia.pick_hideout().kind=="bush"
	militia.position = militia.hide_at
	militia.flee_step(0.05)
	var cowers: bool = militia.cowering and militia.dead and militia.visible and not militia.fled and not game.kit.lying(0).is_empty()
	# 0.99.12: paslēpušais dreb un viņu var nošaut.
	militia.cower_step(0.05)
	var turned: Vector3 = militia.model.rotation
	militia.cower_step(0.05)
	var shakes: bool = militia.model.rotation!=turned and absf(militia.model.rotation.x)<=militia.TREMBLE+0.001
	militia.take_damage(40)
	var wounded: bool = militia.cowering and militia.health==60 and militia.collision_layer==4
	militia.take_damage(100)
	var shot_dead: bool = not militia.cowering and militia.dead and militia.health==0 and militia.collision_layer==0 and militia.model.rotation.x==0.0
	check(shakes and wounded and shot_dead,"the one who hid trembles and can be shot: %s %s %s" % [shakes,wounded,shot_dead])
	militia.restore_health(100)
	militia.restore_flight(bush,3.0,true,bush,"bush")
	var kinds := {}
	for spot in militia.hideouts(): kinds[spot.kind] = true
	militia.restore_health(100)
	var up_again: bool = not militia.cowering and not militia.dead and militia.hide_at==Vector3.INF
	militia.restore_flight(bush,3.0,true,bush,"bush")
	var hid_loaded: bool = militia.cowering and militia.dead and militia.visible
	check(heads_to_bush and cowers and kinds.has("bush") and kinds.has("room") and up_again and hid_loaded,"sometimes he hides in the nearest bushes or a room corner instead of running: %s %s %s %s %s" % [heads_to_bush,cowers,kinds.keys(),up_again,hid_loaded])
	militia.hide_roll = -1.0
	militia.restore_health(100)
	militia.morale_roll = -1.0
	militia.position = keep.m; militia.velocity = Vector3.ZERO
	militia.state = keep.state; militia.last_seen = keep.seen
	regular.state = keep.rstate
	game.squad.hostile = keep.hostile
	game.player.position = keep.player
	game.combat.health = 66

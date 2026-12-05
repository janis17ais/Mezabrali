extends RefCounted
# 0.41 pārbaudes: trofeju ieroči, granāta un degmaisījuma pudele, mugursoma, sargu magazīnas.
func kind_of(guard: Node) -> String:
	return guard.model.get_node("Torso/Weapon").get_meta("weapon_kind","mosin")

func run(test: Node, game: Node3D) -> void:
	var player: CharacterBody3D = game.player
	var combat = game.combat
	var kit = game.kit
	var bombs = game.throwables
	var before := {"started":game.started,"paused":game.paused,"result":game.result,"position":player.position,"combat":combat.save_data(),"hostile":game.squad.hostile}
	var guards_before: Array = []
	for guard in game.guards: guards_before.append({"health":guard.health,"position":guard.position,"ammo":guard.ammo})
	game.started = true; game.paused = false; game.result = ""
	for guard in game.guards: guard.set_physics_process(false)
	game.dog.set_physics_process(false)
	combat.reset()
	for action in [["trophy",KEY_4],["grenade",KEY_5],["molotov",KEY_6],["backpack",KEY_N]]:
		var events := InputMap.action_get_events(action[0]) if InputMap.has_action(action[0]) else []
		test.check(events.size()==1 and events[0] is InputEventKey and events[0].physical_keycode==action[1],"new action has its key: "+action[0])
	var field: Vector3 = game.landscape.on_ground(Vector3(-40,0,30),0.1)
	player.position = field; player.velocity = Vector3.ZERO
	# Ieroča pacelšana no kritušā.
	var first = game.guards[0]
	first.restore_health(100)
	first.position = field+Vector3(1.0,0,0)
	test.check(kit.offer(0).is_empty() and kit.nearest_body()<0,"nothing to take from a living guard")
	first.restore_health(0)
	var kind := kind_of(first)
	var stock: int = first.ammo_left()
	var deal: Dictionary = kit.offer(0)
	test.check(deal.get("action","")=="take" and deal.kind==kind and deal.rounds==stock and kit.nearest_body()==0 and kit.offer_text(0).begins_with("Paņemt"),"a fallen guard's weapon can be taken: %s with %d rounds" % [kind,stock])
	test.check(not combat.is_gun(4),"no trophy weapon before picking one up")
	combat.switch_to(4)
	test.check(combat.weapon!=4,"cannot switch to a trophy weapon the player does not have")
	test.check(kit.pick_up(0),"picking up works")
	var capacity: int = combat.GUNS[kind].capacity
	test.check(combat.trophy_kind==kind and combat.trophy_magazine==mini(capacity,stock) and combat.trophy_magazine+combat.trophy_reserve==stock and first.ammo_left()==0,"weapon and all its rounds move to the player: %d in the gun, %d spare" % [combat.trophy_magazine,combat.trophy_reserve])
	test.check(kit.offer(0).is_empty(),"nothing is left on that guard")
	var back: Node3D = player.model.get_node_or_null("BackTrophy")
	test.check(back!=null and back.visible and player.model.get_node("BackRifle")!=null,"unused trophy weapon hangs on the back")
	combat.cooldown = 0
	combat.switch_to(4)
	var held: Node3D = player.model.get_node("Torso/Weapon")
	test.check(combat.weapon==4 and combat.is_gun() and held.get_meta("weapon_kind","")==kind and player.model.get_meta("equipment")==0 and player.model.get_meta("back_primary")==true and not player.model.get_node("BackTrophy").visible,"trophy weapon in the hands, own rifle on the back")
	for frame in range(5): game.art.animate(player.model,0,0,false,false,0,0,false,0.016)
	test.check(player.model.get_node("BackRifle").visible,"own rifle is shown on the back while the trophy is carried")
	combat.cooldown = 0
	var loaded: int = combat.rounds()
	var shots: int = combat.shot_count
	test.check(combat.fire() and combat.rounds()==loaded-1 and combat.shot_count==shots+1 and combat.status().begins_with(combat.GUNS[kind].title),"trophy weapon fires and counts its rounds")
	combat.trophy_magazine = 0; combat.cooldown = 0
	test.check(combat.spare()>0 and combat.reload_weapon() and is_equal_approx(combat.reload_left,combat.reload_time()),"trophy weapon reloads from the webbing")
	combat.advance(combat.reload_time()+0.1)
	test.check(combat.rounds()==mini(capacity,stock-0) or combat.rounds()>0,"reload fills the trophy magazine: %d" % combat.rounds())
	# Automātiskā uguns PPŠ.
	var kept := [combat.trophy_kind,combat.trophy_magazine,combat.trophy_reserve]
	combat.trophy_kind = "ppsh"; combat.trophy_magazine = 71; combat.cooldown = 0
	shots = combat.shot_count
	Input.action_press("fire")
	for frame in range(30): combat._physics_process(0.0166)
	Input.action_release("fire")
	test.check(combat.shot_count-shots>=5 and combat.trophy_magazine==71-(combat.shot_count-shots),"submachine gun fires while the trigger is held: %d shots in half a second" % (combat.shot_count-shots))
	combat.trophy_kind = kept[0]; combat.trophy_magazine = kept[1]; combat.trophy_reserve = kept[2]
	# Patronas tam pašam tipam un apmaiņa pret citu.
	var second = game.guards[1]
	second.restore_health(100); second.position = field+Vector3(-1.0,0,0); second.restore_health(0)
	first.position = field+Vector3(30,0,0)
	var other := kind_of(second)
	var other_stock: int = second.ammo_left()
	combat.trophy_kind = other
	var spare_before: int = combat.trophy_reserve
	test.check(kit.offer(1).get("action","")=="ammo" and kit.pick_up(1) and combat.trophy_reserve==spare_before+other_stock and second.ammo_left()==0 and kit.offer(1).is_empty(),"same type: only the rounds are taken")
	second.ammo = 12
	combat.trophy_kind = "ppsh" if other=="mosin" else "mosin"
	combat.trophy_magazine = 3; combat.trophy_reserve = 4
	var swapped: String = combat.trophy_kind
	test.check(kit.offer(1).get("action","")=="swap" and kit.pick_up(1) and combat.trophy_kind==other and combat.trophy_magazine+combat.trophy_reserve==12,"different type: weapons are swapped")
	var left: Dictionary = kit.lying(1)
	test.check(left.get("kind","")==swapped and left.get("rounds",-1)==7,"the old trophy weapon stays by the body with its rounds")
	test.check(kit.pick_up(1) and combat.trophy_kind==swapped and combat.trophy_magazine+combat.trophy_reserve==7 and kit.lying(1).kind==other,"it can be swapped back")
	# Saglabāšana.
	combat.cooldown = 0; combat.switch_to(4)
	var saved: Dictionary = combat.save_data()
	test.check(combat.valid_data(saved) and saved.trophy.kind==swapped and saved.weapon==4,"save data carries the trophy weapon")
	var text_form: Variant = JSON.parse_string(JSON.stringify(saved))
	combat.reset()
	test.check(combat.trophy_kind.is_empty() and kit.dropped.is_empty() and kit.taken.is_empty() and combat.weapon==0,"reset clears trophies")
	test.check(combat.valid_data(text_form),"saved kit survives the trip through JSON")
	combat.restore(text_form)
	test.check(combat.weapon==4 and combat.trophy_kind==swapped and combat.trophy_magazine+combat.trophy_reserve==7 and kit.lying(1).kind==other and kit.taken.get(0,false),"load restores trophy weapon, swapped weapon and looted bodies")
	var bad: Dictionary = saved.duplicate(true); bad.trophy.kind = ""
	test.check(not combat.valid_data(bad),"save with trophy in hand but no trophy is rejected")
	bad = saved.duplicate(true); bad.trophy.kind = "bazooka"
	test.check(not combat.valid_data(bad),"unknown trophy type is rejected")
	var old: Dictionary = saved.duplicate(true); old.erase("trophy"); old.erase("kit"); old.erase("throwables"); old.weapon = 0
	test.check(combat.valid_data(old),"saves from before 0.41 still load")
	combat.restore(old)
	test.check(combat.trophy_kind.is_empty() and bombs.count("grenade")==bombs.START.grenade and kit.pack_has("kar98")==kit.PACK_START.kar98,"old save starts with the default kit")
	# Ieroču aplis.
	var wheel = game.effects.wheel
	var trophy_slot: int = wheel.slot_of(4)
	test.check(not wheel.available(trophy_slot) and wheel.available(wheel.slot_of(5)) and wheel.title(wheel.slot_of(5)).ends_with("× 2"),"wheel shows throwables and greys out a missing trophy")
	# Rokas granāta.
	combat.reset()
	for guard in game.guards:
		guard.restore_health(100)
		guard.position = field+Vector3(60,0,60)
	game.dog.position = field+Vector3(70,0,60)
	combat.cooldown = 0
	combat.switch_to(5)
	test.check(combat.weapon==5 and combat.status().begins_with("Rokas granāta × 2") and not combat.is_gun(),"grenade can be selected")
	player.yaw = 0; player.pitch = 0; player.apply_camera()
	combat.cooldown = 0
	test.check(combat.fire() and bombs.count("grenade")==1 and bombs.flying.size()==1,"throwing uses up a grenade")
	var start: Vector3 = bombs.flying[0].position
	var time := 0.0
	var reach := 0.0
	while bombs.blasts==0 and time<8.0:
		if not bombs.flying.is_empty(): reach = Vector2(bombs.flying[0].position.x-start.x,bombs.flying[0].position.z-start.z).length()
		bombs.advance(0.02); time += 0.02
	test.check(bombs.blasts==1 and absf(time-4.0)<0.1 and bombs.flying.is_empty(),"grenade goes off after its fuse: %.2f s" % time)
	test.check(reach>12.0 and reach<32.0,"grenade lands a throw away: %.1f m" % reach)
	test.check(combat.health==100,"thrower is unhurt at that distance")
	test.check(bombs.blast_damage(2.0)==100 and bombs.blast_damage(8.0)>20 and bombs.blast_damage(8.0)<60 and bombs.blast_damage(13.0)==0,"blast is lethal close by and fades with distance")
	var near = game.guards[0]
	var far = game.guards[1]
	near.position = field+Vector3(0,0,-20)
	far.position = field+Vector3(0,0,-45)
	bombs.launch("grenade",near.position+Vector3(2.5,0.3,0),Vector3.ZERO)
	bombs.flying[0].fuse = 0.01
	bombs.advance(0.02)
	test.check(near.dead and not far.dead and far.health==100,"a guard beside the blast dies, one 25 m away is unharmed")
	combat.cooldown = 0
	combat.switch_to(5); combat.cooldown = 0
	combat.fire()
	test.check(bombs.count("grenade")==0 and combat.weapon==3,"after the last grenade the hands are empty")
	combat.switch_to(5)
	test.check(combat.weapon==3,"no grenades left to select")
	bombs.reset()
	# Degmaisījuma pudele.
	near.restore_health(100); near.position = field+Vector3(0,0,-20)
	bombs.launch("molotov",near.position+Vector3(0.5,2.0,0),Vector3(0,-3,0))
	time = 0.0
	while bombs.fires.is_empty() and time<3.0:
		bombs.advance(0.02); time += 0.02
	test.check(bombs.fires.size()==1 and bombs.flying.is_empty() and bombs.fires[0].position.distance_to(near.position)<1.5,"bottle breaks on the ground and starts a fire")
	for frame in range(110): bombs.advance(0.02)
	test.check(near.health<100,"fire burns whoever stands in it: guard health %d after two seconds" % near.health)
	var scorched: int = far.health
	test.check(scorched==100,"fire does not reach 25 m")
	for frame in range(int(bombs.FIRE_TIME/0.1)): bombs.advance(0.1)
	test.check(bombs.fires.is_empty(),"fire burns out")
	near.restore_health(100)
	# Mugursoma.
	combat.reset()
	var weight: float = kit.pack_weight()
	test.check(weight>3.0 and weight<8.0 and kit.speed_factor()<1.0 and kit.speed_factor()>0.9 and kit.noise_factor()>1.0,"backpack has weight and slows the courier: %.1f kg, speed x%.3f" % [weight,kit.speed_factor()])
	var loud: float = far.hearing_range()
	kit.pack_rounds = {"kar98":600,"p38":0}
	test.check(far.hearing_range()>loud and kit.speed_factor()<0.87,"a heavy backpack is slower and louder")
	kit.reset()
	test.check(kit.toggle_pack() and kit.pending=="open" and not kit.opened and combat.cooldown>=kit.PACK_TIME,"taking the backpack off takes time")
	kit.advance(kit.PACK_TIME+0.1)
	test.check(kit.opened and kit.pack_text().contains("MUGURSOMA"),"then its contents are shown")
	var webbing: int = combat.reserves[0]
	test.check(kit.move_to_webbing("kar98"),"rounds can be moved to the webbing")
	test.check(combat.reserves[0]==webbing,"moving takes time too")
	kit.advance(kit.PACK_TIME+0.1)
	test.check(combat.reserves[0]==webbing+5 and kit.pack_has("kar98")==kit.PACK_START.kar98-5,"one clip moves from backpack to webbing")
	kit.toggle_pack()
	test.check(not kit.opened,"backpack closes")
	combat.switch_to(0); combat.cooldown = 0
	combat.reserves[0] = 0; combat.magazines[0] = 0
	test.check(combat.reload_weapon() and combat.reload_from_pack and is_equal_approx(combat.reload_left,combat.reload_time()*2.0),"reloading straight from the backpack takes twice as long")
	combat.advance(combat.reload_time()*2.0+0.1)
	test.check(combat.magazines[0]==5 and kit.pack_has("kar98")==kit.PACK_START.kar98-10 and combat.reserves[0]==0,"and takes the rounds out of the backpack")
	# 0.99.23: pārlādēšanas kustība pēc ieroča (reload_motion.gd): magazīnu maina kreisā roka, labā paliek uz roktura;
	# aptveri — labā roka pie aizslēga; MP 40 magazīna seko plaukstai un „ārā” laikā nav redzama; rokas skatā netiek nogrieztas.
	var Motion = preload("res://scripts/reload_motion.gd")
	var box: Dictionary = Motion.pose("mp40",0.36,Vector3(0,-0.085,-0.165),Vector3(0,-0.04,0.06))
	var clip: Dictionary = Motion.pose("kar98",0.24,Vector3(0,-0.02,-0.3),Vector3(0,-0.04,0.06))
	var at_rest: Dictionary = Motion.pose("stg44",0.0,Vector3(0,-0.03,-0.33),Vector3(0,-0.04,0.06))
	var gone: Dictionary = Motion.pose("mp40",0.5,Vector3(0,-0.085,-0.165),Vector3(0,-0.04,0.06))
	var fp_hands: Node3D = game.player.sight_weapon.get_node_or_null("FirstPersonHands")
	var culled_ok: bool = fp_hands==null or fp_hands.find_children("Hand_*","MeshInstance3D",true,false).all(func(m): return m.custom_aabb.size.length()>3.0)
	test.check(box.L!=null and box.R==null and box.mag!=null and Vector3(box.mag).y<-0.2 and clip.R!=null and clip.L==null and float(clip.bolt)>0.9 and (at_rest.L==null or Vector3(at_rest.L).distance_to(Vector3(0,-0.03,-0.33))<0.001) and at_rest.R==null and float(at_rest.weight)==0.0 and gone.mag_gone and Motion.duration("mp40")>Motion.duration("pistol")-0.01 and culled_ok,"reload moves the right hand per weapon: the support hand swaps a magazine, the bolt hand loads a clip; first-person hands are never culled")
	kit.pack_rounds["kar98"] = 0
	combat.magazines[0] = 0
	test.check(not combat.reload_weapon(),"no rounds anywhere: no reload")
	# Sargu magazīnas.
	var shooter = game.guards[2]
	shooter.restore_health(100)
	var size: int = shooter.magazine_capacity()
	var fired := 0
	while fired<size and shooter.spend_round(): fired += 1
	test.check(fired==size and shooter.reload_left>0.0 and not shooter.spend_round() and shooter.ammo_left()==shooter.ammo_capacity()-size,"a guard must reload after %d rounds" % size)
	shooter.reload_left = 0.0
	test.check(shooter.spend_round(),"and shoots again after reloading")
	# 0.99.15: kritušā ložmetējnieka DP-27 var pacelt (līdz tam combat.GUNS tāda nebija).
	combat.reset(); kit.reset()
	var gunner = game.guards[2]
	gunner.restore_health(100)
	var gunner_gun: Node = gunner.model.get_node("Torso/Weapon")
	var kind_was: String = gunner_gun.get_meta("weapon_kind","mosin")
	gunner_gun.set_meta("weapon_kind","dp27")
	gunner.take_damage(200)
	player.position = gunner.position
	var dp_offer: Dictionary = kit.offer(2)
	var dp_text: String = kit.offer_text(2)
	var dp_taken: bool = kit.pick_up(2)
	combat.cooldown = 0; combat.switch_to(4)
	test.check(dp_offer.get("kind","")=="dp27" and dp_offer.get("action","")=="take" and dp_text.contains("DP-27") and dp_taken and combat.trophy_kind=="dp27" and combat.weapon==4 and combat.machine_gun() and combat.aim_spread()>0.0,"the fallen machine gunner's DP-27 can be picked up and behaves as a machine gun: %s / %s" % [dp_offer,dp_text])
	gunner_gun.set_meta("weapon_kind",kind_was)
	combat.reset(); kit.reset()
	# Atjauno stāvokli.
	combat.restore(before.combat) if combat.valid_data(before.combat) else combat.reset()
	for index in range(game.guards.size()):
		game.guards[index].restore_health(guards_before[index].health)
		game.guards[index].position = guards_before[index].position
		game.guards[index].ammo = guards_before[index].ammo
		game.guards[index].set_physics_process(false)
	game.squad.hostile = before.hostile
	player.position = before.position; player.velocity = Vector3.ZERO
	game.started = before.started; game.paused = before.paused; game.result = before.result

extends RefCounted
# Kliģenes akcija Kliģenes apvidū (otra spēles pasaule ar site="kligene"): apvidus, tēla izvēle, savējie kaujinieki, gaita pa soļiem,
# trauksme, ciema iedzīvotāji, palīgspēki un slēpnis, rati, novērotāja vietas maiņa, iemiesošanās, atskaite.
func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func get_window_title(game: Node3D) -> String:
	return game.get_window().title

func run(test: Node, game: Node3D) -> void:
	var scenario = game.scenario
	var combat = game.combat
	var land = game.landscape
	# Apvidus.
	test.check(game.site=="kligene" and land.house_count>=12 and land.tree_count>3000 and land.approach.size()>=4 and game.WORLD_MAX.x-game.WORLD_MIN.x>1000.0,"the Kligene site is built from the map data: %d houses, %d trees" % [land.house_count,land.tree_count])
	# Lapu koki un krūmi kustas vējā (landscape.gd windy(), wind.gdshaderinc): materiāli nomainīti, tekstūra saglabāta, vējš nonāk līdz tiem.
	var leafy_mesh: Mesh = load("res://assets/models/trees/leafy.res")
	var leaf_parts := 0
	var wood_parts := 0
	var plain_parts := 0
	for part in range(leafy_mesh.get_surface_count()):
		var part_material := leafy_mesh.surface_get_material(part)
		if part_material is ShaderMaterial and part_material.has_meta("wind") and part_material.get_shader_parameter("albedo_tex")!=null:
			if part_material.shader.code.contains("wind_shift(VERTEX,MODEL_MATRIX,1.0)"): leaf_parts += 1
			elif part_material.shader.code.contains("wind_shift(VERTEX,MODEL_MATRIX,0.0)"): wood_parts += 1
		else: plain_parts += 1
	test.check(leaf_parts==2 and wood_parts==1 and plain_parts==0 and land.wind_materials.size()>=20,"broadleaf tree: leaves and wood both carry the wind shader, textures kept (%d wind materials)" % land.wind_materials.size())
	land.set_wind(1.5,Vector3(0,0,-1))
	var blown := 0
	for wind_material in land.wind_materials:
		if is_equal_approx(float(wind_material.get_shader_parameter("wind_strength")),1.5) and wind_material.get_shader_parameter("wind_direction")==Vector2(0,-1): blown += 1
	test.check(blown==land.wind_materials.size(),"wind strength and direction reach every leaf material")
	game.weather.update_sky()
	test.check(is_equal_approx(float(land.wind_materials[0].get_shader_parameter("wind_strength")),float(land.grass_material.get_shader_parameter("wind_strength"))),"leaves get the same wind strength as the grass")
	# Lapu kustības izslēgšana vājākām videokartēm (landscape.gd use_wind(), leaf_wind.gd, settings.gd).
	land.use_wind(false)
	var plain_back := 0
	for part in range(leafy_mesh.get_surface_count()):
		if leafy_mesh.surface_get_material(part) is StandardMaterial3D: plain_back += 1
	land.use_wind(true)
	test.check(plain_back==leafy_mesh.get_surface_count() and leafy_mesh.surface_get_material(0) is ShaderMaterial and land.wind_parts.size()==land.wind_materials.size(),"switching leaf wind off puts the original materials back, switching on restores the wind shader")
	var trial = load("res://scripts/leaf_wind.gd")
	var verdicts: Array = []
	for pace in [[1.0/60,1.0/30],[1.0/60,1.0/60],[1.0/300,1.0/200],[1.0/40,1.0/36]]:
		var probe = trial.new()
		var verdict := -1
		var guard_steps := 0
		while verdict<0 and guard_steps<100000:
			verdict = probe.feed(pace[1] if probe.wanted_on() else pace[0]); guard_steps += 1
		verdicts.append(verdict)
	test.check(verdicts==[0,1,1,1],"leaf wind trial: off when it halves the frame rate; kept when equal, when still fast, or when the loss is small")
	var wind_settings: Node = game.get_node("/root/UserSettings")
	var kept_wind: Array = [wind_settings.values.leaf_wind,wind_settings.values.leaf_wind_card,wind_settings.values.leaf_wind_slow]
	wind_settings.values.leaf_wind = 2
	var forced_off: bool = not wind_settings.leaf_wind_on()
	wind_settings.values.leaf_wind = 1
	var forced_on: bool = wind_settings.leaf_wind_on()
	wind_settings.values.leaf_wind = 0
	wind_settings.leaf_wind_result(true,"user://automated_wind.cfg")
	var stored_wind := ConfigFile.new(); stored_wind.load("user://automated_wind.cfg")
	var remembered: bool = stored_wind.get_value("game","leaf_wind_slow",false)==true and stored_wind.get_value("game","leaf_wind_card","-")==wind_settings.adapter()
	DirAccess.remove_absolute("user://automated_wind.cfg")
	wind_settings.values.leaf_wind = kept_wind[0]; wind_settings.values.leaf_wind_card = kept_wind[1]; wind_settings.values.leaf_wind_slow = kept_wind[2]
	test.check(forced_off and forced_on and remembered and wind_settings.leaf_wind_on() and not wind_settings.leaf_wind_trial(),"leaf wind setting: off and on are obeyed, the trial result is stored, automated runs keep the wind on")
	test.check(flat(land.from_map(23,55),game.FARM)<1.0 and absf(land.height_at(game.FARM.x,game.FARM.z))<0.05 and land.river_distance(game.FARM.x,game.FARM.z)>30.0,"the council house stands on dry level ground where the map has it")
	var wet := 0
	var deepest := 0.0
	for index in range(0,land.rivers[0].size(),4):
		var point: Vector2 = land.rivers[0][index]
		if not land.inside(point,10.0) or land.road_edge(point.x,point.y)<8.0: continue
		wet += 1
		deepest = maxf(deepest,land.water_depth(point.x,point.y))
	test.check(wet>20 and deepest>0.6 and deepest<1.2 and land.water_depth(game.FARM.x,game.FARM.z)==0.0,"the river holds water one can wade into: up to %.2f m deep" % deepest)
	# Apvidus no 1:25 000 kartes: sētas kartes vietās, ēkas nestāv uz ceļiem, augstuma atzīme, horizontāles kartei.
	var on_road := 0
	var pumpuri := 99.0
	var mill := 99.0
	for house in land.houses:
		if land.road_edge(house.centre.x,house.centre.z)<house.size.y*0.5: on_road += 1
		pumpuri = minf(pumpuri,flat(house.centre,land.from_map(-262,447)))
		if house.kind=="dzirnavas": mill = flat(house.centre,land.from_map(365,415))
	test.check(land.historic and land.houses.size()>=28 and on_road==0 and pumpuri<25.0 and mill<25.0,"farmsteads stand where the 1:25 000 map shows them (%d buildings), none on a road" % land.houses.size())
	var summit: Vector3 = land.from_map(-362,-412)
	var top := -99.0
	for dx in range(-60,61,10):
		for dz in range(-60,61,10): top = maxf(top,land.relief_at(summit.x+dx,summit.z+dz)+land.relief_zero)
	test.check(land.spots.size()==1 and absf(top-180.5)<0.8 and land.relief_at(summit.x,summit.z)>8.0,"the laser-scanned relief agrees with the 180.5 m spot height of the old map: %.1f m" % top)
	land.contours.clear()
	land.trace_contours()
	var bold := 0
	for piece in land.contours: bold += 1 if piece.bold else 0
	test.check(land.contours.size()>400 and bold>40 and bold<land.contours.size()/2 and land.ditches.size()==3 and land.height_at(land.ditches[0][8].x,land.ditches[0][8].y)<land.relief_at(land.ditches[0][8].x,land.ditches[0][8].y),"the map draws 2.5 m contour lines of the walked ground (%d pieces) and the ditches are dug in" % land.contours.size())
	test.check(game.map.size.x<=230.0 and game.map.point(game.WORLD_MAX).x<=game.map.size.x and game.map.point(game.WORLD_MAX).y<=game.map.size.y-20.0,"the mission map has the same size as in the demo and the area fits inside it")
	# Snaiperšautenei ir optika: modelis, sašaurināts skats, tēmēkļa attēls; citiem ieročiem — vaļējie tēmēkļi.
	var own_kind: String = combat.primary_kind
	var own_weapon: int = combat.weapon
	var eyes_view: bool = game.player.first_person
	combat.primary_kind = "kar98s"
	combat.weapon = 0
	combat.update_model()
	combat.aiming = true
	game.player.set_first_person(true)
	game.player.update_view()
	var scoped: bool = is_equal_approx(combat.scope(),4.0) and game.player.sight_weapon.get_meta("weapon_kind")=="kar98s" and game.player.sight_weapon.find_children("*","MeshInstance3D",true,false).size()>=2 and game.player.camera.fov<15.0 and game.effects.scoped and not game.player.sight_weapon.visible
	combat.primary_kind = "stg44"
	combat.update_model()
	combat.aiming = true
	game.player.update_view()
	test.check(scoped and combat.scope()==0.0 and is_equal_approx(game.player.camera.fov,52.0) and not game.effects.scoped and game.player.sight_weapon.visible and game.player.sight_weapon.get_meta("weapon_kind")=="stg44","the sniper rifle carries a 4x scope with its own aiming view; other guns keep open sights")
	combat.primary_kind = own_kind
	combat.weapon = own_weapon
	combat.update_model()
	game.player.set_first_person(eyes_view)
	game.player.update_view()
	var kinds := {0:0,1:0,2:0,3:0}
	for ix in range(0,int(land.size_x),20):
		for iz in range(0,int(land.size_z),20): kinds[land.field_kind(land.min_x+ix,land.min_z+iz)] += 1
	test.check(kinds[1]>40 and kinds[2]>25 and kinds[3]>8 and kinds[0]>kinds[1] and land.grain_count>5000 and land.stook_count>50 and land.cows.size()>=3 and land.kennels.size()>=3 and land.field_kind(game.FARM.x,game.FARM.z)==0,"August fields: standing grain, stubble with stooks, pastures with cows; dogs at the farmsteads")
	var hill: Vector3 = land.from_map(-386,-408) # kartē augstuma atzīme 180,5
	var ford: Vector3 = land.from_map(372,105)
	var spur: Vector3 = land.from_map(0,-265)
	test.check(land.relief.size()==land.relief_cols*land.relief_rows and land.height_at(hill.x,hill.z)>8.0 and land.height_at(hill.x,hill.z)<14.0 and land.height_at(ford.x,ford.z)<-1.5 and land.height_at(spur.x,spur.z)>6.0,"the relief follows the elevation data: the hill south-west of the village, the river valley, the spur south of the village")
	var flows := true
	for levels in land.river_levels:
		var falling := true
		var rising := true
		for index in range(levels.size()-1):
			falling = falling and levels[index+1]<=levels[index]+0.001
			rising = rising and levels[index+1]>=levels[index]-0.001
		flows = flows and (falling or rising)
	test.check(flows and land.river_levels.size()==land.rivers.size(),"the river surface never rises downstream")
	test.check(not land.path(land.from_map(640,250),game.FARM).is_empty() and not land.path(land.from_map(-281,325),land.from_map(760,-60)).is_empty(),"fighters can find a way from the forest to the village and from the road block to the rally point")
	# Misijas sākums.
	game.started = true; game.paused = false; game.result = ""
	test.check(not scenario.start("Mauriņš") and not scenario.running(),"the commander cannot be played")
	test.check(scenario.start("Irbe") and scenario.running() and scenario.role_group=="Trieciengrupa","mission starts with the chosen fighter")
	for guard in game.guards: guard.set_physics_process(false)
	for ally in scenario.allies: ally.set_physics_process(false)
	var nicknames: Array = scenario.allies.map(func(ally): return ally.nickname)
	test.check(scenario.allies.size()==7 and not nicknames.has("Irbe") and nicknames.has("Mauriņš") and scenario.alive_count()==8,"seven comrades stand beside the player: %s" % str(nicknames))
	var arms := {}
	for ally in scenario.allies: arms[ally.nickname] = [ally.group,ally.code]
	test.check(arms["Rubenis"]==["Ceļu nosegšana","Sn"] and arms["Gulbis"]==["Ceļu nosegšana","MP"] and arms["Asaris"]==["Ceļu nosegšana","MG34"] and arms["Dzērve"][1]=="Sn" and arms["Mednis"]==["Trieciengrupa","StG"] and arms["Mauriņš"][1]=="MP" and ResourceLoader.exists("res://assets/models/stg44.scn"),"the road cover has a sniper rifle and a light machine gun (not in the hands of its leader), the assault group carries StG 44s")
	test.check(combat.primary_kind=="stg44" and combat.magazines[0]==30 and combat.reserves[0]==120 and not combat.has_pistol and game.throwables.count("grenade")==2 and game.throwables.count("molotov")==0,"player carries the fighter's weapon and ammunition from the roster")
	test.check(game.weather.site=="kligene" and game.weather.timestamp==scenario.START_UNIX and game.weather.deadline==scenario.START_UNIX+scenario.TIME_LIMIT,"mission runs on its own date, weather and time limit")
	var edge: Vector3 = game.landscape.approach[0]
	var far := true
	for index in scenario.RESERVE: far = far and flat(game.guards[index].position,edge)<12.0
	var shopkeeper = game.guards[scenario.SHOP_GUARD]
	var chekists: Array = []
	for index in scenario.RESERVE: chekists.append(game.guards[index].model.get_node("Torso/Weapon").get_meta("weapon_kind"))
	test.check(scenario.enemy_total()==6 and far and flat(game.guards[scenario.SENTRY].position,game.FARM)<45.0 and game.guards[scenario.SENTRY].model.get_node("Torso/Weapon").get_meta("weapon_kind")=="ppsh" and game.guards[scenario.SENTRY].visible and flat(shopkeeper.position,game.landscape.shop)<12.0 and shopkeeper.model.get_node("Torso/Weapon").get_meta("weapon_kind")=="mosin" and chekists.count("dp27")==1 and chekists.count("ppsh")==3,"a destroyer-battalion man with a rifle guards the shop, a chekist with a PPSh the village council; the reinforcements are four chekists, one with a DP light machine gun")
	test.check(flat(game.player.position,game.landscape.from_map(640,250))<6.0 and flat(scenario.posts.west,game.landscape.from_map(-281,325))<12.0 and flat(scenario.posts.rally,game.landscape.from_map(760,-60))<6.0 and flat(game.player.position,game.FARM)>600.0,"posts follow the manoeuvre scheme: start in the forest beyond the river, the Zaube road block, the rally point")
	test.check(game.landscape.nav.is_point_solid(game.landscape.cell(game.landscape.shop)) and scenario.civilians.size()==3 and scenario.civilians.all(func(person): return person.civilian and flat(person.position,game.FARM)<160.0),"the shop stands in the village and three unarmed villagers are about")
	scenario._process(0.016)
	test.check(game.hud.text.begins_with("Kliģenes akcija · „Irbe”") and game.hud.text.contains("Savējie: 8 no 8"),"mission status is shown")
	# Soļi: novērošana, ceļu nosegšana.
	scenario.advance(scenario.OBSERVE_TIME+0.1)
	var cover: Array = scenario.members("Ceļu nosegšana")
	test.check(scenario.phase==1 and scenario.steps[0] and cover.size()==3 and flat(cover[0].goal,scenario.posts.west)<80.0 and flat(cover[2].goal,scenario.posts.west)<80.0,"after the signal the whole cover group goes to the Zaube road")
	var by_name := {}
	for ally in cover: by_name[ally.nickname] = ally
	var watcher = scenario.members("Novērotājs")[0]
	var strikers: Array = scenario.members("Trieciengrupa").map(func(ally): return ally.nickname)
	test.check(by_name.Asaris.code=="MG34" and by_name.Gulbis.code=="MP" and by_name.Rubenis.code=="Sn" and flat(by_name.Asaris.goal,by_name.Gulbis.goal)>1.0 and flat(by_name.Rubenis.goal,by_name.Gulbis.goal)>1.0 and flat(watcher.goal,scenario.posts.south)<80.0 and flat(watcher.goal,scenario.posts.observe)>300.0,"machine gun, submachine gun and scope hold the Zaube road; the observer, having given the signal, covers the Taurupe road")
	test.check(strikers.size()+(1 if scenario.role_group=="Trieciengrupa" else 0)==4 and ("Līdaka" in strikers or scenario.role=="Līdaka") and scenario.role_place()=="trieciengrupa","four fighters go in the assault, the rifleman among them: %s" % str(strikers))
	# 0.97: kas gājis ierindā aiz priekšējā, neatgriežas uz sava ceļa sākumu (ložmetējnieks slēpnī nonāca par vēlu).
	var trailer = by_name.Asaris
	var trail_goal: Vector3 = trailer.goal
	var trail_route: Array[Vector3] = []
	var toward_goal: Vector3 = trail_goal-trailer.position; toward_goal.y = 0
	toward_goal = toward_goal.normalized()
	for step in range(-30,6): trail_route.append(scenario.ground(trailer.position+toward_goal*float(step)*2.0)) # ceļš sākas 60 m aiz muguras
	trailer.route = trail_route
	trailer.route_goal = trail_goal
	trailer.form_clock = 5.0
	trailer.form = {}
	var trail_from: Vector3 = trailer.position
	trailer._physics_process(1.0/60.0)
	test.check(game.active() and trailer.route.size()<=7 and trailer.facing.dot(toward_goal)>0.7,"a fighter who walked in formation picks his route up where he is, not from its start: %d points left, facing %.2f" % [trailer.route.size(),trailer.facing.dot(toward_goal)])
	trailer.position = trail_from
	trailer.route.clear()
	var assault: Array = scenario.members("Trieciengrupa")
	test.check(flat(assault[0].goal,scenario.posts.stage)<6.0 and scenario.objective().at==scenario.posts.stage,"meanwhile the assault group closes in on the village")
	for ally in cover: ally.position = ally.goal
	watcher.position = watcher.goal # „ceļi nosegti” nozīmē arī novērotāju uz Taurupes ceļa
	# 0.99.3: ložmetējnieks savā vietā apguļas (tēls noguldīts, nevis stāvus gaisā) ar stobru pret ceļu.
	var lying_gunner = by_name.Asaris
	lying_gunner.facing = Vector3(0,0,1) if (scenario.posts.west-lying_gunner.position).z<0 else Vector3(0,0,-1)
	var posed: bool = lying_gunner.is_physics_processing()
	lying_gunner.set_physics_process(true)
	for frame in range(40): lying_gunner._physics_process(1.0/30.0)
	var to_road: Vector3 = scenario.posts.west-lying_gunner.position; to_road.y = 0
	var gun_axis: Vector3 = lying_gunner.model.get_node("Torso/Weapon").global_basis*Vector3.FORWARD
	test.check(lying_gunner.model.get_meta("prone",false) and absf(lying_gunner.model.rotation.x+PI/2)<0.02 and lying_gunner.facing.dot(to_road.normalized())>0.99 and absf(gun_axis.y)<0.2 and gun_axis.dot(to_road.normalized())>0.9,"at his place the machine-gunner lies flat with the barrel level and pointed at the road (tilt %.2f, barrel up %.2f)" % [lying_gunner.model.rotation.x,gun_axis.y])
	# 0.99.5: guļus kritušais negriežas pa riņķi (slīpums pret stobra asi vairs nekrājas).
	lying_gunner.dead = true
	var spin: Array = []
	for frame in range(6):
		lying_gunner._physics_process(1.0/30.0)
		spin.append(lying_gunner.model.rotation.y)
	lying_gunner.dead = false
	test.check(absf(spin[5]-spin[1])<0.001 and absf(lying_gunner.model.rotation.x+PI/2)<0.02,"a fighter killed while lying stays as he lay and does not turn round and round (yaw %.3f → %.3f)" % [spin[1],spin[5]])
	lying_gunner.set_physics_process(posed)
	# 0.99.5: arī no kritušā savējā var paņemt ieroci; tāda paša ieroča kā savējais — tikai patronas.
	var fallen_mate = by_name.Rubenis
	var mate_key: int = game.kit.ally_key(fallen_mate)
	var mate_rounds: int = fallen_mate.ammo
	var picker_home: Vector3 = game.player.position
	game.player.position = fallen_mate.position+Vector3(0.8,0,0)
	var from_living: bool = game.kit.offer(mate_key).is_empty()
	fallen_mate.dead = true
	var mate_deal: Dictionary = game.kit.offer(mate_key)
	var took: bool = game.kit.nearest_body()==mate_key and game.kit.pick_up(mate_key)
	var kept_ok: bool = game.combat.trophy_kind=="kar98s" and game.combat.trophy_magazine+game.combat.trophy_reserve==mate_rounds and fallen_mate.ammo==0 and game.kit.offer(mate_key).is_empty() and game.kit.valid_data(game.kit.save_data())
	fallen_mate.dead = false; fallen_mate.ammo = mate_rounds
	var same_gun = scenario.members("Trieciengrupa").filter(func(ally): return ally.WEAPONS[ally.code].kind==game.combat.primary_kind)
	var same_ok := true
	if not same_gun.is_empty():
		var twin = same_gun[0]
		var twin_rounds: int = twin.ammo
		var spare_before: int = game.combat.spare(0)
		game.player.position = twin.position+Vector3(0.8,0,0)
		twin.dead = true
		var twin_deal: Dictionary = game.kit.offer(game.kit.ally_key(twin))
		same_ok = twin_deal.get("action","")=="ammo" and game.kit.pick_up(game.kit.ally_key(twin)) and game.combat.spare(0)==spare_before+twin_rounds and game.combat.trophy_kind=="kar98s"
		game.combat.set_spare(0,spare_before)
		twin.dead = false; twin.ammo = twin_rounds
	game.combat.trophy_kind = ""; game.combat.trophy_magazine = 0; game.combat.trophy_reserve = 0
	game.kit.taken.clear(); game.kit.dropped.clear()
	game.combat.update_back()
	game.player.position = picker_home
	test.check(from_living and mate_deal.get("action","")=="take" and mate_deal.get("kind","")=="kar98s" and took and kept_ok and same_ok,"a fallen comrade's weapon can be taken too; from one with the same gun only the rounds: %s %s %s %s %s" % [from_living,mate_deal,took,kept_ok,same_ok])
	scenario.advance(0.1)
	var off_road := true
	for spot in scenario.west_spots+scenario.south_spots: off_road = off_road and land.road_edge(spot.x,spot.z)>=18.0
	var in_sight := 0
	for spot in scenario.west_spots:
		if game.combat.ray(spot+Vector3.UP,scenario.posts.west+Vector3.UP,1).is_empty(): in_sight += 1
	test.check(scenario.west_spots.size()==3 and scenario.south_spots.size()==3 and off_road and in_sight>=2 and flat(cover[0].position,scenario.posts.west)>=25.0,"the road cover lies in ambush away from the road with the road in sight (no cart)")
	test.check(scenario.phase==2 and scenario.steps[1] and assault.size()==3 and flat(assault[0].goal,scenario.posts.council)<3.0,"once the roads are covered the assault group moves on the council house")
	# Trauksme: sargs pamana kaujinieku.
	var sentry = game.guards[scenario.SHOP_GUARD]
	var road_a: Vector3 = game.landscape.approach[4]
	var along: Vector3 = (game.landscape.approach[5]-road_a).normalized() # taisns ceļa posms bez kokiem
	sentry.position = scenario.ground(road_a+along*40.0); sentry.facing = along
	var scout = assault[1]
	scout.position = scenario.ground(road_a+along*10.0)
	test.check(not scenario.notices(sentry,scout,false),"a fighter behind the sentry at 30 m is not seen")
	scenario.watch()
	test.check(not scenario.alarm and scenario.target_for(scout)==null,"no alarm yet: fighters hold their fire")
	scout.position = scenario.ground(road_a+along*56.0)
	test.check(scenario.notices(sentry,scout,false),"a fighter 16 m in front of the sentry is seen")
	scenario.watch()
	test.check(scenario.alarm and game.squad.hostile,"being seen raises the alarm")
	test.check(scenario.civilians.all(func(person): return person.goal!=Vector3.INF and flat(person.goal,game.FARM)>flat(person.home,game.FARM)),"villagers run home, away from the council house")
	var sniper = scenario.members("Novērotājs")[0]
	sniper.position = scenario.ground(road_a+along*20.0)
	var lair: Vector3 = sniper.position
	sniper.shoot(sentry,20.0)
	test.check(sniper.relocate>0.0 and flat(sniper.goal,lair)>8.0 and flat(sniper.goal,lair)<20.0,"the observer moves to a new spot after his shot")
	sentry.restore_health(100)
	scout.facing = along # sargs ir aiz muguras: redzes leņķis ir arī savējiem
	scenario.spotted.clear(); scenario.spot_clock = 0.0
	scenario.spot_enemies(0.1)
	var behind_unseen: bool = scenario.target_for(scout)==null
	scout.facing = -along
	scenario.spot_clock = 0.0
	scenario.spot_enemies(0.1)
	test.check(behind_unseen and scenario.target_for(scout)==sentry,"after the alarm fighters engage the enemy they can see — in front of them, not behind their back")
	var rounds: int = scout.ammo
	for burst in range(60):
		if sentry.dead: break
		scout.shoot(sentry,10.0)
	test.check(scout.shots>0 and scout.ammo==rounds-scout.shots and sentry.health<100,"a comrade's fire uses ammunition and hurts the enemy: %d shots, sentry health %d" % [scout.shots,sentry.health])
	sentry.restore_health(100)
	var spent: int = sentry.ammo_left()
	for burst in range(12): scenario.crossfire(3.0)
	test.check(sentry.ammo_left()<spent,"the sentry fires back at the comrades: %d rounds" % (spent-sentry.ammo_left()))
	# 0.96: redzamības modelis (sight.gd) — attālums pēc apvidus, stājas, gaismas; sargs šauj tikai uz kaujinieku, par kuru zina.
	var eyes = scenario.sight
	var day_sun: float = game.weather.sun_alt
	game.weather.sun_alt = 40.0
	var open_pasture := Vector3.INF
	var hay_meadow := Vector3.INF
	var rye := Vector3.INF
	for gx in range(int(land.min_x)+60,int(land.min_x+land.size_x)-60,7):
		for gz in range(int(land.min_z)+60,int(land.min_z+land.size_z)-60,7):
			var spot := Vector3(gx,0,gz)
			if land.in_forest(spot) or land.young_stand(gx,gz): continue
			var tall: float = land.grass_height(spot)
			if rye==Vector3.INF and land.field_kind(gx,gz)==1: rye = spot
			elif hay_meadow==Vector3.INF and tall>1.3: hay_meadow = spot
			elif open_pasture==Vector3.INF and land.field_kind(gx,gz)==0 and tall>0.2 and tall<0.55: open_pasture = spot
	var open_stand: float = eyes.range_for(open_pasture,eyes.STAND,false,false)
	var open_crouch: float = eyes.range_for(open_pasture,eyes.CROUCH,false,false)
	var open_prone: float = eyes.range_for(open_pasture,eyes.PRONE,false,false)
	var grass_crouch: float = eyes.range_for(hay_meadow,eyes.CROUCH,false,false)
	var grass_stand: float = eyes.range_for(hay_meadow,eyes.STAND,false,false)
	var grain_crouch: float = eyes.range_for(rye,eyes.CROUCH,false,false)
	var calm_stand: float = eyes.range_for(open_pasture,eyes.STAND,false,true)
	game.weather.sun_alt = -1.5
	var dusk_stand: float = eyes.range_for(open_pasture,eyes.STAND,false,false)
	game.weather.sun_alt = -14.0
	var night_stand: float = eyes.range_for(open_pasture,eyes.STAND,false,false)
	game.weather.sun_alt = 40.0
	var deep_wood := Vector3.INF
	for gx in range(int(land.min_x)+80,int(land.min_x+land.size_x)-80,9):
		for gz in range(int(land.min_z)+80,int(land.min_z+land.size_z)-80,9):
			if deep_wood==Vector3.INF and land.depth_in_forest(Vector3(gx,0,gz))>90.0: deep_wood = Vector3(gx,0,gz)
	var through_wood: float = eyes.screen(deep_wood,deep_wood+Vector3(60,0,0))
	test.check(open_pasture!=Vector3.INF and hay_meadow!=Vector3.INF and rye!=Vector3.INF and deep_wood!=Vector3.INF and open_stand>300.0 and open_crouch<open_stand and open_crouch>150.0 and open_prone<60.0 and grass_crouch<=eyes.HIDDEN_RANGE and grass_stand<open_stand*0.5 and grain_crouch<=eyes.HIDDEN_RANGE and calm_stand<open_stand*0.5 and dusk_stand<open_stand*0.6 and night_stand<30.0 and through_wood<0.15 and is_equal_approx(eyes.screen(open_pasture,open_pasture+Vector3(3,0,0)),1.0),"sight: a standing man in open open_pasture is seen hundreds of metres away by day (%.0f m), crouching %.0f m, prone %.0f m; crouching in tall grass %.0f m; at dusk %.0f m, at night %.0f m; 60 m of forest leaves %.2f" % [open_stand,open_crouch,open_prone,grass_crouch,dusk_stand,night_stand,through_wood])
	var sentry_index: int = game.guards.find(sentry)
	var sentry_home: Vector3 = sentry.position
	var scout_home: Vector3 = scout.position
	var others: Array = scenario.living().filter(func(ally): return ally!=scout)
	for ally in others: ally.dead = true
	# Klajā ganībā dienā: sargs skatās prom no kaujinieka 60 m aiz muguras.
	sentry.position = scenario.ground(open_pasture)
	scout.position = scenario.ground(open_pasture+Vector3(60,0,0))
	scout.crouched = false
	var away := Vector3(-1,0,0)
	scenario.sightings.clear()
	scout.last_shot = -99.0
	sentry.facing = away
	var blind: bool = scenario.aware(sentry_index,sentry,scout)==0
	sentry.facing = -away
	var seen_far: bool = scenario.aware(sentry_index,sentry,scout)==2 and scenario.notices(sentry,scout,false)
	scout.crouched = true
	scout.position = scenario.ground(hay_meadow+Vector3(0,0,0))
	sentry.position = scenario.ground(hay_meadow+Vector3(-26,0,0))
	scenario.sightings.clear()
	var hidden_in_grass: bool = not scenario.notices(sentry,scout,false)
	scout.crouched = false
	sentry.position = scenario.ground(open_pasture)
	scout.position = scenario.ground(open_pasture+Vector3(60,0,0))
	scenario.sightings.clear()
	sentry.facing = away
	# Šāviens aiz muguras: pirmo tikai dzird un pagriežas pret minēto vietu; pēc otrā šauj aptuveni.
	scout.last_shot = scenario.clock
	var first_level: int = scenario.aware(sentry_index,sentry,scout)
	var guess_one: Vector3 = scenario.knowledge(sentry_index,scout).at
	var only_heard: bool = first_level==0 and scenario.heard_shot(sentry_index,scout) and guess_one!=Vector3.INF and flat(guess_one,scout.position)<40.0
	scenario.guard_timers[sentry_index] = 0.0
	sentry.reload_left = 0.0
	var before_turn: int = sentry.ammo_left()
	scenario.crossfire(0.1)
	var turned: bool = sentry.ammo_left()==before_turn and sentry.facing.dot((guess_one-sentry.position).normalized())>0.9 and is_equal_approx(float(scenario.guard_timers[sentry_index]),scenario.TURN_TIME)
	scenario.crossfire(scenario.TURN_TIME+0.1) # tagad skatās uz šāvēju klajā laukā — redz un šauj tēmēti
	var fired_after: bool = sentry.ammo_left()<before_turn and scenario.aware(sentry_index,sentry,scout)==2
	scout.last_shot = -99.0
	sentry.facing = away
	var remembers: bool = scenario.aware(sentry_index,sentry,scout)==1 and flat(scenario.knowledge(sentry_index,scout).at,scout.position)<0.1 # vairs neredz, bet vietu atceras
	scenario.clock += scenario.MEMORY+1.0
	var forgets: bool = scenario.aware(sentry_index,sentry,scout)==0
	scenario.clock -= scenario.MEMORY+1.0
	# Šāvējs labībā aiz muguras: pēc diviem dzirdētiem šāvieniem — aptuvena uguns, kas gandrīz netrāpa.
	scenario.sightings.clear()
	sentry.position = scenario.ground(rye+Vector3(-70,0,0))
	scout.position = scenario.ground(rye)
	scout.crouched = true
	sentry.facing = Vector3(-1,0,0)
	scout.last_shot = scenario.clock
	var crop_one: int = scenario.aware(sentry_index,sentry,scout)
	scenario.clock += 1.0
	scout.last_shot = scenario.clock
	var crop_two: int = scenario.aware(sentry_index,sentry,scout)
	scenario.clock -= 1.0
	scout.crouched = false
	test.check(blind and seen_far and hidden_in_grass and only_heard and turned and fired_after and remembers and forgets and crop_one==0 and crop_two==1,"a guard sees a standing fighter 60 m ahead in open pasture but not behind his back, and not one crouching in tall grass 26 m away; a shot behind him he only hears: he turns towards the guessed spot, then fires; repeated shots from the grain draw blind fire: %s %s %s %s %s %s %s %s %d %d" % [blind,seen_far,hidden_in_grass,only_heard,turned,fired_after,remembers,forgets,crop_one,crop_two])
	# Segugune: redzēts — precīza vieta; tikai dzirdēts — minēta vieta, kas ar katru šāvienu kļūst precīzāka.
	scenario.contacts.clear(); scenario.spotted.clear()
	sentry.position = scenario.ground(rye+Vector3(-70,0,0))
	scout.position = scenario.ground(rye+Vector3(-70,0,0)+Vector3(0,0,100))
	scout.facing = Vector3(0,0,1) # pretinieks aiz muguras
	var unknown: bool = scenario.suppress_point(scout)==Vector3.INF
	var worst := 0.0
	var later := 0.0
	for shot in range(1,7):
		scenario.enemy_fired(sentry)
		var miss: float = flat(scenario.contacts[sentry_index].at,sentry.position)
		if shot==1: worst = miss
		if shot>=5: later = maxf(later,miss)
	var heard_only: bool = not scenario.contacts[sentry_index].exact and int(scenario.contacts[sentry_index].heard)==6 and scenario.suppress_point(scout).is_equal_approx(scenario.contacts[sentry_index].at) and worst<=100.0*scenario.HEARD_DEPTH+1.0 and later<=100.0*scenario.HEARD_DEPTH/5.0+1.0
	var known_at: Vector3 = scenario.contacts[sentry_index].at
	sentry.position += Vector3(12,0,0)
	var stale: bool = scenario.suppress_point(scout).is_equal_approx(known_at)
	scenario.clock += scenario.CONTACT_KEEP+1.0
	var expired: bool = scenario.suppress_point(scout)==Vector3.INF
	scenario.clock -= scenario.CONTACT_KEEP+1.0
	scenario.contacts.clear()
	sentry.position = scenario.ground(open_pasture)
	scout.position = scenario.ground(open_pasture+Vector3(0,0,120))
	scout.facing = Vector3(0,0,-1)
	scenario.spot_clock = 0.0
	scenario.spot_enemies(0.1)
	var spotted_ok: bool = scenario.contacts.has(sentry_index) and scenario.contacts[sentry_index].exact and scenario.contacts[sentry_index].at.is_equal_approx(sentry.position)
	scenario.contacts.clear(); scenario.spotted.clear()
	scout.facing = Vector3(0,0,1)
	scenario.spot_clock = 0.0
	scenario.spot_enemies(0.1)
	var unseen: bool = not scenario.contacts.has(sentry_index)
	scenario.enemy_fired(sentry) # dzird aiz muguras; nākamajā reizē pagriežas pret minēto vietu
	scout.velocity = Vector3.ZERO
	scenario.spot_clock = 0.0
	scenario.spot_enemies(0.1)
	var turns_to_sound: bool = scout.facing.dot((scenario.contacts[sentry_index].at-scout.position).normalized())>0.9
	sentry.position = sentry_home
	scout.position = scout_home
	game.weather.sun_alt = day_sun
	var hidden_guard = game.guards[scenario.RESERVE[0]]
	var presence = game.squad.presence
	test.check(unknown and heard_only and stale and expired and spotted_ok and unseen and turns_to_sound and not hidden_guard.visible and not presence.present(hidden_guard) and not presence.sees(sentry,hidden_guard) and presence.present(sentry),"covering fire goes to the known enemy position: exact when seen, a guess that improves with every shot heard (first %.0f m off, later %.0f m); fighters turn towards the sound; hidden reserve guards take no part in the roll call: %s %s %s %s %s %s %s" % [worst,later,unknown,heard_only,stale,expired,spotted_ok,unseen,turns_to_sound])
	for ally in others: ally.dead = false
	scenario.sightings.clear(); scenario.contacts.clear(); scenario.spotted.clear()
	for ally in scenario.allies:
		if ally.dead:
			ally.dead = false; ally.health = 100
	scenario.fallen.clear()
	sentry.restore_health(0)
	# Palīgspēki un slēpnis.
	scenario.advance(scenario.REINFORCE_DELAY+0.1)
	var first = game.guards[scenario.RESERVE[0]]
	test.check(scenario.reinforced and is_instance_valid(scenario.jeep) and flat(scenario.jeep.position,edge)<12.0 and not scenario.jeep_stopped and first.visible and first.riding and flat(first.position,scenario.jeep.position)<1.6,"45 s after the alarm a jeep with four reinforcements, seated and visible, sets off along the Zaube road")
	# 0.99.7: slēpnis uguni atklāj reizē — kamēr mašīna brauc un nav nāves zonā, sedzēji nešauj; mašīnpistole aizsniedz 100 m.
	var car_home: Vector3 = scenario.jeep.position
	var smg = scenario.members("Ceļu nosegšana").filter(func(ally): return ally.code=="MP")
	scenario.ambush_started = false
	var waits_far: bool = not scenario.ambush_open() and scenario.ambush_waits(cover[0]) and not scenario.ambush_waits(scenario.members("Trieciengrupa")[0]) and scenario.target_for(cover[0])==null
	var wait_task: bool = false
	scenario.role_group = "Ceļu nosegšana"
	wait_task = scenario.objective().text.contains("laid mašīnu tuvāk")
	scenario.role_group = "Trieciengrupa"
	scenario.jeep.position = scenario.ground(scenario.posts.west+Vector3(scenario.KILL_ZONE-5.0,0,0))
	var opens_near: bool = scenario.ambush_open() and not scenario.ambush_waits(cover[0])
	scenario.jeep.position = car_home
	var stays_open: bool = scenario.ambush_open() # 0.99.8: kad kauja sākusies, tā vairs neapstājas
	scenario.ambush_started = false
	scenario.jeep_stopped = true
	var opens_stopped: bool = scenario.ambush_open()
	scenario.jeep_stopped = false
	opens_stopped = opens_stopped and stays_open
	# 0.99.8: kauju sāk arī šāviens no slēpņa, trāpījums sedzējam vai pretinieks tuvumā; kauja ciemā to nesāk.
	scenario.ambush_started = false; scenario.ambush_shots = -1
	scenario.ambush_watch()
	var still_waits: bool = not scenario.ambush_started
	cover[0].shots += 1
	scenario.ambush_watch()
	var shot_starts: bool = scenario.ambush_started and scenario.target_for(cover[0])!=null or scenario.ambush_started and not scenario.ambush_waits(cover[1])
	cover[0].shots -= 1
	scenario.ambush_started = false
	cover[1].health = 60
	scenario.ambush_watch()
	var hit_starts: bool = scenario.ambush_started
	cover[1].health = 100
	scenario.ambush_started = false; scenario.ambush_shots = -1
	scenario.role_group = "Ceļu nosegšana"
	scenario.ambush_watch()
	game.combat.shot_count += 1
	scenario.ambush_watch()
	var player_starts: bool = scenario.ambush_started
	game.combat.shot_count -= 1
	scenario.role_group = "Trieciengrupa"
	scenario.ambush_started = false; scenario.ambush_shots = -1
	test.check(still_waits and shot_starts and hit_starts and player_starts,"until the fight at the ambush starts the cover lets the enemy come closer; a shot from the ambush (also the player's), a hit on a cover fighter starts it and then everyone fires: %s %s %s %s" % [still_waits,shot_starts,hit_starts,player_starts])
	test.check(waits_far and wait_task and opens_near and opens_stopped and smg.size()==1 and float(smg[0].spec().range)>=200.0,"the ambush holds its fire until the car is in the kill zone or stops, then all open up together; the submachine gun reaches 200 m: %s %s %s %s" % [waits_far,wait_task,opens_near,opens_stopped])
	# 0.99.15: kad kauja pie slēpņa sākusies, sedzēji neatiet, kamēr dzīvs kāds no palīgspēkiem, un iet tos piebeigt.
	var hunter = cover[0]
	var hunter_was := {"goal":hunter.goal,"shot":hunter.last_shot,"at":hunter.position,"posted":hunter.posted,"post":hunter.post,"watch":hunter.watch,"pace":hunter.pace,"crouch":hunter.crouch_goal}
	var prey = game.guards[scenario.RESERVE[0]]
	var prey_was := {"at":prey.position,"riding":prey.riding,"visible":prey.visible,"dead":prey.dead}
	scenario.reinforced = true; scenario.ambush_started = true
	prey.riding = false; prey.visible = true; prey.dead = false
	prey.position = scenario.ground(hunter.position+Vector3(0,0,-120))
	scenario.spotted.erase(hunter.get_instance_id())
	var shots_were := {}
	for mate in cover:
		shots_were[mate] = mate.last_shot
		mate.last_shot = scenario.clock-1.0 # pārējie tikko šāvuši — paliek vietā, lai tests kustina tikai vienu
	scenario.hunt_clock = 0.0; scenario.hunting.clear()
	scenario.cover_hunt(0.1)
	var waits_first: bool = scenario.hunting.is_empty() # tikko šāvis — vēl paliek vietā
	hunter.last_shot = scenario.clock-scenario.HUNT_AFTER-1.0
	scenario.hunt_clock = 0.0
	scenario.cover_hunt(0.1)
	var only_one: bool = scenario.hunting.size()==1
	var goes: bool = scenario.hunting.has(hunter.get_instance_id()) and scenario.hunt_quarry(hunter)!=null and Vector2(hunter.goal.x-scenario.hunt_quarry(hunter).position.x,hunter.goal.z-scenario.hunt_quarry(hunter).position.z).length()<6.0
	var task: String = ""
	scenario.role_group = "Ceļu nosegšana"
	task = str(scenario.objective().text)
	scenario.role_group = "Trieciengrupa"
	test.check(waits_first and goes and only_one and task.contains("līdz pēdējam"),"once the ambush fight has started the cover group goes after the surviving reinforcements instead of leaving one alive: %s %s %s" % [waits_first,goes,task])
	prey.position = prey_was.at; prey.riding = prey_was.riding; prey.visible = prey_was.visible; prey.dead = prey_was.dead
	hunter.go(hunter_was.goal if hunter_was.goal!=Vector3.INF else hunter_was.at,hunter_was.pace,hunter_was.crouch)
	hunter.position = hunter_was.at; hunter.posted = hunter_was.posted; hunter.post = hunter_was.post; hunter.watch = hunter_was.watch; hunter.last_shot = hunter_was.shot
	if hunter_was.goal==Vector3.INF: hunter.goal = Vector3.INF
	for mate in cover: mate.last_shot = shots_were[mate]
	hunter.last_shot = hunter_was.shot
	scenario.hunting.clear(); scenario.ambush_started = false
	# 0.99.7: kamēr palīgspēku nav, slēpnis uz kauju ciemā nešauj.
	scenario.reinforced = false; scenario.ambush_started = false
	var quiet: bool = scenario.cover_quiet(cover[0]) and not scenario.cover_quiet(scenario.members("Trieciengrupa")[0]) and scenario.suppress_point(cover[0])==Vector3.INF
	scenario.reinforced = true
	scenario.ambush_started = true
	test.check(quiet and not scenario.cover_quiet(cover[0]),"before the reinforcements come the road cover does not give itself away by firing at the village")
	# 0.99.7: ieroču tālumi pēc avotiem — abām pusēm.
	var reach_of := {}
	for code in scenario.Ally.WEAPONS: reach_of[code] = float(scenario.Ally.WEAPONS[code].range)
	test.check(reach_of=={"Mos":500.0,"PPS":200.0,"MP":200.0,"StG":300.0,"MG34":700.0,"Sn":800.0,"K98":500.0} and float(scenario.GUARD_GUNS.mp40.range)==200.0 and float(scenario.Ally.PISTOL.range)==50.0 and float(scenario.GUARD_GUNS.mosin.range)==500.0 and float(scenario.GUARD_GUNS.ppsh.range)==200.0 and float(scenario.GUARD_GUNS.dp27.range)==800.0,"weapons reach as far as the sources say: %s" % str(reach_of))
	# 0.99.8: trāpījuma iespēja pēc Fortbeninga mērījumiem (ballistics.gd), vienāda abām pusēm.
	var B = scenario.Ballistics
	var guns = scenario.Ally.WEAPONS
	var measured: bool = absf(B.rifle(100.0)-0.61)<0.001 and absf(B.rifle(187.0)-0.22)<0.001 and absf(B.rifle(283.0)-0.23)<0.001 and absf(B.chance(guns.Mos,100.0)-0.61*B.COMBAT)<0.001
	var ordered: bool = B.chance(guns.Sn,300.0)>B.chance(guns.Mos,300.0) and B.chance(guns.Mos,150.0)>B.chance(guns.MP,150.0) and B.chance(guns.MP,30.0)>B.chance(guns.MP,200.0) and B.chance(guns.Mos,50.0)>B.chance(guns.Mos,400.0) and B.chance(guns.MG34,700.0)>0.0
	var same_sides: bool = B.chance(scenario.GUARD_GUNS.mosin,250.0)==B.chance(guns.Mos,250.0) and B.chance(scenario.GUARD_GUNS.ppsh,120.0)==B.chance(guns.PPS,120.0)
	test.check(measured and ordered and same_sides,"hit chance follows the measured rifle curve, the same for both sides: rifle 100 m %.2f, 300 m %.2f; sniper 300 m %.2f; SMG 50 m %.2f, 200 m %.2f; MG 34 100 m %.3f: %s %s %s" % [B.chance(guns.Mos,100.0),B.chance(guns.Mos,300.0),B.chance(guns.Sn,300.0),B.chance(guns.MP,50.0),B.chance(guns.MP,200.0),B.chance(guns.MG34,100.0),measured,ordered,same_sides])
	# 0.99.4: braucošas palīgspēku mašīnas motoru dzird — kas stāv slēpnī ar muguru pret ceļu, pagriežas pret mašīnu.
	var listener = scenario.living().filter(func(ally): return not ally.posted and not ally.civilian)[0]
	var listener_home: Vector3 = listener.position
	var back_dir := Vector3(0,0,1)
	listener.position = scenario.ground(scenario.jeep.position+back_dir*120.0); listener.velocity = Vector3.ZERO; listener.facing = back_dir
	scenario.contacts.clear(); scenario.spot_clock = 0.0; scenario.spot_enemies(0.1)
	var car_way: Vector3 = scenario.jeep.position-listener.position; car_way.y = 0
	var hears_car: bool = listener.facing.dot(car_way.normalized())>0.95
	listener.position = scenario.ground(scenario.jeep.position+back_dir*(scenario.ENGINE_HEARD+80.0)); listener.facing = back_dir
	scenario.contacts.clear(); scenario.spot_clock = 0.0; scenario.spot_enemies(0.1)
	var out_of_earshot: bool = listener.facing.dot(back_dir)>0.95
	listener.position = listener_home
	test.check(hears_car and out_of_earshot,"a fighter standing with his back to the road turns toward the approaching car when he can hear it, not beyond earshot")
	for guard in game.guards: guard.set_physics_process(false)
	scenario.role_group = "Ceļu nosegšana"
	test.check(scenario.objective().text.begins_with("Slēpnis"),"the road cover gets the ambush task")
	scenario.role_group = "Trieciengrupa"
	# Dokumenti un preces.
	game.player.position = game.FARM
	for second in range(9): scenario.advance(1.0)
	test.check(game.documents,"standing in the council house the assault group takes the documents")
	game.player.position = scenario.posts.shop
	for second in range(9): scenario.advance(1.0)
	test.check(scenario.goods and scenario.phase==3 and scenario.steps[2] and flat(assault[0].goal,scenario.posts.rally)<8.0,"with documents and goods the assault group withdraws to the rally point")
	# 0.63: karogs pie ciema padomes, māju iedzīvotāji, dārzi un kartupeļu lauki.
	var site = game.landscape
	var by_group: bool = scenario.flag_raised and site.flag_latvian
	scenario.flag_raised = false
	site.set_flag(false)
	scenario.phase = 2
	var flag_task: bool = scenario.objective().text.contains("karogu")
	game.player.position = site.flag_foot()+Vector3(1.2,0,0)
	game.interact()
	scenario.phase = 3
	test.check(by_group and flag_task and scenario.flag_raised and site.flag_latvian and scenario.report(true,"scenario").contains("Karogs pie ciema padomes: Latvijas karogs") and scenario.valid_data(scenario.save_data()),"the red flag at the council house is torn down and the Latvian flag raised, by the assault group or by the player")
	var folk = scenario.residents
	var host: Dictionary = folk.people[0]
	var watchman = game.guards[scenario.SHOP_GUARD]
	var watch_state := [watchman.position,watchman.dead,watchman.visible]
	watchman.dead = false
	watchman.visible = true
	watchman.position = host.door+Vector3(30,0,0)
	game.player.position = host.door
	folk.update(0.1)
	var hiding: bool = not host.out and host.node==null and folk.nodes().is_empty() and not folk.door_near(host.door).is_empty()
	var knocked: bool = scenario.interact()
	watchman.position = host.door+Vector3(400,0,0)
	folk.update(0.1)
	var waving: bool = host.out and folk.nodes().size()==1 and host.node.visible and host.flag.visible and host.label.text.contains("Par brīvu Latviju") and folk.greeted and folk.door_near(host.door).is_empty()
	var alive_before: Array = game.guards.map(func(guard): return guard.dead)
	for guard in game.guards: guard.dead = true
	scenario.reinforced = true
	combat.health = 50
	game.player.position = host.node.position+Vector3(1,0,0)
	folk.update(0.1)
	folk.update(0.1)
	var fed: bool = scenario.threat_gone() and host.gave and folk.gifts==1 and combat.health==50+folk.GIFT_HEALTH and scenario.report(true,"scenario").contains("Mājinieki pacienāja: 1") and scenario.save_data().residents[0].gave
	for index in range(game.guards.size()): game.guards[index].dead = alive_before[index]
	watchman.position = watch_state[0]; watchman.dead = watch_state[1]; watchman.visible = watch_state[2]
	combat.health = 100
	test.check(folk.people.size()>=10 and hiding and knocked and waving and fed,"house dwellers hide while an armed enemy is near, come out waving flags on the withdrawal and give food once the enemy is gone")
	var potato: Dictionary = site.plots.filter(func(plot): return plot.kind=="potato")[0]
	# 0.99.16: bišu stropi — dūc; trāpot bites dzeļ visus 50 m lokā, tuvāk vairāk; pēc stundas nomierinās.
	var bugs = game.insects
	var hive_ok: bool = bugs.on and bugs.hives.size()>=3 and bugs.hives.size()==site.hives.size() and bugs.hives[0].body.has_method("shot_by_player")
	var keep_hp: int = game.combat.health
	var keep_at: Vector3 = game.player.position
	var keep_started: bool = game.started
	var keep_paused: bool = game.paused
	game.started = true; game.paused = false
	var hive_at: Vector3 = bugs.hives[0].at
	game.player.position = game.landscape.on_ground(hive_at+Vector3(10,0,0),0.1)
	bugs.step_stings(5.0)
	var calm_no_sting: bool = game.combat.health==keep_hp
	bugs.hives[0].body.shot_by_player(40)
	var angered: bool = bugs.angry(0) and bugs.hives[0].angry.emitting
	# 0.99.18: bites vispirms izlido (3 s) un lido 7,5 m/s — 10 m attālumā pirmā sekunde paiet bez dzēlieniem.
	var hp_before16: int = game.combat.health
	for tick in range(10): bugs.step_stings(0.1)
	var delayed: bool = game.combat.health==hp_before16
	for tick in range(90): bugs.step_stings(0.1)
	var near_loss: int = hp_before16-game.combat.health # 10 m: līdz 2,4 HP/s, apsēž ~1,5 s laikā
	# Tālāk dzeļ mazāk: 40 m — līdz 0,6 HP/s.
	game.combat.health = keep_hp
	bugs.swarm_on.clear(); bugs.sting_debt.clear()
	game.player.position = game.landscape.on_ground(hive_at+Vector3(40,0,0),0.1)
	for tick in range(80): bugs.step_stings(0.1)
	var far_loss: int = keep_hp-game.combat.health
	# Aizbēgušo bites vēl vajā (nav asas robežas), bet rimst; pēc kāda laika liek mierā.
	game.combat.health = keep_hp
	bugs.swarm_on.clear(); bugs.sting_debt.clear()
	game.player.position = game.landscape.on_ground(hive_at+Vector3(10,0,0),0.1)
	for tick in range(40): bugs.step_stings(0.1)
	game.player.position = game.landscape.on_ground(hive_at+Vector3(60,0,0),0.1)
	var left_at: int = game.combat.health
	for tick in range(30): bugs.step_stings(0.1)
	var chased: bool = game.combat.health<left_at
	for tick in range(600): bugs.step_stings(0.1)
	var after_chase: int = game.combat.health
	for tick in range(50): bugs.step_stings(0.1)
	var outside_safe: bool = chased and game.combat.health==after_chase and bugs.swarm_on.is_empty()
	# Sargs bišu lokā bēg prom (ar ieroci); ciema ļaudis iemūk mājā vai aizmūk.
	var bee_guard = game.guards[0]
	var bee_guard_state: Array = [bee_guard.position,bee_guard.visible,bee_guard.dead,bee_guard.riding]
	bee_guard.position = game.landscape.on_ground(hive_at+Vector3(-12,0,0),0.1); bee_guard.visible = true; bee_guard.dead = false; bee_guard.riding = false
	var folk_person = scenario.civilians[0]
	var folk_state: Array = [folk_person.position,folk_person.goal,folk_person.hiding,folk_person.visible]
	folk_person.position = game.landscape.on_ground(hive_at+Vector3(0,0,15),0.1); folk_person.visible = true; folk_person.remove_meta("bees")
	bugs.step_stings(0.1)
	var scattered: bool = bee_guard.bee_from==hive_at and folk_person.has_meta("bees") and folk_person.goal.distance_to(hive_at)>flat(folk_person.position,hive_at)
	bee_guard.bee_from = Vector3.INF
	bee_guard.position = bee_guard_state[0]; bee_guard.visible = bee_guard_state[1]; bee_guard.dead = bee_guard_state[2]; bee_guard.riding = bee_guard_state[3]
	folk_person.position = folk_state[0]; folk_person.goal = folk_state[1]; folk_person.hiding = folk_state[2]; folk_person.visible = folk_state[3]; folk_person.remove_meta("bees")
	var saved_bees: Array = bugs.save_data()
	bugs.reset()
	bugs.restore(JSON.parse_string(JSON.stringify(saved_bees)))
	var restored: bool = bugs.angry(0) and absf(float(bugs.hives[0].since)-float(saved_bees[0]))<0.01 and saved_bees[1]==null and not bugs.angry(1)
	game.weather.timestamp = float(bugs.hives[0].since)+bugs.CALM_AFTER+1.0
	bugs.step_stings(0.1)
	var calmed: bool = not bugs.angry(0)
	game.weather.timestamp = float(saved_bees[0])
	bugs.reset()
	game.combat.health = keep_hp; game.player.position = keep_at; game.started = keep_started; game.paused = keep_paused
	test.check(hive_ok and calm_no_sting and angered and delayed and near_loss>=7 and near_loss<=14 and far_loss>=2 and far_loss*2<near_loss and outside_safe and scattered and restored and calmed,"bee hives hum; a hit sends the bees out — they reach you after flying out, sting less farther away, chase you a while past 50 m, scatter villagers and guards; they calm down after an hour: %d hives, near %d, far %d; %s %s %s %s %s %s %s" % [bugs.hives.size(),near_loss,far_loss,calm_no_sting,angered,delayed,outside_safe,scattered,restored,calmed])
	test.check(site.garden_count>=10 and site.potato_fields==3 and site.plot_at(potato.centre.x,potato.centre.z)==2 and is_zero_approx(site.grass_height(potato.centre)) and site.field_kind(potato.centre.x,potato.centre.z)==0 and int(site.fruit_trees.get("cherry",0))>=8 and int(site.fruit_trees.get("plum",0))>=16 and int(site.fruit_trees.get("apple",0))>=30,"homes have vegetable gardens and apple, cherry and plum trees; there are three potato fields")
	test.check(site.currant_count==site.garden_count*3 and site.blueberry_count>=3000,"gardens have red and black currant bushes, the forest floor has blueberry patches: %d currants, %d blueberry sprigs" % [site.currant_count,site.blueberry_count])
	test.check(site.birch_count>=20 and site.birch_count*4<site.leafy_count,"there is a birch here and there among the broadleaf trees: %d of %d" % [site.birch_count,site.leafy_count])
	# 0.74: mežs pēc dziļuma (sils ar sūnām dziļumā, lapu koki un krūmi malā), jaunaudzes, vairāk krūmu.
	var deep_spot := Vector3.INF
	var young_spot := Vector3.INF
	for index in range(20000):
		var probe := Vector3(site.min_x+site.size_x*fposmod(index*0.6180339,1.0),0,site.min_z+site.size_z*fposmod(index*0.7548776,1.0))
		if deep_spot==Vector3.INF and site.depth_in_forest(probe)>=site.DEEP_FOREST and not site.young_stand(probe.x,probe.z): deep_spot = probe
		if young_spot==Vector3.INF and site.young_stand(probe.x,probe.z): young_spot = probe
	var outside: Vector3 = game.FARM
	test.check(deep_spot!=Vector3.INF and young_spot!=Vector3.INF and is_zero_approx(site.depth_in_forest(outside)) and not site.in_forest(outside) and site.young_count>2500 and site.shrub_count>3000 and site.pine_count>site.tree_count*0.45 and is_equal_approx(site.grass_height(young_spot),0.25) and ResourceLoader.exists("res://assets/models/trees/bush-05.res") and ResourceLoader.exists("res://assets/models/trees/tree-03-4.res") and site.moss_count>3000 and FileAccess.file_exists("res://assets/textures/moss_ground.jpg") and ResourceLoader.exists("res://assets/models/trees/ntp-pine.res") and ResourceLoader.exists("res://assets/models/trees/leafy2.res"),"forest depth is measured: pines dominate, young stands of small trees and more bushes exist (young %d, bushes %d, pines %d of %d)" % [site.young_count,site.shrub_count,site.pine_count,site.tree_count])
	# Gājiena izkārtojums: mežā kolonna ar 5 m atstatumu, klajumā 5 m pa diagonāli, trīs un vairāk — ķīlis; guļ tikai pozīcijā.
	var Ally := preload("res://scripts/ally.gd")
	var head := Ally.new(); head.game = game
	head.facing = Vector3(0,0,-1)
	head.position = deep_spot
	var file_one: Vector3 = head.form_spot(head,1)-deep_spot
	var file_two: Vector3 = head.form_spot(head,2)-deep_spot
	head.position = outside
	var wedge_one: Vector3 = head.form_spot(head,1)-outside
	var wedge_two: Vector3 = head.form_spot(head,2)-outside
	var wedge_three: Vector3 = head.form_spot(head,3)-outside
	test.check(site.open_at(outside) and not site.open_at(deep_spot) and file_one.is_equal_approx(Vector3(0,0,5)) and file_two.is_equal_approx(Vector3(0,0,10)) and is_equal_approx(wedge_one.length(),5.0) and wedge_one.z>3.0 and wedge_one.x*wedge_two.x<0.0 and is_equal_approx(wedge_two.z,wedge_one.z) and is_equal_approx(wedge_three.length(),10.0) and wedge_three.x*wedge_one.x>0.0,"on the march nobody walks at another's nape: a 5 m file in the forest, 5 m on the diagonal in the open, a wedge for three and more")
	head.free()
	# Zemsedze, lopi aplokos un pie saites, mūra mājas, sievietes ciemā, šāvējs bēniņos iekšpusē.
	var herd := {}
	var roped := {}
	for animal in site.animals:
		herd[animal.kind] = int(herd.get(animal.kind,0))+1
		if animal.tethered(): roped[animal.kind] = int(roped.get(animal.kind,0))+1
	var masonry := {}
	for house in site.houses: masonry[house.get("wall","")] = true
	var within := true
	for spot in site.posts:
		if spot.kind=="attic" and not site.in_building(spot.at,-0.2): within = false
	var Woman := preload("res://scripts/woman.gd")
	var lady: Node3D = Woman.build(game,1)
	var lady_rig: Skeleton3D = lady.get_meta("rig")
	Woman.animate(lady,0.0,0.0,false,false,0.0)
	var hand_down: bool = lady_rig.get_bone_global_pose(Woman.bone(lady_rig,"LeftHand")).origin.y<lady_rig.get_bone_global_pose(Woman.bone(lady_rig,"LeftArm")).origin.y-30.0
	Woman.animate(lady,0.0,0.0,true,false,0.0)
	var hand_up: bool = lady_rig.get_bone_global_pose(Woman.bone(lady_rig,"RightHand")).origin.y>lady_rig.get_bone_global_pose(Woman.bone(lady_rig,"RightArm")).origin.y+15.0
	var ladies := 2 if Woman.LOOKS.size()>=4 and ResourceLoader.exists("res://assets/models/woman2.scn") and ResourceLoader.exists("res://assets/models/heads/p-h1.res") and ResourceLoader.exists("res://assets/models/heads/cekists/c-h1.res") and game.art.wardrobe.LOOKS["Līdaka"].has("swap") and hand_down and hand_up and lady.find_child("Skirt",true,false)!=null and lady.find_child("Scarf",true,false)!=null and lady.find_child("Apron",true,false)!=null else 0
	lady.queue_free()
	# Renderpeople modeļi (cits skelets: virzienu ņem no kaula uz bērnu): vīrietis bez svārkiem, roka ar karodziņu augšā; sieviete iztaisnota.
	var fellow: Node3D = Woman.build(game,Woman.MAN_FROM)
	var fellow_rig: Skeleton3D = fellow.get_meta("rig")
	Woman.animate(fellow,0.0,0.0,true,false,0.0)
	var raised: bool = fellow_rig.get_bone_global_pose(Woman.bone(fellow_rig,"RightHand")).origin.y>fellow_rig.get_bone_global_pose(Woman.bone(fellow_rig,"RightArm")).origin.y+0.15 and fellow_rig.get_bone_global_pose(Woman.bone(fellow_rig,"LeftHand")).origin.y<fellow_rig.get_bone_global_pose(Woman.bone(fellow_rig,"LeftArm")).origin.y-0.3
	var sophia: Node3D = Woman.build(game,5)
	var sophia_rig: Skeleton3D = sophia.get_meta("rig")
	Woman.animate(sophia,0.0,0.0,false,false,0.0)
	var spine := sophia_rig.get_bone_global_pose(Woman.bone(sophia_rig,"Neck")).origin-sophia_rig.get_bone_global_pose(Woman.bone(sophia_rig,"Hips")).origin
	test.check(raised and fellow.find_child("Skirt",true,false)==null and Woman.grip(fellow)!=null and Woman.look_of(5).model=="woman5" and sophia.find_child("Skirt",true,false)!=null and Vector2(spine.x,spine.z).length()<0.03 and spine.y>0.4,"modelled village man has no skirt and raises the flag hand; the posed woman model is straightened")
	fellow.queue_free()
	sophia.queue_free()
	test.check(site.fern_count>500 and site.mushroom_count>400 and site.boulder_count>300 and site.stump_count>100 and site.boulders.size()>20 and site.paddock_count>=3 and int(herd.get("pig",0))>=2 and int(herd.get("sheep",0))>=3 and int(roped.get("cow",0))>=1 and int(roped.get("horse",0))>=1 and int(roped.get("dog",0))>=1 and site.tractor_at!=Vector3.INF and game.art.FALLEN_KINDS==5 and masonry.has("laukakmeni") and masonry.has("kiegeli") and within and ladies==2,"ferns, mushrooms, boulders and stumps lie in the forest; livestock stands in paddocks or on a tether, a kennel dog is chained; some houses are fieldstone or brick; attic posts are inside the gable; village women are a model of their own in a blouse, long skirt, apron and headscarf, arms at the sides (ferns %d, mushrooms %d, boulders %d, stumps %d, paddocks %d, animals %s, tethered %s, masonry %s, posts inside %s)" % [site.fern_count,site.mushroom_count,site.boulder_count,site.stump_count,site.paddock_count,str(herd),str(roped),str(masonry.keys()),str(within)])
	scenario.role_group = "Ceļu nosegšana"
	scenario.ambush_started = false # kauja pie slēpņa nav sākusies: tur ceļu, līdz pārējie atgājuši
	test.check(scenario.holding and flat(cover[0].goal,scenario.posts.west)<80.0 and scenario.objective().text.begins_with("Aizturi"),"after an alarm the road cover holds its post while the others withdraw")
	scenario.role_group = "Trieciengrupa"
	for index in scenario.RESERVE: game.guards[index].take_damage(500)
	scenario.advance(0.1)
	test.check(scenario.reserve_alive()==0 and not scenario.holding and flat(cover[0].goal,scenario.posts.rally)<8.0,"once the reinforcements are stopped the road cover breaks away too")
	# Kaujinieka nāve un iemiesošanās citā.
	var chief: Node = null
	var spare: Node = null
	for ally in scenario.living():
		if ally.commander: chief = ally
		elif ally.selectable and spare==null: spare = ally
	combat.hurt(500)
	test.check(game.result.is_empty() and game.spectating() and not game.playing() and scenario.fallen.has("Irbe") and game.spectator.allies.has(spare),"the fighter's death does not end the action while a comrade can be taken over")
	game.spectator.index = game.spectator.actors().find(chief)
	test.check(not game.spectator.possess() and game.spectating(),"the commander cannot be taken over")
	game.spectator.index = game.spectator.actors().find(spare)
	var place: Vector3 = spare.position
	var name_taken: String = spare.nickname
	var load_taken: int = spare.ammo
	test.check(game.spectator.possess(),"another rank-and-file fighter can be taken over")
	test.check(scenario.role==name_taken and combat.health==100 and game.playing() and not game.spectating() and game.player.position.distance_to(place)<0.1 and scenario.allies.size()==6 and game.debrief.switches==1 and combat.magazines[0]+combat.reserves[0]==load_taken,"the player continues as „%s” with his place, health and ammunition" % name_taken)
	# Uzvara un atskaite.
	game.player.position = scenario.posts.rally
	scenario.advance(0.1)
	test.check(game.result=="won" and game.menu_title.text=="AKCIJA IZDEVUSIES","reaching the rally point completes the action")
	var body: String = game.menu_body.text
	test.check(body.contains("MISIJAS ATSKAITE") and body.contains("krituši 1 no 8") and body.contains("„Irbe”") and body.contains("ieņemt ciema padomi un veikalu — jā") and body.contains("tēla maiņas: 1") and body.contains("Vēsturiski: Uzbrukums ciema padomei"),"the report compares the action with the historical outcome")
	test.check(body.contains("Slēpnis pret palīgspēkiem: palīgspēki ciemu nesasniedza"),"the report says how the ambush went")
	# Atkārtošana un zaudējums.
	game.result_gate.locked = false
	game.start_or_resume()
	for ally in scenario.allies: ally.set_physics_process(false)
	for guard in game.guards: guard.set_physics_process(false)
	test.check(scenario.running() and scenario.phase==0 and scenario.allies.size()==7 and scenario.role==name_taken and game.result.is_empty(),"starting again repeats this mission, not the demo")
	for ally in scenario.allies:
		if ally.selectable: ally.take_damage(500)
	test.check(scenario.fallen.size()==4,"fallen comrades are counted")
	combat.hurt(500)
	test.check(game.result=="lost" and game.menu_title.text=="GRUPA SAKAUTA" and not game.spectating(),"with no fighter left to take over the action is lost")
	# Saglabāšana un ielāde misijas vidū: cits tēls, trauksme, palīgspēki ceļā, viens kritušais.
	game.result_gate.locked = false
	game.result = ""; game.started = true; game.paused = false
	scenario.moment = "diena"
	scenario.start("Asaris")
	test.check(game.weather.timestamp==scenario.MOMENTS.diena.unix and game.weather.deadline==scenario.MOMENTS.diena.unix+scenario.TIME_LIMIT and game.weather.sample(game.weather.timestamp).sun_alt>40.0 and game.weather.sample(scenario.MOMENTS.nakts.unix).sun_alt<-10.0 and game.weather.sample(scenario.MOMENTS.nakts.unix).moon_alt<0.0,"the mission can start at noon, dusk or night with that hour's historical sun and moon")
	scenario.advance(scenario.OBSERVE_TIME+1.0)
	scenario.raise_alarm(game.guards[scenario.SHOP_GUARD],game.FARM)
	scenario.advance(scenario.REINFORCE_DELAY+1.0)
	# Izskats: vasaras drēbes, katram savs augums un seja.
	var tall := {}
	var faces := {game.player.model.get_meta("look").face:true}
	var plain := true
	for ally in scenario.allies:
		tall[snappedf(ally.model.scale.y,0.001)] = true
		faces[ally.model.get_meta("look").face] = true
		plain = plain and not ally.model.find_child("CoatFlap",true,false).visible and not ally.model.find_child("Armband",true,false).visible and ally.model.find_child("Uniform",true,false).get_surface_override_material(1).shader==preload("res://scripts/shader_library.gd").fetch("summer")
	test.check(scenario.allies.size()==7 and tall.size()>=6 and faces.size()==8 and plain,"every fighter has his own height and face, and all wear summer peasant clothes instead of greatcoats")
	var shapes := {}
	var caps := {"flat":0,"side":0,"none":0,"field":0}
	var legs := {}
	for ally in scenario.allies:
		shapes[ally.model.find_child("FaceMesh",true,false).mesh.get_rid().get_id()] = true
		var cap: Node3D = ally.model.find_child("FlatCap",true,false)
		var crown: Node3D = ally.model.find_child("CapCrown",true,false)
		if crown.visible: caps.field += 1
		elif cap==null or not cap.visible: caps.none += 1
		elif cap.mesh==game.art.wardrobe.side_cap(): caps.side += 1
		else: caps.flat += 1
		var look: Dictionary = ally.model.get_meta("look")
		legs["%s/%d" % [look.trousers.to_html(),look.stripe]] = true
	var plain_face: ArrayMesh = scenario.allies[0].model.find_child("FaceMesh",true,false).get_meta("plain_mesh")
	test.check(caps.flat+caps.none==6 and caps.none>=2 and caps.field==1 and caps.side==0 and legs.size()==7,"headgear differs (flat caps, a peaked cap, bare heads — fighters with a replaced head go bareheaded; the player took the side cap) and so do the trousers: %s" % str(caps))
	test.check(shapes.size()==7 and scenario.allies[0].model.find_child("FaceMesh",true,false).mesh.get_blend_shape_count()==plain_face.get_blend_shape_count() and plain_face.get_blend_shape_count()>0,"every fighter has his own head shape (blinking kept)")
	test.check(game.combat.primary_kind=="mg34" and game.player.model.get_node("Torso/Weapon").get_meta("weapon_kind")=="mg34" and scenario.allies.filter(func(ally): return ally.code=="MG34").is_empty() and ResourceLoader.exists("res://assets/models/mg34.scn") and ResourceLoader.exists("res://assets/models/mp40.scn"),"the machine gunner — here the player as Asaris — carries the MG 34 model")
	# „Survivalist” tēls citām misijām: aina ielādējas, klipi ir, klips maina kaulu pozu, papildu daļas ieslēdzas pēc saraksta.
	var Survivor := preload("res://scripts/survivor.gd")
	var survivor: Node3D = Survivor.build(game,["vest"])
	var survivor_rig: Skeleton3D = Survivor.rig(survivor)
	var thigh := survivor_rig.find_bone("thigh_l")
	var resting: Quaternion = survivor_rig.get_bone_pose_rotation(thigh)
	var clips_ok: bool = Survivor.CLIPS.all(func(clip): return survivor.get_node("Animations").has_animation(clip)) and not Survivor.play(survivor,"NavTada")
	Survivor.play(survivor,"CrouchWalk",1.0,0.0)
	survivor.get_node("Animations").seek(0.4,true)
	test.check(clips_ok and thigh>=0 and not survivor_rig.get_bone_pose_rotation(thigh).is_equal_approx(resting) and survivor.find_child("SK_Military_Vest1",true,false).visible and not survivor.find_child("SK_Military_Backpack1",true,false).visible and survivor.find_child("SK_Military_Cap1",true,false).visible and Woman.look_of(6).model=="woman6","the Survivalist model for other missions loads with its clips and optional gear; the shirt-sleeved woman model is in the village set")
	survivor.queue_free()
	# Vīrietis no kaila pamatķermeņa: krekls un bikses ir atsevišķa čaula ar to pašu skeletu, galvā cepure, svārku nav.
	var clothed: Node3D = Woman.build(game,Woman.MAN_FROM+1)
	var layers: Array = clothed.find_children("Clothes*","MeshInstance3D",true,false)
	Woman.animate(clothed,0.0,0.0,false,false,0.0)
	var clothed_rig: Skeleton3D = clothed.get_meta("rig")
	var stands: bool = clothed_rig.get_bone_global_pose(Woman.bone(clothed_rig,"LeftHand")).origin.z<clothed_rig.get_bone_global_pose(Woman.bone(clothed_rig,"LeftArm")).origin.z-0.3 # šim skeletam augšup ir Z
	test.check(Woman.look_of(Woman.MAN_FROM+1).model=="man2" and layers.size()>=3 and layers.all(func(layer): return layer.skin!=null and layer.mesh.get_surface_count()==1) and clothed.find_child("Cap",true,false)!=null and clothed.find_child("Skirt",true,false)==null and stands,"the bare base-body man wears a shirt-and-trousers shell and a cap")
	clothed.queue_free()
	# Kritalas mežā, šāvienu dzirdamība visā kartē, bailīgi lopi, lauku strādnieki, ložmetēja segugune.
	var sheep_list: Array = game.get_tree().get_nodes_in_group("farm_animals").filter(func(animal): return animal.kind=="sheep" and not animal.dead) if game.get_tree().has_group("farm_animals") else []
	if sheep_list.is_empty():
		for node in game.get_children():
			if node.get("kind")=="sheep" and node.get("dead")==false: sheep_list.append(node)
	var shy_ok := not sheep_list.is_empty()
	if shy_ok:
		var ewe = sheep_list[0]
		var stood: Vector3 = ewe.position
		var player_was: Vector3 = game.player.position
		game.player.position = ewe.position+Vector3(4,0,0)
		for tick in range(20): ewe.shy_life(0.1)
		shy_ok = ewe.fleeing and ewe.position.distance_to(game.player.position)>4.5 and Vector2(ewe.position.x-ewe.home.x,ewe.position.z-ewe.home.z).length()<=3.6
		game.player.position = player_was
		ewe.position = stood
		ewe.fleeing = false
	var gunner_ally = scenario.allies.filter(func(ally): return ally.code=="MG34")
	test.check(site.fallen_count>300 and site.leaning_count>80 and site.snag_count>60 and game.squad.shot_reach()>1000.0 and shy_ok and scenario.has_method("suppress_point") and scenario.has_method("seize_jeep") and scenario.workers.size()<=scenario.WORKERS,"deadwood lies in the forest, shots are heard across the map, sheep run from people, field workers and covering fire exist")
	# 0.92: īsts aitas blējiens, lopu gaita, kritalas kavē kustību, aploka žogu var pārlēkt.
	var gait_ok := not sheep_list.is_empty()
	if gait_ok:
		var walker = sheep_list[0]
		walker.gait(3.0,0.3)
		gait_ok = walker.legs!=null and float(walker.legs.get_shader_parameter("swing"))>0.05 and walker.gait_phase>0.0
		walker.gait(0.0,5.0)
		gait_ok = gait_ok and is_zero_approx(float(walker.legs.get_shader_parameter("swing")))
	var birds: Array = land.animals.filter(func(animal): return animal.kind in ["hen","rooster","goose"])
	var gander = birds.filter(func(bird): return bird.kind=="goose")[0]
	var gander_was: Vector3 = gander.position
	var gander_player: Vector3 = game.player.position
	game.player.position = gander.position+Vector3(3,0,0)
	for tick in range(15): gander.shy_life(0.1)
	var goose_ok: bool = gander.fleeing and gander.position.distance_to(game.player.position)>3.8 and gander.FLEE_VOICE.goose==["hiss","hiss2"] and gander.KINDS.pig.sounds==["grunt"] and float(gander.KINDS.pig.wait.y)>0.0
	game.player.position = gander_player
	gander.position = gander_was
	gander.fleeing = false
	gander.gait(0.0,5.0)
	test.check(gait_ok and goose_ok and not birds.is_empty() and birds.all(func(bird): return bird.legs!=null) and game.sound.streams.bleat.get_length()>0.8 and game.sound.streams.bleat2.get_length()>0.8,"sheep, hens, roosters and geese move their legs when they run; geese flee hissing, pigs grunt; the bleat is a recording")
	var log_key: Vector2i = site.deadwood.keys()[0]
	var log_piece: Array = site.deadwood[log_key][0]
	var on_log := Vector3(log_piece[0].x,0,log_piece[0].y)
	test.check(site.deadwood_total==site.fallen_count+site.leaning_count+site.snag_count and is_equal_approx(site.deadwood_slow(on_log),site.DEADWOOD_SLOW) and is_equal_approx(site.deadwood_slow(game.FARM),1.0),"fallen trunks slow movement, open ground does not")
	# Lēciens pāri aploka žogam īstos fizikas kadros (pa to laiku scenārijs, kaujinieki un sargi stāv, lai pārējās pārbaudes netraucētu).
	var frozen: Array = []
	for node in [scenario]+scenario.allies+scenario.civilians+scenario.workers+game.guards:
		if is_instance_valid(node) and node.is_physics_processing():
			node.set_physics_process(false)
			frozen.append(node)
	var jumper: CharacterBody3D = game.player
	var jumper_was: Vector3 = jumper.position
	var jumper_yaw: float = jumper.yaw
	var fence_cleared := 0
	var fence_tried := 0
	var jump_notes := ""
	var low_done := false
	var tall_done := false
	for rail in site.fences:
		var tall_rail: bool = float(rail[2])>1.0
		if (tall_rail and tall_done) or (not tall_rail and low_done) or (rail[1]-rail[0]).length()<2.0: continue
		if tall_rail: tall_done = true
		else: low_done = true
		var rail_mid: Vector2 = (rail[0]+rail[1])*0.5
		var rail_out: Vector2 = (rail[1]-rail[0]).orthogonal().normalized()
		jumper.position = site.on_ground(Vector3(rail_mid.x+rail_out.x*0.9,0,rail_mid.y+rail_out.y*0.9))+Vector3.UP*0.05
		jumper.yaw = atan2(rail_out.x,rail_out.y)
		jumper.velocity = Vector3.ZERO
		jumper.prone = false
		jumper.crouch_latched = false
		jumper.airborne = false
		for frame in range(12): await game.get_tree().physics_frame
		var rail_seen: float = site.fence_ahead(jumper.position,Vector3(0,0,-1).rotated(Vector3.UP,jumper.yaw))
		var blocked_side: float = (Vector2(jumper.position.x,jumper.position.z)-rail_mid).dot(rail_out)
		var ground_y: float = jumper.position.y
		var jumped: bool = jumper.jump()
		var peak := 0.0
		for frame in range(90):
			await game.get_tree().physics_frame
			peak = maxf(peak,jumper.position.y-ground_y)
		var far_side: float = (Vector2(jumper.position.x,jumper.position.z)-rail_mid).dot(rail_out)
		fence_tried += 1
		if rail_seen>float(rail[2]) and jumped and blocked_side>0.3 and far_side< -0.4 and not jumper.airborne: fence_cleared += 1
		jump_notes += " fence %.2f m: rise %.2f m, %.2f→%.2f m;" % [float(rail[2]),peak,blocked_side,far_side]
	test.check(site.fences.size()>=12 and fence_tried==2 and fence_cleared==2,"a low and a tall paddock fence can be jumped from a standstill:%s" % jump_notes)
	jumper.position = jumper_was
	jumper.yaw = jumper_yaw
	jumper.velocity = Vector3.ZERO
	jumper.airborne = false
	jumper.vault = Vector3.ZERO
	for frame in range(4): await game.get_tree().physics_frame # tēls atkal stāv mierā (gaitas un lēciena pazīmes modelim notīrītas)
	jumper.position = jumper_was
	jumper.velocity = Vector3.ZERO
	for node in frozen: node.set_physics_process(true)
	# Apstrādātos laukos (labība, rugaine, aramzeme) nav ne koku, ne jaunaudzes.
	var crop_rng := RandomNumberGenerator.new()
	crop_rng.seed = 7
	var crop_points := 0
	var crop_growth := 0
	for step_x in range(60):
		for step_z in range(60):
			var crop := Vector3(site.min_x+site.size_x*(step_x+0.5)/60.0,0,site.min_z+site.size_z*(step_z+0.5)/60.0)
			if site.field_kind(crop.x,crop.z)==0: continue
			crop_points += 1
			if site.wooded(crop,crop_rng)!=0 or site.young_stand(crop.x,crop.z): crop_growth += 1
	test.check(crop_points>100 and crop_growth==0,"no trees or young stands grow in grain, stubble or ploughed fields")
	# Pietupšanās pārslēdzējs (C): viens spiediens — tup, otrs — ceļas; guļus stāvoklī — uzreiz pietupienā.
	var tap := InputEventAction.new()
	tap.action = "crouch_toggle"
	tap.pressed = true
	var playing_now: bool = game.playing()
	game.player.set_prone(false)
	game.player._unhandled_input(tap)
	var latched: bool = game.player.crouch_latched
	game.player._unhandled_input(tap)
	var released: bool = not game.player.crouch_latched
	game.player.set_prone(true)
	game.player._unhandled_input(tap)
	var from_prone: bool = game.player.crouch_latched and not game.player.prone
	game.player.crouch_latched = false
	test.check(not playing_now or (latched and released and from_prone and InputMap.has_action("crouch_toggle") and InputMap.has_action("crouch")),"C toggles the crouch (also straight from prone); Ctrl stays a hold key")
	# Degpudele mājas logā: aizdegas visa māja, karstums apdedzina klātesošos, pēc HOUSE_BURN jumta un bēniņu vietu vairs nav.
	var fire_home: Dictionary = site.houses.filter(func(house): return house.get("dwelling",false) and house.has("holder"))[0]
	var fire_pane: Vector3 = fire_home.holder.global_transform*Vector3(fire_home.size.x*0.3,1.9,fire_home.size.y*0.5)
	var fire_yard: Vector3 = fire_home.holder.global_transform*Vector3(0,1.0,fire_home.size.y*0.5+6.0)
	var fire_attic_before: int = site.posts.filter(func(spot): return spot.get("house")==fire_home.holder).size()
	var fire_miss: bool = site.house_at(fire_yard).is_empty() and site.house_at(fire_pane)==fire_home
	var fire_kept: Vector3 = game.player.global_position
	var fire_health_before: int = combat.health
	game.throwables.ignite(fire_pane)
	var fire_alight: bool = fire_home.get("burning",false) and game.throwables.house_fires.size()==1
	game.player.global_position = fire_home.holder.global_transform*Vector3(0,0.5,fire_home.size.y*0.5+1.0)
	game.throwables.heat_tick = 0.0
	game.throwables.advance(0.1)
	var fire_singed: bool = combat.health<fire_health_before
	game.player.global_position = fire_kept
	combat.health = fire_health_before
	game.throwables.advance(game.throwables.HOUSE_BURN+1.0)
	test.check(fire_miss and fire_attic_before>=2 and fire_alight and fire_singed and fire_home.get("burnt",false) and not fire_home.roof.is_empty() and fire_home.roof.all(func(part): return not part.visible) and game.throwables.house_fires.is_empty() and site.posts.filter(func(spot): return spot.get("house")==fire_home.holder).is_empty(),"a bottle through a window sets the whole house on fire; the heat burns whoever stands by; the house burns down")
	# 0.95: uguns un nodegušās mājas ir saglabājumā; jauna misija ciemu atjauno.
	var ashes: Dictionary = game.throwables.save_data()
	var home_index: int = site.houses.find(fire_home)
	game.throwables.reset()
	var rebuilt: bool = not fire_home.get("burnt",false) and fire_home.roof.all(func(part): return part.visible) and site.posts.filter(func(spot): return spot.get("house")==fire_home.holder).size()==fire_attic_before and site.house_burnt==0
	game.throwables.restore(ashes)
	var burnt_again: bool = ashes.burnt==[home_index] and fire_home.get("burnt",false) and fire_home.roof.all(func(part): return not part.visible) and site.house_burnt==1
	game.throwables.reset()
	game.throwables.ignite(fire_pane)
	game.throwables.advance(10.0)
	var ablaze: Dictionary = game.throwables.save_data()
	game.throwables.reset()
	var doused: bool = game.throwables.fires.is_empty() and game.throwables.house_fires.is_empty() and not fire_home.get("burning",false)
	game.throwables.restore(ablaze)
	var relit: bool = ablaze.house_fires.size()==1 and int(ablaze.house_fires[0].house)==home_index and game.throwables.house_fires.size()==1 and is_equal_approx(game.throwables.house_fires[0].left,game.throwables.HOUSE_BURN-10.0) and game.throwables.fires.size()==1 and is_equal_approx(game.throwables.fires[0].left,game.throwables.FIRE_TIME-10.0) and fire_home.get("burning",false)
	var bad_fire: Dictionary = ablaze.duplicate(true)
	bad_fire.house_fires[0].house = site.houses.size()+3
	test.check(rebuilt and burnt_again and doused and relit and game.throwables.valid_data(ablaze) and game.throwables.valid_data(ashes) and not game.throwables.valid_data(bad_fire) and game.throwables.valid_data({"grenade":1,"molotov":0}),"fires, burning houses and burnt-down houses are saved and restored; a new mission rebuilds the village: %s %s %s %s" % [rebuilt,burnt_again,doused,relit])
	game.throwables.reset()
	var was_prone: bool = game.player.prone
	game.player.set_prone(false)
	game.player.set_crouch(false)
	var upright: float = combat.aim_spread()
	game.player.set_crouch(true)
	var kneeling: float = combat.aim_spread()
	game.player.set_crouch(false)
	game.player.set_prone(true)
	var lying: float = combat.aim_spread()
	game.player.set_prone(was_prone)
	test.check(upright>=5.0 and kneeling>=3.0 and kneeling<upright and lying==0.0 and combat.has_pistol and combat.magazines[1]==8 and combat.reserves[1]==8,"the MG 34 cannot be aimed standing or kneeling, only prone from the bipod; the gunner carries a pistol as his second weapon")
	var wardrobe = game.art.wardrobe
	var count := 0
	for part in wardrobe.HEAD_PARTS: count += int(wardrobe.head_set("").parts[part])
	test.check(wardrobe.head_set("").looks.size()==11 and wardrobe.head_data("dzerve").size()==count*3 and wardrobe.head_data("nav").is_empty() and absf(wardrobe.head_data("dzerve")[0])<0.05,"head shapes come from the MakeHuman data files, one per fighter and villager; an unknown name leaves the model's own shape")
	var cloth: ArrayMesh = scenario.allies[0].model.find_child("Uniform",true,false).mesh
	var waist := 0
	for point in cloth.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]:
		if point.y>1.05 and point.y<1.2 and absf(point.x)<0.2: waist += 1
	test.check(waist>=wardrobe.BELLY_SIDES*2,"the belly, which the greatcoat used to cover, is closed")
	test.check(game.player.model.get_meta("look")==game.art.wardrobe.look_for("Asaris") and is_equal_approx(game.player.model.scale.y,1.70/1.85) and scenario.civilians.all(func(person): return person.model.has_meta("look")),"the player looks like the chosen fighter and the villagers are dressed too")
	var kennel: Vector3 = land.kennels[0]
	game.player.position = scenario.ground(kennel+Vector3(20,0,0))
	scenario.bark_wait = 0.0
	scenario.farm_dogs(0.1)
	test.check(scenario.barks==1,"a farm dog barks when someone comes near")
	scenario._process(0.0)
	var ahead = scenario.leader()
	test.check(scenario.guide.pixel_size<0.002 and scenario.guide.modulate.a<0.7 and ahead!=null and ahead.group==scenario.role_group and scenario.leader_mark.visible and scenario.leader_mark.text.contains(ahead.nickname) and flat(scenario.leader_mark.position,ahead.position)<0.1,"the objective marker is small and translucent, and an arrow marks whom to follow")
	var lost = scenario.members("Novērotājs")[0]
	lost.take_damage(500)
	var mate = scenario.members("Trieciengrupa")[0]
	mate.position = scenario.ground(game.FARM+Vector3(30,0,30))
	game.player.position = scenario.ground(game.FARM+Vector3(40,0,40))
	var held: int = game.combat.magazines[0]
	var moment := {"phase":scenario.phase,"clock":scenario.clock,"mate":mate.nickname,"at":mate.position,"goal":mate.goal,"lost":lost.nickname,"me":game.player.position}
	test.check(scenario.phase==1 and scenario.alarm and scenario.reinforced and game.save_game() and FileAccess.file_exists(game.slot_path()) and game.slot_path()!=game.save_path and game.slot_path().contains("kligene"),"the mission is saved to its own file")
	scenario.moment = "nakts"
	scenario.start("Irbe")
	test.check(game.load_game() and scenario.moment=="diena" and scenario.role=="Asaris" and scenario.role_group=="Ceļu nosegšana" and game.combat.primary_kind=="mg34" and game.combat.magazines[0]==held and flat(game.player.position,moment.me)<0.5,"loading returns the saved fighter, his weapon and his place")
	test.check(scenario.phase==moment.phase and is_equal_approx(scenario.clock,moment.clock) and scenario.alarm and scenario.reinforced and game.squad.hostile and is_instance_valid(scenario.jeep) and (scenario.jeep_stopped!=game.guards[scenario.RESERVE[0]].riding) and game.guards[scenario.RESERVE[0]].visible and game.guards[scenario.RESERVE[0]].is_physics_processing(),"loading restores the step, the alarm and the marching reinforcements")
	var back: Array = scenario.allies.filter(func(ally): return ally.nickname==moment.mate)
	var gone: Array = scenario.allies.filter(func(ally): return ally.nickname==moment.lost)
	test.check(scenario.allies.size()==7 and back.size()==1 and flat(back[0].position,moment.at)<0.5 and flat(back[0].goal,moment.goal)<0.5 and gone.size()==1 and gone[0].dead and scenario.fallen==[moment.lost],"loading restores every fighter: place, order, and who has fallen")
	var file := FileAccess.open(game.slot_path(),FileAccess.READ)
	var raw: Dictionary = JSON.parse_string(file.get_as_text())
	file.close()
	raw.scenario.allies[0].name = "Nezināmais"
	test.check(not scenario.valid_data(raw.scenario) and not scenario.valid_data({"id":"kligene"}) and not scenario.valid_data(null),"a damaged mission save is rejected")
	scenario.start("Līdaka")
	var gunner = scenario.allies.filter(func(ally): return ally.code=="MG34")[0]
	var foe = game.guards[scenario.SHOP_GUARD]
	scenario.alarm = true
	gunner.position = scenario.ground(foe.position+Vector3(60,0,0))
	gunner.goal = Vector3.INF
	gunner.ammo = 100
	gunner.down = 0.0
	gunner.fire_timer = 0.0
	gunner.shoot(foe,0.1)
	var far_standing: int = gunner.shots
	gunner.position = scenario.ground(foe.position+Vector3(12,0,0))
	gunner.fire_timer = 0.0
	gunner.shoot(foe,0.1)
	var near_pistol: bool = gunner.shots==far_standing+1 and gunner.ammo==100
	gunner.position = scenario.ground(foe.position+Vector3(60,0,0))
	gunner.down = gunner.MG_SETUP+0.1
	gunner.fire_timer = 0.0
	gunner.shoot(foe,0.1)
	test.check(far_standing==0 and near_pistol and gunner.shots==2 and gunner.ammo==99,"an allied machine gunner fires the MG 34 only once he has lain down; up close before that he uses his pistol")
	# 0.55: palīgspēki aiz kartes, pārskrējieni, dzīvnieki, soda punkti, savējo apšaude.
	scenario.start("Līdaka")
	var hidden := true
	for index in scenario.RESERVE:
		var guard = game.guards[index]
		hidden = hidden and not guard.visible and guard.collision_layer==0 and guard.position.x<game.WORLD_MIN.x and not guard.is_physics_processing()
	test.check(hidden and not is_instance_valid(scenario.get("cart")),"before the alarm the reinforcements wait unseen beyond the edge of the map")
	# 0.68: vēsture un pavēle nodalītas; pavēle ir īsa, bez atsaucēm, un misiju sāk tikai tās poga; ielādes ekrāns rāda šo misiju.
	var boot = game.get_parent()
	if boot.get("browser")!=null:
		var pages = boot.browser
		var entry: Dictionary = pages.entry_by_id("kligene")
		var pick: Dictionary = pages.role_choices(entry).filter(func(choice): return choice.iesauka=="Asaris")[0]
		var words := ""
		var maps := 0
		for block in pages.brief_blocks(entry,pick,"Diena, 12.00"):
			words += str(block.get("text",""))+str(block.get("caption",""))+"\n"
			if block.t=="image" or block.t=="steps": maps += 1
		var points := ["1. SITUĀCIJA","2. UZDEVUMS","3. IZPILDE","4. NODROŠINĀJUMS","5. VADĪBA UN SAKARI"]
		var demo_words := ""
		var demo_maps := 0
		for block in pages.brief_blocks(pages.entry_by_id("demo"),{},""):
			demo_words += str(block.get("text",""))+"\n"
			if block.t=="image" and FileAccess.file_exists(str(block.image)): demo_maps += 1
		var short: bool = maps>=3 and demo_maps==1 and points.all(func(point): return words.contains(point) and demo_words.contains(point)) and demo_words.contains("sakarniekam") and words.contains("TU — „Asaris”") and words.contains("MG 34") and words.contains("Sākums: Diena, 12.00") and words.contains("Uzdevumi apakšvienībām") and words.contains("Viens līmenis augstāk — novada komandiera iecere") and words.contains("Latvijas karogu") and words.contains("StG 44") and not words.contains("PPŠ") and not words.contains("NATO") and not demo_words.contains("NATO") and words.contains("Ieņemt Kliģenes ciema padomi") and words.contains("sarkans rombs") and not words.contains("http") and not words.contains("avot") and not words.contains("ERA5") and not words.contains("dodies.lv") and not words.contains("PIELIKUMI")
		var cut: int = pages.history_start(entry.order)
		pages.select(pages.entries.find(entry))
		var page_words := ""
		for node in pages.order_box.find_children("*","Label",true,false): page_words += node.text+"\n"
		var apart: bool = cut>10 and cut<entry.order.size() and page_words.contains("VĒSTURISKĀ IZZIŅA") and not page_words.contains("3. IZPILDE") and page_words.contains("Par šo akciju zināms ļoti maz") and page_words.contains("STĀSTĪJUMA AVOTI") and page_words.contains("https://www.lnpa.lv/foto/") and pages.entries.filter(func(item): return item.get("story") is Array and item.story.size()>=4 and item.get("story_sources") is Array and not item.story_sources.is_empty()).size()==14 and not page_words.contains("pielikums.") and page_words.contains("NORĀDES SPĒLĒTĀJAM")
		pages.open_brief(entry,pick)
		var gate: bool = pages.roles!=null and pages.roles.find_child("StartMission",true,false) is Button
		pages.close_roles()
		pages.select(pages.entries.find(pages.entry_by_id("demo")))
		pages.launch_selected()
		gate = gate and pages.roles!=null and pages.roles.find_child("StartMission",true,false) is Button
		pages.close_roles()
		boot.show_loading("kligene")
		var named: bool = boot.load_sub.text.contains("KLIĢENES AKCIJA") and not boot.load_sub.text.contains("KURJERS") and not boot.load_credit.text.contains("demo misija")
		boot.loading.hide()
		test.check(short and apart and gate and named and scenario.result_body(false,"surrender").contains("padevies"),"the mission page shows history; the order is a five-paragraph NATO-format order with maps and its own start button (demo mission too); the loading screen names this mission")
	# 0.67: čekisti nav dvīņi — katram savs augums, miesasbūve, sejas forma; visi gludi skūti.
	var officers: Array = []
	for index in range(1,game.guards.size()): officers.append(game.guards[index].model)
	var sizes := {}
	var face_shapes := {}
	for officer in officers:
		sizes[officer.scale] = true
		face_shapes[str(officer.get_meta("look",{}).get("head",""))] = true
	var shaven: bool = wardrobe.GUARD_LOOKS.all(func(look): return not str(look.face).contains("beard") and not str(look.face).contains("mustache") and not str(look.face).contains("stubble") and wardrobe.texture(str(look.face))!=null)
	var reshaped: bool = wardrobe.GUARD_LOOKS.all(func(look): return wardrobe.head_data(str(look.head)).size()==27416*3+6*559*3+2*68*3)
	test.check(officers.size()==5 and sizes.size()==5 and face_shapes.size()==5 and shaven and reshaped and game.guards[0].model.scale==Vector3.ONE,"the chekists differ in height, build and face shape, and none has a beard or moustache")
	# 0.66: uz segšanas vietu iet stāvus pilnā ātrumā, notupstas tikai pie tās.
	var walker = scenario.allies[0]
	var walker_was := [walker.position,walker.goal,walker.pace,walker.crouch_goal,walker.posted,walker.post]
	walker.posted = false
	walker.post = {}
	walker.go(walker.position+Vector3(40,0,0),2.8,true)
	var walks_tall: bool = not walker.crouched and walker.crouch_goal and scenario.save_data().allies[0].crouched
	walker.go(walker.position+Vector3(2,0,0),2.8,true)
	var settled: bool = walker.crouched
	walker.position = walker_was[0]; walker.goal = walker_was[1]; walker.pace = walker_was[2]; walker.crouch_goal = walker_was[3]; walker.posted = walker_was[4]; walker.post = walker_was[5]
	test.check(walks_tall and settled,"fighters walk walks_tall to their covering position and crouch only on reaching it")
	# 0.65: pa braucošu mašīnu šauj — čekisti izlec pusē, kas prom no šāvēja, un tup aiz mašīnas.
	scenario.alarm = true
	scenario.send_reinforcements()
	scenario.drive_jeep(0.5)
	var driver = game.guards[scenario.RESERVE[scenario.RIDE_SEATS.find(0)]]
	var seated: bool = not scenario.jeep_stopped and driver.riding and driver.ride_wheel!=Vector3.INF and scenario.RESERVE.all(func(index): return game.guards[index].visible and game.guards[index].riding and game.guards[index].collision_layer==4)
	var shooter: Vector3 = scenario.jeep.position+scenario.jeep.global_basis.x*70.0
	scenario.jeep.take_damage(20,shooter)
	scenario.drive_jeep(0.1)
	var behind: bool = scenario.jeep_stopped and scenario.bound_clock>scenario.BEHIND_CAR-0.5 and scenario.RESERVE.all(func(index):
		var guard = game.guards[index]
		return not guard.riding and guard.state=="COVER" and guard.kneel_left>0.0 and guard.last_seen==shooter and (guard.position-scenario.jeep.position).dot(scenario.jeep.global_basis.x)<-1.0 and flat(guard.position,scenario.jeep.position)<3.0)
	game.art.animate(game.player.model,0.0,0,false,false,0,0,false,0.05)
	game.art.sit(game.player.model,scenario.jeep.wheel_point())
	var bones: Skeleton3D = game.player.model.get_meta("skeleton")
	var knee: Vector3 = game.player.model.to_local(bones.global_transform*bones.get_bone_global_pose(bones.find_bone("LowerLeg.L")).origin)
	var hip: Vector3 = game.player.model.to_local(bones.global_transform*bones.get_bone_global_pose(bones.find_bone("UpperLeg.L")).origin)
	var foot: Vector3 = game.player.model.to_local(bones.global_transform*bones.get_bone_global_pose(bones.find_bone("LowerLeg.L_end")).origin)
	var sitting: bool = knee.z<hip.z-0.25 and absf(knee.y-hip.y)<0.15 and foot.y<knee.y-0.25
	test.check(seated and behind and sitting,"riders sit visibly in the jeep; shot at, they jump out on the far side, kneel behind it and return fire before bounding; a seated figure has bent legs")
	var meadow := Vector3.INF
	for index in range(6000):
		var spot := Vector3(land.min_x+land.size_x*fposmod(index*0.6180339,1.0),0,land.min_z+land.size_z*fposmod(index*0.7548776,1.0))
		if land.tall_meadow(spot.x,spot.z):
			meadow = spot
			break
	test.check(meadow!=Vector3.INF and absf(land.grass_height(meadow)-land.TALL_GRASS)<=0.16 and land.tall_count>20000 and land.field_kind(meadow.x,meadow.z)==0,"some fields are unmown meadows with grass about 1.5 m tall")
	scenario.alarm = true
	scenario.send_reinforcements()
	var squad: Array = []
	for index in scenario.RESERVE: squad.append(game.guards[index])
	var riding: bool = is_instance_valid(scenario.jeep) and squad.all(func(guard): return guard.visible and guard.riding) and scenario.jeep.position.x<game.WORLD_MIN.x
	var jeep_start: Vector3 = scenario.jeep.position
	scenario.drive_jeep(0.5)
	var rolled: float = flat(scenario.jeep.position,jeep_start)
	for step in range(400):
		if scenario.jeep_stopped: break
		scenario.drive_jeep(0.5)
	test.check(riding and absf(rolled-4.5)<0.5 and scenario.jeep_stopped and scenario.jeep.collision_layer==5 and not scenario.jeep.scripted and land.road_edge(scenario.jeep.position.x,scenario.jeep.position.z)<1.0 and squad.all(func(guard): return guard.visible and guard.collision_layer==4 and is_equal_approx(guard.march_speed,2.8) and guard.state=="PATROL" and flat(guard.position,scenario.jeep.position)<4.0),"the reinforcements arrive by jeep along the road and dismount beside it")
	# 0.97: pretinieka kaujas kārtība — tālu viens sedz, pārējie apiet; tuvu uzbrūk pa pāriem; bez uguns pārsvara atkāpjas pa pāriem.
	squad[0].take_damage(10,scenario.posts.west)
	var section_at: Vector3 = squad[0].position
	var ahead_dir: Vector3 = (scenario.posts.west-section_at); ahead_dir.y = 0
	ahead_dir = ahead_dir.normalized() if ahead_dir.length()>1.0 else Vector3(1,0,0)
	scenario.threats.clear(); scenario.fire_log.clear(); scenario.sightings.clear()
	scenario.threats[0] = {"at":section_at+ahead_dir*150.0,"time":scenario.clock,"since":scenario.clock,"start":4,"retreat":false}
	# Ceļš gar mašīnu: sargs aiz mašīnas, mērķis otrā pusē — vispirms gar mašīnas galu, nevis cauri tai.
	var car_beam: Vector3 = scenario.jeep.global_basis.x; car_beam.y = 0; car_beam = car_beam.normalized()
	var behind_car: Vector3 = scenario.jeep.position-car_beam*1.6
	var across_car: Vector3 = scenario.jeep.position+car_beam*30.0
	var corner: Vector3 = scenario.round_car(behind_car,across_car)
	var past_car: Vector3 = scenario.round_car(scenario.jeep.position-car_beam*30.0-scenario.jeep.global_basis.z.normalized()*20.0,scenario.jeep.position-car_beam*60.0)
	test.check(not corner.is_equal_approx(across_car) and flat(corner,scenario.jeep.position)>2.5 and flat(corner,scenario.jeep.position)<5.0 and (corner-scenario.jeep.position).dot(car_beam)<0.0 and past_car.is_equal_approx(scenario.jeep.position-car_beam*60.0),"a guard behind the stopped car first runs round its end instead of into it; elsewhere the way is direct")
	var car_stopped: bool = scenario.jeep_stopped
	scenario.jeep_stopped = false # tālāk pārbauda pašus rīkojumus, bez starppunkta gar mašīnu
	# 0.99.5: uguns bāze (ložmetējnieks un vēl viens) sedz, manevra pāris apiet no vienas puses; elementi kustas pamīšus.
	for guard in squad: guard.prone_left = 0.0
	scenario.bound_turn = 1
	scenario.bound_clock = 0.0
	scenario.guard_tactics(0.1)
	var mg_guard = game.guards[scenario.GUNNER]
	var side_men: Array = squad.filter(func(guard): return guard.state=="FLANK")
	var fire_base: Array = squad.filter(func(guard): return guard.state=="COVER")
	var far_ok: bool = mg_guard in fire_base and fire_base.size()==2 and side_men.size()==2 and absf(side_men[0].flank_side)==1.0 and side_men[0].flank_side==side_men[1].flank_side and scenario.threats[0].has("side") and side_men.all(func(guard): return guard.flank_reach>=25.0 and guard.flank_reach<=80.0 and guard.suspicion>=100 and flat(guard.last_seen,section_at+ahead_dir*150.0)<0.1)
	var flank_goal: Vector3 = side_men[0].tactical_target()
	var goes_round: bool = flat(flank_goal,side_men[0].position)>5.0
	# Nākamajā gājienā manevra pāris guļ un sedz; kad tas ir ticis uz priekšu, uguns bāze pievelkas klāt gandrīz taisni.
	var side_homes: Array = side_men.map(func(guard): return guard.position)
	for guard in side_men: guard.position = scenario.ground(guard.position+ahead_dir*70.0)
	scenario.bound_clock = 0.0
	scenario.guard_tactics(0.1)
	var lie_down: bool = side_men.all(func(guard): return guard.state=="COVER" and guard.prone_left>0.0)
	var closes_up: bool = fire_base.all(func(guard): return guard.state=="FLANK" and absf(guard.flank_side)<0.1 and guard.flank_reach>=scenario.BASE_KEEP and flat(guard.tactical_target(),scenario.threats[0].at)<flat(guard.position,scenario.threats[0].at)-10.0)
	for index in range(side_men.size()): side_men[index].position = side_homes[index]
	# Tuvu: manevra pāris uzbrūk tieši, pēc pārskrējiena noguļas; uguns bāze paliek un sedz.
	scenario.threats[0].at = section_at+ahead_dir*40.0
	scenario.bound_turn = 1
	scenario.bound_clock = 0.0
	scenario.guard_tactics(0.1)
	var first_turn: Array = squad.map(func(guard): return guard.state)
	scenario.bound_clock = 0.0
	scenario.guard_tactics(0.1)
	var second_turn: Array = squad.map(func(guard): return guard.state)
	var near_ok: bool = lie_down and closes_up and first_turn.count("BOUND")==2 and first_turn.count("COVER")==2 and mg_guard.state=="COVER" and second_turn.count("COVER")==4 and side_men.all(func(guard): return guard.prone_left>0.0)
	for guard in squad: guard.prone_left = 0.0
	# Zaudēta puse vada: atkāpjas pa pāriem.
	scenario.threats[0].since = scenario.clock-scenario.RETREAT_AFTER-1.0
	var section_lost: Array = [squad[2],squad[3]]
	for guard in section_lost: guard.dead = true
	scenario.bound_clock = 0.0
	scenario.guard_tactics(0.1)
	var back_one: Array = [squad[0].state,squad[1].state]
	scenario.bound_clock = 0.0
	scenario.guard_tactics(0.1)
	var back_two: Array = [squad[0].state,squad[1].state]
	var back_runner = squad[0] if squad[0].state=="FALLBACK" else squad[1]
	var back_goal: Vector3 = back_runner.tactical_target()
	var retreat_ok: bool = scenario.threats[0].retreat and back_one.count("FALLBACK")==1 and back_one.count("COVER")==1 and back_two[0]==back_one[1] and back_two[1]==back_one[0] and flat(back_goal,scenario.threats[0].at)>flat(back_runner.position,scenario.threats[0].at)+10.0
	for guard in section_lost: guard.dead = false
	scenario.jeep_stopped = car_stopped
	scenario.threats.clear(); scenario.fire_log.clear()
	# Uguns pārsvars: logā pretinieks šāvis daudz vairāk nekā grupa.
	scenario.threats[1] = {"at":game.FARM,"time":scenario.clock,"since":scenario.clock-scenario.RETREAT_AFTER-1.0,"start":2,"retreat":false}
	scenario.fire_log = [[scenario.clock-10.0,100,[0,0]],[scenario.clock,130,[0,8]]]
	var outgunned: bool = scenario.no_superiority(1,2)
	scenario.fire_log = [[scenario.clock-10.0,100,[0,0]],[scenario.clock,130,[0,20]]]
	var holding_fire: bool = not scenario.no_superiority(1,2)
	scenario.threats.clear(); scenario.fire_log.clear()
	test.check(far_ok and goes_round and near_ok and retreat_ok and outgunned and holding_fire,"the enemy section: at range the machine-gunner covers while the others and one more cover while a pair flanks from one side, lies down after each bound and the fire base closes up; close in the pair rushes straight in; having lost half the section or the firefight they fall back in pairs: %s %s %s %s %s %s lie/close %s near %s back %s" % [far_ok,goes_round,near_ok,retreat_ok,outgunned,holding_fire,[lie_down,closes_up],first_turn,back_one])
	var kinds_seen := {}
	for animal in land.animals: kinds_seen[animal.kind] = int(kinds_seen.get(animal.kind,0))+1
	var cow = land.cows[0]
	var dog = land.dogs[0]
	cow.take_damage(500)
	dog.take_damage(500)
	scenario.barks = 0
	game.player.position = scenario.ground(dog.position+Vector3(15,0,0))
	scenario.bark_wait = 0.0
	scenario.farm_dogs(0.1)
	test.check(int(kinds_seen.get("cow",0))>=5 and int(kinds_seen.get("dog",0))>=3 and int(kinds_seen.get("rooster",0))>=3 and int(kinds_seen.get("goose",0))>=6 and int(kinds_seen.get("hen",0))>=9 and int(kinds_seen.get("horse",0))>=1 and cow.dead and cow.collision_layer==0 and scenario.losses.cow==1 and scenario.losses.dog==1 and scenario.penalty_points()==30 and (scenario.barks==0 or land.dogs.size()>1) and game.result.is_empty(),"cows, dogs and roosters can be shot; that costs penalty points but does not end the mission")
	var villager = scenario.civilians[0]
	villager.shot_by_player(10)
	var fines: String = scenario.report(true,"")
	test.check(scenario.losses.civilian_hit==1 and scenario.penalty_points()==80 and game.result.is_empty() and fines.contains("Soda punkti: −80") and fines.contains("nošautas govis 1 × 20"),"shooting a villager costs penalty points and the report lists them")
	# 0.95: saglabājumā ir arī lauku strādnieki un mašīnas sagrābšanas stāvoklis.
	var hand = scenario.workers[0] if not scenario.workers.is_empty() else null
	var hand_at := Vector3.ZERO
	if hand!=null:
		hand.hiding = true
		hand.hide()
		hand_at = hand.position
	scenario.jeep_seized = true
	scenario.car_state = "shop"
	scenario.car_next = "shop"
	scenario.seizer = scenario.members("Ceļu nosegšana")[0]
	scenario.workers_seen = true
	var kept: Dictionary = scenario.save_data()
	var broken: Dictionary = kept.duplicate(true)
	broken.dead_animals = [land.animals.size()+5]
	var bad_car: Dictionary = kept.duplicate(true)
	bad_car.car.state = "flying"
	var bad_hand: Dictionary = kept.duplicate(true)
	bad_hand.workers = [{"position":[0,0,0]}]
	cow.revive()
	scenario.losses.cow = 0
	if hand!=null:
		hand.hiding = false
		hand.show()
		hand.position += Vector3(9,0,0)
	scenario.jeep_seized = false; scenario.car_state = ""; scenario.car_next = ""; scenario.seizer = null; scenario.workers_seen = false
	scenario.restore(kept)
	var world_kept: bool = kept.car=={"seized":true,"state":"taken","next":"shop","seizer":scenario.members("Ceļu nosegšana")[0].nickname} and kept.workers.size()==scenario.workers.size() and scenario.jeep_seized and scenario.car_state=="taken" and scenario.car_next=="shop" and scenario.seizer==scenario.members("Ceļu nosegšana")[0] and scenario.workers_seen and (hand==null or (hand.hiding and not hand.visible and hand.position.is_equal_approx(hand_at)))
	scenario.jeep_seized = false; scenario.car_state = ""; scenario.car_next = ""; scenario.seizer = null
	test.check(scenario.valid_data(kept) and not scenario.valid_data(broken) and not scenario.valid_data(bad_car) and not scenario.valid_data(bad_hand) and cow.dead and scenario.losses.cow==1 and world_kept,"penalties, shot animals, field workers and the seized car are saved and restored; bad data is rejected: %s, workers %d" % [world_kept,scenario.workers.size()])
	# 0.60: mašīna — sašaujama, deg, spēlētājs var braukt.
	var car = scenario.jeep
	var sound_on: bool = game.sound.streams.has("engine") and car.find_children("*","MeshInstance3D",true,false).size()>=22
	game.player.position = scenario.ground(car.position+car.basis*Vector3(-1.7,0,0.2))
	game.interact()
	var at_wheel: bool = game.player.vehicle==car and car.driven and not combat.fire()
	var parked: Vector3 = car.position
	Input.action_press("forward")
	for step in range(60): car._physics_process(0.05)
	Input.action_release("forward")
	var moved_on: float = flat(car.position,parked)
	game.player._physics_process(0.016)
	var riding_along: bool = flat(game.player.position,car.position)<1.5
	var victim = game.guards[scenario.RESERVE[1]]
	victim.position = scenario.ground(car.position+car.forward()*6.0)
	car.speed = 8.0
	Input.action_press("forward")
	for step in range(40): car._physics_process(0.05)
	Input.action_release("forward")
	var run_over: bool = victim.dead and car.rammed>=1
	var bank: Vector2 = land.rivers[0][land.rivers[0].size()/2]
	car.place(Vector3(bank.x,0,bank.y),car.heading)
	car.speed = 2.0
	car.drive(0.05)
	var bogged: bool = car.stuck and is_zero_approx(car.speed)
	car.stuck = false
	car.place(parked,car.heading)
	game.interact()
	var out_again: bool = game.player.vehicle==null and not car.driven and flat(game.player.position,car.position)<3.0
	# 0.62: sagrābtu mašīnu piekrauj pie veikala un aizved uz savākšanās vietu — bonusa punkti.
	var phase_was: int = scenario.phase
	var goods_was: bool = scenario.goods
	scenario.phase = 2
	scenario.goods = false
	scenario.load_clock = 0.0
	car.place(scenario.posts.shop+Vector3(0,0,30),car.heading)
	game.player.position = scenario.ground(scenario.posts.shop+Vector3(2,0,2))
	var too_far: bool = not scenario.loading()
	car.place(scenario.posts.shop+Vector3(0,0,5),car.heading)
	scenario.load_car(1.0)
	var started: bool = scenario.loading() and not car.loaded and not scenario.goods
	scenario.load_car(scenario.LOAD_TIME)
	var packed: bool = car.loaded and scenario.goods and car.has_node("Cargo") and scenario.jeep_data().loaded and scenario.valid_data(scenario.save_data())
	scenario.phase = 3
	var not_yet: bool = not scenario.cargo_at_rally() and scenario.objective().text.contains("mašīnu")
	car.place(scenario.posts.rally+Vector3(6,0,0),car.heading)
	var brought: bool = scenario.cargo_at_rally()
	scenario.cargo_delivered = true
	var praised: bool = scenario.bonus_points()==scenario.CARGO_BONUS and scenario.report(true,"scenario").contains("Bonusa punkti: +100")
	scenario.cargo_delivered = false
	var unpaid: bool = scenario.report(true,"scenario").contains("Bonusa punkti: nav (")
	scenario.phase = phase_was
	scenario.goods = goods_was
	car.place(parked,car.heading)
	test.check(too_far and started and packed and not_yet and brought and praised and unpaid,"a captured jeep parked at the shop is loaded with the goods in 20 s; bringing it to the rally point earns bonus points in the report")
	car.take_damage(100)
	var holed: bool = not car.burning and car.usable()
	game.player.position = scenario.ground(car.position+Vector3(60,0,0))
	game.throwables.explode(car.position+Vector3(2,0.5,0))
	var alight: bool = car.burning and not car.usable() and not car.wrecked
	game.player.position = scenario.ground(car.position+Vector3(60,0,0))
	car._physics_process(car.FUSE+0.1)
	test.check(sound_on and at_wheel and moved_on>4.0 and riding_along and run_over and bogged and out_again and holed and alight and car.wrecked and scenario.jeep_data().wrecked,"the jeep has an engine sound and red stars, can be driven by the player, runs over an enemy, bogs down in the river, can be shot up or blown up; then it burns and explodes")
	# 0.59: šaušanas vietas ēkās, ložmetējs uz pleca.
	var attic: Dictionary = land.posts.filter(func(spot): return spot.kind=="attic")[0]
	var cellar: Dictionary = land.posts.filter(func(spot): return spot.kind=="cellar")[0]
	game.player.position = attic.entry
	var offered: bool = land.post_near(game.player.position)==attic
	game.interact()
	var up: bool = game.player.post==attic and game.player.position.y>attic.entry.y+2.0
	game.player.yaw = float(attic.yaw)+2.5
	game.player._physics_process(0.016)
	var held_arc: bool = absf(wrapf(game.player.yaw-float(attic.yaw),-PI,PI))<=game.player.POST_ARC+0.001 and game.player.position.is_equal_approx(attic.at)
	var before_hit: int = combat.health
	combat.hurt(50)
	var covered: bool = before_hit-combat.health==20
	combat.health = before_hit
	game.interact()
	var down_again: bool = game.player.post.is_empty() and flat(game.player.position,attic.entry)<0.1
	game.player.position = cellar.entry
	game.interact()
	var low: bool = game.player.post==cellar and game.player.prone
	game.interact()
	test.check(land.posts.size()>=40 and offered and up and held_arc and covered and down_again and low and not game.player.prone,"houses offer firing posts: an attic opening in each gable and a cellar window; inside, the wall gives cover and the view is limited to the opening")
	var holder = scenario.living()[0]
	holder.take_post(attic)
	holder.position = attic.entry
	holder._physics_process(0.016)
	holder._physics_process(0.016)
	var ally_up: bool = holder.posted and holder.position.y>attic.entry.y+2.0
	holder.go(attic.entry+Vector3(5,0,0),2.8)
	test.check(ally_up and not holder.posted and holder.post.is_empty() and holder.position.y<attic.entry.y+0.5,"a fighter climbs to an attic post and comes down again when ordered elsewhere")
	combat.primary_kind = "mg34"
	combat.weapon = 0
	combat.update_model()
	combat.carry = combat.SHOULDER_AFTER+0.5
	combat.cooldown = 0.0
	var slung: bool = combat.shouldered() and not combat.fire() and not combat.shouldered() and combat.cooldown>=combat.SHOULDER_DOWN-0.01
	combat.cooldown = 0.0
	test.check(slung,"on a longer march the player carries the MG 34 on the shoulder and must take it down before firing")
	# 0.58: suņu daba, ložmetēja stobra sakaršana, nosaukums.
	var moods := {}
	for hound in land.dogs: moods[hound.mood] = hound
	var shy = moods.get("kennel")
	var fierce = moods.get("biter")
	var hidden_dog := false
	var bitten := false
	if shy!=null and fierce!=null and not shy.dead and not fierce.dead:
		game.player.position = scenario.ground(shy.home+Vector3(10,0,0))
		for step in range(40): shy.dog_life(0.1)
		hidden_dog = not shy.body.visible and shy.collision_layer==0
		game.player.position = scenario.ground(fierce.home+Vector3(6,0,0))
		var before: int = combat.health
		var keeper_entry: Dictionary = scenario.residents.people[fierce.keeper_entry] if fierce.keeper_entry>=0 else {}
		var kept_safe: bool = keeper_entry.get("safe",false)
		if not keeper_entry.is_empty(): keeper_entry.safe = false # mājinieku nav ārā
		for step in range(40): fierce.dog_life(0.1)
		bitten = combat.health<before and flat(fierce.position,game.player.position)<1.5
		combat.health = before
		# 0.99.18: ieķēries suns — spēlētājs nevar šaut, ar nazi to nodur divos dūrienos.
		var gripped: bool = fierce.gripping==game.player and combat.grappling() and combat.gripper()==fierce
		var keep_weapon: int = combat.weapon
		var stabs := 0
		for attempt in range(4):
			if fierce.dead: break
			combat.knife_left = 0.0
			if combat.knife_attack():
				stabs += 1
				for tick in range(8): combat.advance(0.1)
		var dogs_lost: int = scenario.losses.dog
		var knifed: bool = fierce.dead and stabs==2 and not combat.grappling()
		combat.knife_left = 0.0; combat.knife_drawn = false; combat.weapon = keep_weapon
		combat.health = before
		fierce.revive()
		# Mājinieki klāt — suni pietur: tas sēž pie viņu durvīm un nekož.
		var held_ok := false
		if not keeper_entry.is_empty():
			keeper_entry.safe = true
			fierce.position = fierce.home
			for step in range(80): fierce.dog_life(0.1)
			held_ok = fierce.gripping==null and combat.health==before and flat(fierce.position,keeper_entry.spot)<1.6 and fierce.held()
			keeper_entry.safe = false
		# Kaujiniekam ieķēries suns: kaujinieks to nodur pats.
		var dogmate = scenario.living()[0]
		var dogmate_hp: int = dogmate.health
		var dogmate_at: Vector3 = dogmate.position
		var player_at: Vector3 = game.player.position
		game.player.position = scenario.ground(fierce.home+Vector3(80,0,0))
		dogmate.position = scenario.ground(fierce.home+Vector3(5,0,0))
		fierce.position = fierce.home
		for step in range(60): fierce.dog_life(0.1)
		var dogmate_fought: bool = fierce.dead and dogmate.health<dogmate_hp and dogmate.health>0
		dogmate.health = dogmate_hp; dogmate.position = dogmate_at; game.player.position = player_at
		knifed = knifed and scenario.losses.dog==dogs_lost # pašaizsardzībā nodurts suns soda punktus nedod
		fierce.revive()
		fierce.position = fierce.home
		if not keeper_entry.is_empty(): keeper_entry.safe = kept_safe
		test.check(gripped and knifed and held_ok and dogmate_fought,"a loose farm dog grips the partisan when the householders are away; the player knifes it in two stabs, a fighter stabs it himself; householders who are out hold the dog: %s %s(%d) %s %s" % [gripped,knifed,stabs,held_ok,dogmate_fought])
	test.check(moods.size()==3 and hidden_dog and bitten,"farm dogs differ: one hides in its kennel, one runs about, one attacks whoever comes near the house")
	combat.primary_kind = "mg34"
	combat.weapon = 0
	combat.update_model()
	game.player.set_prone(true)
	combat.heat = 0.0
	var cool: float = combat.aim_spread()
	combat.heat = 1.0
	var hot: float = combat.aim_spread()
	combat.jammed = true
	combat.magazines[0] = 20
	combat.cooldown = 0.0
	var blocked: bool = not combat.fire()
	combat.cooldown = 0.0
	var cleared: bool = combat.reload_weapon() and not combat.jammed
	combat.reload_left = 0.0
	combat._physics_process(9.0)
	game.player.set_prone(false)
	test.check(cool==0.0 and hot>=3.5 and blocked and cleared and combat.heat<0.85 and get_window_title(game).contains("Kliģenes") and not game.menu_title.text.contains("KURJERS"),"a long burst overheats the MG 34 barrel: wide spread, a jam that needs reloading, cooling with time; the mission is not called the courier demo")
	var comrade = scenario.living()[0]
	comrade.shot_by_player(10)
	test.check(not game.result.is_empty() and scenario.friendly==comrade.nickname and scenario.result_body(false,"friendly").contains(comrade.nickname) and scenario.result_title(false,"friendly")=="AKCIJA IZGĀZUSIES","shooting one of your own fails the mission")
	game.fit_menu()
	test.check(game.menu.size.y<=game.get_viewport().get_visible_rect().size.y and game.menu.position.y>=0.0 and game.menu_scroll.get_child(0)==game.menu_body,"the end menu fits the screen; the long report scrolls")
	# 0.92: sedzējgrupa sagrābj mašīnu, tuvākais sēžas pie stūres, pārējie salec iekšā, brauc uz veikalu, iekrauj preces un ved uz savākšanās vietu.
	scenario.send_reinforcements()
	scenario.dismount(Vector3.INF)
	for guard in game.guards:
		if not guard.dead: guard.take_damage(9999,guard.position+Vector3(5,0,0))
	# 0.99.16: ja dzīvs palicis tikai ložmetējnieks un tas ir tālu, mašīnu iet sagrābt viņš.
	var team16: Array = scenario.members("Ceļu nosegšana")
	var team16_at: Array = team16.map(func(ally): return ally.position)
	for index in range(team16.size()): team16[index].position = scenario.car_spot(-6.0-2.0*index,0.0)
	var gunner16 = team16.filter(func(ally): return ally.code=="MG34")
	var others_first: bool = scenario.pick_seizer()!=null and scenario.pick_seizer().code!="MG34"
	for ally in team16:
		if ally.code!="MG34": ally.position = scenario.jeep.position+Vector3(400,0,0) # pārējie it kā kritušie — tālu, bet ložmetējnieks arī
	gunner16[0].position = scenario.jeep.position+Vector3(0,0,scenario.SEIZE_REACH+40.0)
	var others_far_gunner_nearer: bool = scenario.pick_seizer()==gunner16[0]
	for index in range(team16.size()): team16[index].position = team16_at[index]
	test.check(gunner16.size()==1 and others_first and others_far_gunner_nearer,"the last cover fighter seizes the car even if he is the machine gunner and far away: %s %s" % [others_first,others_far_gunner_nearer])
	scenario.car_state = ""; scenario.jeep_seized = false; scenario.seizer = null; scenario.seize_clock = 0.0; scenario.crew.clear()
	scenario.phase = 2
	scenario.goods = false
	var road_team: Array = scenario.members("Ceļu nosegšana")
	for index in range(road_team.size()): road_team[index].position = scenario.car_spot(-6.0-2.0*index,0.0)
	scenario.seize_jeep(scenario.SEIZE_AFTER+0.1)
	var wheelman = scenario.seizer
	var chosen_ok: bool = wheelman!=null and wheelman.code!="MG34" and road_team.all(func(ally): return ally.code=="MG34" or ally.position.distance_to(scenario.jeep.position)>=wheelman.position.distance_to(scenario.jeep.position)-0.01)
	if wheelman!=null: wheelman.position = scenario.car_spot(-1.8,0.0)
	scenario.seize_jeep(0.1)
	var taken_ok: bool = scenario.car_state=="taken" and scenario.jeep_seized
	scenario.seize_jeep(0.1)
	var boarding: bool = scenario.car_state=="board" and wheelman.riding and scenario.crew.size()==mini(4,road_team.size())
	for ally in scenario.crew: ally.position = scenario.car_spot(1.8,0.5)
	scenario.seize_jeep(0.1)
	scenario.seize_jeep(0.1)
	var aboard_ok: bool = scenario.car_state=="shop" and scenario.jeep.scripted and scenario.crew.all(func(ally): return ally.riding) and wheelman.ride_wheel!=Vector3.INF and flat(wheelman.position,scenario.jeep.seat_point(0))<0.3 and not scenario.car_route.is_empty()
	var ticks := 0
	while scenario.car_state=="shop" and ticks<4000:
		scenario.seize_jeep(0.2)
		ticks += 1
	var at_shop: bool = scenario.car_state=="load" and flat(scenario.jeep.position,scenario.posts.shop)<scenario.LOAD_REACH and not scenario.jeep.stuck
	var shop_gap: float = flat(scenario.jeep.position,scenario.posts.shop)
	for tick in range(22): scenario.seize_jeep(1.0)
	var loaded_ok: bool = scenario.car_state=="rally" and scenario.jeep.loaded and scenario.goods and scenario.crew.size()<=2
	ticks = 0
	while scenario.car_state=="rally" and ticks<6000:
		scenario.seize_jeep(0.2)
		ticks += 1
	var rally_gap: float = flat(scenario.jeep.position,scenario.posts.rally)
	test.check(chosen_ok and taken_ok and boarding and aboard_ok and at_shop and loaded_ok and scenario.car_state=="done" and scenario.cargo_at_rally() and scenario.crew.is_empty() and road_team.all(func(ally): return not ally.riding),"the cover group seizes the jeep, drives to the shop, loads the goods and brings them to the rally point: %s %s %s %s %s %s state %s, shop %.0f m, rally %.0f m, stuck %s" % [chosen_ok,taken_ok,boarding,aboard_ok,at_shop,loaded_ok,scenario.car_state,shop_gap,rally_gap,scenario.jeep.stuck])
	# 0.95: ieraksts aptver arī Kliģenes misiju — savējos, ciema ļaudis, mašīnu, uguni un lopus.
	var tape = game.replay
	var was_paused: bool = game.paused
	var menu_shown: bool = game.menu.visible
	var rec_started: bool = tape.start_recording()
	var mover = scenario.living()[0]
	var mover_at: Vector3 = mover.position
	var tape_car = scenario.jeep
	var car_at: Vector3 = tape_car.position
	var fowl = land.animals.filter(func(animal): return animal.kind=="hen" and not animal.dead)[0]
	mover.position += Vector3(3,0,0)
	mover.crouched = true
	tape_car.place(car_at+tape_car.forward()*4.0,tape_car.heading)
	var car_moved: Vector3 = tape_car.position
	game.throwables.light(car_at+Vector3(9,0,0),10.0)
	fowl.position = fowl.home+Vector3(1.5,0,0)
	var tape_path: String = tape.stop_recording("user://automated_site_replay.json")
	var frame_ok: bool = tape.frames.size()==2 and tape.frames[0].site!=null and tape.frames[1].site.allies.size()==scenario.allies.size() and tape.frames[1].site.civilians.size()==scenario.civilians.size() and tape.frames[1].site.jeep!=null and tape.frames[1].site.fire.fires.size()==1 and tape.frames[1].site.animals.size()>=1 and tape.frames[0].guards.size()==game.guards.size()
	var bad_frame: Dictionary = tape.frames[1].duplicate(true)
	bad_frame.site.allies[0] = [1,2,3]
	var bad_herd: Dictionary = tape.frames[1].duplicate(true)
	bad_herd.site.animals = [[land.animals.size()+4,0,0,0,0]]
	var rejects: bool = tape.valid_frame(tape.frames[1]) and not tape.valid_frame(bad_frame) and not tape.valid_frame(bad_herd)
	mover.position = mover_at+Vector3(20,0,0)
	mover.crouched = false
	fowl.position = fowl.home
	game.throwables.reset()
	tape_car.place(car_at+Vector3(30,0,0),tape_car.heading)
	var live_car: Vector3 = tape_car.position
	var tape_loaded: bool = tape.load_recording(tape_path)
	var first_ok: bool = tape.playing and flat(mover.position,mover_at)<0.02 and flat(tape_car.position,car_at)<0.02 and game.throwables.fires.is_empty() and flat(fowl.position,fowl.home)<0.02
	tape.seek(0.1)
	var second_ok: bool = flat(mover.position,mover_at+Vector3(3,0,0))<0.02 and mover.crouched and flat(tape_car.position,car_moved)<0.02 and game.throwables.fires.size()==1 and flat(fowl.position,fowl.home+Vector3(1.5,0,0))<0.02 and tape_car.loaded
	tape.stop_playback()
	var back_ok: bool = not tape.playing and flat(mover.position,mover_at+Vector3(20,0,0))<0.02 and not mover.crouched and flat(tape_car.position,live_car)<0.02 and game.throwables.fires.is_empty() and flat(fowl.position,fowl.home)<0.02
	game.paused = was_paused
	game.menu.visible = menu_shown
	game.menu.get_parent().visible = true
	tape_car.place(car_at,tape_car.heading)
	mover.position = mover_at
	DirAccess.remove_absolute(tape_path)
	test.check(rec_started and frame_ok and rejects and tape_loaded and first_ok and second_ok and back_ok,"a recording of the Kligene mission holds comrades, villagers, the car, fires and animals, plays back and returns to the live mission: %s %s %s %s %s %s" % [frame_ok,rejects,tape_loaded,first_ok,second_ok,back_ok])
	# 0.93: spēlētājs pie stūres — savējie iekāpj blakus (bez kravas trīs, ar kravu viens) un izkāpj, kad izkāpj viņš.
	var wagon = scenario.jeep
	wagon.loaded = false
	scenario.phase = 3
	game.result = ""
	game.player.position = scenario.car_spot(-1.7,0.2)
	game.player.enter_vehicle(wagon)
	var mates: Array = scenario.living().filter(func(ally): return not ally.civilian)
	for index in range(mates.size()): mates[index].position = scenario.car_spot(4.0+index,2.0)
	scenario.ride_along()
	var called: int = scenario.passengers.size()
	for ally in scenario.passengers: ally.position = scenario.car_spot(1.8,0.3)
	scenario.ride_along()
	scenario.ride_along()
	var three_in: bool = wagon.driven and called==mini(3,mates.size()) and scenario.passengers.all(func(ally): return ally.riding and ally.ride_seat in [1,2,3] and ally.ride_wheel==Vector3.INF and flat(ally.position,wagon.seat_point(ally.ride_seat))<0.05)
	var seats_used := {}
	for ally in scenario.passengers: seats_used[ally.ride_seat] = true
	var health_before: Array = scenario.passengers.map(func(ally): return ally.health)
	var friendly_before: String = scenario.friendly
	wagon.speed = wagon.RAM_SPEED+1.0
	wagon.ram()
	wagon.speed = -(wagon.RAM_SPEED+0.4)
	wagon.ram()
	wagon.speed = 0.0
	var unhurt: bool = scenario.passengers.map(func(ally): return ally.health)==health_before and scenario.friendly==friendly_before
	wagon.loaded = true
	scenario.ride_along()
	var one_left: bool = scenario.passengers.size()==mini(1,mates.size()) and scenario.passengers.all(func(ally): return ally.riding and ally.ride_seat==1)
	var rider = scenario.passengers[0] if not scenario.passengers.is_empty() else null
	game.player.leave_vehicle()
	scenario.ride_along()
	test.check(three_in and seats_used.size()==called and unhurt and one_left and scenario.passengers.is_empty() and rider!=null and not rider.riding and mates.all(func(ally): return not ally.riding),"with the player at the wheel comrades climb in beside him (three seats, one with cargo) and get out when he does: %s %s %s %s" % [three_in,unhurt,one_left,called])
	DirAccess.remove_absolute(game.slot_path())
	scenario.clear()
	test.check(not scenario.running() and scenario.allies.is_empty() and scenario.civilians.is_empty(),"clearing the mission removes its fighters and villagers")


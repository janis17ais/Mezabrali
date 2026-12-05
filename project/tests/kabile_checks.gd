extends RefCounted
const ShaderLibrary = preload("res://scripts/shader_library.gd")
# Kabiles apvidus (site="kabile", 0.99.19): karte un reljefs, ziema, pagastmāja ar diviem stāviem un logiem, milicijas forma.
# Tikai šīs pārbaudes: godot --headless --path project -- --test --site=kabile
func waist_gap(mesh: Mesh) -> float:
	var top := 0.0
	var heights: Array = []
	for surface in range(mesh.get_surface_count()):
		for point in mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]: top = maxf(top,point.y)
	var main := 0
	for surface in range(mesh.get_surface_count()):
		if mesh.surface_get_array_len(surface)>mesh.surface_get_array_len(main): main = surface
	for point in mesh.surface_get_arrays(main)[Mesh.ARRAY_VERTEX]:
		if absf(point.x)<0.25*top/1.728 and point.y>0.45*top and point.y<0.8*top: heights.append(point.y)
	heights.sort()
	var widest := 0.0
	for index in range(heights.size()-1): widest = maxf(widest,heights[index+1]-heights[index])
	return widest

func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func run(test: Node, game: Node3D) -> void:
	var land = game.landscape
	var hall = land.hall
	test.check(game.site=="kabile" and land.ID=="kabile" and land.house_count>=40 and land.tree_count>2000 and game.WORLD_MAX.x-game.WORLD_MIN.x>1300.0 and land.relief_cols>100,"the Kabile site is built from the 1:25 000 map layer and the LiDAR relief: %d houses, %d trees" % [land.house_count,land.tree_count])
	# 0.99.20: ēku kontūras no OpenStreetMap tur, kur tās sakrīt ar 1945. g. karti; muiža — divstāvu, apmesta.
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/history/plans/kabile.json"))
	var ekas: Array = plan.shemas[0].apvidus_vesturiskais.ekas
	var from_osm: int = ekas.filter(func(e): return e.get("avots","")=="osm").size()
	var manor: Array = land.houses.filter(func(house): return house.get("kind","")=="muiza")
	test.check(from_osm>=30 and from_osm*2>ekas.size() and manor.size()==1 and manor[0].size.x>60.0 and manor[0].get("wall","")=="apmetums","building outlines come from OpenStreetMap where they match the 1945 map; the manor is a long rendered two-storey house (%d of %d outlines from OSM)" % [from_osm,ekas.size()])
	# 0.99.22: izskats pēc ielu attēliem, pēckara ēkas izmestas, muižas ansamblis.
	var styled: Array = land.houses.filter(func(house): return house.has("roof_color"))
	var ensemble: int = land.houses.filter(func(house): return house.get("kind","")=="muizas_eka").size()
	var sakari := false
	for e in ekas:
		if absf(float(e.x)+133.5)<6.0 and absf(float(e.y)+27.4)<6.0: sakari = true
	test.check(styled.size()>=8 and manor[0].get("roof_shape","")=="hip" and ensemble>=5 and not sakari,"house looks follow the street photos, the manor ensemble is in, post-war houses are left out (%d styled, %d manor buildings)" % [styled.size(),ensemble])
	# Pagastmāja stāv FARM vietā, tās fasāde pret ceļu.
	var front: Vector3 = hall.holder.global_basis*Vector3(0,0,1)
	var road_side := false
	var near := INF
	for road in land.roads:
		for point in road.points:
			var gap: float = point.distance_to(Vector2(game.FARM.x,game.FARM.z))
			if gap<near:
				near = gap
				road_side = front.dot(Vector3(point.x-game.FARM.x,0,point.y-game.FARM.z))>0.0
	test.check(flat(hall.holder.global_position,game.FARM)<0.5 and road_side and not land.houses.any(func(house): return house.get("kind","")=="pagastmaja"),"the parish house stands at the objective with its front to the road")
	# Ziema: 24.12.1945. 06.00 MSK, sniega sega no ERA5 sniegputeņa, lapu kokiem nav lapu, laukā nav lopu un statiņu, kukaiņu nav.
	var leafy: Mesh = load("res://assets/models/trees/leafy.res")
	var bare: Mesh = land.seasonal("res://assets/models/trees/leafy.res")
	var leafless := bare.get_surface_count()<leafy.get_surface_count() and bare.get_surface_count()>0
	for index in range(bare.get_surface_count()):
		var mat: Material = bare.surface_get_material(index)
		if mat is BaseMaterial3D and mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED: leafless = false
	var cattle: int = land.animals.filter(func(animal): return animal.kind in ["cow","sheep","pig","horse","goose","hen","rooster"]).size()
	test.check(not land.summer() and not game.insects.on and absf(game.weather.snow_cover-land.SNOW_COVER)<0.001 and absf(game.weather.timestamp-(-758062800.0))<1.0 and leafless and cattle==0 and land.stook_count==0 and land.dogs.size()>=3 and land.plots.is_empty(),"it is a winter morning: snow, leafless broadleaf trees, livestock indoors, dogs at the kennels (%d animals indoors left out, %d dogs)" % [cattle,land.dogs.size()])
	# Ūdeņi aizsaluši: ledus dīķī un ezerā, reljefā bedres nav.
	var ice_ok: bool = land.ice_rings.size()==2 and land.ponds.is_empty()
	var pond_at := Vector3.ZERO
	for point in land.ice_rings[0]: pond_at += Vector3(point.x,0,point.y)/float(land.ice_rings[0].size())
	ice_ok = ice_ok and land.ice_at(pond_at.x,pond_at.z)==1 and land.height_at(pond_at.x,pond_at.z)<land.ice_surface(pond_at.x,pond_at.z)
	# 0.99.23: ledus seko reljefam — ezerā nav bedres (līdz tam ledus bija 1–3 m zem krasta, un kaujinieki no tā neizkāpa).
	var pit := 0.0
	for point in land.ice_rings[1]:
		pit = maxf(pit,land.relief_at(point.x,point.y)-land.height_at(point.x,point.y))
	test.check(ice_ok and pit<0.5 and game.find_child("SiteIce",true,false)!=null,"the pond and the lake are frozen over, the ice follows the ground (no pit) [%s %s %.2f]" % [land.ice_at(pond_at.x,pond_at.z),land.height_at(pond_at.x,pond_at.z)<land.ice_surface(pond_at.x,pond_at.z),pit])
	# Divi stāvi ar telpām, kāpnes, durvis un logi.
	var floors := {0:0,1:0}
	for title in hall.rooms: floors[int(hall.rooms[title].floor)] += 1
	for frame in range(3): await test.get_tree().physics_frame # jaunās sadursmes formas fizikas telpā nonāk nākamajā solī
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var mid: Vector3 = hall.holder.to_global((hall.stair_bottom+hall.stair_top)*0.5)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(mid+Vector3.UP*1.2,mid+Vector3.DOWN*3.0))
	var stair_y: float = float(hit.position.y-hall.holder.global_position.y) if not hit.is_empty() else -9.0
	var upper: Vector3 = hall.holder.to_global(Vector3(-1.6,hall.FLOOR1+1.0,0.0))
	var upper_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(upper,upper+Vector3.DOWN*2.0))
	var upper_floor: bool = not upper_hit.is_empty() and absf(upper_hit.position.y-hall.holder.to_global(Vector3(0,hall.FLOOR1,0)).y)<0.15
	test.check(floors[0]==4 and floors[1]==3 and hall.rooms.has("arestantu telpa") and hall.rooms.has("rakstveža dzīvoklis") and hall.rooms.has("iznīcinātāju guļamtelpa") and hall.doors.size()==9 and hall.windows.size()==13 and absf(stair_y-(hall.FLOOR0+hall.FLOOR1)*0.5)<0.5 and upper_floor,"the executive committee house (the one with the memorial plaque) has the militia and cells below, the scribe's flat beside them and the destroyers' room in the attic storey; stairs lead up (step at %.2f m; %d windows, %d doors, floor %s)" % [stair_y,hall.windows.size(),hall.doors.size(),upper_floor])
	# Pa kāpnēm var uziet: spēlētāju (fizikas ķermeni) stumj augšup pa kāpnēm 4,5 s.
	var player = game.player
	var walk_keep: Vector3 = player.global_position
	player.set_physics_process(false)
	player.global_position = hall.holder.to_global(hall.stair_bottom)+Vector3.UP*0.1
	var up_dir: Vector3 = (hall.holder.to_global(hall.stair_top)-hall.holder.to_global(hall.stair_bottom))
	up_dir.y = 0; up_dir = up_dir.normalized()
	for frame in range(270):
		player.velocity = Vector3(up_dir.x*2.0,player.velocity.y-9.8/60.0,up_dir.z*2.0)
		player.move_and_slide()
		await test.get_tree().physics_frame
	var reached: float = hall.holder.to_local(player.global_position).y
	player.global_position = walk_keep
	player.velocity = Vector3.ZERO
	player.set_physics_process(true)
	test.check(reached>hall.FLOOR1-0.3,"the fighter walks up the stairs to the upper floor (reached %.2f m of %.2f)" % [reached,hall.FLOOR1])
	# Logs: darbības taustiņš izgāž to ar visu rāmi; pa izgāzto var iekāpt.
	var window: Dictionary = {}
	for item in hall.windows:
		if not item.upper and item.room=="milicijas kabinets": window = item
	var keep: Vector3 = game.player.global_position
	game.player.global_position = hall.holder.to_global(window.outside)
	var hinted: String = hall.window_hint(game.player.global_position)
	var smashed: bool = hall.window_action(game.player) and window.smashed and window.glass.broken and not window.frame.any(func(part): return part.visible)
	var climbed: bool = hall.window_action(game.player) and flat(game.player.global_position,hall.holder.to_global(window.inside))<0.2
	var inside: Vector3 = hall.holder.to_local(game.player.global_position)
	var saved: Array = hall.save_data()
	game.player.global_position = keep
	test.check(hinted=="Izgāzt logu" and smashed and climbed and absf(inside.z)<hall.DEPTH*0.5-hall.WALL and saved.count(true)==1,"a window is smashed out with its frame and the fighter climbs in through it")
	# Milicijas forma (1943. g. paraugs): zila, kubanka cepures vietā.
	var guard = game.guards[1]
	game.art.wardrobe.militia(guard.model)
	var body: Node3D = guard.model.get_node("Body")
	var uniform: MeshInstance3D = body.find_child("Uniform",true,false)
	var cloth: Material = uniform.get_surface_override_material(0)
	var cap: Node3D = body.find_child("Cap_NKVD",true,false)
	var blue: bool = (cloth is StandardMaterial3D and cloth.albedo_color==game.art.wardrobe.MILITIA_BLUE) or (cloth is ShaderMaterial and cloth.get_shader_parameter("tint")==ShaderLibrary.rgba(game.art.wardrobe.MILITIA_BLUE))
	test.check(guard.model.get_meta("outfit","")=="milicija" and blue and not cap.visible and guard.model.find_children("*","BoneAttachment3D",true,false).size()>=1,"militiamen wear the 1943 pattern: dark blue uniform and a fur kubanka")
	await mission_checks(test,game)
	await checks_030(test,game)

# 0.99.23: Kabiles ieņemšanas misija — sastāvs, aizstāvji ēkā, ceļi ēkā, uzdevumi, diena, auto no Kuldīgas, atiešana.
func mission_checks(test: Node, game: Node3D) -> void:
	var scenario = game.scenario
	var hall = game.landscape.hall
	var choices: Array = scenario.selectable_roles()
	var started: bool = scenario.start("Krauklis")
	var sleepers: int = scenario.spots.keys().filter(func(index): return game.guards[index].riding and not game.guards[index].is_physics_processing()).size()
	var upstairs: int = scenario.defenders_on(true)
	var downstairs: int = scenario.defenders_on(false)
	var scouts_hidden: bool = scenario.SCOUTS.all(func(index): return not game.guards[index].visible)
	var blue: int = scenario.MILITIA.filter(func(index): return game.guards[index].model.get_meta("outfit","")=="milicija").size()
	var mp40: int = scenario.spots.keys().filter(func(index): return game.guards[index].model.get_node("Torso/Weapon").get_meta("weapon_kind","")=="mp40").size()
	test.check(started and choices.size()==14 and scenario.allies.size()==19 and scenario.TEAM==20 and downstairs==10 and upstairs==15 and scenario.spots.size()==25 and sleepers>=10 and scouts_hidden and blue==10 and mp40>=5 and game.weather.snow_cover>0.05,"the Kabile mission starts: 20 partisans, 25 defenders as in the sources — 10 militiamen below and 15 destroyers in the attic, most of them asleep, two Chekists kept for the car (%d sleeping, %d with MP 40; %d roles, %d mates, %d/%d floors, %d blue, scouts hidden %s)" % [sleepers,mp40,choices.size(),scenario.allies.size(),downstairs,upstairs,blue,scouts_hidden])
	scenario.spot_clock = 0.1
	var before: int = scenario.spot_turn
	scenario.spot_enemies(1.0/60.0)
	var crew: int = scenario.living().filter(func(person): return not person.civilian and not person.riding).size()
	var moved: int = posmod(scenario.spot_turn-before,maxi(1,crew))
	test.check(crew>2 and moved>=1 and moved<crew,"allies look for enemies a few per physics step, not all in one step (%d of %d this step)" % [moved,crew])
	test.check(game.scenario.prisoners.size()==2 and game.scenario.family.size()==2 and game.scenario.prisoners.all(func(person): return hall.room_of(hall.holder.to_local(person.position)*Vector3(1,0,1),false)=="arestantu telpa"),"two prisoners sit in the cell and the scribe's family is in the flat")
	# 0.99.36: uz pozīcijām zogas — ceļš pa vietām, ko no pagastmājas neredz (landscape.gd build_sneak(), sneak_path()).
	var land_map = game.landscape
	if land_map.sneak_thread!=null: land_map.sneak_ready(land_map.sneak_thread.wait_to_finish())
	var seen_metres := func(route: Array) -> float:
		var total := 0.0
		for i in range(route.size()-1):
			var piece: float = route[i].distance_to(route[i+1])
			var parts := maxi(1,int(piece/2.0))
			for k in range(parts):
				if land_map.seen_from_watch(route[i].lerp(route[i+1],(k+0.5)/parts)): total += piece/parts
		return total
	var plain_seen := 0.0
	var sneak_seen := 0.0
	for key in ["stage","wire_kuldiga","wire_sabile"]:
		plain_seen += seen_metres.call(land_map.path(scenario.posts.start,scenario.posts[key]))
		sneak_seen += seen_metres.call(land_map.sneak_path(scenario.posts.start,scenario.posts[key]))
	test.check(land_map.sneak_nav!=null and sneak_seen<plain_seen*0.6 and land_map.seen_from_watch(hall.holder.global_position+hall.holder.global_basis*Vector3(0,0,30)),"partisans sneak to their posts out of sight of the parish house: %.0f m of the routes in view instead of %.0f m" % [sneak_seen,plain_seen])
	# Ceļš ēkā: no ārdurvīm uz kancelejas plauktu — pa kāpnēm; no aizmugures ap ēku, nevis cauri sienai.
	var behind: Vector3 = scenario.posts.stage
	var flat: Vector3 = scenario.NODES.dz
	var route: Array = scenario.indoor_route(behind,flat)
	var crosses := false
	for index in range(route.size()-1):
		var a: Vector3 = hall.holder.to_local(route[index])
		var b: Vector3 = hall.holder.to_local(route[index+1])
		if absf(a.z)>hall.DEPTH*0.5 and absf(b.z)>hall.DEPTH*0.5 and signf(a.z)!=signf(b.z) and absf(a.x)<hall.LENGTH*0.5 and absf(b.x)<hall.LENGTH*0.5: crosses = true
	var climbs: bool = route.any(func(point): return hall.holder.to_local(point).y>hall.FLOOR1-0.2)
	test.check(route.size()>=8 and climbs and not crosses and hall.holder.to_local(route.back()).distance_to(Vector3(flat.x,hall.FLOOR1+0.05,flat.z))<0.1,"the indoor route goes round the house to the front door and up the stairs to the scribe's flat in the attic (%d points)" % route.size())
	# Svilpe: vispirms uguns atbalsts (ložmetējs ar pārinieku, snaiperis) — trauksme, pamodušies skrien pie logiem.
	scenario.cut.kuldiga = true; scenario.cut.sabile = true
	scenario.phase_clock = scenario.BLOCK_WAIT
	scenario.advance(0.1)
	var waiting: bool = scenario.phase==1 and scenario.alarm and not scenario.assault_ordered and game.squad.hostile
	for step in range(40): scenario.advance(0.5)
	var woken: int = scenario.spots.keys().filter(func(index): return game.guards[index].is_physics_processing() and not game.guards[index].riding).size()
	var holding: int = scenario.spots.keys().filter(func(index): return game.guards[index].state=="COVER" and game.guards[index].hold_at==scenario.spots[index]).size()
	var yielded: int = scenario.spots.keys().filter(func(index): return game.guards[index].cowering).size()
	test.check(waiting and woken==scenario.spots.size() and holding+yielded+scenario.fleeing.size()==scenario.spots.size() and holding>0 and scenario.at_window.size()>0,"at the whistle the fire support opens up first; the woken defenders run to the street windows and shoot (%d at windows, %d holding)" % [scenario.at_window.size(),holding])
	# Bēgšana: FLEE_TRIES izlec pa aizmugurējo logu un skrien prom — nogriezēju postenis ir aiz ēkas.
	var runners: Array = scenario.fleeing.filter(func(index): return game.guards[index].routed and hall.holder.to_local(game.guards[index].position).z<-hall.DEPTH*0.5)
	var cutoffs_behind: bool = ["cutoff_kuldiga","cutoff_sabile"].all(func(key): return hall.holder.to_local(scenario.posts[key]).z<-hall.DEPTH)
	var cutter_aims := 0
	for ally in scenario.members("Vadu griezēji"):
		ally.position = scenario.ground(scenario.posts["cutoff_"+scenario.wire_of(ally.nickname)])
		if not runners.is_empty() and scenario.target_for(ally) in runners.map(func(index): return game.guards[index]): cutter_aims += 1
	test.check(runners.size()==scenario.FLEE_TRIES and cutoffs_behind and cutter_aims>=1,"%d defenders jump out of a back window and run; the cut-off men behind the house fire at them (%d aiming)" % [runners.size(),cutter_aims])
	for index in runners: game.guards[index].take_damage(300)
	# Naktī modināti: daļa tikai biksēs, daļa krekls ar biksēm, daļa ar jaku; daļa bez cepures, daļa resni.
	var outfits := {}
	var bare_heads := 0
	var fat := 0
	for index in scenario.spots:
		var model: Node3D = game.guards[index].model
		var kind: String = model.get_meta("night_outfit","")
		outfits[kind] = outfits.get(kind,0)+1
		var cap: Node3D = model.find_child("Cap_NKVD",true,false)
		if cap==null: cap = model.find_child("FlatCap",true,false)
		if cap!=null and not cap.visible: bare_heads += 1
		if model.scale.x>1.1: fat += 1
	test.check(outfits.get("bikses",0)>=2 and outfits.get("krekls",0)>=2 and outfits.get("jaka",0)>=2 and bare_heads>=3 and fat>=1,"woken from bed: some only in trousers, some in shirt and trousers, few in winter jackets; some bareheaded, some militiamen fat (%s, %d bareheaded, %d fat)" % [str(outfits),bare_heads,fat])
	# Bez mēteļa vēders nedrīkst būt caurs (0.99.27 labojums): rumpja virsotņu augstumos nav spraugas > 5 cm.
	var holes: Array = []
	for index in scenario.spots:
		var model: Node3D = game.guards[index].model
		if model.get_meta("night_outfit","")=="jaka": continue
		var gap := waist_gap(model.get_node("Body").find_child("Uniform",true,false).mesh)
		if gap>0.05: holes.append("%d:%.2f" % [index,gap])
	test.check(holes.is_empty(),"undressed defenders have no hole at the waist (%s)" % str(holes))
	# „Tikai bikses”: kails rumpis un rokas no ķermeņa modeļa (man2.scn), piesaistīts aizstāvja skeletam.
	var bare_ok := 0
	var bare_all := 0
	for index in scenario.spots:
		var model: Node3D = game.guards[index].model
		if model.get_meta("night_outfit","")!="bikses": continue
		bare_all += 1
		var bare: MeshInstance3D = model.find_child("BareBody",true,false)
		var uniform: MeshInstance3D = model.get_node("Body").find_child("Uniform",true,false)
		if bare!=null and bare.mesh.get_surface_count()==3 and bare.skin==uniform.skin and bare.get_node_or_null(bare.skeleton) is Skeleton3D and bare.get_aabb().size.y>0.4: bare_ok += 1
	test.check(bare_all>=2 and bare_ok==bare_all,"defenders in trousers only have a real bare torso and arms on their own skeleton (%d of %d)" % [bare_ok,bare_all])
	# Pārinieks: pats nešauj, padod lentu.
	var mg: Node = null
	for ally in scenario.members("Uguns atbalsts"):
		if ally.code=="MG34": mg = ally
	var fed := false
	if mg!=null and scenario.feeder!=null:
		mg.ammo = 50
		scenario.feed_gun()
		fed = mg.ammo>50 and scenario.target_for(scenario.feeder)==null
	test.check(scenario.feeder!=null and scenario.feeder.feeding and fed,"the machine gunner has a mate who feeds the belt and does not shoot himself")
	# Krituši HIDE_AFTER: pārējie zem lāviņām, galdiem, skapī; tikai tad trieciengrupa iet pie logiem.
	var shot := 0
	for index in scenario.spots:
		if shot<scenario.HIDE_AFTER and not game.guards[index].dead and not game.guards[index].cowering:
			game.guards[index].take_damage(300)
			shot += 1
	scenario.advance(0.1)
	var lying: Array = scenario.spots.keys().filter(func(index): return game.guards[index].cowering)
	var in_cupboard: int = lying.filter(func(index): return not game.guards[index].visible).size()
	var under_table: int = lying.filter(func(index): return game.guards[index].hide_kind=="room").size()
	test.check(scenario.hidden_all and scenario.assault_ordered and scenario.defenders_left()==0 and lying.size()>=scenario.spots.size()-scenario.HIDE_AFTER-2 and in_cupboard<=1 and under_table>=1,"after %d are shot the rest hide under bunks, tables and in the cupboard (%d hiding, %d under tables, %d in the cupboard); only then the assault goes in" % [scenario.killed(),lying.size(),under_table,in_cupboard])
	var team: Array = scenario.members("Trieciengrupa")
	for ally in team:
		ally.position = ally.goal
		ally.route.clear()
	for step in range(20): scenario.advance(0.1)
	var inside: int = team.filter(func(ally): return scenario.inside(ally.position)).size()
	test.check(inside==team.size() and hall.windows.filter(func(window): return window.smashed).size()>=4,"the assault group smashes the windows and climbs in without being fired on (%d inside)" % inside)
	# Ēka ieņemta: aizstāvji izsisti; uzdevumi — darbības taustiņš pie statnes, durvīm, plaukta un karoga.
	for index in scenario.spots:
		if not game.guards[index].cowering: game.guards[index].take_damage(300)
	scenario.advance(0.1)
	var keep: Vector3 = game.player.position
	var done := 0
	for task in ["weapons","prisoners","documents","flag"]:
		game.player.position = scenario.task_point(task)
		if scenario.interact(): done += 1
	game.player.position = keep
	# Ēka pārmeklēta: vecākais sauc, gūstekņi pa vienam skrien pie aizmugurējās sienas, rokas augšā, plaukstas pret sienu.
	scenario.taken_clock = scenario.clock-scenario.SEARCH_AFTER
	var shouted := false
	for step in range(600):
		scenario.advance(0.25)
		if scenario.post_stage=="calling" and game.notice.text.contains("Pa vienam celties"): shouted = true
		if scenario.post_stage=="done": break
	var hiders: Array = lying.filter(func(index): return scenario.lined.has(index))
	var hands_up: int = hiders.filter(func(index):
		var guard = game.guards[index]
		var local: Vector3 = hall.holder.to_local(guard.position)
		return local.z<-hall.DEPTH*0.5 and local.z>-hall.DEPTH*0.5-1.0 and guard.visible and not guard.cowering and guard.model.get_meta("hands_on_wall",false)).size()
	test.check(shouted and hiders.size()==lying.size() and hands_up==lying.size(),"once the house is searched the assault leader shouts; the prisoners run out one by one and stand at the back wall, hands up on the wall (%d of %d)" % [hands_up,lying.size()])
	var pile_ok: bool = scenario.pile_at!=Vector3.INF and scenario.dragged.size()>=scenario.HIDE_AFTER and scenario.dragged.keys().all(func(index): return flat(game.guards[index].position,scenario.pile_at)<3.5)
	test.check(pile_ok and runners.all(func(index): return flat(game.guards[index].position,scenario.pile_at)<3.5),"the dead are dragged out and thrown together with those who fell running (%d in the pile)" % scenario.dragged.size())
	var guns_ok: bool = scenario.gun_pile.size()>=scenario.spots.size()-2 and scenario.gun_pile.all(func(gun): return is_instance_valid(gun) and hall.holder.to_local(gun.global_position).z>hall.DEPTH*0.5)
	test.check(scenario.post_stage=="done" and guns_ok,"the prisoners are searched and all the weapons gathered in a heap by the front door (%d)" % scenario.gun_pile.size())
	test.check(scenario.taken and done==4 and scenario.flag_node.visible and scenario.prisoners.all(func(person): return person.direct and not person.route.is_empty()),"with the house taken the weapons, documents and typewriters are carried off, the prisoners walk out and the Latvian flag hangs over the door")
	for step in range(3): scenario.advance(0.1)
	scenario.phase_clock = scenario.HOLD_PAUSE
	scenario.advance(0.1)
	test.check(scenario.phase==3 and absf(game.weather.timestamp-scenario.DUSK)<1.0 and game.weather.deadline>scenario.DUSK,"the day passes in a moment: 17.45, dark")
	# Auto no Kuldīgas: brauc, apstājas, čekisti izlec; pēc brīža atpakaļ.
	scenario.phase_clock = scenario.CAR_DELAY
	scenario.advance(0.1)
	var spawned: bool = is_instance_valid(scenario.jeep) and scenario.van_state=="drive"
	for step in range(120):
		scenario.advance(0.5)
		if scenario.van_state!="drive": break
	var stopped: bool = scenario.van_state=="stop" and scenario.SCOUTS.all(func(index): return game.guards[index].visible)
	scenario.car_clock = scenario.CAR_STAY
	for step in range(200):
		scenario.advance(0.5)
		if scenario.phase==4: break
	test.check(spawned and stopped and scenario.phase==4 and scenario.van_state in ["gone","back"],"after dark a car comes from Kuldīga, stops at the village edge, two Chekists jump out and later drive back; the group withdraws")
	game.player.position = scenario.posts.camp
	scenario.advance(0.1)
	test.check(not game.result.is_empty() or scenario.steps[3],"reaching the forest camp ends the mission")
	game.scenario.clear()
	test.check(not scenario.running() and game.guards.all(func(guard): return not guard.visible) and (not is_instance_valid(scenario.flag_node) or scenario.flag_node.is_queued_for_deletion()),"the mission clears away")
	var browser = preload("res://scripts/mission_browser.gd").new()
	var times: Dictionary = browser.moments_for({"scenario":"kabile"})
	browser.free()
	test.check(times.has("rits") and float(times.rits.unix)==scenario.START_KABILE,"the role picker offers the Kabile start time")


# 0.99.30: spēlētājs tiek pāri pakāpienam un ēkā; ķermeņa uzbūves; redzamības pārbaudes izkliedētas pa soļiem.
func checks_030(test: Node, game: Node3D) -> void:
	var hall = game.landscape.hall
	var holder: Node3D = hall.holder
	var player = game.player
	for door in hall.doors: door.set_open(true,true)
	player.position = game.scenario.ground(holder.to_global(Vector3(hall.FRONT_DOOR,0,hall.DEPTH*0.5+1.6)))+Vector3.UP*0.05
	player.velocity = Vector3.ZERO
	var inward: Vector3 = holder.global_basis*Vector3(0,0,-1)
	for step in range(150):
		player.velocity.x = inward.x*1.4
		player.velocity.z = inward.z*1.4
		player.velocity.y -= 20.0/60.0
		player.move_and_slide()
		player.step_up(inward)
		await test.get_tree().physics_frame
	var inside: Vector3 = holder.to_local(player.position)
	test.check(inside.z<hall.DEPTH*0.5-1.0 and absf(inside.y-hall.FLOOR0)<0.12,"the player steps up the stone step and threshold and walks in through the front door (local z %.2f, y %.2f)" % [inside.z,inside.y])
	var scenario = game.scenario
	var figures := {}
	for index in scenario.spots:
		var model: Node3D = game.guards[index].model
		if model.get_meta("night_outfit","")!="bikses": continue
		var kind: String = model.get_meta("figure","")
		var bare: MeshInstance3D = model.find_child("BareBody",true,false)
		if bare==null: continue
		var depth: float = bare.mesh.get_aabb().size.z
		figures[kind] = maxf(float(figures.get(kind,0.0)),depth)
	var deeper: bool = not figures.has("resns") or not figures.has("atlētisks") or float(figures["resns"])>float(figures["atlētisks"])+0.08
	# 0.99.31: bikses pie jostas pieguļ kailā ķermeņa viduklim (agrāk — mēteļa platumā).
	var loose: Array = []
	for index in scenario.spots:
		var model: Node3D = game.guards[index].model
		var bare: MeshInstance3D = model.find_child("BareBody",true,false)
		if model.get_meta("night_outfit","")!="bikses" or bare==null: continue
		var uniform: MeshInstance3D = model.get_node("Body").find_child("Uniform",true,false)
		var belt: float = 1.08*uniform.get_aabb().size.y/1.728
		var body_wide := 0.0
		for point in bare.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if absf(point.y-belt)<0.03: body_wide = maxf(body_wide,absf(point.x))
		var main := 0
		for surface in range(uniform.mesh.get_surface_count()):
			if uniform.mesh.surface_get_array_len(surface)>uniform.mesh.surface_get_array_len(main): main = surface
		var arrays: Array = uniform.mesh.surface_get_arrays(main)
		var trouser_wide := 0.0
		for vertex in range(arrays[Mesh.ARRAY_VERTEX].size()):
			var point: Vector3 = arrays[Mesh.ARRAY_VERTEX][vertex]
			if absf(point.y-(belt-0.03))<0.01 and arrays[Mesh.ARRAY_COLOR][vertex].r<0.5 and absf(point.x)<0.26*belt/1.08: trouser_wide = maxf(trouser_wide,absf(point.x))
		if trouser_wide>body_wide+0.03: loose.append("%d: %.2f > %.2f" % [index,trouser_wide,body_wide])
	test.check(loose.is_empty(),"trousers are taken in to the bare waist at the belt (%s)" % str(loose))
	# 0.99.32: bez mēteļa apkakles kakls nolaists — zods ~10 cm virs plecu locītavām (agrāk 14–18 cm).
	var long_necks: Array = []
	var dropped := 0
	for index in scenario.spots:
		var model: Node3D = game.guards[index].model
		if model.get_meta("night_outfit","")=="jaka": continue
		var rig: Skeleton3D = model.get_meta("skeleton")
		game.art.animate(model,0.0,0,false,false,0,0,false,0.1)
		var neck := rig.find_bone("Neck")
		var lowered: float = rig.get_bone_rest(neck).origin.distance_to(rig.get_bone_pose_position(neck))
		if model.has_meta("neck_drop") and absf(lowered-float(model.get_meta("neck_drop")))<0.01: dropped += 1
		elif model.has_meta("neck_drop"): long_necks.append(index)
	test.check(dropped>=5 and long_necks.is_empty(),"without the coat collar the neck is shortened, chin ~10 cm above the shoulders (%d lowered, wrong %s)" % [dropped,str(long_necks)])
	test.check(figures.has("resns") and figures.has("viduvējs") and deeper,"bare torsos come in builds — fat (belly forward), average (muscles smoothed), athletic (%s)" % str(figures))

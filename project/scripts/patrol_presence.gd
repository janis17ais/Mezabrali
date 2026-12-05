extends RefCounted
var game: Node3D
var timer:=25.0
var scan_timer:=0.0
var cursor:=0
var caller: Node3D
var target: Node3D
var waiting:=0.0
var known: Array[Vector3]=[]
var discovered: Array[int]=[]

func reset() -> void:
	timer=25;scan_timer=0;cursor=0;caller=null;target=null;waiting=0;discovered.clear();known.clear()
	for guard in game.guards:known.append(guard.route[0])

# Klātesošs ir tikai sargs, kas tiešām ir apvidū: paslēptie rezerves sargi (Kliģenes palīgspēki, kamēr nav izsaukti) nav ne
# saucēji, ne saucamie, tos neviens "neredz", un tie neiet meklēt.
func present(guard: Node3D) -> bool:
	return is_instance_valid(guard) and guard.visible

func sees(observer: Node3D, colleague: Node3D) -> bool:
	if not present(observer) or not present(colleague):return false
	var offset: Vector3=colleague.position-observer.position;offset.y=0
	if offset.length()>32:return false
	if offset.length()>0.1 and observer.view_direction().dot(offset.normalized())<cos(deg_to_rad(48)):return false
	var destination: Vector3=colleague.position+Vector3.UP*(0.3 if colleague.dead else 1.2)
	return game.combat.ray(game.art.head_position(observer.model),destination,1).is_empty()

func investigate(observer: Node3D, point: Vector3, body: bool) -> void:
	game.sound.command("body_command" if body else "missing_command",observer.position,"Нашего убили! — Mūsējais nogalināts!" if body else "Не отвечает! Проверить пост! — Neatbild! Pārbaudiet posteni!")
	for guard in game.guards:
		if guard.dead or not present(guard) or guard.position.distance_to(observer.position)>45:continue
		if guard.state in ["CHALLENGE","COVER","BOUND","REINFORCE","HOUSE","CONTAIN"]:continue
		guard.last_seen=game.defense_point(point)
		guard.suspicion=maxf(guard.suspicion,65)
		guard.state="SEARCH";guard.colleague_search_left=35;guard.path_timer=0

func tick(delta: float) -> void:
	if known.size()!=game.guards.size():reset()
	scan_timer-=delta
	if scan_timer<=0:
		scan_timer=0.5
		for observer in game.guards:
			if observer.dead:continue
			for colleague in game.guards:
				if colleague==observer or not sees(observer,colleague):continue
				var index: int=game.guards.find(colleague)
				known[index]=colleague.position
				if colleague.dead and not discovered.has(index):
					discovered.append(index);investigate(observer,colleague.position,true)
	if game.squad.hostile or game.squad.engaged:
		caller=null;target=null;waiting=0;return
	if is_instance_valid(target):
		waiting-=delta
		if not is_instance_valid(caller) or caller.dead or not present(target):target=null;return
		if not target.dead and caller.position.distance_to(target.position)<45 and waiting<3:
			game.sound.command("reply_command",target.position,"На посту! Всё спокойно! — Postenī! Viss mierīgi!")
			known[game.guards.find(target)]=target.position;target=null;return
		if waiting<=0:
			investigate(caller,known[game.guards.find(target)],false);target=null
		return
	timer-=delta
	if timer>0:return
	timer=randf_range(25,40)
	var alive: Array=game.squad.living().filter(present)
	if alive.is_empty():return
	caller=alive[cursor%alive.size()]
	for attempt in range(game.guards.size()):
		var index: int=cursor%game.guards.size();cursor+=1
		if game.guards[index]==caller or discovered.has(index) or not present(game.guards[index]):continue
		target=game.guards[index];waiting=6
		caller.colleague_look=known[index];caller.colleague_look_left=2.5
		game.sound.command("rollcall_command",caller.position,"Посты! Доложить обстановку! — Posteņi! Ziņot situāciju!")
		return

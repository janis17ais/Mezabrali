extends StaticBody3D
# Lauku sētas dzīvnieks: govs, suns vai gailis. Stāv savā vietā, ik pa laikam dod balsi un ir nošaujams;
# par nošautu dzīvnieku misijas beigās ir soda punkti (scenario.gd: PENALTY, animal_killed()).
const KINDS := {
	"cow":{"health":150,"size":Vector3(0.62,1.3,2.3),"sounds":["moo","moo2"],"wait":Vector2(25,80),"volume":0.0},
	"dog":{"health":40,"size":Vector3(0.4,0.6,0.9),"sounds":["bark","bark2","bark3"],"wait":Vector2(0,0),"volume":2.0}, # rej, kad kāds tuvojas (scenario.gd, farm_dogs())
	"goose":{"health":10,"size":Vector3(0.35,0.6,0.8),"sounds":["geese"],"wait":Vector2(90,300),"volume":-4.0}, # katra zoss klaigā reti — bars kopā ik pa brīdim
	"horse":{"health":220,"size":Vector3(0.6,1.7,2.4),"sounds":["neigh"],"wait":Vector2(70,220),"volume":0.0},
	"hen":{"health":8,"size":Vector3(0.25,0.45,0.35),"sounds":[],"wait":Vector2(0,0),"volume":0.0},
	"pig":{"health":90,"size":Vector3(0.5,0.8,1.4),"sounds":["grunt"],"wait":Vector2(12,55),"volume":-4.0}, # rukšķ; katram rukšķim cits tonis (voice())
	"sheep":{"health":50,"size":Vector3(0.5,0.9,1.1),"sounds":["bleat","bleat2"],"wait":Vector2(40,160),"volume":-3.0},
	"rooster":{"health":10,"size":Vector3(0.3,0.5,0.4),"sounds":["rooster"],"wait":Vector2(50,150),"volume":-2.0}}
var game: Node3D
var kind := "cow"
var health := 1
var dead := false
var body: Node3D
var voice_left := 0.0
var rng := RandomNumberGenerator.new()
# Suņa daba: "kennel" — ieraudzījis svešu, paslēpjas būdā un rej; "runner" — skraida pa pagalmu un rej;
# "biter" — uzbrūk tam, kas pienāk mājai tuvāk par BITE_RANGE (kož tikai spēlētājam).
const MOODS := ["kennel","runner","biter"]
const ALERT_RANGE := 55.0
const BITE_RANGE := 28.0
const BITE_DAMAGE := 10
var mood := "kennel"
var home := Vector3.ZERO  # vieta pagalmā, kur suns uzturas
var den := Vector3.ZERO   # būda
var visual: Node3D
var stride := 0.0
var bite_wait := 0.0
var circle := 0.0
# Mājinieki un uzbrukums (0.99.18, lietotāja norāde): kamēr mājinieki ir klāt (residents.gd — mājā, kur suns dzīvo, viņi ir
# drošībā un nav krituši), viņi brīvo suni pietur: tas sēž pie durvīm blakus saimnieka vietai un tikai rej. Ja mājinieku nav
# (paslēpušies, kamēr tuvumā ir pretinieks, vai krituši), suns "biter" uzbrūk tuvākajam partizānam (spēlētājam vai kaujiniekam)
# un ieķeras. Spēlētājs ieķērušos suni var nodurt ar nazi (combat.gd, gripper(), knife_attack()); kaujinieks duras pats.
# Ķēdes suns ("kennel") un "runner" neuzbrūk. Laiki ir autora izvēle.
const GRIP_REACH := 1.3
const GRIP_BITE := 1.2   # s starp kodieniem, kamēr ieķēries
const ALLY_STAB := 1.5   # s starp kaujinieka naža dūrieniem
const KNIFE_DAMAGE := 25 # tas pats, kas spēlētāja nazim (combat.gd)
var keeper_entry := -1   # residents.gd people[] indekss mājai, kur suns dzīvo (site.gd / scenario.gd link_dogs())
var gripping: Node = null # kam ieķēries: game.player vai kaujinieks (ally.gd)
var stab_wait := 0.0

func setup(owner_game: Node3D, animal_kind: String, at: Vector3, turn: float, seed_value: int) -> void:
	game = owner_game
	kind = animal_kind
	health = int(KINDS[kind].health)
	rng.seed = seed_value
	position = at
	rotation.y = turn
	collision_layer = 4 # tas pats slānis, kam trāpa spēlētāja lodes (combat.gd, fire())
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = KINDS[kind].size
	shape.shape = box
	shape.position.y = box.size.y*0.5
	add_child(shape)
	body = Node3D.new()
	add_child(body)
	if kind=="cow": body.add_child(load("res://assets/models/%s.scn" % ("cow" if seed_value%3!=0 else "cow2")).instantiate()) # divas govis no trim brūnas, trešā raiba
	elif kind in ["goose","horse","rooster","hen"]:
		var scene: Node3D = load("res://assets/models/%s.scn" % kind).instantiate()
		body.add_child(scene)
		if GAIT.has(kind):
			scene.rotation.y = PI # vistas, gaiļa un zoss modelis skatās uz +z; dzīvnieki iet uz -z (run_to())
			walker(scene.get_child(0),scene.transform*(scene.get_child(0) as Node3D).transform)
	elif kind in ["pig","sheep"]: # nekustīgi modeļi (assets/models/trees/pig.res, sheep.res): garā ass pagriezta gar ķermeni
		var figure := MeshInstance3D.new()
		figure.mesh = load("res://assets/models/trees/%s.res" % kind)
		figure.rotation.y = PI*0.5+(SHEEP_TURN if kind=="sheep" else 0.0)
		body.add_child(figure)
		if GAIT.has(kind): walker(figure,figure.transform)
	elif kind=="dog":
		visual = preload("res://scripts/dog_visual.gd").new()
		visual.game = game
		body.add_child(visual)
	voice_left = rng.randf_range(5.0,float(KINDS[kind].wait.y))
	home = at
	den = at

# Saite: dzīvnieks piesiets pie mieta (govs, zirgs) vai pie būdas (suns ķēdē). Virve ir taisns posms no mieta līdz kaklam.
const NECK := {"cow":Vector3(0,1.05,-0.95),"horse":Vector3(0,1.35,-1.0),"dog":Vector3(0,0.42,-0.3)}
var stake := Vector3.INF
var rope: MeshInstance3D
func tether(at: Vector3, with_post: bool = true) -> void:
	stake = at
	if with_post: game.box(game,at+Vector3(0,0.3,0),Vector3(0.09,0.6,0.09),Color("5d4b36"),false)
	rope = MeshInstance3D.new()
	var strand := CylinderMesh.new()
	strand.top_radius = 0.012
	strand.bottom_radius = 0.012
	strand.height = 1.0
	strand.radial_segments = 5; strand.rings = 1
	rope.mesh = strand
	rope.material_override = game.material(Color("6e6150") if kind!="dog" else Color("3a3a3c"))
	game.add_child(rope)
	update_rope()

func tethered() -> bool:
	return rope!=null

func update_rope() -> void:
	if rope==null: return
	rope.visible = not dead and body.visible
	var from := stake+Vector3(0,0.5 if kind!="dog" else 0.35,0)
	var to: Vector3 = global_transform*(NECK.get(kind,Vector3(0,0.5,0)) as Vector3)
	var span := to-from
	if span.length()<0.05: return
	rope.global_transform = Transform3D(Basis(Quaternion(Vector3.UP,span.normalized())).scaled(Vector3(1,span.length(),1)),(from+to)*0.5)

func take_damage(amount: int, _from: Vector3 = Vector3.INF) -> void:
	if dead: return
	health = maxi(0,health-amount)
	if health>0:
		voice_left = 0.0 # ievainots dzīvnieks tūlīt dod balsi
		return
	var defended := gripping!=null # ieķērušos suni nodur pašaizsardzībā — soda punktu nav (autora izvēle)
	if gripping==game.player: game.message("Tu nodūri suni un atbrīvojies.")
	gripping = null
	fall()
	if game.scenario!=null and not defended: game.scenario.animal_killed(self)

# Beigts dzīvnieks guļ uz sāniem un vairs netraucē lodēm.
func fall() -> void:
	dead = true
	health = 0
	collision_layer = 0
	body.rotation.z = PI*0.5
	body.rotation.x = 0.0
	if legs!=null:
		legs.set_shader_parameter("swing",0.0)
		legs.set_shader_parameter("lift",0.0)
	body.position.y = float(KINDS[kind].size.x)*0.5
	update_rope()

func revive() -> void:
	dead = false
	gripping = null
	position = home
	body.visible = true
	health = int(KINDS[kind].health)
	collision_layer = 4
	body.rotation.z = 0.0
	body.position.y = 0.0
	update_rope()

func voice() -> void:
	var names: Array = KINDS[kind].sounds
	if names.is_empty(): return
	game.sound.play_at(names[rng.randi()%names.size()],global_position+Vector3.UP*0.8,float(KINDS[kind].volume))

# Tuvākais cilvēks (spēlētājs vai kaujinieks): {"at": vieta, "far": attālums līdz suņa mājvietai, "player": vai tas ir spēlētājs}.
func intruder() -> Dictionary:
	var best := {"at":game.player.position,"far":game.player.position.distance_to(home),"player":true,"node":game.player}
	if game.combat.health<=0: best.far = INF
	if game.scenario!=null and game.scenario.running():
		for ally in game.scenario.living():
			if ally.riding: continue
			if ally.position.distance_to(home)<best.far: best = {"at":ally.position,"far":ally.position.distance_to(home),"player":false,"node":ally}
	return best

func run_to(target: Vector3, speed: float, delta: float) -> float:
	var step := Vector3(target.x-position.x,0,target.z-position.z)
	if step.length()<0.3: return 0.0
	var move := step.normalized()*minf(speed*delta,step.length())
	position = game.landscape.on_ground(position+move)
	rotation.y = atan2(-move.x,-move.z)
	return speed

# Mājinieku vieta pie durvīm, ja viņi ir klāt un var suni noturēt; citādi Vector3.INF.
func keeper_spot() -> Vector3:
	if keeper_entry<0 or game.scenario==null: return Vector3.INF
	var residents = game.scenario.get("residents")
	if residents==null or keeper_entry>=residents.people.size(): return Vector3.INF
	var entry: Dictionary = residents.people[keeper_entry]
	if entry.dead or not entry.get("safe",false): return Vector3.INF
	if is_instance_valid(entry.node) and entry.node.dead: return Vector3.INF
	return entry.spot
func held() -> bool:
	return keeper_spot()!=Vector3.INF

func grab(target: Node) -> void:
	gripping = target
	bite_wait = 0.25
	stab_wait = ALLY_STAB
	game.message("Sētas suns ieķēries! Spied peles kreiso pogu — nazis" if target==game.player else "Sētas suns ieķēries kaujiniekam!")

func release() -> void:
	gripping = null

func grip_step(delta: float) -> void:
	var target: Node = gripping
	var gone: bool = not is_instance_valid(target) or target.get("dead")==true or (target==game.player and game.combat.health<=0) or target.get("riding")==true
	if gone or held():
		if not gone and held(): game.message("Mājinieki atsauc suni.")
		release()
		return
	var yaw: float = game.player.yaw if target==game.player else atan2(-target.facing.x,-target.facing.z)
	var anchor: Vector3 = target.position+Vector3(-0.30,0,-0.68).rotated(Vector3.UP,yaw)
	position = position.lerp(game.landscape.on_ground(anchor),1.0-exp(-delta*18.0))
	var look: Vector3 = target.position-position
	if Vector2(look.x,look.z).length()>0.05: rotation.y = atan2(-look.x,-look.z)
	stride += delta*8.0
	if visual!=null and visual.skeleton!=null: visual.animate(stride,0.0,true,false)
	if bite_wait<=0.0:
		bite_wait = GRIP_BITE
		if target==game.player: game.combat.hurt(BITE_DAMAGE)
		else: target.take_damage(BITE_DAMAGE)
	if target!=game.player:
		stab_wait -= delta
		if stab_wait<=0.0:
			stab_wait = ALLY_STAB
			game.sound.play_at("hit",position,-8)
			take_damage(KNIFE_DAMAGE)

func dog_life(delta: float) -> void:
	var who := intruder()
	var alert: bool = who.far<ALERT_RANGE
	var pace := 0.0
	bite_wait = maxf(0.0,bite_wait-delta)
	if gripping!=null:
		grip_step(delta)
		return
	var keep := keeper_spot()
	if mood!="kennel" and keep!=Vector3.INF: # mājinieki tur suni pie sevis
		pace = run_to(keep+(home-keep).normalized()*0.7 if home.distance_to(keep)>0.8 else keep+Vector3(0.7,0,0),4.0 if alert else 2.0,delta)
		if pace==0.0 and alert:
			var look: Vector3 = who.at-position
			rotation.y = atan2(-look.x,-look.z)
	elif mood=="kennel":
		pace = run_to(den if alert else home,5.0,delta)
		var hidden: bool = alert and Vector2(position.x-den.x,position.z-den.z).length()<0.6
		body.visible = not hidden
		collision_layer = 0 if hidden else 4 # būdā paslēpušos suni nevar nošaut
	elif mood=="runner" and alert:
		circle += delta*0.9
		pace = run_to(home+Vector3(cos(circle),0,sin(circle))*6.0,4.5,delta)
	elif mood=="biter" and who.far<BITE_RANGE:
		pace = run_to(who.at,6.0,delta)
		if position.distance_to(who.at)<GRIP_REACH and is_instance_valid(who.node): grab(who.node)
	else: pace = run_to(home,3.0,delta)
	stride += delta*pace*2.2
	if visual!=null and visual.skeleton!=null: visual.animate(stride,pace,false,alert)

# Aitas, vistas, gaiļi un zosis no cilvēka mūk: kad kāds pienāk tuvāk par SHY[kind][0] metriem, dzīvnieks skrien prom,
# bet ne tālāk par SHY[kind][1] metriem no savas vietas (aploks, pagalms); aita, sākot mukt, iebrēcas, zoss šņāc. Kad cilvēks aiziet, nāk atpakaļ.
const SHY := {"sheep":[11.0,3.5,3.2],"hen":[6.0,5.0,3.6],"rooster":[6.0,5.0,3.8],"goose":[8.0,7.0,2.6]} # [bailes no, klejo līdz, ātrums m/s]
const FLEE_VOICE := {"sheep":["bleat","bleat2"],"goose":["hiss","hiss2"]} # ko dzīvnieks saka, kad sāk mukt: aita iebrēcas, zoss šņāc
const FLEE_VOLUME := {"sheep":-3.0,"goose":-9.0}
var fleeing := false
func nearest_person() -> Vector3:
	var best: Vector3 = game.player.position
	if game.scenario!=null and game.scenario.running():
		for ally in game.scenario.living():
			if ally.position.distance_to(position)<best.distance_to(position): best = ally.position
	return best

# Gaita: modeļi ir nekustīgi tīkli, tāpēc kājas kustina ēnotājs animal_gait.gdshader, bet rumpi — šī funkcija.
# GAIT: [gurnu augstums m, soļa cikla garums m, pacēlums m, vai divkājis, rumpja šūpošanās rad].
const GAIT := {"sheep":[0.3,0.75,0.07,false,0.05],"hen":[0.1,0.2,0.03,true,0.12],"rooster":[0.12,0.24,0.035,true,0.12],"goose":[0.16,0.3,0.03,true,0.08]}
var legs: ShaderMaterial
var gait_phase := 0.0
var gait_power := 0.0 # 0 — stāv, 1 — pilns solis
var peck := 0.0
const SHEEP_TURN := 0.667 # aitas modelis tīklā stāv ieslīpi (38°); ar šo pagriezienu galva ir iešanas virzienā
func walker(figure: MeshInstance3D, place: Transform3D) -> void:
	var source: BaseMaterial3D = figure.get_active_material(0)
	legs = ShaderMaterial.new()
	legs.shader = preload("res://scripts/shader_library.gd").fetch("animal_gait")
	legs.set_shader_parameter("albedo",source.albedo_texture)
	legs.set_shader_parameter("to_animal",Projection(place))
	legs.set_shader_parameter("from_animal",Projection(place.affine_inverse()))
	legs.set_shader_parameter("hip",float(GAIT[kind][0]))
	legs.set_shader_parameter("biped",bool(GAIT[kind][3]))
	figure.material_override = legs

func gait(speed: float, delta: float) -> void:
	if legs==null: return
	var data: Array = GAIT[kind]
	gait_power = move_toward(gait_power,clampf(speed/1.2,0.0,1.0),delta*4.0)
	gait_phase = fmod(gait_phase+delta*speed*TAU/float(data[1]),TAU)
	legs.set_shader_parameter("phase",gait_phase)
	legs.set_shader_parameter("swing",float(data[1])*0.25*gait_power)
	legs.set_shader_parameter("lift",float(data[2])*gait_power)
	# Rumpis: skrienot palecas divreiz ciklā un šūpojas; vista un gailis stāvot ik pa laikam knābā zemi.
	body.position.y = absf(sin(gait_phase))*float(data[2])*0.6*gait_power
	var nod := sin(gait_phase*2.0)*float(data[4])*gait_power
	if bool(data[3]) and gait_power<0.05:
		peck -= delta
		if peck< -0.9: peck = rng.randf_range(2.0,9.0)
		if peck<0.0: nod = -0.55*sin(-peck/0.9*PI*3.0)*sin(-peck/0.9*PI)
	body.rotation.x = nod

func shy_life(delta: float) -> void:
	var limits: Array = SHY[kind]
	var pace := 0.0
	var who := nearest_person()
	var away := Vector3(position.x-who.x,0,position.z-who.z)
	if away.length()<float(limits[0]):
		if not fleeing:
			fleeing = true
			if FLEE_VOICE.has(kind):
				var calls: Array = FLEE_VOICE[kind]
				game.sound.play_at(calls[rng.randi()%calls.size()],global_position+Vector3.UP*0.5,float(FLEE_VOLUME[kind]))
		var target := position+(away.normalized() if away.length()>0.05 else Vector3.FORWARD)*2.0
		var out := Vector3(target.x-home.x,0,target.z-home.z)
		if out.length()>float(limits[1]): # aploka mala: skrien gar to prom no cilvēka
			out = out.normalized()*float(limits[1])
			target = Vector3(home.x+out.x,0,home.z+out.z)
		pace = run_to(target,float(limits[2]),delta)
	else:
		fleeing = false
		if away.length()>float(limits[0])*1.8: pace = run_to(home,0.8,delta)
	gait(pace,delta)

func _process(delta: float) -> void:
	if dead or game==null or not game.active(): return
	if kind=="dog":
		dog_life(delta)
		update_rope()
		return
	if SHY.has(kind) and not tethered(): shy_life(delta)
	if float(KINDS[kind].wait.y)<=0.0: return
	if kind=="rooster" and game.weather.sun_alt< -6.0: return # gailis naktī nedzied
	voice_left -= delta
	if voice_left>0.0: return
	voice_left = rng.randf_range(float(KINDS[kind].wait.x),float(KINDS[kind].wait.y))
	voice()

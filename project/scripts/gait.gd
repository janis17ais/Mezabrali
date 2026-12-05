extends RefCounted
# Gaita: soļa garums, pēdas ceļš un ķermeņa kustība atkarībā no ātruma (m/s).
# Līdz 2,0 m/s tēls iet, no 2,8 m/s skrien (ar lidojuma fāzi); pa vidu abas gaitas saplūst.
# Fāze: viens pilns cikls (divi soļi) = TAU; kreisās pēdas pieskāriens zemei ir cikla sākumā.
const WALK_TOP := 2.0
const RUN_FROM := 2.8
const SPRINT := 5.2
const JOG := 3.3
const CROUCH_CYCLE := 1.15
const PRONE_CYCLE := 0.70

# Skrējiena pārneses fāze (pēda gaisā) pēc parauga: Sketchfab „Running Man”, autors LasquetiSpice, CC BY 4.0
# (https://sketchfab.com/3d-models/running-man-ab2e6214f8b7482690538a3b2bda4100) — no tā animācijas nolasīts potītes ceļš
# attiecībā pret gurnu. 21 punkts no atraušanās līdz pieskārienam: x — potīte priekšā (+) vai aiz (−) gurna kājas garumos
# (pēc atraušanās pēda vēl aiziet atpakaļ, tad celis to iznes priekšā un pirms pieskāriena pavelk atpakaļ),
# y — potītes augstums kājas garumos (papēdis ceļas līdz sēžai), z — pēdas slīpums radiānos (− purngals uz leju).
# Paraugs ir sprints bez nastas; spēlē augstumu ņem ar RUN_AMP (zābaki, ierocis, soma) — autora izvēle.
# Cikla sākumā un beigās līkne saplūst ar spēles soli (atraušanās un pieskāriena vieta atkarīga no ātruma), lai pēda neslīd.
const RUN_SWING := [Vector3(-0.277,0.024,-0.16),Vector3(-0.414,0.058,-0.47),Vector3(-0.519,0.103,-0.93),Vector3(-0.610,0.194,-1.29),Vector3(-0.674,0.306,-1.56),Vector3(-0.695,0.424,-1.83),Vector3(-0.672,0.533,-2.04),Vector3(-0.608,0.620,-2.16),Vector3(-0.508,0.685,-2.21),Vector3(-0.398,0.719,-2.17),Vector3(-0.298,0.701,-2.10),Vector3(-0.215,0.654,-1.95),Vector3(-0.150,0.566,-1.67),Vector3(-0.055,0.451,-1.32),Vector3(0.075,0.350,-0.93),Vector3(0.199,0.264,-0.51),Vector3(0.312,0.188,-0.17),Vector3(0.387,0.133,0.06),Vector3(0.400,0.091,0.14),Vector3(0.344,0.053,0.09),Vector3(0.237,0.023,-0.03)]
const LEG := 0.86
const RUN_AMP_JOG := 0.5
const RUN_AMP_SPRINT := 0.8

static func run_swing(v: float) -> Vector3:
	var at := clampf(v,0.0,1.0)*float(RUN_SWING.size()-1)
	var index := mini(int(at),RUN_SWING.size()-2)
	return RUN_SWING[index].lerp(RUN_SWING[index+1],at-float(index))

# Cik liela daļa gaitas ir skrējiens (0 — iešana, 1 — skrējiens).
static func run_share(speed: float) -> float:
	return smoothstep(WALK_TOP,RUN_FROM,speed)

# Ceļš metros, ko tēls veic vienā pilnā ciklā (divos soļos).
static func cycle(speed: float, crouch: bool = false, prone: bool = false) -> float:
	if prone: return PRONE_CYCLE
	if crouch: return CROUCH_CYCLE
	return lerpf(1.0+0.22*speed,0.55+0.5*speed,run_share(speed))

# Cikla daļa, kurā viena pēda ir uz zemes.
static func contact(speed: float, crouch: bool = false) -> float:
	if crouch: return 0.60
	return lerpf(0.62,lerpf(0.36,0.28,clampf((speed-JOG)/(SPRINT-JOG),0,1)),run_share(speed))

# Potītes stāvoklis cikla brīdī t (0..1): x — pa kustības virzienu no gurna (+ uz priekšu), y — pacēlums,
# z — pēdas slīpums radiānos (+ purngals uz augšu, - purngals uz leju).
static func foot(speed: float, crouch: bool, t: float) -> Vector3:
	var run := 0.0 if crouch else run_share(speed)
	var on_ground := contact(speed,crouch)
	var ground := on_ground*cycle(speed,crouch)
	# Pēda veļas no papēža uz purngalu, tāpēc potīte veic mazāku ceļu nekā zeme zem tās.
	var roll := minf(lerpf(0.12,0.17,run),0.2*ground)
	var span := ground-roll
	var front := span*lerpf(0.46,0.30,run)
	var back := span-front
	var rise := lerpf(0.05,0.11,run)
	var toe_down := lerpf(0.55,0.75,run)
	var toe_up := lerpf(0.30,0.08,run)
	if crouch:
		rise = 0.03; toe_down = 0.3; toe_up = 0.1
	if t<on_ground:
		var u := t/on_ground
		var flat := front-minf(u,0.75)*ground
		var along := flat if u<0.75 else lerpf(flat,-back,(u-0.75)/0.25)
		return Vector3(along,rise*smoothstep(0.70,1.0,u),toe_up*(1.0-smoothstep(0.0,0.18,u))-toe_down*smoothstep(0.65,1.0,u))
	var v := (t-on_ground)/(1.0-on_ground)
	var lift := 0.075 if crouch else lerpf(0.07,lerpf(0.22,0.32,clampf((speed-JOG)/(SPRINT-JOG),0,1)),run)
	var height := rise*(1.0-smoothstep(0.0,0.35,v))+lift*sin(PI*pow(v,lerpf(1.0,0.75,run)))
	# Skrienot celis iznes pēdu priekšā tālāk par piezemēšanās vietu un pirms pieskāriena pavelk atpakaļ.
	var reach := lerpf(0.04,0.20,run)*sin(PI*pow(v,1.6))
	var plain := Vector3(lerpf(-back,front,smoothstep(0.0,1.0,v))+reach,height,toe_up*smoothstep(0.75,1.0,v)-toe_down*(1.0-smoothstep(0.0,0.5,v)))
	if run<=0.0: return plain
	# Skrienot pēdas ceļš gaisā ir pēc parauga: papēdis ceļas augstu aiz gurna, celis iznes pēdu priekšā.
	var amp := lerpf(RUN_AMP_JOG,RUN_AMP_SPRINT,clampf((speed-JOG)/(SPRINT-JOG),0,1))
	var shape := run_swing(v)
	var start := 1.0-smoothstep(0.0,0.15,v)
	var along := lerpf(lerpf(shape.x*LEG,-back,1.0-smoothstep(0.0,0.3,v)),front,smoothstep(0.75,1.0,v))
	var fast := Vector3(along,shape.y*LEG*amp+rise*start,lerpf(shape.z*amp,-toe_down,start))
	fast.z = lerpf(fast.z,toe_up,smoothstep(0.9,1.0,v))
	return plain.lerp(fast,run)

# Rumpja noliekums uz priekšu radiānos: ejot gandrīz taisni, skrienot jo ātrāk, jo vairāk.
static func lean(speed: float) -> float:
	return lerpf(0.04,0.20,run_share(speed))+0.15*smoothstep(JOG,SPRINT,speed) # skrienot ap 11°, sprintā ap 20° (paraugā skrējējs gandrīz taisns)

# 0.99.34 elpošana (art.gd animate()): x — krūšu noliekums (rad), y — plecu pacēlums (rad). Iegurni neaiztiek, lai stāvošam
# tēlam balsts paliek stabils. Biežums un lielums — autora izvēle (lietotāja atsūtītie uzlabojumi).
static func breath(clock: float, speed: float, aiming: bool) -> Vector2:
	var effort := clampf(speed/SPRINT,0.0,1.0)
	var rate := 2.4 if aiming else lerpf(1.55,3.2,effort)
	var amp := 0.011 if aiming else lerpf(0.018,0.026,effort)
	var wave := sin(clock*rate)
	return Vector2(wave*amp,(0.5+0.5*wave)*amp*1.4)

# 0.99.34 kaujas stāja (character_pose.gd foot_target()): stāvot uz vietas un tēmējot vai pietupienā pēdas nedaudz
# izvērstas — labā atpakaļ un uz āru, kreisā uz priekšu. x — uz sāniem, z — pa tēla garenasi (+ atpakaļ), metros.
static func stance_offset(side: String, crouch: bool, aiming: bool) -> Vector3:
	if not crouch and not aiming: return Vector3.ZERO
	var right := side=="R"
	if crouch: return Vector3(0.05 if right else -0.03,0.0,0.14 if right else -0.10)
	return Vector3(0.04 if right else -0.02,0.0,0.11 if right else -0.07)

# Iegurņa nobīde tēla telpā (x — uz sāniem, y — uz augšu) cikla brīdī turn (0..1).
static func pelvis_shift(speed: float, crouch: bool, turn: float) -> Vector3:
	var run := 0.0 if crouch else run_share(speed)
	var on_ground := contact(speed,crouch)
	# Ejot iegurnis ir viszemāk, kad abas pēdas uz zemes; skrienot — atbalsta vidū.
	var lowest := lerpf(0.0,on_ground*0.5,run)
	var drop := lerpf(0.045,0.050,run)+lerpf(0.018,0.035,run)*cos(2.0*TAU*(turn-lowest))
	if crouch: drop *= 0.4
	var sway := -lerpf(0.022,0.008,run)*cos(TAU*(turn-on_ground*0.5))
	return Vector3(sway,-drop,0)

# Iegurņa pagrieziens ap vertikālo asi (+ labā puse uz priekšu) un sasvēršanās (+ labā puse uz leju).
static func pelvis_turn(speed: float, crouch: bool, turn: float) -> Vector2:
	var run := 0.0 if crouch else run_share(speed)
	return Vector2(-lerpf(0.09,0.16,run)*cos(TAU*turn),lerpf(0.035,0.05,run)*cos(TAU*(turn-contact(speed,crouch)*0.5)))

# Brīvas rokas plaukstas nobīde tēla telpā: roka vēzējas pretēji tās pašas puses kājai, skrienot elkonis saliekts.
static func arm_swing(speed: float, turn: float, left: bool) -> Vector3:
	var run := run_share(speed)
	var wave := cos(TAU*turn)*(1.0 if left else -1.0)
	return Vector3((0.07 if left else -0.07)*run,lerpf(0.0,0.18,run)+lerpf(0.02,0.06,run)*absf(wave),lerpf(0.0,-0.16,run)+lerpf(0.21,0.22,run)*wave)

extends "res://scripts/scenario.gd"
# Kabiles pagastmājas ieņemšana, 1945. gada 24. decembris (0.99.23).
# Kas zināms (missions.json "plan_text", avoti LNPA un LSM): ap 20 partizānu (F. Kārkliņa grupa); pārgriež telefona vadus,
# bloķē ceļus, ieņem izejas pozīcijas ap 300 m no centra; trieciengrupa izgāž logus ar rāmjiem un ieņem milicijas telpas,
# pārējie iet uz 2. stāvu, kur guļ Kuldīgas iznīcinātāju bataljona Kabiles vads; granātas nelieto — blakus dzīvo rakstveža
# ģimene; paņem ieročus, dokumentus un rakstāmmašīnas, atbrīvo apcietinātos, virs ēkas izkar karogu; ciems partizānu rokās
# līdz tumsai; pēc tumsas no Kuldīgas puses piebrauc auto ar čekistiem, kaujā neiesaistās. Pretinieks naktī ēkā — ap 25
# bruņotu miliču un iznīcinātāju; VDTK izziņā 4 krituši, 4 ievainoti.
# Spēles iecere (avotos nav): grupu sastāvs un iesaukas (roster), sākuma laiks 05.40, kā 25 aizstāvji sadalīti pa stāviem
# (10 miliču 1. stāvā, 15 iznīcinātāju — „Kabiles vads” — mansardā), kurš guļ un kurš dežurē, ieroči (miliči — šautenes un
# trīs PPŠ, iznīcinātāji — puse ar MP 40, Bambala ziņa par vācu automātiem), apcietināto skaits (2), rakstveža ģimene (2),
# auto ceļš un apstāšanās vieta, nometnes virziens (ziemeļrietumi), visi laiki un attālumi zemāk.
# 0.99.24: aizstāvju ir 25, kā avotos (0.99.23 bija samazināts līdz 16).
const EXTRA_GUARDS := 21
# Sargu modeļi pēc numura: 0 — iznīcinātājs (art.gd), 1..5 — čekistu modelis; papildu sargi 6..26 pēc šī saraksta.
const EXTRA_CASTS := ["istrebikelis","istrebikelis","istrebikelis","istrebikelis","istrebikelis","istrebikelis","istrebikelis",
	"istrebikelis","istrebikelis","istrebikelis","istrebikelis","istrebikelis","istrebikelis","istrebikelis",
	"cekists","cekists","cekists","cekists","cekists","cekists","cekists"]
const MILITIA := [1,2,3,4,5,20,21,22,23,24] # čekistu modelis milicijas formā (wardrobe.gd militia()), 1. stāvā
const DESTROYERS := [0,6,7,8,9,10,11,12,13,14,15,16,17,18,19] # iznīcinātāji civilā, mansardā
const SCOUTS := [25,26]           # čekisti auto no Kuldīgas puses
# Aizstāvju vietas pagastmājas koordinātēs (pagastmaja.gd: x gar fasādi, z uz ceļa pusi; y — stāvs 0/1). Vietas izvēlētas
# starp mēbelēm (pagastmaja.gd furnish()) un ārpus kāpņu atveres mansardā (x −7,7…−6,5; z −3,2…2,8).
# [x, stāvs, z, nomodā?, ierocis]
const POSTS := {
	# 1. stāvs — milicija (10)
	1:[-1.8,0,2.7,true,"ppsh"],    # dežurants pie galda milicijas kabinetā
	2:[-3.6,0,4.6,false,"mosin"],
	3:[-0.8,0,1.0,false,"mosin"],
	4:[-3.8,0,2.2,false,"ppsh"],
	20:[-2.8,0,5.5,false,"mosin"],
	21:[-1.0,0,5.6,false,"mosin"],
	22:[-3.0,0,0.8,false,"ppsh"],
	5:[-9.3,0,3.9,true,"mosin"],   # postenis gaitenī pie ārdurvīm
	23:[-9.5,0,-4.2,false,"mosin"],
	24:[-9.6,0,-1.5,false,"mosin"],
	# Mansards — iznīcinātāju vads (15)
	0:[-8.2,1,3.4,true,"mp40"],    # 2. stāva gaitenis pie kāpnēm
	6:[-4.2,1,2.9,false,"mp40"],   # gultas guļamtelpā
	7:[-2.45,1,2.9,false,"mosin"],
	8:[-0.7,1,2.9,false,"mp40"],
	9:[1.05,1,2.9,false,"mosin"],
	10:[-4.2,1,-2.9,false,"mp40"],
	11:[-2.45,1,-2.9,false,"mosin"],
	12:[-0.7,1,-2.9,false,"mosin"],
	15:[1.05,1,-2.9,false,"mp40"],
	16:[-3.33,1,2.9,false,"mosin"], # uz grīdas starp gultām
	17:[-1.58,1,-2.9,false,"mp40"],
	18:[-8.2,1,-1.0,false,"mosin"], # gaitenī
	13:[1.8,1,-0.6,true,"mp40"],   # pie krāsns
	14:[-2.0,1,1.0,false,"mp40"],  # uz grīdas guļamtelpas ejā (0.99.35: mansarda labajā galā tagad rakstveža dzīvoklis)
	19:[0.2,1,-1.0,false,"mosin"]}
const BUNK_TOP := 0.56 # matrača virsa (pagastmaja.gd BED_TOP)
const BUNK_X := [-4.2,-2.45,-0.7,1.05] # gultu vietas (pagastmaja.gd furnish())
const START_KABILE := -758062800.0-1200.0 # 24.12.1945. 05.40 MSK (06.00 = -758062800, game.gd)
const DUSK := -758062800.0+42300.0        # 17.45 MSK: tumsa 17.41 (missions.json, saule)
const ASSAULT_LIMIT := 150.0*60.0         # līdz 08.10 pagastmājai jābūt ieņemtai (spēles iecere)
const NIGHT_LIMIT := 90.0*60.0            # pēc tumsas — līdz 19.15 jāatiet
# Vietas kartes metros (site.gd from_map()): sākums ZA, vadi un bloķēšanas posteņi uz ceļiem (kabile.json "main").
const KAB_START_M := Vector2(250,160)
const WIRE_KULDIGA_M := Vector2(-149,4)
const WIRE_SABILE_M := Vector2(50,-154)
const BLOCK_M := {"Bloķētāji — Kuldīgas ceļš":Vector2(-399.9,7.5),"Bloķētāji — Sabiles ceļš":Vector2(53.4,-408.4),"Bloķētāji — Rendas ceļš":Vector2(125.4,416.0)}
const CAMP_M := Vector2(-410,620)
const CAR_LINE_M := [Vector2(-700,50),Vector2(-632,37),Vector2(-583,28),Vector2(-519,-1),Vector2(-470,-1)]
const CUT_TIME := 15.0
const CUT_REACH := 3.5
const BLOCK_WAIT := 480.0
const UPPER_DELAY := 12.0
const WINDOW_WAIT := 1.5
const SURRENDER_AFTER := 420.0
const HOLD_PAUSE := 15.0
const CAR_DELAY := 20.0
const CAR_SPEED := 7.0
const CAR_STAY := 40.0
const CAR_TIMEOUT := 240.0
const OBJ_REACH := 1.8
const GRENADE_REACH := 15.0
const GRENADE_PENALTY := 50
const KAB_GROUPS := {"Vadu griezēji":"vadu griezēji","Bloķētāji — Kuldīgas ceļš":"bloķētāji, Kuldīgas ceļš","Bloķētāji — Sabiles ceļš":"bloķētāji, Sabiles ceļš","Bloķētāji — Rendas ceļš":"bloķētāji, Rendas ceļš","Trieciengrupa":"trieciengrupa","Otrā stāva grupa":"otrā stāva grupa","Uguns atbalsts":"uguns atbalsts"}
# 0.99.25 (lietotāja iecere, pietuvinot VDTK izziņai — 4 krituši): pamodušies aizstāvji skrien pie ielas puses logiem un šauj;
# uguns atbalsts (MG 34 un snaiperis) 50–60 m pretī fasādei viņus apklusina; kad krituši HIDE_AFTER, pārējie palien zem
# gultām un galdiem, un tos saņem gūstā, kad partizāns pienāk klāt (CAPTURE_REACH). Skaitļi — spēles iecere.
const HIDE_AFTER := 4
const CAPTURE_REACH := 2.5
const TO_WINDOW := 2.5      # m/s — cik ātri pamodies aizstāvis tiek pie loga
const WINDOW_SHOOTERS := 6  # ielas puses logi: 1. stāvā 3, jumta logi 3
# 0.99.26 (lietotāja iecere): vispirms uguns atbalsts apklusina logus, tikai tad trieciengrupa iet pie logiem — uz to vairs
# neviens nešauj, visi zem gultām, skapī, zem galdiem. Ja FIRE_LIMIT sekundēs logi nav apklusuši, aizstāvji paslēpjas tik un tā.
# Gūstekņus nostāda pie ēkas aizmugurējās sienas; kritušos izvelk un noliek ārā pie ārdurvīm. Ložmetējniekam ir pārinieks,
# kas padod lentu (FEED_*); ja ložmetējnieks krīt, ložmetēju paņem pārinieks.
const FIRE_LIMIT := 60.0
const LINE_AFTER := 3.0     # tik ilgi pēc saņemšanas gūstā, līdz gūsteknis stāv pie sienas
const DRAG_EVERY := 4.0     # ik pēc tik sekundēm iznes vienu kritušo
const FEED_BELOW := 100     # kad ložmetējam paliek mazāk patronu, pārinieks padod lentu
const FEED_BELT := 250      # vienā reizē (lentu kārbas pēc MG 34 apgādes — vienkāršots)
# Paslēptuves (pagastmaja.gd furnish()): [x, stāvs, z, veids] — "galds" (tup zem galda), "skapis" (iekšā, neredzams).
const HIDE_PLACES := [[-1.8,0,3.6,"galds"],[0.45,0,1.6,"skapis"],[4.6,0,2.4,"galds"],[7.0,0,2.4,"galds"]]
const TIMES := {"rits":{"title":"05.40 (agrs rīts, tumsa)","unix":START_KABILE}}
# Logi, pa kuriem ielaužas trieciengrupa (pagastmaja.gd FRONT_WINDOWS/BACK_WINDOWS; pa diviem vīriem): [x, priekšā?, vietas iekšā].
const ENTRY := [[-4.2,true,[Vector2(-3.5,3.0),Vector2(-3.0,5.0)]],[-0.4,true,[Vector2(-0.8,3.2),Vector2(-2.0,1.5)]],
	[-9.7,true,[Vector2(-9.0,2.0),Vector2(-8.6,-1.5)]],[-9.0,false,[Vector2(-9.3,-4.5),Vector2(-5.8,-4.6)]]]
const UPPER_SPOTS := [Vector3(-3.5,1,0.0),Vector3(-1.5,1,0.4),Vector3(0.5,1,-0.4),Vector3(2.0,1,0.8)]
# Ceļu tīkls ēkā (vietējās koordinātēs, y — stāvs): pa šiem punktiem iet savējie un atbrīvotie (ally.gd direct).
const NODES := {"out":Vector3(-6.8,0,7.7),"front_in":Vector3(-6.8,0,5.1),"hall_front":Vector3(-8.9,0,3.5),"hall_mid":Vector3(-9.3,0,0.0),
	"hall_back":Vector3(-8.9,0,-3.6),"mil_out":Vector3(-5.8,0,3.0),"mil_in":Vector3(-4.2,0,3.0),"mil":Vector3(-2.0,0,2.4),
	"ar_out":Vector3(-5.8,0,-3.0),"ar_in":Vector3(-4.2,0,-3.0),"ar":Vector3(-2.0,0,-2.4),"stair_low":Vector3(-7.1,0,3.4),
	"stair_high":Vector3(-7.1,1,-3.9),"landing":Vector3(-5.8,1,-3.9),"bed_out":Vector3(-5.8,1,0.0),"bed_in":Vector3(-4.2,1,0.0),
	"bed":Vector3(-1.0,1,0.0),"dz_out":Vector3(2.2,1,0.0),"dz_in":Vector3(3.8,1,0.0),"dz":Vector3(5.8,1,0.0),
	"kanc_out":Vector3(0.2,0,OFFICE_Z),"kanc_in":Vector3(1.8,0,OFFICE_Z),"kanc_mid":Vector3(2.6,0,1.2),"kanc":Vector3(8.4,0,1.2)}
const LINKS := [["out","front_in"],["front_in","hall_front"],["front_in","mil_out"],["front_in","stair_low"],["hall_front","hall_mid"],
	["hall_mid","hall_back"],["hall_back","ar_out"],["hall_front","mil_out"],["mil_out","mil_in"],["mil_in","mil"],["ar_out","ar_in"],
	["ar_in","ar"],["mil","ar"],["stair_low","stair_high"],["stair_high","landing"],["landing","bed_out"],["bed_out","bed_in"],
	["bed_in","bed"],["bed","dz_out"],["dz_out","dz_in"],["dz_in","dz"],["mil","kanc_out"],["kanc_out","kanc_in"],["kanc_in","kanc_mid"],["kanc_mid","kanc"]]
const OFFICE_Z := 3.4 # pagastmaja.gd OFFICE_DOOR
# Uzdevumu vietas (vietējās koordinātēs): ieroču statne, apcietināto telpas durvis, kancelejas plaukts, karogs virs ārdurvīm.
const RACK := Vector3(-4.0,0,1.6)
const CELL_DOOR := Vector3(-5.8,0,-3.0)
const SHELF := Vector3(9.0,0,1.6) # 0.99.35: kanceleja 1. stāvā
const FLAG_SPOT := Vector3(-6.8,0,7.7)
const PRISONERS := [Vector3(-3.0,0,-3.2),Vector3(-0.6,0,-3.0)]
const FAMILY := [Vector3(5.6,1,0.4),Vector3(6.6,1,-1.4)] # 0.99.35: dzīvoklis mansardā
const TASK_TITLES := {"weapons":"paņemt ieročus no statnes","prisoners":"atbrīvot apcietinātos","documents":"paņemt dokumentus un rakstāmmašīnas","flag":"izkārt Latvijas karogu"}

var hall: RefCounted # pagastmaja.gd
const PhoneLines := preload("res://scripts/phone_lines.gd")
const WireCutter := preload("res://scripts/wire_cutter.gd")
var phones: Node3D      # telefona stabi un vadi (phone_lines.gd), uzbūvēti vienreiz
var cut_by := {}        # līnija -> tēls, kas pašlaik griež (rīks rokās)
var spots := {}         # sarga numurs -> globālā vieta (nomodā)
var wake_at := {}       # sarga numurs -> pulkstenis, kad pieceļas
var awake := {}
var cut := {"kuldiga":false,"sabile":false}
var cut_clock := {"kuldiga":0.0,"sabile":0.0}
var climbs := {}       # 0.99.37: kāpējs stabā — instance_id -> {"who","line","h","then"} (pose_cutters())
var fetch := {}        # 0.99.37: līnija -> {"who","corpse"} — savējais iet pēc kritušā griezēja knaiblēm (fetch_cutters())
var entry := {}         # kaujinieka instance_id -> {"window","step","clock","spot"}
var upper_sent := false
var tasks := {"weapons":false,"prisoners":false,"documents":false,"flag":false}
var task_clock := {"weapons":0.0,"prisoners":0.0,"documents":0.0,"flag":0.0}
var task_runner := {}   # uzdevums -> kaujinieks, kas uz to aizsūtīts
var pending := {}       # kaujinieka instance_id -> nākamais mērķis ārā (pēc iziešanas no ēkas)
var taken := false      # pagastmāja ieņemta (visi aizstāvji izsisti, aizbēguši vai padevušies)
var surrendered := 0
var day_passed := false
var van_state := ""     # "", "drive", "stop", "back", "gone", "wrecked"
var car_clock := 0.0
var car_run := 0.0
var car_line: Array[Vector3] = []
var car_health := 0
var grenades_near := 0
var prisoners: Array = []
var family: Array = []
var flag_node: Node3D
var home_spots := {}    # sarga numurs -> vieta, kur viņš gulēja (tur arī paslēpjas)
var window_job := {}    # sarga numurs -> {"window","at","clock"} — skrien pie loga
var at_window := {}     # sarga numurs -> logs, pie kura šauj
var hidden_all := false
var taken_clock := 0.0
var fleeing: Array = []   # sargu numuri, kas mēģināja bēgt pa aizmugurējo logu
const FLEE_TRIES := 2
const FLEE_DELAY := 4.0 # s pēc pamošanās: apģērbjas, sameklē logu — spēles iecere     # lietotāja iecere: „divi var kā reiz krist, mēģinot bēgt”
var captured := {}      # sarga numurs -> true
var lined := {}         # sarga numurs -> true: stāv pie sienas
var dragged := {}       # sarga numurs -> true: kritušais iznests ārā
var drag_clock := 0.0
var captured_at := {}   # sarga numurs -> pulkstenis, kad saņemts gūstā
var assault_ordered := false
var feeder: Node = null # ložmetējnieka pārinieks
var progress := {}      # kaujinieka instance_id -> [labākais attālums līdz mērķim, pulkstenis, mērķa x]
const STUCK_AFTER := 15.0

func _init() -> void:
	ID = "kabile"
	TITLE = "Kabiles ieņemšana"
	TEAM = 20
	dress_team = false

# --- Vietas ---

func local_global(local: Vector3) -> Vector3:
	return hall.holder.to_global(Vector3(local.x,(hall.FLOOR1 if local.y>0.5 else hall.FLOOR0)+0.05,local.z))

func upper(point: Vector3) -> bool:
	return hall.holder.to_local(point).y>(hall.FLOOR0+hall.FLOOR1)*0.5

func inside(point: Vector3) -> bool:
	var local: Vector3 = hall.holder.to_local(point)
	return absf(local.x)<hall.LENGTH*0.5 and absf(local.z)<hall.DEPTH*0.5 and local.y>-1.0

# Ceļš ēkā: no tuvākā punkta tajā pašā stāvā un telpā līdz mērķim (meklēšana platumā pa LINKS).
func node_room(key: String) -> String:
	var at: Vector3 = NODES[key]
	return hall.room_of(Vector3(at.x,0,at.z),at.y>0.5)

# Ārā ap ēku: apvidus režģis pagastmājas sienas nezina, tāpēc ap to iet pa stūriem 2,5 m no sienām (taisnes, kas ēku nešķērso).
func clear_line(a: Vector2, b: Vector2) -> bool:
	var block := Rect2(-hall.LENGTH*0.5-0.3,-hall.DEPTH*0.5-0.3,hall.LENGTH+0.6,hall.DEPTH+0.6)
	for step in range(25):
		if block.has_point(a.lerp(b,float(step)/24.0)): return false
	return true

func ring_route(a: Vector2, b: Vector2) -> Array:
	if clear_line(a,b): return []
	var x: float = hall.LENGTH*0.5+2.5
	var z: float = hall.DEPTH*0.5+2.5
	var corners := [Vector2(-x,-z),Vector2(x,-z),Vector2(x,z),Vector2(-x,z)]
	var best: Array = []
	var best_length := INF
	for first in range(4):
		if not clear_line(a,corners[first]): continue
		for turn in [1,-1]:
			var points: Array = [corners[first]]
			var at := first
			for step in range(4):
				if clear_line(corners[at],b): break
				at = (at+turn+4)%4
				points.append(corners[at])
			if not clear_line(points.back(),b): continue
			var length: float = a.distance_to(points[0])+points.back().distance_to(b)
			for index in range(points.size()-1): length += points[index].distance_to(points[index+1])
			if length<best_length: best_length = length; best = points
	return best

# Punkti no vietas ārā līdz mērķim ārā (abi globāli): tālu — pa apvidus režģi līdz pirmajam stūrim, tad ap ēku.
func outside_route(from: Vector3, to: Vector3) -> Array[Vector3]:
	var a: Vector3 = hall.holder.to_local(from)
	var b: Vector3 = hall.holder.to_local(to)
	var ring := ring_route(Vector2(a.x,a.z),Vector2(b.x,b.z))
	var out: Array[Vector3] = []
	var first: Vector3 = to if ring.is_empty() else ground(hall.holder.to_global(Vector3(ring[0].x,0,ring[0].y)))
	if Vector2(first.x-from.x,first.z-from.z).length()>12.0: out.append_array(game.landscape.path(from,first))
	for corner in ring: out.append(ground(hall.holder.to_global(Vector3(corner.x,0,corner.y))))
	out.append(to)
	return out

func approach(ally: Node, to: Vector3, speed: float = 2.8) -> void:
	var points := outside_route(ally.position,to)
	ally.go(to,speed)
	ally.route = points
	ally.route_goal = ally.goal
	ally.direct = true

func indoor_route(from: Vector3, to_local: Vector3) -> Array[Vector3]:
	var local: Vector3 = hall.holder.to_local(from)
	var up: bool = local.y>(hall.FLOOR0+hall.FLOOR1)*0.5
	var outside: bool = not inside(from)
	var room: String = "" if outside else hall.room_of(Vector3(local.x,0,local.z),up)
	var start := ""
	var best := INF
	for key in NODES:
		var at: Vector3 = NODES[key]
		if outside and key!="out": continue
		if not outside and ((at.y>0.5)!=up or (node_room(key)!=room and not room.is_empty())): continue
		var gap := Vector2(at.x-local.x,at.z-local.z).length()
		if gap<best: best = gap; start = key
	if start.is_empty(): start = "out" if outside else "hall_mid"
	var finish := ""
	best = INF
	var goal_room: String = hall.room_of(Vector3(to_local.x,0,to_local.z),to_local.y>0.5)
	for key in NODES:
		var at: Vector3 = NODES[key]
		if (at.y>0.5)!=(to_local.y>0.5): continue
		if FLAG_SPOT.is_equal_approx(to_local) and key!="out": continue
		if not FLAG_SPOT.is_equal_approx(to_local) and node_room(key)!=goal_room: continue
		var gap := Vector2(at.x-to_local.x,at.z-to_local.z).length()
		if gap<best: best = gap; finish = key
	if finish.is_empty(): finish = start
	var came := {start:""}
	var queue: Array = [start]
	while not queue.is_empty():
		var key: String = queue.pop_front()
		if key==finish: break
		for link in LINKS:
			for side in [0,1]:
				if link[side]==key and not came.has(link[1-side]):
					came[link[1-side]] = key
					queue.append(link[1-side])
	var keys: Array = []
	var step := finish
	while not step.is_empty() and came.has(step):
		keys.push_front(step)
		step = came[step]
	var out: Array[Vector3] = []
	if outside: out = outside_route(from,local_global(NODES.out))
	for key in keys: out.append(local_global(NODES[key]))
	out.append(local_global(to_local))
	return out

func walk_inside(ally: Node, to_local: Vector3, speed: float = 2.2) -> void:
	var points := indoor_route(ally.position,to_local)
	ally.go(points.back(),speed)
	ally.route = points
	ally.route_goal = ally.goal
	ally.direct = true

# --- Sākums ---

func start(chosen: String) -> bool:
	roster = read_roster()
	var valid := false
	for item in selectable_roles(): valid = valid or item.iesauka==chosen
	if roster.is_empty() or not valid or game.site!=ID or game.landscape.get("hall")==null: return false
	hall = game.landscape.hall
	starting = true
	clear()
	game.reset_mission()
	starting = false
	running_id = ID
	role = chosen
	rng.seed = 19451224
	phase = 0; phase_clock = 0.0; clock = 0.0
	alarm = false; alarm_clock = 0.0; reinforced = false; abandon = false
	fallen.clear(); guard_timers.clear(); contacts.clear(); sightings.clear(); spotted.clear(); threats.clear(); fire_log.clear()
	friendly = ""; bound_clock = 0.0; bound_turn = 0
	for key in losses: losses[key] = 0
	sight.game = game
	cut = {"kuldiga":false,"sabile":false}; cut_clock = {"kuldiga":0.0,"sabile":0.0}
	climbs.clear(); fetch.clear()
	entry.clear(); upper_sent = false; pending.clear(); taken = false; surrendered = 0; day_passed = false
	for key in tasks: tasks[key] = false; task_clock[key] = 0.0
	task_runner.clear()
	van_state = ""; car_clock = 0.0; car_run = 0.0; grenades_near = 0
	wake_at.clear(); awake.clear(); spots.clear()
	home_spots.clear(); window_job.clear(); at_window.clear(); captured.clear(); hidden_all = false
	lined.clear(); dragged.clear(); captured_at.clear(); drag_clock = 0.0; assault_ordered = false; feeder = null
	post_stage = ""; post_clock = 0.0; release_queue.clear(); walkers.clear(); pile_at = Vector3.INF; fleeing.clear(); taken_clock = 0.0
	for gun in gun_pile:
		if is_instance_valid(gun): gun.queue_free()
	gun_pile.clear()
	hall.mend()
	posts = {"start":free_spot(at_map(KAB_START_M)),"wire_kuldiga":free_spot(at_map(WIRE_KULDIGA_M)),"wire_sabile":free_spot(at_map(WIRE_SABILE_M)),"camp":free_spot(at_map(CAMP_M))}
	build_phone_lines()
	phones.reset()
	cut_by.clear()
	posts["wire_kuldiga"] = free_spot(phones.stand("kuldiga"))
	posts["wire_sabile"] = free_spot(phones.stand("sabile"))
	for group in BLOCK_M: posts[group] = free_spot(at_map(BLOCK_M[group]))
	var front: Vector3 = hall.holder.global_basis*Vector3(0,0,1)
	# Izejas vieta aiz ēkas: aiz pagastmājas ir grava (Graviņas), tāpēc ņem vietu ap 30–50 m, kas ir vienā līmenī ar ēku.
	var side: Vector3 = hall.holder.global_basis*Vector3(1,0,0)
	var level: float = hall.holder.global_position.y
	var stage: Vector3 = hall.holder.global_position-front*40.0
	for back in [30.0,40.0,50.0]:
		for across in [-30.0,-20.0,-10.0,0.0,10.0,20.0,30.0]:
			var spot: Vector3 = hall.holder.global_position-front*back+side*across
			if absf(game.landscape.height_at(spot.x,spot.z)-level)<absf(game.landscape.height_at(stage.x,stage.z)-level): stage = spot
	posts["stage"] = free_spot(stage)
	var clock_start := Time.get_ticks_msec()
	game.landscape.build_sneak(hall.holder.global_position) # 0.99.36: kuras vietas redz no pagastmājas — pa tām nezogas
	print("Kabile: redzamības karte %d ms" % (Time.get_ticks_msec()-clock_start))
	posts["yard"] = free_spot(local_global(FLAG_SPOT)+front*8.0)
	posts["support"] = support_spot()
	# Nogriezēji (vadu griezēji pēc vadu pārgriešanas): aiz ēkas abos sānos ~35 m, apšauda tos, kas bēg pa aizmugures logiem.
	posts["cutoff_kuldiga"] = cutoff_spot(-1.0)
	posts["cutoff_sabile"] = cutoff_spot(1.0)
	car_line.clear()
	for point in CAR_LINE_M: car_line.append(at_map(point))
	game.weather.load_mission(ID)
	moment = "rits"
	start_unix = START_KABILE
	game.weather.restore({"timestamp":start_unix,"snow_cover":game.landscape.SNOW_COVER,"wetness":0.0,"time_scale":1.0})
	game.weather.deadline = start_unix+ASSAULT_LIMIT
	game.dog.set_physics_process(false)
	game.dog.hide()
	place_defenders()
	game.squad.presence.reset()
	spawn_team()
	spawn_people()
	build_flag()
	equip(chosen_member().ieroci[0],-1)
	# Vadu griezējiem līdzi griezējs: pie sāna un mugursomas sarakstā (kit.gd extra_items).
	WireCutter.detach(game.player.model)
	game.kit.extra_items = [["Vadu griezējs (knaibles)",1.6],["Kāpšļi (stabā kāpšanai)",1.8]] if role_group=="Vadu griezēji" else []
	if role_group=="Vadu griezēji": WireCutter.attach(game.player.model)
	game.player.position = posts.start
	game.player.yaw = atan2(-(hall.holder.global_position.x-posts.start.x),-(hall.holder.global_position.z-posts.start.z))
	game.player.apply_camera()
	game.debrief.mission = ID
	game.debrief.reset()
	game.spectator.friends = allies
	guide = marker(Color(0.94,0.85,0.63,0.55))
	leader_mark = marker(Color(0.70,0.90,0.66,0.60))
	order_isolation()
	game.message("%s. Tu esi „%s” (%s). Ciems jāizolē; uzbrukums pēc „Kārkļa” svilpes." % [TITLE,role,role_place()])
	return true

func arm_guard(guard: Node, kind: String) -> void:
	arm(guard,kind)
	guard.refill_ammo()

# Aizstāvji savās vietās: dežuranti stāv, pārējie guļ (gultās mansardā, 1. stāvā — uz grīdas); līdz trauksmei nekustas.
func place_defenders() -> void:
	saved_routes.clear()
	for guard in game.guards: saved_routes.append(guard.route.duplicate())
	for index in range(game.guards.size()):
		var guard = game.guards[index]
		guard.free_range = true
		guard.hold_at = Vector3.INF
		guard.riding = false
		guard.march_speed = 0.0
		guard.path_points.clear()
		if guard.routed or guard.cowering: guard.come_back() # iepriekšējā misijas reizē bēga vai slēpās
		guard.model.remove_meta("hands_on_wall")
		guard.morale_roll = 1.0 # ēkā nebēg pa durvīm prom (guard.gd waver()): bēg tikai FLEE_TRIES pa logu, pārējie paslēpjas
		if index in MILITIA and guard.model.get_meta("outfit","")!="milicija": game.art.wardrobe.militia(guard.model)
		if POSTS.has(index) and not guard.model.has_meta("night_outfit"): night_clothes(index,guard)
		if SCOUTS.has(index):
			arm_guard(guard,"ppsh")
			guard.set_physics_process(false)
			guard.hide()
			guard.collision_layer = 0
			guard.position = car_line[0]
			continue
		if not POSTS.has(index): continue
		var post: Array = POSTS[index]
		var local := Vector3(post[0],post[1],post[2])
		arm_guard(guard,str(post[4]))
		var at: Vector3 = local_global(local)
		spots[index] = at
		home_spots[index] = at
		var still: Array[Vector3] = [at]
		guard.route = still
		guard.waypoint = 0
		guard.show()
		guard.collision_layer = 4
		guard.facing = (hall.holder.global_basis*Vector3(0,0,1)) if index!=13 else -(hall.holder.global_basis*Vector3(1,0,0))
		if bool(post[3]):
			awake[index] = true
			guard.position = at
			guard.set_physics_process(true)
			guard.model.set_meta("prone",false)
		else:
			awake[index] = false
			var bunk: bool = int(post[1])==1 and absf(absf(float(post[2]))-2.9)<0.01 and BUNK_X.any(func(x): return absf(float(post[0])-x)<0.01)
			guard.position = at+Vector3.UP*(BUNK_TOP if bunk else 0.0)
			guard.facing = hall.holder.global_basis*Vector3(0,0,1 if post[2]<0.0 else -1)
			guard.set_physics_process(false)
			guard.riding = true # guļošs: crossfire() un watch() viņu neskaita (pieceļoties — false)
			guard.model.set_meta("prone",true)
			guard.model.set_meta("gait_speed",0.0)
			guard.model.rotation.y = atan2(-guard.facing.x,-guard.facing.z)
			game.art.animate(guard.model,0.0,0,false,false,0,0,false,0.5)
			game.art.animate(guard.model,0.0,0,false,false,0,0,false,0.5)

# Guļošie pusģērbti (wardrobe.gd undress()): ap trešdaļa tikai biksēs, ap trešdaļa biksēs un kreklā, pārējie formā vai
# ziemas jakā; bez cepures visi pusģērbtie un puse apģērbto; trīs no desmit miličiem resni. Dežuranti — formā ar cepuri.
# Sadalījums — spēles iecere (lietotāja apraksts: daļa tikko no gultas, daļai tikai bikses, daļai bikses ar kreklu, tikai
# daļai ziemas jakas, daļa bez cepurēm, daļa miliču resni).
func night_clothes(index: int, guard: Node) -> void:
	var roll := RandomNumberGenerator.new()
	roll.seed = 1945*31+index
	var on_duty: bool = bool(POSTS[index][3])
	var dice := roll.randf()
	var outfit := "jaka" if on_duty or dice>=0.66 else "krekls" if dice>=0.33 else "bikses"
	var cap: bool = on_duty or (outfit=="jaka" and roll.randf()<0.5)
	var fat: float = 1.22 if index in MILITIA and roll.randf()<0.3 else 1.0
	# Kails rumpis (tikai biksēs): ap 40 % resni, ap 40 % viduvēji, pārējie atlētiski; plašākie (fat) — vienmēr resni (spēles iecere).
	var shape := roll.randf()
	var figure := "resns" if fat>1.0 or shape<0.4 else ("viduvējs" if shape<0.8 else "atlētisks")
	game.art.wardrobe.undress(guard.model,outfit,cap,fat,figure)

func spawn_team() -> void:
	var slot := 0
	for unit in roster.grupas:
		for member in unit.dalibnieki:
			if member.iesauka==role: continue
			var ally := Ally.new()
			ally.game = game
			ally.scenario = self
			ally.nickname = member.iesauka
			var code: String = member.ieroci[0]
			if code=="MG42": code = "MG34" # MG 42 modeļa nav — rokās MG 34; ložmetējnieka uzvedība tā pati (ally.gd)
			ally.code = code if Ally.WEAPONS.has(code) else "MP"
			ally.group = unit.nosaukums
			ally.selectable = member.get("izvelams",false)
			ally.commander = member.iesauka==roster.get("komandieris","") or member.iesauka==unit.get("vecakais","")
			ally.ammo = int(roster.get("municija_uz_ieroci",{}).get(member.ieroci[0],60))
			if unit.nosaukums=="Uguns atbalsts" and ally.code=="MP":
				ally.feeding = true
				feeder = ally
			game.add_child(ally)
			ally.position = free_spot(posts.start+Vector3(-4.0+2.2*float(slot%5),0,3.0+2.2*float(slot/5)))
			if ally.group=="Vadu griezēji": WireCutter.attach(ally.model)
			ally.facing = (hall.holder.global_position-ally.position).normalized()
			allies.append(ally)
			slot += 1

# Apcietinātie (arestantu telpā) un rakstveža ģimene (dzīvoklī): neapbruņoti; trāpījums — soda punkti (ally.gd shot_by_player()).
func spawn_people() -> void:
	prisoners.clear(); family.clear()
	for index in range(PRISONERS.size()+FAMILY.size()):
		var person := Ally.new()
		person.game = game
		person.scenario = self
		person.civilian = true
		var jailed := index<PRISONERS.size()
		person.nickname = "apcietinātais" if jailed else "rakstveža ģimene"
		if not jailed and index==PRISONERS.size()+1: person.woman = 0
		game.add_child(person)
		person.position = local_global(PRISONERS[index] if jailed else FAMILY[index-PRISONERS.size()])
		person.facing = hall.holder.global_basis*Vector3(0,0,1)
		person.home = person.position
		civilians.append(person)
		(prisoners if jailed else family).append(person)

# Latvijas karogs uz kāta virs ārdurvīm: 1:2, svītras 2:1:2 (Valsts karoga likums, https://likumi.lv/ta/id/219574);
# karmīnsarkanā tonis — aptuvens. Līdz uzdevumam nav redzams.
func build_flag() -> void:
	if is_instance_valid(flag_node): flag_node.queue_free()
	flag_node = Node3D.new()
	flag_node.name = "KabilesKarogs"
	hall.holder.add_child(flag_node)
	flag_node.position = Vector3(-6.8,hall.FLOOR0+3.0,hall.DEPTH*0.5+0.05)
	var pole := MeshInstance3D.new()
	var stick := CylinderMesh.new(); stick.top_radius = 0.02; stick.bottom_radius = 0.025; stick.height = 2.2
	pole.mesh = stick
	pole.rotation.x = deg_to_rad(55.0)
	pole.position = Vector3(0,0.63,0.9)
	var wood := StandardMaterial3D.new(); wood.albedo_color = Color("6b573f")
	pole.material_override = wood
	flag_node.add_child(pole)
	var colors := [Color("9e3039"),Color("f4f1ea"),Color("9e3039")]
	var heights := [0.32,0.16,0.32]
	var y := 0.0
	for stripe in range(3):
		var cloth := MeshInstance3D.new()
		var quad := QuadMesh.new(); quad.size = Vector2(1.6,heights[stripe])
		cloth.mesh = quad
		var paint := StandardMaterial3D.new(); paint.albedo_color = colors[stripe]; paint.cull_mode = BaseMaterial3D.CULL_DISABLED; paint.roughness = 0.9
		cloth.material_override = paint
		cloth.rotation.y = PI*0.5
		cloth.position = Vector3(0.0,1.2-y-heights[stripe]*0.5,1.65)
		y += heights[stripe]
		flag_node.add_child(cloth)
	flag_node.hide()

# --- Rīkojumi ---

func order_isolation() -> void:
	game.message("Uz pozīcijām zogas aiz aizsegiem — pa mežu, aiz ēkām un pakalniem; klajumā pagastmājas tuvumā — noliecies.")
	for ally in living():
		match ally.group:
			"Vadu griezēji":
				ally.go(posts.wire_kuldiga if ally.nickname==first_cutter() else posts.wire_sabile,2.8)
			"Trieciengrupa","Otrā stāva grupa":
				ally.go(free_spot(posts.stage+Vector3(rng.randf_range(-5,5),0,rng.randf_range(-5,5))),2.2)
			"Uguns atbalsts":
				ally.go(free_spot(posts.support+hall.holder.global_basis*Vector3(2.5*float(members("Uguns atbalsts").find(ally)),0,0)),2.8,true)
				ally.watch = hall.holder.global_position
			_:
				if posts.has(ally.group):
					var spot: Vector3 = free_spot(posts[ally.group]+Vector3(rng.randf_range(-6,6),0,rng.randf_range(-6,6)))
					ally.go(spot,2.8,true)
					ally.watch = spot+(spot-hall.holder.global_position).normalized()*30.0 # pret ceļu prom no ciema
	for ally in living():
		if ally!=game.player and "sneak" in ally: ally.sneak = true # 0.99.36: ceļš pa neredzamām vietām (ally.gd, landscape.gd sneak_path())

# Kuldīgas līnijas vadu griež grupas vecākais; ja tas ir spēlētājs — pirmais no grupas.
func first_cutter() -> String:
	for unit in roster.grupas:
		if unit.nosaukums=="Vadu griezēji": return str(unit.vecakais)
	return ""

func wire_of(nickname: String) -> String:
	return "kuldiga" if nickname==first_cutter() else "sabile"

func order_assault() -> void:
	game.message("„Kārklis”: „Trieciengrupa — uz logiem! Uguns atbalsts — vērot un šaut!”")
	for door in hall.doors:
		if door.title in ["Izpildkomitejas durvis","Milicijas kabineta durvis","Guļamtelpas durvis","Kancelejas durvis","Iekšdurvis"]: door.set_open(true,true)
	var team := members("Trieciengrupa")
	for index in range(team.size()):
		var plan: Array = ENTRY[mini(index/2,ENTRY.size()-1)]
		var window := window_at(float(plan[0]),bool(plan[1]))
		var spot: Vector2 = plan[2][index%2]
		entry[team[index].get_instance_id()] = {"window":window,"step":"go","clock":0.0,"spot":Vector3(spot.x,0,spot.y)}
		approach(team[index],hall.holder.to_global(window.outside))

func window_at(x: float, front: bool) -> Dictionary:
	for window in hall.windows:
		if not window.upper and absf(window.outside.x-x)<0.1 and (window.outside.z>0.0)==front: return window
	return hall.windows[0]

func send_upper() -> void:
	upper_sent = true
	var team := members("Otrā stāva grupa")
	for index in range(team.size()):
		walk_inside(team[index],UPPER_SPOTS[mini(index,UPPER_SPOTS.size()-1)],2.8)

# Trieciengrupas vīrs pie loga: izgāž to (ja vēl vesels), brīdi gaida un iekāpj, tad iet uz savu vietu telpā.
func climb_in(delta: float) -> void:
	for ally in members("Trieciengrupa"):
		var id: int = ally.get_instance_id()
		if not entry.has(id): continue
		var job: Dictionary = entry[id]
		if job.step=="go" and ally.arrived(1.9): # pie viena loga divi vīri: otrs paliek blakus
			job.step = "wait"; job.clock = 0.0
			if not job.window.smashed:
				hall.smash(job.window)
				game.sound.play_at("hit",ally.position)
		elif job.step=="wait":
			job.clock += delta
			if job.clock>=WINDOW_WAIT:
				job.step = "in"
				ally.position = hall.holder.to_global(job.window.inside)+Vector3.UP*0.05
				walk_inside(ally,job.spot,2.8)

# --- Aizstāvji ---

func raise_alarm(guard: Node, at: Vector3) -> void:
	if alarm: return
	alarm = true
	alarm_clock = clock
	game.squad.hostile = true
	game.message("Trauksme pagastmājā!")
	for index in spots:
		wake_at[index] = clock+(rng.randf_range(0.0,1.5) if awake.get(index,false) else rng.randf_range(4.0,12.0))
	var observer: Node = guard
	if observer==null:
		for candidate in game.guards:
			if not candidate.dead and candidate.visible and candidate.is_physics_processing() and (observer==null or candidate.position.distance_to(at)<observer.position.distance_to(at)): observer = candidate
	if observer!=null: game.squad.report(observer,at,true)

# Trauksmi var celt tikai nomodā esošie (guļošie ir riding, skat. place_defenders()).
var watch_turn := 0
func watch(delta: float = WATCH_EVERY) -> void:
	if not alarm and game.squad.hostile: raise_alarm(null,game.player.position)
	if alarm: return
	# 0.99.30: sargu novērošana izkliedēta pa fizikas soļiem (kā scenario.gd spot_enemies()): katrā solī daļa sargu pēc kārtas,
	# katrs ik ~WATCH_EVERY s; ar delta ≥ WATCH_EVERY (noklusējums, testi) — visi uzreiz.
	var awake: Array = game.guards.filter(func(guard): return not guard.dead and guard.visible and not guard.riding and guard.is_physics_processing())
	if awake.is_empty(): return
	var share: int = mini(awake.size(),ceili(float(awake.size())*minf(1.0,delta/WATCH_EVERY)))
	var first := watch_turn
	watch_turn = (watch_turn+share)%awake.size()
	for step in range(share):
		var guard = awake[(first+step)%awake.size()]
		for ally in living():
			if not ally.civilian and notices(guard,ally,true):
				raise_alarm(guard,ally.position)
				return

func nearest_foe(from: Vector3) -> Vector3:
	var best := Vector3.INF
	var foes: Array = living().filter(func(ally): return not ally.civilian)
	if game.combat.health>0: foes.append(game.player)
	for foe in foes:
		if best==Vector3.INF or foe.position.distance_to(from)<best.distance_to(from): best = foe.position
	return best

# Pēc trauksmes guļošie pieceļas (WAKE laiks — spēles iecere) un visi tur savu vietu: šauj, ko redz (guard.gd, crossfire()).
func hold_defenders() -> void:
	for index in spots:
		var guard = game.guards[index]
		if guard.dead or guard.routed: continue
		if alarm and not guard.is_physics_processing() and clock>=float(wake_at.get(index,INF)):
			guard.position = spots[index]+Vector3.UP*0.05
			guard.model.set_meta("prone",false)
			guard.riding = false
			guard.set_physics_process(true)
			awake[index] = true
			# Pamodināts ar partizāniem jau telpā vai pie loga: puse padodas (VDTK izziņā no ap 25 aizstāvjiem krita 4;
			# kā izturējās pārējie, avotos nav — WAKE_SURRENDER ir spēles iecere).
			var foe := nearest_foe(guard.position)
			if foe!=Vector3.INF and foe.distance_to(guard.position)<WAKE_NEAR and rng.randf()<WAKE_SURRENDER:
				yield_guard(guard)
				game.message("Pamodinātais nepretojas un padodas.")
				continue
		if not guard.is_physics_processing() or not alarm: continue
		# Bēgšana: FLEE_TRIES 1. stāva aizstāvji no ēkas aizmugures puses izlec pa gaiteņa aizmugurējo logu un skrien prom no
		# uguns — tieši nogriezējiem virsū (lietotāja iecere).
		if fleeing.size()<FLEE_TRIES and not hidden_all and not upper(spots[index]) and not at_window.has(index) and not window_job.has(index) and hall.holder.to_local(spots[index]).z<2.5 and clock>=float(wake_at.get(index,0.0))+FLEE_DELAY:
			escape_out(index)
			continue
		# Pie loga: pamodies (ne tas, kas jau padevies) skrien pie brīva ielas puses loga sava stāva telpās un šauj.
		if not at_window.has(index) and not window_job.has(index) and at_window.size()+window_job.size()<WINDOW_SHOOTERS and not hidden_all:
			var window := free_window(upper(spots[index]))
			if not window.is_empty():
				var target: Vector3 = local_global(Vector3(window.inside.x,1 if window.upper else 0,window.inside.z))
				window_job[index] = {"window":window,"at":target,"clock":clock+flat_gap(target,guard.position)/TO_WINDOW}
		if window_job.has(index) and clock>=float(window_job[index].clock):
			var job: Dictionary = window_job[index]
			window_job.erase(index)
			guard.position = job.at
			spots[index] = job.at
			at_window[index] = job.window
			hall.smash(job.window) # izsit rūti, lai šautu
		guard.hold_at = spots[index]
		guard.suspicion = 100
		var foe := nearest_foe(guard.position)
		if foe!=Vector3.INF: guard.last_seen = foe
		if guard.state!="COVER": game.squad.set_role(guard,"COVER")

func escape_out(index: int) -> void:
	var guard = game.guards[index]
	fleeing.append(index)
	var window := window_at(-9.0,false) # gaiteņa aizmugurējais logs
	hall.smash(window)
	guard.position = ground(hall.holder.to_global(window.outside+Vector3(0.9*float(fleeing.size()-1),0,-0.8-1.2*float(fleeing.size()-1)))) # otrais jau pāris soļu tālāk
	guard.last_seen = hall.holder.global_position+hall.holder.global_basis*Vector3(0,0,8) # bēg prom no ielas puses
	guard.flee(true)
	guard.flee_left = 90.0 # skrien, kamēr nogriezēji viņu panāk ar uguni (bēgšanai nav jāizdodas — lietotāja iecere)
	if fleeing.size()==1: game.message("Pa aizmugurējo logu izlec un bēg!")

func defenders_on(floor_up: bool) -> int:
	var count := 0
	for index in spots:
		var guard = game.guards[index]
		if guard.dead or guard.routed: continue
		if upper(spots[index])==floor_up: count += 1
	return count

func defenders_left() -> int:
	return defenders_on(false)+defenders_on(true)

# Ilgi nevarot ieņemt (spēles iecere): atlikušie noliek ieročus un paliek savās vietās.
const WAKE_SURRENDER := 0.5
const WAKE_NEAR := 12.0
func yield_guard(guard: Node, lying: bool = false) -> void:
	guard.riding = false
	guard.set_physics_process(true)
	guard.flee(true)
	guard.hide_kind = "ditch" if lying else "room" # guļus — zem gultas vai galda (guard.gd settle())
	guard.settle()
	surrendered += 1

# Krituši HIDE_AFTER: pārējie nomet ieročus un palien zem gultām un galdiem — savā guļvietā.
func hide_all() -> void:
	hidden_all = true
	var count := 0
	var used: Array = []
	for index in spots:
		var guard = game.guards[index]
		if guard.dead or guard.routed: continue
		window_job.erase(index); at_window.erase(index)
		var home: Vector3 = home_spots.get(index,spots[index])
		var place := hiding_place(home,used)
		if place.is_empty():
			guard.position = home # zem savas gultas vai turpat uz grīdas
			yield_guard(guard,true)
		else:
			used.append(place.key)
			guard.position = local_global(place.at)
			yield_guard(guard,false) # tup zem galda vai skapī
			if place.kind=="skapis": guard.hide()
		count += 1
	if count>0: game.message("Aizstāvji vairs nešauj — %d nomet ieročus un palien zem gultām, galdiem, skapī." % count)

# Galds vai skapis tajā pašā stāvā tuvāk par 6 m (katrā viens); gultā gulējušais paliek zem savas gultas.
func hiding_place(home: Vector3, used: Array) -> Dictionary:
	var local: Vector3 = hall.holder.to_local(home)
	var up: bool = upper(home)
	if up and absf(absf(local.z)-2.9)<0.05 and BUNK_X.any(func(x): return absf(local.x-x)<0.05): return {}
	var best := {}
	var best_gap := 6.0
	for index in range(HIDE_PLACES.size()):
		var item: Array = HIDE_PLACES[index]
		if (int(item[1])==1)!=up or used.has(index): continue
		var gap := Vector2(float(item[0])-local.x,float(item[2])-local.z).length()
		if gap<best_gap: best_gap = gap; best = {"key":index,"at":Vector3(item[0],item[1],item[2]),"kind":item[3]}
	return best

func killed() -> int:
	return spots.keys().filter(func(index): return game.guards[index].dead and not game.guards[index].cowering and not game.guards[index].fled and not captured.has(index)).size()

# 0.99.27 (lietotāja apraksts): kad visa ēka pārmeklēta, trieciengrupas vecākais sauc „Pa vienam celties, rokas augšā, ārā,
# skriešus pie sienas!” — paslēpušies pa vienam (ik pēc RELEASE_EVERY s) ceļas, skrien ārā pa ārdurvīm un nostājas pie
# aizmugurējās sienas ar paceltām rokām, plaukstas pret sienu. Tad partizāni kritušos izvelk un samet kopā ar tiem, kas krita,
# mēģinot bēgt; pēc tam gūstekņus pārmeklē un visus ieročus savāc kaudzē pie ārdurvīm. Laiki — spēles iecere.
const SEARCH_AFTER := 20.0    # tik ilgi pēc ēkas ieņemšanas to pārmeklē
const RELEASE_EVERY := 1.5
const PRISONER_RUN := 3.2     # m/s
const SEARCH_TIME := 6.0      # gūstekņu pārmeklēšana
var post_stage := ""          # "", "calling", "dragging", "searching", "done"
var post_clock := 0.0
var release_queue: Array = []
var walkers := {}             # sarga numurs -> {"points": Array, "phase": float}
var pile_at := Vector3.INF    # kur guļ kritušie (pirmais bēgot kritušais)
var gun_pile: Array = []

func calling_ready() -> bool:
	if not taken or not assault_ordered: return false
	var team_in: bool = entry.values().all(func(job): return job.step=="in")
	# Sauc tikai pēc „Viss paņemts…” (lai sauciens nepazūd zem cita ziņojuma), vai pēc ilga brīža tik un tā.
	var settled: bool = (phase>=2 and phase_clock>=3.0) or clock-taken_clock>=SEARCH_AFTER*4.0
	return team_in and clock-taken_clock>=SEARCH_AFTER and settled

func capture_hidden(delta: float) -> void:
	if post_stage=="" and calling_ready():
		post_stage = "calling"
		post_clock = 0.0
		release_queue = spots.keys().filter(func(index): return game.guards[index].cowering)
		release_queue.sort_custom(func(a,b): return (0 if not upper(game.guards[a].position) else 1)<(0 if not upper(game.guards[b].position) else 1))
		game.message("„%s”: „Pa vienam celties, rokas augšā, ārā, skriešus pie sienas!”" % assault_leader())
	walk_prisoners(delta)

func assault_leader() -> String:
	for unit in roster.get("grupas",[]):
		if unit.nosaukums=="Trieciengrupa": return str(unit.vecakais)
	return "Vanags"

func release_next() -> void:
	if release_queue.is_empty(): return
	var index: int = release_queue.pop_front()
	var guard = game.guards[index]
	guard.cowering = false
	guard.show() # arī tas, kas skapī
	guard.set_physics_process(false)
	guard.model.set_meta("prone",false)
	guard.model.rotation = Vector3(0,guard.model.rotation.y,0)
	var slot := lined.size()+walkers.size()
	var x: float = -hall.LENGTH*0.5+1.2+float(slot%22)*0.9
	var z: float = -hall.DEPTH*0.5-0.45-float(slot/22)*0.9
	var wall: Vector3 = ground(hall.holder.to_global(Vector3(x,0,z)))
	var points: Array = indoor_route(guard.position,FLAG_SPOT) if inside(guard.position) else []
	var from: Vector3 = points.back() if not points.is_empty() else guard.position
	points.append_array(outside_route(from,wall))
	walkers[index] = {"points":points,"phase":0.0}
	captured[index] = true
	captured_at[index] = clock

func walk_prisoners(delta: float) -> void:
	if post_stage=="calling":
		post_clock -= delta
		if post_clock<=0.0 and not release_queue.is_empty():
			release_next()
			post_clock = RELEASE_EVERY
	for index in walkers.keys():
		var job: Dictionary = walkers[index]
		var guard = game.guards[index]
		var points: Array = job.points
		var step: float = PRISONER_RUN*delta
		while step>0.0 and not points.is_empty():
			var next: Vector3 = points[0]
			var gap: float = guard.position.distance_to(next)
			if gap<=step:
				guard.position = next
				step -= gap
				points.pop_front()
			else:
				var way: Vector3 = (next-guard.position).normalized()
				guard.position += way*step
				if Vector2(way.x,way.z).length()>0.01: guard.facing = Vector3(way.x,0,way.z).normalized()
				step = 0.0
		job.phase = float(job.phase)+delta*PRISONER_RUN*TAU/game.art.Gait.cycle(PRISONER_RUN)
		guard.model.rotation.y = atan2(-guard.facing.x,-guard.facing.z)
		guard.model.set_meta("gait_speed",PRISONER_RUN)
		guard.model.set_meta("move_local",Vector3(0,0,-PRISONER_RUN))
		guard.model.set_meta("equipment",3)
		game.art.animate(guard.model,float(job.phase),1.5,false,false,0,0,false,delta)
		if points.is_empty():
			walkers.erase(index)
			hands_on_wall(index)
	if post_stage=="calling" and release_queue.is_empty() and walkers.is_empty():
		post_stage = "dragging"
		post_clock = 0.0
	if post_stage=="dragging": drag_dead(delta)
	if post_stage=="searching":
		post_clock -= delta
		if post_clock<=0.0: collect_guns()

# Pie sienas: seja pret sienu, rokas augšā, plaukstas pret sienu plecu platumā.
func hands_on_wall(index: int) -> void:
	var guard = game.guards[index]
	lined[index] = true
	guard.facing = (hall.holder.global_basis*Vector3(0,0,1)).normalized()
	guard.position = ground(guard.position)
	guard.model.rotation = Vector3(0,atan2(-guard.facing.x,-guard.facing.z),0)
	guard.model.set_meta("gait_speed",0.0)
	guard.model.set_meta("equipment",3)
	guard.model.set_meta("hands_on_wall",true)
	guard.model.set_meta("prone",false) # paslēpies guļus vai miegā — tagad stāv
	guard.riding = false
	guard.hide_kind = ""
	for frame in range(4): game.art.animate(guard.model,0.0,0,false,false,0,0,false,0.25)
	var rig: Skeleton3D = guard.model.get_meta("skeleton")
	var right := Vector3(-guard.facing.z,0,guard.facing.x)
	var wall_at: Vector3 = guard.position+guard.facing*0.42
	var reach: float = 1.85*guard.model.scale.y # plaukstas virs galvas pret sienu
	game.art.fit_arm(rig,"L",wall_at+Vector3.UP*reach-right*0.3)
	game.art.fit_arm(rig,"R",wall_at+Vector3.UP*reach+right*0.3)

func line_up(index: int) -> void: # dienā (pass_day()): uzreiz pie sienas
	if not walkers.has(index): release_queue.erase(index)
	if not captured.has(index) or not walkers.has(index):
		var guard = game.guards[index]
		guard.cowering = false
		guard.show()
		guard.set_physics_process(false)
		captured[index] = true
		var slot := lined.size()
		guard.position = ground(hall.holder.to_global(Vector3(-hall.LENGTH*0.5+1.2+float(slot%22)*0.9,0,-hall.DEPTH*0.5-0.45-float(slot/22)*0.9)))
	walkers.erase(index)
	hands_on_wall(index)

# Kritušos ik pēc DRAG_EVERY s izvelk un samet kopā pie tiem, kas krita bēgot (ja tādu nav — aiz ēkas).
func drag_dead(delta: float) -> void:
	drag_clock -= delta
	if drag_clock>0.0: return
	drag_clock = DRAG_EVERY
	if pile_at==Vector3.INF:
		for index in fleeing:
			if game.guards[index].dead and not game.guards[index].fled: pile_at = game.guards[index].position; break
	if pile_at==Vector3.INF: pile_at = ground(hall.holder.to_global(Vector3(-hall.LENGTH*0.5-6.0,0,-hall.DEPTH*0.5-6.0)))
	for index in spots:
		var guard = game.guards[index]
		if not guard.dead or guard.cowering or guard.fled or lined.has(index) or captured.has(index) or dragged.has(index) or (fleeing.has(index) and flat_gap(guard.position,pile_at)<1.5): continue
		var slot := dragged.size()+1
		dragged[index] = true
		var angle := float(slot)*2.1
		guard.position = ground(pile_at+Vector3(cos(angle),0,sin(angle))*(0.7+0.25*float(slot/3)))
		guard.riding = false # miegā nošautais (fizika bija izslēgta) — lai guļ kritušā pozā (guard.gd _physics_process())
		guard.model.set_meta("prone",false)
		guard.set_physics_process(true)
		guard.model.rotation = Vector3(0,angle,0)
		for frame in range(12): game.art.animate(guard.model,0.0,0,false,false,0,0,true,0.25) # uzreiz guļ, kā nomests
		if slot==1: game.message("Kritušos izvelk un samet kopā ar tiem, kas krita bēgot.")
		return
	post_stage = "searching"
	post_clock = SEARCH_TIME
	game.message("Gūstekņus pārmeklē.")

# Visi ieroči kaudzē pie ārdurvīm: nomestie (bēgot un paslēpjoties) un kritušo ieroči.
func collect_guns() -> void:
	post_stage = "done"
	var pile: Vector3 = ground(hall.holder.to_global(Vector3(-3.0,0,hall.DEPTH*0.5+2.6)))
	var slot := 0
	for index in spots:
		var guard = game.guards[index]
		var gun: Node3D = guard.dropped_gun if is_instance_valid(guard.dropped_gun) else null
		if gun==null:
			var held: Node3D = guard.model.get_node_or_null("Torso/Weapon")
			if held==null: continue
			gun = held.duplicate()
			game.add_child(gun)
			held.hide()
		gun.show()
		gun.global_position = pile+Vector3(rng.randf_range(-0.5,0.5),0.06+0.05*float(slot/6),rng.randf_range(-0.35,0.35))
		gun.rotation = Vector3(0,rng.randf_range(-0.4,0.4)+PI*0.5,PI*0.5)
		gun_pile.append(gun)
		slot += 1
	game.message("Visi ieroči savākti kaudzē pie ārdurvīm (%d)." % slot)

# Pārinieks guļ blakus ložmetējniekam un padod lentu; ja ložmetējnieks krīt, ņem ložmetēju pats.
func feed_gun() -> void:
	if feeder==null or not is_instance_valid(feeder) or feeder.dead: return
	var gunner: Node = null
	for ally in members("Uguns atbalsts"):
		if ally!=feeder and ally.code=="MG34": gunner = ally
	var player_gun: bool = gunner==null and role_group=="Uguns atbalsts" and game.combat.health>0 and game.combat.primary_kind=="mg34"
	if gunner==null and not player_gun:
		feeder.code = "MG34"
		var gun: Node3D = feeder.model.get_node("Torso/Weapon")
		gun.set_meta("weapon_kind","mg34")
		game.art.weapon_model(gun,false)
		feeder.ammo += FEED_BELT
		feeder.feeding = false
		feeder = null
		game.message("Ložmetējnieks kritis — ložmetēju paņem pārinieks.")
		return
	var at: Vector3 = gunner.position if gunner!=null else game.player.position
	var side: Vector3 = (hall.holder.global_basis*Vector3(1,0,0)).normalized()
	var spot: Vector3 = free_spot(at-side*1.1)
	if feeder.goal==Vector3.INF or flat_gap(feeder.goal,spot)>1.5: feeder.go(spot,2.8,true)
	feeder.watch = hall.holder.global_position
	if gunner!=null and gunner.ammo<FEED_BELOW and feeder.ammo>0:
		var belt: int = mini(FEED_BELT,feeder.ammo)
		gunner.ammo += belt
		feeder.ammo -= belt
		game.message("„%s” padod lentu." % feeder.nickname)
	elif player_gun and game.combat.reserves[0]<FEED_BELOW and feeder.ammo>0:
		var belt: int = mini(FEED_BELT,feeder.ammo)
		game.combat.reserves[0] += belt
		feeder.ammo -= belt
		game.message("„%s” padod lentu — tev %d patronu." % [feeder.nickname,belt])

# Ielas puses logs, kas vēl brīvs šim stāvam.
func free_window(up: bool) -> Dictionary:
	var taken_windows: Array = at_window.values()+window_job.values().map(func(job): return job.window)
	for window in hall.windows:
		if window.upper!=up or window.outside.z<0.0 or taken_windows.has(window): continue
		if window.room=="rakstveža dzīvoklis" or (not up and window.room=="kanceleja"): continue
		return window
	return {}

# Fire base target: aizstāvji pie logiem (šāvienu uzliesmojums tumsā redzams tālu — sight.gd FLASH_NIGHT).
func target_for(ally: Node) -> Node3D:
	if ally==feeder and ally.get("feeding")==true: return null # pārinieks padod lentu, pats nešauj
	var best: Node3D = super.target_for(ally)
	if best==null and ally.group=="Vadu griezēji" and alarm: # nogriezēji šauj pa bēgošajiem (base target_for() bēgošos izlaiž)
		var reach: float = float(ally.spec().range)
		for index in fleeing:
			var runner = game.guards[index]
			if runner.dead or not runner.routed or not runner.visible: continue
			var gap: float = ally.position.distance_to(runner.position)
			if gap<reach and ally.sees(runner.position+Vector3.UP*1.2): best = runner; reach = gap
		return best
	if best!=null or ally.group!="Uguns atbalsts" or not alarm: return best
	var best_distance: float = float(ally.spec().range)
	for index in at_window:
		var guard = game.guards[index]
		if guard.dead or guard.routed: continue
		var distance: float = ally.position.distance_to(guard.position)
		if distance<best_distance and ally.sees(guard.position+Vector3.UP*1.3):
			best = guard; best_distance = distance
	return best

func surrender_rest() -> void:
	var before := surrendered
	for index in spots:
		var guard = game.guards[index]
		if guard.dead or guard.routed: continue
		yield_guard(guard)
	if surrendered>before: game.message("Atlikušie pagastmājas aizstāvji noliek ieročus un padodas.")

# --- Uzdevumi ---

func task_point(task: String) -> Vector3:
	match task:
		"weapons": return local_global(RACK)
		"prisoners": return local_global(CELL_DOOR)
		"documents": return local_global(SHELF)
	return local_global(FLAG_SPOT)

func task_open(task: String) -> bool:
	if tasks[task]: return false
	match task:
		"weapons","prisoners": return defenders_on(false)==0
		"documents": return defenders_on(false)==0
	return defenders_left()==0

func task_near(task: String, point: Vector3) -> bool:
	var at := task_point(task)
	return Vector2(point.x-at.x,point.z-at.z).length()<OBJ_REACH and absf(point.y-at.y)<1.3

func complete(task: String) -> void:
	if tasks[task]: return
	tasks[task] = true
	game.sound.play_at("pickup",task_point(task))
	match task:
		"weapons": game.message("Ieroči no statnes paņemti — trofejas.")
		"documents": game.message("Kancelejas dokumenti un rakstāmmašīnas paņemti.")
		"flag":
			flag_node.show()
			game.message("Virs pagastmājas ieejas — Latvijas karogs.")
		"prisoners":
			for door in hall.doors:
				if door.title=="Arestantu telpas durvis": door.set_open(true,true)
			for person in prisoners:
				if is_instance_valid(person) and not person.dead:
					walk_inside(person,FLAG_SPOT,2.0)
					pending[person.get_instance_id()] = free_spot(posts.yard+Vector3(rng.randf_range(-3,3),0,rng.randf_range(-3,3)))
			game.message("Apcietinātie atbrīvoti.")

# Uzdevumu dara savējie, ja spēlētājs nav paspējis: kad stāvs tīrs, tuvākais grupas vīrs iet uz vietu un TAKE_TIME tur paliek.
func run_tasks(delta: float) -> void:
	for task in tasks:
		if not task_open(task): continue
		var group := "Trieciengrupa" # 0.99.35: arī kanceleja ir 1. stāvā
		var runner: Node = task_runner.get(task)
		if runner==null or not is_instance_valid(runner) or runner.dead:
			runner = null
			var busy: Array = task_runner.values()
			for pool in [members(group),members("Trieciengrupa")+members("Otrā stāva grupa")]: # vispirms savas grupas vīri
				for ally in pool:
					if busy.has(ally) or entry.get(ally.get_instance_id(),{}).get("step","in")!="in" and ally.group=="Trieciengrupa": continue
					if runner==null or ally.position.distance_to(task_point(task))<runner.position.distance_to(task_point(task)): runner = ally
				if runner!=null: break
			if runner==null: continue
			task_runner[task] = runner
			walk_inside(runner,{"weapons":RACK,"prisoners":CELL_DOOR,"documents":SHELF,"flag":FLAG_SPOT}[task])
		elif flat_gap(runner.goal,task_point(task))>1.5 or absf(runner.goal.y-task_point(task).y)>1.3:
			walk_inside(runner,{"weapons":RACK,"prisoners":CELL_DOOR,"documents":SHELF,"flag":FLAG_SPOT}[task]) # kāds cits rīkojums viņu aizsūtīja citur
		var present: bool = task_near(task,runner.position) or (game.combat.health>0 and task_near(task,game.player.position))
		task_clock[task] = task_clock[task]+delta if present else 0.0
		if task_clock[task]>=TAKE_TIME: complete(task)

func all_tasks() -> bool:
	return tasks.values().all(func(done): return done)

# --- Diena paiet un auto no Kuldīgas ---

func pass_day() -> void:
	day_passed = true
	game.weather.restore({"timestamp":DUSK,"snow_cover":game.landscape.SNOW_COVER,"wetness":0.0,"time_scale":1.0})
	game.weather.deadline = DUSK+NIGHT_LIMIT
	var slot := 0
	for ally in members("Trieciengrupa")+members("Otrā stāva grupa"):
		ally.go(free_spot(posts.yard+Vector3(-6.0+2.0*float(slot%6),0,2.0*float(slot/6))),2.0)
		ally.position = ally.goal
		ally.direct = false
		slot += 1
	for person in prisoners:
		if is_instance_valid(person): person.hide() # atbrīvotie dienā aizgājuši
	pending.clear()
	# Dienas laikā viss izdarīts: paslēpušies pie sienas, kritušie kaudzē, ieroči savākti.
	for index in spots:
		if (game.guards[index].cowering or walkers.has(index)) and not lined.has(index): line_up(index)
	release_queue.clear(); walkers.clear()
	if post_stage in ["","calling"]: post_stage = "dragging"
	var guard_loop := 0
	while post_stage=="dragging" and guard_loop<60:
		drag_clock = 0.0
		drag_dead(0.0)
		guard_loop += 1
	if post_stage!="done": collect_guns()
	if inside(game.player.position): game.player.position = free_spot(posts.yard+Vector3(0,0,3))
	game.message("Ciems partizānu rokās visu dienu. 17.45 — tumsa. Klausies, vai no Kuldīgas puses nebrauc auto.")

func car_place() -> bool:
	var left := car_run
	for index in range(car_line.size()-1):
		var a: Vector3 = car_line[index]
		var b: Vector3 = car_line[index+1]
		var span := Vector2(b.x-a.x,b.z-a.z).length()
		if left<=span or index==car_line.size()-2:
			var at: Vector3 = a.lerp(b,clampf(left/maxf(0.01,span),0.0,1.0))
			var way := (b-a) if van_state!="back" else (a-b)
			jeep.place(at,atan2(-way.x,-way.z))
			return left>=span
		left -= span
	return true

func car_length() -> float:
	var total := 0.0
	for index in range(car_line.size()-1): total += Vector2(car_line[index+1].x-car_line[index].x,car_line[index+1].z-car_line[index].z).length()
	return total

func spawn_car() -> void:
	if is_instance_valid(jeep): jeep.queue_free()
	jeep = preload("res://scripts/vehicle.gd").new()
	jeep.setup(game)
	jeep.scripted = true
	jeep.destroyed.connect(car_wrecked)
	game.add_child(jeep)
	van_state = "drive"
	car_run = 0.0
	car_clock = 0.0
	car_place()
	car_health = jeep.health
	game.message("No Kuldīgas puses brauc auto!")

func car_wrecked() -> void:
	if van_state in ["drive","back"]: scouts_out(true)
	van_state = "wrecked"

func scouts_out(hurt: bool) -> void:
	var slot := 0
	for index in SCOUTS:
		var guard = game.guards[index]
		if guard.dead: continue
		guard.position = ground(jeep.position+jeep.basis*Vector3(1.6 if slot==0 else -1.6,0,0.4))
		guard.show()
		guard.collision_layer = 4
		guard.set_physics_process(true)
		guard.free_range = true
		guard.hold_at = guard.position
		guard.kneel_left = CAR_STAY
		guard.last_seen = nearest_foe(guard.position)
		if guard.last_seen==Vector3.INF: guard.last_seen = car_line[car_line.size()-1]
		guard.suspicion = 100
		game.squad.set_role(guard,"COVER")
		if hurt: guard.take_damage(35,jeep.position)
		slot += 1
	game.squad.hostile = true

func scouts_in() -> void:
	for index in SCOUTS:
		var guard = game.guards[index]
		if guard.dead or guard.routed: continue
		guard.set_physics_process(false)
		guard.hide()
		guard.collision_layer = 0

func scouts_active() -> int:
	return SCOUTS.filter(func(index): return not game.guards[index].dead and not game.guards[index].routed and game.guards[index].visible).size()

func drive_car(delta: float) -> void:
	if not is_instance_valid(jeep): return
	car_clock += delta
	match van_state:
		"drive":
			jeep.speed = CAR_SPEED
			car_run = minf(car_length(),car_run+CAR_SPEED*minf(delta,0.5))
			var stop := car_place()
			var seen: Array = living()
			if game.combat.health>0: seen.append(game.player)
			for foe in seen:
				if jeep_sees(foe): stop = true
			if jeep.health<car_health: stop = true
			if stop:
				van_state = "stop"; car_clock = 0.0
				jeep.speed = 0.0
				jeep.scripted = false
				jeep.collision_layer = 1|4
				scouts_out(false)
				game.message("Auto apstājas; čekisti izlec un šauj.")
		"stop":
			if car_clock>=CAR_STAY or scouts_active()==0:
				if SCOUTS.any(func(index): return not game.guards[index].dead and not game.guards[index].routed):
					scouts_in()
					van_state = "back"
					jeep.scripted = true
					jeep.collision_layer = 0
					game.message("Čekisti sēžas auto un brauc atpakaļ uz Kuldīgu.")
				else: van_state = "gone"
		"back":
			jeep.speed = CAR_SPEED
			car_run = maxf(0.0,car_run-CAR_SPEED*minf(delta,0.5))
			car_place()
			if car_run<=0.0:
				van_state = "gone"
				jeep.queue_free()

# --- Gaita ---

func advance(delta: float) -> void:
	clock += delta
	phase_clock += delta
	game.squad.presence.timer = maxf(game.squad.presence.timer,30.0)
	watch(delta)
	spot_enemies(delta)
	crossfire(delta)
	hold_defenders()
	if alarm and not hidden_all and killed()>=HIDE_AFTER: hide_all()
	capture_hidden(delta)
	feed_gun()
	for id in pending.keys():
		var person: Node = instance_from_id(id)
		if person==null or not is_instance_valid(person) or person.dead: pending.erase(id); continue
		if person.arrived(1.2):
			person.go(pending[id],2.0)
			pending.erase(id)
	unstick()
	if not alarm:
		for window in hall.windows:
			if window.smashed: raise_alarm(null,hall.holder.to_global(window.outside))
	# Vadi: griezējs (savējais vai spēlētājs ar knaiblēm) uzkāpj stabā; augšā CUT_TIME sekundes griež.
	fetch_cutters()
	for line in cut:
		if cut[line]: continue
		var near := on_top(line)
		cut_clock[line] = cut_clock[line]+delta if near else 0.0
		if not near and cut_by.has(line): stop_cutting(line)
		if cut_clock[line]>=CUT_TIME:
			cut[line] = true
			phones.cut(line)
			stop_cutting(line)
			for ally in living():
				if ally==game.player or not WireCutter.has(ally.model) or line_of(ally)!=line: continue
				if climbs.has(ally.get_instance_id()): climbs[ally.get_instance_id()].then = posts["cutoff_"+line] # vispirms nokāpj
				else: ally.go(posts["cutoff_"+line],2.8,true)
				ally.watch = hall.holder.global_position
			game.message("Telefona vadi uz %s pārgriezti — griezējs iet nogriezt atkāpšanos aiz pagastmājas." % ("Kuldīgu" if line=="kuldiga" else "Sabili"))
	match phase:
		0:
			var blocks_ready := true
			for group in BLOCK_M:
				for ally in members(group):
					if not ally.arrived(5.0): blocks_ready = false
			var stage_ready := true
			for ally in members("Trieciengrupa")+members("Otrā stāva grupa")+members("Uguns atbalsts")+members("Vadu griezēji"):
				if not ally.arrived(6.0): stage_ready = false
			if cut.kuldiga and cut.sabile and ((blocks_ready and stage_ready) or phase_clock>=BLOCK_WAIT):
				steps[0] = true
				game.message("„Kārklis”: „Uguns atbalsts — vērot un šaut!”")
				raise_alarm(null,posts.support)
				set_phase(1)
		1:
			if not assault_ordered:
				if not hidden_all and phase_clock>=FIRE_LIMIT: hide_all()
				if hidden_all:
					assault_ordered = true
					order_assault()
			climb_in(delta)
			if assault_ordered and not upper_sent and float(entry.values().filter(func(job): return job.step=="in").size())>=1.0: send_upper()
			run_tasks(delta)
			if phase_clock>=SURRENDER_AFTER and defenders_left()>0: surrender_rest()
			if defenders_left()==0 and not taken:
				taken = true
				taken_clock = clock
				steps[1] = true
				game.message("Pagastmāja ieņemta.")
			if taken and all_tasks():
				steps[2] = true
				game.message("Viss paņemts, karogs izkārts. Ciemu tur līdz tumsai.")
				set_phase(2)
		2:
			# Diena paiet tikai tad, kad gūstekņi pie sienas, kritušie kaudzē un ieroči savākti (vai pēc ilga brīža tik un tā).
			if phase_clock>=HOLD_PAUSE and (post_stage=="done" or phase_clock>=HOLD_PAUSE*8.0):
				pass_day()
				set_phase(3)
		3:
			if van_state=="" and phase_clock>=CAR_DELAY: spawn_car()
			drive_car(delta)
			var settled: bool = van_state in ["gone","wrecked"] and scouts_active()==0
			if settled or phase_clock>=CAR_TIMEOUT+CAR_DELAY:
				order_camp()
				set_phase(4)
		4:
			drive_car(delta)
			if game.combat.health>0 and flat_gap(game.player.position,posts.camp)<8.0:
				steps[3] = true
				game.finish(true,"scenario")
				return
	if game.combat.health<=0 and possessable().is_empty() and game.result.is_empty():
		abandon = true
		game.spectator.stop(false)
		game.finish(false,"dead")

# Ja kaujinieks STUCK_AFTER sekundes iet, bet nepavirzās (iestrēdzis stūrī, pie sienas vai krūmos), viņu pārceļ uz nākamo
# ceļa punktu — spēlē labāk nekā vīrs, kas mūžīgi spiežas pret sienu.
func unstick() -> void:
	for ally in living():
		var id: int = ally.get_instance_id()
		var moving: bool = not ally.arrived(1.2) and not ally.aiming and not ally.posted
		var left: float = flat_gap(ally.position,ally.goal) if moving else 0.0
		if not moving or not progress.has(id) or left<float(progress[id][0])-1.0 or not is_equal_approx(float(progress[id][2]),ally.goal.x):
			progress[id] = [left,clock,ally.goal.x if moving else 0.0]
			continue
		if clock-float(progress[id][1])<STUCK_AFTER: continue
		var next: Vector3 = ally.route[0] if not ally.route.is_empty() else ally.goal
		if ally.route.size()>1 and ally.position.distance_to(next)<2.0: next = ally.route[1]
		ally.position = next+Vector3.UP*0.1 if ally.direct else free_spot(ally.position.move_toward(next,4.0))
		if not ally.route.is_empty(): ally.route.remove_at(0)
		progress[id] = [flat_gap(ally.position,ally.goal),clock,ally.goal.x]

func order_camp() -> void:
	game.message("„Kārkļa” pavēle: atiešana uz meža nometni ziemeļrietumos.")
	for ally in living():
		ally.go(free_spot(posts.camp+Vector3(rng.randf_range(-5,5),0,rng.randf_range(-5,5))),2.8)

# Granāta pie pagastmājas: tur dzīvo rakstveža ģimene (vēsturiski granātas nelietoja).
func blast(at: Vector3) -> void:
	if flat_gap(at,hall.holder.global_position)<GRENADE_REACH:
		grenades_near += 1
		game.message("Granāta pie pagastmājas — blakus dzīvo rakstveža ģimene! −%d punkti." % GRENADE_PENALTY)

func penalty_points() -> int:
	return super.penalty_points()+grenades_near*GRENADE_PENALTY

# --- Spēlētājs ---

func interact() -> bool:
	var corpse: Node3D = corpse_cutter_near()
	if corpse!=null:
		take_cutter(corpse,game.player)
		return true
	for task in tasks:
		if task_open(task) and task_near(task,game.player.position):
			task_clock[task] = TAKE_TIME
			complete(task)
			return true
	return false

func role_place() -> String:
	return KAB_GROUPS.get(role_group,role_group)

# Uguns atbalsta vieta: 45–70 m pretī fasādei, no kurienes redz visvairāk ielas puses logu (stars no acu augstuma).
func support_spot() -> Vector3:
	var front: Vector3 = hall.holder.global_basis*Vector3(0,0,1)
	var side: Vector3 = hall.holder.global_basis*Vector3(1,0,0)
	var best: Vector3 = free_spot(hall.holder.global_position+front*55.0)
	var best_seen := -1
	for reach in [45.0,55.0,65.0,70.0]:
		for across in [0.0,-8.0,8.0,-16.0,16.0]:
			var spot: Vector3 = free_spot(hall.holder.global_position+front*(hall.DEPTH*0.5+reach)+side*across)
			var seen := 0
			for window in hall.windows:
				if window.outside.z<0.0: continue
				var at: Vector3 = hall.holder.to_global(window.outside)+Vector3.UP*1.3
				if game.combat.ray(spot+Vector3.UP*0.8,at,1).is_empty(): seen += 1
			if seen>best_seen: best_seen = seen; best = spot
	return best

# Nogriezēja vieta aiz ēkas sānis: no tās jāredz (bez reljefa, koku, ēku starpā) aizmugurējais logs un bēgšanas ceļš aiz tā.
# Attālumi — spēles iecere; priekšroka ~25 m aiz ēkas.
func cutoff_spot(sign: float) -> Vector3:
	var window := window_at(-9.0,false)
	var marks: Array = []
	for back in [1.5,6.0,12.0]: marks.append(hall.holder.to_global(window.outside+Vector3(0,0,-back))+Vector3.UP*1.2)
	var best := Vector3.INF
	var best_score := -INF
	for back in [15.0,20.0,25.0,30.0,35.0]:
		for across in [8.0,12.0,16.0,20.0,24.0]:
			var spot: Vector3 = ground(hall.holder.to_global(Vector3(-9.0+sign*across,0,-hall.DEPTH*0.5-back)))
			var seen := 0
			for mark in marks:
				if game.combat.ray(spot+Vector3.UP*1.0,mark,1).is_empty(): seen += 1
			var score: float = float(seen)*100.0-absf(back-25.0)-absf(across-14.0)*0.5
			if score>best_score: best_score = score; best = spot
	return free_spot(best)

func side_of_hall() -> Vector3:
	return (hall.holder.global_basis*Vector3(1,0,0)).normalized()

func own_post() -> Vector3:
	if role_group=="Vadu griezēji": return posts["wire_"+wire_of(role)] if not cut[wire_of(role)] else posts["cutoff_"+wire_of(role)]
	return posts.get(role_group,posts.stage)

func next_task() -> String:
	var order := ["weapons","documents","prisoners","flag"]
	for task in order:
		if task_open(task): return task
	return ""

func objective() -> Dictionary:
	var assault: bool = role_group in ["Trieciengrupa","Otrā stāva grupa","Uguns atbalsts"]
	if phase==4: return {"text":"Atej uz meža nometni ziemeļrietumos","at":posts.camp}
	if phase==3:
		if role_group=="Bloķētāji — Kuldīgas ceļš" or role_group=="Vadu griezēji": return {"text":"Auto no Kuldīgas puses: apšaudi un neielaid ciemā","at":own_post()}
		return {"text":"Turi vietu ciemā — tumsa, gaidām auto no Kuldīgas","at":own_post() if not assault else posts.yard}
	if phase==2: return {"text":"Pagastmāja ieņemta — ciemu tur līdz tumsai","at":own_post() if not assault else posts.yard}
	if role_group=="Uguns atbalsts":
		if phase==0: return {"text":"Ieņem vietu pretī fasādei ielas pusē un gaidi","at":posts.support}
		if alarm and not hidden_all and defenders_left()>0: return {"text":"Apklusini logus, no kuriem šauj aizstāvji (pie logiem %d)" % at_window.keys().filter(func(index): return not game.guards[index].dead).size(),"at":posts.support}
	if phase<=1 and not player_wire().is_empty(): return {"text":"Uzkāp stabā un pārgriez telefona vadus uz %s" % ("Kuldīgu" if player_wire()=="kuldiga" else "Sabili"),"at":posts["wire_"+player_wire()]}
	if phase<=1 and not alarm and role_group!="Vadu griezēji" and not WireCutter.has(game.player.model) and orphan_cutter()!=null and flat_gap(orphan_cutter().position,game.player.position)<60.0: return {"text":"Paņem kritušā vadu griezēja knaibles","at":orphan_cutter().position}
	if role_group=="Vadu griezēji" and phase<=1: return {"text":"Nogriez atkāpšanos aiz pagastmājas — apšaudi bēgošos","at":own_post()}
	if not assault: return {"text":"Slēdz ceļu — nevienu nelaid ne iekšā, ne ārā","at":own_post()}
	if phase==0: return {"text":"Pievirzies pagastmājai no aizmugures un gaidi svilpi","at":posts.stage}
	if role_group=="Trieciengrupa" and defenders_on(false)>0: return {"text":"Izgāz logu un ieņem milicijas telpas (1. stāvā %d)" % defenders_on(false),"at":hall.holder.to_global(window_at(-4.2,true).outside)}
	if role_group=="Otrā stāva grupa" and defenders_on(true)>0: return {"text":"Pa kāpnēm uz 2. stāvu — iznīcinātāju guļamtelpa (%d)" % defenders_on(true),"at":hall.holder.to_global(hall.stair_bottom)}
	var task := next_task()
	if not task.is_empty(): return {"text":TASK_TITLES[task].left(1).to_upper()+TASK_TITLES[task].substr(1),"at":task_point(task)}
	return {"text":"Ieņem pagastmāju (palikuši %d)" % defenders_left(),"at":hall.holder.global_position}

func _process(_delta: float) -> void:
	if not running() or not is_instance_valid(game.hud): return
	pose_cutters()
	var task := objective()
	var distance: float = game.player.position.distance_to(task.at)
	var left: float = maxf(0.0,game.weather.deadline-game.weather.timestamp)
	var done: int = tasks.values().filter(func(value): return value).size()
	game.show_objective(task.text,task.at)
	game.hud.text = "%s · „%s”, %s\n%s · %d m\nSavējie: %d no %d  ·  %s  ·  uzdevumi %d/4\nLaiks: %d min\n%s" % [TITLE,role,role_place(),task.text,distance,alive_count(),TEAM,"TRAUKSME" if alarm else "klusums",done,int(left/60.0),game.combat.status()]
	if phase==0 and not alarm and game.landscape.seen_from_watch(game.player.position) and flat_gap(game.player.position,hall.holder.global_position)>16.0: game.hud.text += "\nTevi var redzēt no pagastmājas — zogies aiz aizsega!" # 0.99.36
	if is_instance_valid(guide):
		guide.visible = game.playing()
		guide.position = task.at+Vector3.UP*2.4
		guide.text = "▼ %d m" % distance
	if is_instance_valid(leader_mark):
		var ahead := leader()
		leader_mark.visible = game.playing() and ahead!=null and phase!=1
		if ahead!=null:
			leader_mark.position = ahead.position+Vector3.UP*(2.15*ahead.model.scale.y)
			leader_mark.text = "▼ %s" % ahead.nickname
	if not game.playing(): return
	if game.combat.grappling(): game.hint.text = "SUNS IEĶĒRIES!  Spied peles kreiso pogu atkārtoti — nazis"
	for name in tasks:
		if task_open(name) and task_near(name,game.player.position): game.hint.text = "[%s]  %s" % [key("interact"),TASK_TITLES[name].left(1).to_upper()+TASK_TITLES[name].substr(1)]
	if corpse_cutter_near()!=null: game.hint.text = "[%s]  Paņemt kritušā biedra vadu griezēju (knaibles)" % key("interact")

# --- Telefona līnijas (0.99.35) ---

# Stabi gar ceļiem no pagastmājas: uz Kuldīgu (rietumi, tālāk gar mašīnas ceļu) un uz Sabili (dienvidi). Vienreiz uz apvidu.
func build_phone_lines() -> void:
	if is_instance_valid(phones): return
	phones = PhoneLines.new()
	phones.game = game
	game.add_child(phones)
	var kuldiga: Array = [hall.holder.global_position,at_map(WIRE_KULDIGA_M),at_map(BLOCK_M["Bloķētāji — Kuldīgas ceļš"])]
	for point in CAR_LINE_M.slice(1): kuldiga.append(at_map(point)) # tālāk gar ceļu, pa kuru brauc mašīna
	var sabile_end: Vector2 = BLOCK_M["Bloķētāji — Sabiles ceļš"]+(BLOCK_M["Bloķētāji — Sabiles ceļš"]-WIRE_SABILE_M).normalized()*150.0
	var sabile: Array = [hall.holder.global_position,at_map(WIRE_SABILE_M),at_map(BLOCK_M["Bloķētāji — Sabiles ceļš"]),at_map(sabile_end)]
	phones.build("kuldiga",kuldiga,wall_point(kuldiga[1]),at_map(WIRE_KULDIGA_M))
	phones.build("sabile",sabile,wall_point(sabile[1]),at_map(WIRE_SABILE_M))

# Vieta pagastmājas ārsienā (zem jumta) virzienā uz punktu — tur vadi ieiet ēkā.
func wall_point(toward: Vector3) -> Vector3:
	var local: Vector3 = hall.holder.to_local(toward)
	var flat := Vector2(local.x,local.z)
	var scale := minf(hall.LENGTH*0.5/maxf(absf(flat.x),0.01),hall.DEPTH*0.5/maxf(absf(flat.y),0.01))
	return hall.holder.to_global(Vector3(flat.x*scale*1.02,PhoneLines.WALL_Y,flat.y*scale*1.02))

# Kurš ar knaiblēm pašlaik stāv pie griešanas vietas (savējais vai spēlētājs). 0.99.37: ne tikai vadu griezēju grupa —
# knaibles var būt paņemtas no kritušā biedra.
func cutter_at(line: String) -> Node3D:
	var at: Vector3 = posts["wire_"+line]
	if game.combat.health>0 and WireCutter.has(game.player.model) and flat_gap(game.player.position,at)<CUT_REACH and (player_wire()==line or role_group=="Vadu griezēji"): return game.player
	for ally in living():
		if ally!=game.player and WireCutter.has(ally.model) and line_of(ally)==line and flat_gap(ally.position,at)<CUT_REACH: return ally
	return null

# Kuru līniju griež šis savējais: vadu griezēju vecākais — Kuldīgas, otrs — Sabiles; kas knaibles paņēmis — to, uz kuru gāja.
func line_of(ally: Node) -> String:
	return str(ally.get_meta("wire_line")) if ally.has_meta("wire_line") else wire_of(ally.nickname)

# Līnija, kuru jāgriež spēlētājam: savējā (vadu griezējam) vai tā, kurai griezēja vairs nav (ja spēlētājam ir knaibles).
func player_wire() -> String:
	if not WireCutter.has(game.player.model) or game.combat.health<=0: return ""
	if role_group=="Vadu griezēji" and not cut[wire_of(role)]: return wire_of(role)
	for line in cut:
		if not cut[line] and not line_manned(line): return line
	return ""

# Vai līnijai ir dzīvs savējais (ne spēlētājs) ar knaiblēm, vai kāds jau iet pēc kritušā knaiblēm.
func line_manned(line: String) -> bool:
	if fetch.has(line): return true
	if role_group=="Vadu griezēji" and wire_of(role)==line and WireCutter.has(game.player.model) and game.combat.health>0: return true
	for ally in living():
		if ally!=game.player and WireCutter.has(ally.model) and line_of(ally)==line: return true
	return false

# Kritušais savējais, kuram vēl ir knaibles (tuvākais spēlētājam).
func orphan_cutter() -> Node3D:
	var best: Node3D = null
	for ally in allies:
		if not is_instance_valid(ally) or not ally.dead or not WireCutter.has(ally.model): continue
		if best==null or flat_gap(ally.position,game.player.position)<flat_gap(best.position,game.player.position): best = ally
	return best

const TAKE_REACH := 1.8
func corpse_cutter_near() -> Node3D:
	if not running() or game.combat.health<=0 or WireCutter.has(game.player.model): return null
	var corpse := orphan_cutter()
	return corpse if corpse!=null and flat_gap(corpse.position,game.player.position)<TAKE_REACH else null

# Knaibles no kritušā pāriet pie taker (spēlētāja vai savējā).
func take_cutter(corpse: Node3D, taker: Node3D) -> void:
	WireCutter.detach(corpse.model)
	WireCutter.attach(taker.model)
	if taker==game.player:
		if not game.kit.extra_items.any(func(item): return str(item[0]).begins_with("Vadu griezējs")): game.kit.extra_items.append(["Vadu griezējs (knaibles)",1.6])
		var line := player_wire()
		game.message("Tu paņem kritušā „%s” knaibles.%s" % [corpse.nickname," Telefona vadi uz %s vēl nav pārgriezti." % ("Kuldīgu" if line=="kuldiga" else "Sabili") if not line.is_empty() else ""])
		game.combat.update_model()

# 0.99.37 (lietotājs: „ja biedrs kritis, tad šķēres var no viņa savākt”): ja līnijai vairs nav griezēja, savējais iet pēc
# kritušā knaiblēm un tad griež. Vispirms — dzīvs griezējs, kura līnija jau pārgriezta; citādi tuvākais savējais (ne uguns
# atbalsts, ne trieciengrupa — tie vajadzīgi uzbrukumam). Ja spēlētājam ir knaibles un viņš var griezt — to atstāj viņam.
func fetch_cutters() -> void:
	if phase>1: return
	for line in cut:
		if cut[line]:
			fetch.erase(line)
			continue
		if fetch.has(line):
			var job: Dictionary = fetch[line]
			if not is_instance_valid(job.who) or job.who.dead or not is_instance_valid(job.corpse) or not WireCutter.has(job.corpse.model):
				fetch.erase(line)
				continue
			if flat_gap(job.who.position,job.corpse.position)<1.6:
				take_cutter(job.corpse,job.who)
				send_cutter(job.who,line)
				fetch.erase(line)
				game.message("„%s” paņem kritušā griezēja knaibles un iet griezt vadus uz %s." % [job.who.nickname,"Kuldīgu" if line=="kuldiga" else "Sabili"])
			continue
		if line_manned(line) or player_wire()==line: continue
		var spare: Node3D = null # dzīvs griezējs ar knaiblēm, kura līnija jau pārgriezta
		for ally in living():
			if ally!=game.player and WireCutter.has(ally.model) and cut.get(line_of(ally),false): spare = ally
		if spare!=null:
			send_cutter(spare,line)
			game.message("„%s” iet griezt arī vadus uz %s." % [spare.nickname,"Kuldīgu" if line=="kuldiga" else "Sabili"])
			continue
		var corpse := orphan_cutter()
		if corpse==null: continue
		var runner: Node3D = null
		var runner_score := INF
		for ally in living():
			if ally==game.player or ally.group in ["Uguns atbalsts","Trieciengrupa","Otrā stāva grupa"] or climbs.has(ally.get_instance_id()): continue
			var score: float = flat_gap(ally.position,corpse.position)+(0.0 if ally.group=="Vadu griezēji" else 1000.0)
			if score<runner_score: runner = ally; runner_score = score
		if runner==null: continue
		fetch[line] = {"who":runner,"corpse":corpse}
		runner.go(free_spot(corpse.position),2.8)
		if "sneak" in runner: runner.sneak = not alarm

func send_cutter(ally: Node3D, line: String) -> void:
	ally.set_meta("wire_line",line)
	ally.go(posts["wire_"+line],2.8)
	if "sneak" in ally: ally.sneak = not alarm

func stop_cutting(line: String) -> void:
	var who: Variant = cut_by.get(line)
	cut_by.erase(line)
	if who==null or not is_instance_valid(who): return
	WireCutter.done(who.model)
	if who==game.player: game.combat.update_model()

# 0.99.37 (lietotājs: „lai pārgrieztu vadus, partizānam ir jāuzkāpj stabā”): griezējs pie staba uzkāpj ar kāpšļiem
# (CLIMB_SPEED m/s; rokas apskauj stabu, kājas pārmaiņus balstās pret to ar kāpšļiem), augšā — galva zem traversas —
# novelk vadus līdz rokām (pirmā daļa no CUT_TIME), tad griež; pēc pārgriešanas nokāpj un tikai tad iet uz nākamo vietu.
# Ja aiziet vai krīt — kāpšana beidzas (kritušais nokrīt zemē). Kāpšanas ātrums un augstums — spēles iecere.
const CLIMB_SPEED := 0.6
const CLIMB_GAP := 0.40      # gurni tik tālu no staba ass
const CLIMB_HEAD := 0.45     # galva tik zem traversas
const CROSSARM := 6.2        # traversa virs staba pamata (telephone_pole.res; stabs ierakts 0,25 m)
func climb_top(line: String, who: Node3D) -> float:
	return phones.cut_pole(line).y+CROSSARM-CLIMB_HEAD-1.75-who.global_position.y

func on_top(line: String) -> bool:
	var who := cutter_at(line)
	if who==null or not climbs.has(who.get_instance_id()): return false
	var entry: Dictionary = climbs[who.get_instance_id()]
	return entry.line==line and float(entry.h)>=climb_top(line,who)-0.03

func pose_cutters() -> void:
	if not is_instance_valid(phones): return
	var delta := get_process_delta_time()
	var busy := {}
	for line in cut:
		if cut[line]: continue
		var who: Node3D = cutter_at(line)
		if who==null:
			if cut_by.has(line): stop_cutting(line)
			phones.set_progress(line,0.0,Vector3.ZERO)
			continue
		var id := who.get_instance_id()
		busy[id] = true
		if not climbs.has(id) or climbs[id].line!=line: climbs[id] = {"who":who,"line":line,"h":0.0,"then":Vector3.INF}
		var entry: Dictionary = climbs[id]
		var top := climb_top(line,who)
		entry.h = move_toward(float(entry.h),top,CLIMB_SPEED*delta)
		place_climber(entry)
		if float(entry.h)<top-0.03:
			if cut_by.has(line): stop_cutting(line)
			phones.set_progress(line,0.0,Vector3.ZERO)
			climb_pose(entry,false)
			continue
		cut_by[line] = who
		var hand: Vector3 = who.model.to_global(WireCutter.FRONT+Vector3(0,0.15,-0.35))
		phones.set_progress(line,cut_clock[line]/(CUT_TIME*0.45),hand)
		WireCutter.cut_pose(game,who.model,maxf(0.0,cut_clock[line]-CUT_TIME*0.45),hand)
		climb_pose(entry,true)
	for id in climbs.keys(): # nokāpj (vadi pārgriezti vai aizgāja), kritušais nokrīt
		if busy.has(id): continue
		var entry: Dictionary = climbs[id]
		var who: Node3D = entry.who
		if not is_instance_valid(who) or who.dead or (who==game.player and game.combat.health<=0):
			if is_instance_valid(who): who.model.position = Vector3.ZERO
			climbs.erase(id)
			continue
		entry.h = move_toward(float(entry.h),0.0,CLIMB_SPEED*1.4*delta)
		if who==game.player and flat_gap(who.position,posts["wire_"+str(entry.line)])>CUT_REACH: entry.h = 0.0 # aizgāja — nolec
		if float(entry.h)>0.0:
			place_climber(entry)
			climb_pose(entry,false)
			continue
		who.model.position = Vector3.ZERO
		climbs.erase(id)
		if entry.then!=Vector3.INF and who!=game.player: who.go(entry.then,2.8,true)

# Modelis pie staba augstumā h (fiziskais ķermenis paliek zemē pie staba; CUT_STAND ir tikai 0,9 m).
func place_climber(entry: Dictionary) -> void:
	var who: Node3D = entry.who
	var pole: Vector3 = phones.cut_pole(entry.line)
	var side: Vector3 = phones.cut_side(entry.line)
	var h: float = entry.h
	var hug := Vector3(pole.x+side.x*CLIMB_GAP,0,pole.z+side.z*CLIMB_GAP)
	var spot: Vector3 = Vector3(who.global_position.x,0,who.global_position.z).lerp(hug,clampf(h/0.5,0.0,1.0))
	who.model.global_position = Vector3(spot.x,who.global_position.y+h,spot.z)
	if who!=game.player:
		who.facing = -side
		who.model.rotation.y = atan2(side.x,side.z)

# Kāpšanas poza: rokas apskauj stabu (kāpjot pārmaiņus pārtver), kājas ar kāpšļiem pret stabu (pārmaiņus soli augstāk).
# Griežot rokas tur knaibles (WireCutter.cut_pose()), kājas stāv.
func climb_pose(entry: Dictionary, cutting: bool) -> void:
	var who: Node3D = entry.who
	var rig: Skeleton3D = who.model.get_meta("skeleton") if who.model.has_meta("skeleton") else null
	if rig==null: return
	var pole: Vector3 = phones.cut_pole(entry.line)
	var side: Vector3 = phones.cut_side(entry.line)
	var across := side.cross(Vector3.UP).normalized()
	var base: float = who.model.global_position.y
	var step: float = 0.0 if cutting else float(entry.h)*TAU/0.8 # viens kāpiens ~0,4 m
	for index in range(2):
		var part: String = ["L","R"][index]
		var sign_value: float = 1.0 if part=="L" else -1.0
		var lift: float = 0.18*sin(step+PI*index)
		var foot: Vector3 = Vector3(pole.x,base+0.42+lift,pole.z)+side*0.16+across*sign_value*0.10
		var knee: Vector3 = foot+across*sign_value*0.6+side*0.35+Vector3.UP*0.4
		game.art.poses.limb(rig,rig.find_bone("UpperLeg."+part),rig.find_bone("LowerLeg."+part),rig.find_bone("LowerLeg."+part+"_end"),foot,knee)
		if cutting: continue
		var grip: Vector3 = Vector3(pole.x,base+1.45+0.22*sin(step+PI*index+PI*0.5),pole.z)+side*0.13+across*sign_value*0.09
		game.art.fit_arm(rig,part,grip)

# --- Beigas ---

func clear() -> void:
	if not running(): return
	for line in cut_by.keys(): stop_cutting(line)
	WireCutter.detach(game.player.model)
	game.kit.extra_items = []
	for person in prisoners+family:
		if is_instance_valid(person): person.queue_free()
	prisoners.clear(); family.clear()
	civilians.clear()
	if is_instance_valid(flag_node): flag_node.queue_free()
	for index in range(game.guards.size()):
		var guard = game.guards[index]
		guard.hold_at = Vector3.INF
		guard.riding = false
		guard.model.set_meta("prone",false)
	super.clear()
	for guard in game.guards: # Kabilē ārpus misijas sargu nav (game.gd)
		guard.set_physics_process(false); guard.hide(); guard.collision_layer = 0

func enemy_total() -> int:
	return spots.size()+SCOUTS.size()

func result_title(won: bool, reason: String) -> String:
	return "PAGASTMĀJA IEŅEMTA" if won else "GRUPA SAKAUTA" if reason=="dead" else "AKCIJA IZGĀZUSIES"

func result_body(won: bool, reason: String) -> String:
	if won: return "Pagastmāja ieņemta, ciems turēts līdz tumsai, grupa atgājusi uz meža nometni."
	if reason=="friendly": return "Tu iešāvi savējam („%s”). Par to misija ir izgāzta." % friendly
	if reason=="surrender": return "Tu noliki ieroci un padevies."
	if reason=="dead": return "Neviena izvēlama kaujinieka vairs nav." if possessable().is_empty() else "Tu atteicies turpināt pēc sava kaujinieka nāves."
	return "Laiks beidzies: pagastmāja nebija ieņemta līdz 08.10 vai grupa neatgāja līdz 19.15 (spēles termiņi)."

func report(won: bool, reason: String) -> String:
	var debrief = game.debrief
	var titles := ["izolēt ciemu (vadi, ceļi)","ieņemt pagastmāju","paņemt ieročus un dokumentus, atbrīvot apcietinātos, izkārt karogu","atiet uz meža nometni"]
	var done: Array = []
	for index in range(4): done.append("%s — %s" % [titles[index],"jā" if steps[index] else "nē"])
	var lines: Array = ["MISIJAS ATSKAITE","","Iznākums: %s" % result_title(won,reason).to_lower()]
	lines.append("Soļi: "+"; ".join(done))
	var parts: Array = []
	for task in tasks: parts.append("%s — %s" % [TASK_TITLES[task],"jā" if tasks[task] else "nē"])
	lines.append("Uzdevumi ēkā: "+"; ".join(parts))
	lines.append("Ilgums spēlē: %s" % debrief.duration_text(debrief.elapsed))
	lines.append("Savējie: krituši %d no %d%s" % [fallen.size(),TEAM," („"+"”, „".join(fallen)+"”)" if not fallen.is_empty() else ""])
	var dead := 0
	var wounded := 0
	for index in spots.keys()+SCOUTS:
		var guard = game.guards[index]
		if guard.dead and not guard.cowering and not guard.fled and not captured.has(index): dead += 1
		elif guard.health<100: wounded += 1
	lines.append("Pretinieks: krituši %d, ievainoti %d, gūstā %d (paslēpušies %d) no %d" % [dead,wounded,captured.size(),game.guards.filter(func(guard): return guard.cowering).size(),enemy_total()])
	var ally_shots := 0
	for ally in allies:
		if is_instance_valid(ally): ally_shots += ally.shots
	lines.append("Munīcija — tavi šāvieni: %d; biedru šāvieni: %d; pretinieka izšautās patronas: %d" % [debrief.shots(),ally_shots,debrief.enemy_rounds()])
	var fines: Array = []
	for key in losses:
		if int(losses[key])>0: fines.append("%s %d × %d" % [LOSS_TITLES[key],losses[key],PENALTY[key]])
	if grenades_near>0: fines.append("granātas pie pagastmājas %d × %d" % [grenades_near,GRENADE_PENALTY])
	lines.append("Soda punkti: %s" % ("nav" if fines.is_empty() else "−%d (%s)" % [penalty_points(),"; ".join(fines)]))
	lines.append("Auto no Kuldīgas: %s" % {"":"neatbrauca","drive":"vēl brauca","stop":"stāvēja pie ciema","back":"brauca atpakaļ","gone":"aizbrauca vai palika","wrecked":"sašauts"}.get(van_state,van_state))
	lines.append("Tavs kaujinieks beigās: „%s”, %s · tēla maiņas: %d" % [role,"dzīvs" if game.combat.health>0 else "kritis",debrief.switches])
	lines.append("")
	var past: Dictionary = debrief.historical(ID)
	lines.append("Vēsturiski: %s" % past.get("iznakums",""))
	lines.append("Partizāni krituši: %s · gūstā: %s · pretinieka zaudējumi: %s · ilgums: %s" % [debrief.known(past.get("partizani_krituši")),debrief.known(past.get("partizani_gusta")),debrief.known(past.get("pretinieka_zaudejumi")),debrief.known(past.get("ilgums"))])
	lines.append("Aizstāvju skaits un izvietojums ēkā, grupu ceļi un laiki ir spēles iecere (avotos: ap 25 aizstāvju, norises secība un iznākums).")
	return "\n".join(lines)

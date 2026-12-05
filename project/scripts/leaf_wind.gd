extends RefCounted
# Lapu kustības vējā automātika (iestatījums „Lapu kustība vējā: Automātiski”).
# Vājākai videokartei lapu un zaru kustība ir par dārgu: katrai koka virsotnei katrā kadrā jārēķina nobīde.
# Tāpēc pirmajā Kliģenes spēlēšanas reizē ar katru videokarti spēle pati salīdzina kadru ātrumu ar kustību un bez tās:
# pēc SETTLE sekundēm pamīšus ROUNDS reizes mēra SLICE sekundes bez kustības un SLICE sekundes ar kustību
# (pirmās SKIP sekundes pēc pārslēgšanas neskaita — tad dzinējs sagatavo ēnotāju). Ja ar kustību kadru ir mazāk par
# RATIO no ātruma bez tās un mazāk par FAST kadriem sekundē, kustību izslēdz un to atceras (settings.gd leaf_wind_result()).
# Skaitļi ir autora izvēle. Pauze mērījumu sāk no jauna.
const SETTLE := 4.0
const SLICE := 1.5
const SKIP := 0.3
const ROUNDS := 2
const RATIO := 0.85
const FAST := 55.0
var done := false
var waited := 0.0
var phase := 0
var slice := 0.0
var time := [0.0,0.0]
var frames := [0,0]

func restart() -> void:
	waited = 0.0; phase = 0; slice = 0.0; time = [0.0,0.0]; frames = [0,0]

# Vai šajā mērījuma posmā kustībai jābūt ieslēgtai.
func wanted_on() -> bool:
	return waited>=SETTLE and phase%2==1

# Viens kadrs. Atgriež -1, kamēr mēra; 1 — kustība paliek; 0 — kustība jāizslēdz.
func feed(delta: float) -> int:
	if waited<SETTLE:
		waited += delta
		return -1
	var side := phase%2
	slice += delta
	if slice>SKIP: time[side] += delta; frames[side] += 1
	if slice>=SLICE+SKIP: slice = 0.0; phase += 1
	if phase<ROUNDS*2: return -1
	return 0 if rate(1)<FAST and rate(1)<rate(0)*RATIO else 1

func rate(side: int) -> float:
	return frames[side]/maxf(time[side],0.001)

func update(game: Node3D, delta: float) -> void:
	if done: return
	var settings: Node = game.get_node("/root/UserSettings")
	var land = game.landscape
	if land==null or land.wind_parts.is_empty() or not settings.leaf_wind_trial(): done = true; return
	if not game.active():
		restart(); land.use_wind(false); return
	var verdict := feed(delta)
	if verdict<0: land.use_wind(wanted_on()); return
	done = true
	settings.leaf_wind_result(verdict==0)
	land.use_wind(verdict==1)
	if verdict==0: game.message("Lapu kustība vējā izslēgta: ar to spēle bija lēnāka (%d pret %d kadriem sekundē). To var mainīt iestatījumos." % [roundi(rate(1)),roundi(rate(0))])

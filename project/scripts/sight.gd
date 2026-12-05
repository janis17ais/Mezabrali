extends RefCounted
# Redzamība: cik tālu viens cilvēks pamana otru. Lieto apvidus misijās (scenario.gd): sargi pret savējiem un spēlētāju,
# savējie pret sargiem. Skaitļi ir spēles pieņēmumi, kas izvēlēti tā, lai atbilstu ikdienas pieredzei:
#  - stāvošu cilvēku klajā laukā dienā pamana vairākus simtus metru tālu (FULL_RANGE);
#  - jo mazāk no cilvēka redzams pāri zālei, labībai vai krūmiem, jo tuvāk jāpienāk (range_for()): tupošu garā zālē vai
#    guļošu parastā zālē pamana tikai no dažiem metriem (HIDDEN_RANGE);
#  - krēslā un naktī redz tuvāk (light()); nekustīgu pamana grūtāk (STILL); mierīgs, neko negaidošs novērotājs — sliktāk (CALM);
#  - mežs un jaunaudze uz skata līnijas aizsedz: mežā redz ap 50 m, cauri jaunaudzei — ap 10 m (screen());
#  - cilvēks redz sev priekšā (±75°), aiz muguras — tikai dažus soļus (NEAR);
#  - šāviena uzliesmojumu dienā redz tuvāk nekā tumsā; no krūmiem vai labības šāvēju atrast grūtāk (flash_seen()).
const FULL_RANGE := 450.0
const HEIGHTS := [1.75,1.0,0.35] # stāv, tup, guļ — metri virs zemes
const STAND := 0
const CROUCH := 1
const PRONE := 2
const SIZE_POWER := 0.7
const HIDDEN_RANGE := 6.0
const NEAR := 3.0
const ARC := 0.25 # cos 75°
const STILL := 0.6
const CALM := 0.4
const FOREST_FADE := 25.0 # metros meža redzamība krīt e reizes
const BRUSH_FADE := 6.0
const STEP := 6.0
const CROP_HEIGHT := 1.2
const BRUSH_HEIGHT := 2.5
const FLASH_DAY := 150.0
const FLASH_NIGHT := 430.0
const FLASH_HIDDEN := 0.4 # šāvējs krūmos vai labībā
var game: Node3D

# Gaisma: 1 — diena, ap 0,5 — saulrieta brīdis, 0,05 — nakts.
func light() -> float:
	var sun: float = game.weather.sun_alt
	if sun>=6.0: return 1.0
	if sun>=0.0: return lerpf(0.55,1.0,sun/6.0)
	if sun>=-6.0: return lerpf(0.18,0.55,(sun+6.0)/6.0)
	if sun>=-12.0: return lerpf(0.05,0.18,(sun+12.0)/6.0)
	return 0.05

# Cik augsta veģetācija ir vietā p (zāle, labība, jaunaudze).
func cover_height(p: Vector3) -> float:
	var land = game.landscape
	if land.has_method("young_stand") and land.young_stand(p.x,p.z): return BRUSH_HEIGHT
	if land.has_method("field_kind") and land.field_kind(p.x,p.z)==1: return CROP_HEIGHT
	return land.grass_height(p)

# No cik metriem pamana cilvēku vietā at: posture — STAND, CROUCH vai PRONE; still — nekustas; calm — novērotājs neko negaida.
func range_for(at: Vector3, posture: int, still: bool, calm: bool) -> float:
	var shown: float = float(HEIGHTS[posture])-cover_height(at)
	var hidden: float = HIDDEN_RANGE*maxf(light(),0.5)
	if shown<=0.02: return hidden
	return maxf(hidden,FULL_RANGE*pow(shown/float(HEIGHTS[STAND]),SIZE_POWER)*light()*(STILL if still else 1.0)*(CALM if calm else 1.0))

# Cik daudz no skata paliek pāri pēc meža un jaunaudzes uz līnijas (1 — nekas neaizsedz).
func screen(from: Vector3, to: Vector3) -> float:
	var land = game.landscape
	if not land.has_method("depth_in_forest"): return 1.0
	var steps := int(Vector2(to.x-from.x,to.z-from.z).length()/STEP)
	var forest := 0.0
	var brush := 0.0
	for index in range(1,steps+1):
		var p: Vector3 = from.lerp(to,float(index)/float(steps+1))
		if land.young_stand(p.x,p.z): brush += STEP
		elif land.depth_in_forest(p)>0.0: forest += STEP
	return exp(-forest/FOREST_FADE-brush/BRUSH_FADE)

func ahead(facing: Vector3, offset: Vector3) -> bool:
	offset.y = 0
	return offset.length()<=NEAR or Vector3(facing.x,0,facing.z).normalized().dot(offset.normalized())>=ARC

# Vai novērotājs (acis vietā eye, skatās virzienā facing) redz cilvēku vietā at.
func sees(eye: Vector3, facing: Vector3, at: Vector3, posture: int, still: bool, calm: bool) -> bool:
	var offset: Vector3 = at-eye
	var distance: float = Vector2(offset.x,offset.z).length()
	if distance>FULL_RANGE or not ahead(facing,offset): return false
	var reach: float = range_for(at,posture,still,calm)
	if distance>reach: return false
	if distance>HIDDEN_RANGE and distance>reach*screen(eye,at): return false
	return game.combat.ray(eye,at+Vector3.UP*float(HEIGHTS[posture])*0.8,1).is_empty()

# Vai redz šāviena uzliesmojumu vietā at (tad šāvēja vieta ir zināma precīzi).
func flash_seen(eye: Vector3, facing: Vector3, at: Vector3) -> bool:
	var offset: Vector3 = at-eye
	if not ahead(facing,offset): return false
	var reach: float = lerpf(FLASH_NIGHT,FLASH_DAY,light())*screen(eye,at)*(FLASH_HIDDEN if cover_height(at)>=CROP_HEIGHT else 1.0)
	return Vector2(offset.x,offset.z).length()<=reach and game.combat.ray(eye,at+Vector3.UP*1.2,1).is_empty()

extends RefCounted
# Pārlādēšanas kustība (0.99.23): kur katrā brīdī ir abas plaukstas, magazīna un cik ierocis sasvērts — ieroča telpā (metri;
# −z uz stobra galu, +y uz augšu, +x pa labi). To lieto gan tēls no malas (art.gd animate()), gan rokas skatā no acīm
# (art.gd pose_first_person_hands(), player.gd update_view()).
#
# Kārtība un daļas (t no 0 līdz 1) ņemtas no lietotāja atsūtītajiem FPS animāciju paraugiem, nomērot plaukstu, magazīnas un
# aizslēga kaulu kustību (rīki un skaitļi — tools/reload_samples/README.md repozitorija saknē):
#  • AKM pārlādēšana (akm-reload-animation, 4,35 s): kreisā plauksta atstāj priekšložu 0–0,10; satver magazīnu un spiež
#    aizturi 0,10–0,31; vecā magazīna ārā 0,31–0,48; jaunā iekšā un iesēdināta 0,52–0,76; plauksta atpakaļ 0,76–0,90;
#  • šautene ar magazīnu (rifle-animated, pilnā pārlādēšana ap 2,6 s): magazīna ārā līdz 0,38, jaunā iekšā 0,54–0,62,
#    aizslēga rokturis atpakaļ 0,69–0,85, plauksta atpakaļ 0,85–1;
#  • pistole FN 502 (fps-animations-fn-502-tactical, FN_ReloadFull 2,98 s): magazīna ārā 0,05–0,15, jaunā iekšā līdz 0,45,
#    aizslēgs 0,45–0,80.
# Labā plauksta magazīnas maiņā paliek uz roktura (visos paraugos tā gandrīz nekustas). Aptveres šautenēm (Mauser 98k,
# Mosins) un lentes ložmetējam (MG 34) paraugu nav — to kārtība ir pēc ieroču uzbūves (aizslēgs augšup–atpakaļ, aptvere
# vadotnē, patronas ar īkšķi lejā, aizslēgs uz priekšu–lejā; MG 34 — vāks vaļā, lente, vāks ciet, rokturis) un laiki ir
# spēles iecere. Paraugu modeļi un animācijas spēlē netiek izmantoti — tikai nomērītās laika daļas.

# Ieroča vietas (ieroča telpā). Magazīnu centri un MG 34 lentes kārba — no modeļiem (MP 40 Object_11, MG 34 mg_34_mag_0);
# pārējās vietas — novērtētas pēc modeļa izmēriem.
const SPOTS := {
	"mp40":{"mag":Vector3(0,-0.15,-0.144),"out":Vector3(-0.05,-0.42,-0.05),"pouch":Vector3(-0.12,-0.40,0.20),"handle":Vector3(-0.04,0.01,-0.02),"pull":0.09,"hand":"L"},
	"stg44":{"mag":Vector3(0,-0.15,-0.12),"out":Vector3(-0.05,-0.42,-0.02),"pouch":Vector3(-0.12,-0.40,0.22),"handle":Vector3(-0.04,0.03,-0.25),"pull":0.07,"hand":"L"},
	"ppsh":{"mag":Vector3(0,-0.10,-0.10),"out":Vector3(-0.06,-0.38,-0.04),"pouch":Vector3(-0.12,-0.40,0.20),"handle":Vector3(0.035,0.02,-0.02),"pull":0.07,"hand":"R"},
	"mg34":{"mag":Vector3(-0.088,-0.03,-0.028),"out":Vector3(-0.22,-0.30,0.0),"pouch":Vector3(-0.20,-0.38,0.18),"cover":Vector3(0.0,0.07,-0.06),"handle":Vector3(0.045,0.0,-0.10),"pull":0.12,"hand":"R"},
	"kar98":{"handle":Vector3(0.065,-0.005,-0.065),"charger":Vector3(0.0,0.045,-0.14),"pouch":Vector3(0.20,-0.30,0.18),"pull":0.09},
	"kar98s":{"handle":Vector3(0.065,-0.005,-0.065),"charger":Vector3(0.0,0.045,-0.14),"pouch":Vector3(0.20,-0.30,0.18),"pull":0.09},
	"mosin":{"handle":Vector3(0.075,-0.01,0.16),"charger":Vector3(0.018,0.03,0.08),"pouch":Vector3(0.22,-0.30,0.40),"pull":0.09},
	"pistol":{"mag":Vector3(0,-0.11,0.05),"out":Vector3(-0.05,-0.30,0.10),"pouch":Vector3(-0.15,-0.30,0.15),"slide":Vector3(0,0.03,0.06),"pull":0.04}}

# Pārlādēšanas laiks sekundēs (combat.gd). Magazīnu ieročiem — paraugu pilnā pārlādēšana ap 2,6 s (rifle-animated);
# pistolei — FN 502 pilnā 2,98 s, noapaļots uz leju (P 38 magazīnas aizture ir apakšā); aptverei un lentei — spēles iecere.
const TIMES := {"mp40":2.6,"stg44":2.6,"ppsh":2.8,"mg34":4.5,"kar98":3.2,"kar98s":3.2,"mosin":3.2,"pistol":2.4}

static func family(kind: String) -> String:
	if kind in ["kar98","kar98s","mosin"]: return "clip"
	if kind=="mg34": return "belt"
	if kind=="pistol": return "pistol"
	if SPOTS.has(kind): return "box"
	return "clip"

static func duration(kind: String) -> float:
	return float(TIMES.get(kind,2.6))

# Atslēgas kadri: [t, kreisā, labā, magazīna, rekvizīts redzams, sasvērums (rad, ap stobru), pacēlums (rad), aizslēgs 0..1].
# null plaukstai — uz sava tvēriena (grip); null magazīnai — ieročā savā vietā.
static func keys(kind: String) -> Array:
	var s: Dictionary = SPOTS.get(kind,SPOTS.kar98)
	match family(kind):
		"box":
			var mag: Vector3 = s.mag
			var below := mag+Vector3(-0.015,-0.07,0.01)  # plauksta ap magazīnas apakšu
			var handle: Vector3 = s.handle
			var back := handle+Vector3(0,0,s.pull)
			var left_cocks: bool = s.hand=="L"
			return [
				[0.00,null,null,null,false,0.0,0.0,0.0],
				[0.10,below,null,null,false,0.30,0.12,0.0],
				[0.31,below+Vector3(0,0.01,0),null,null,false,0.34,0.14,0.0],
				[0.40,s.out,null,s.out+Vector3(0.015,0.07,-0.01),false,0.36,0.14,0.0],
				[0.48,s.pouch,null,null,true,0.34,0.12,0.0],
				[0.56,below+Vector3(0,-0.06,0),null,null,true,0.34,0.14,0.0],
				[0.66,below,null,null,false,0.34,0.14,0.0],
				[0.69,handle if left_cocks else null,null if left_cocks else handle,null,false,0.20,0.10,0.0],
				[0.78,back if left_cocks else null,null if left_cocks else back,null,false,0.16,0.10,1.0],
				[0.85,handle if left_cocks else null,null if left_cocks else handle,null,false,0.10,0.06,0.0],
				[1.00,null,null,null,false,0.0,0.0,0.0]]
		"belt":
			var cover: Vector3 = s.cover
			var lifted := cover+Vector3(0,0.10,0.04)
			var box: Vector3 = s.mag
			var hold := box+Vector3(-0.02,-0.06,0.0)
			return [
				[0.00,null,null,null,false,0.0,0.0,0.0],
				[0.10,null,cover,null,false,-0.10,0.10,0.0],
				[0.18,null,lifted,null,false,-0.12,0.12,0.0],
				[0.28,hold,lifted,null,false,-0.14,0.12,0.0],
				[0.38,s.out,lifted,s.out+Vector3(0.02,0.06,0),false,-0.14,0.12,0.0],
				[0.48,s.pouch,lifted,null,true,-0.14,0.12,0.0],
				[0.58,hold,lifted,null,true,-0.14,0.12,0.0],
				[0.66,cover+Vector3(-0.06,0.01,0.0),lifted,null,false,-0.14,0.12,0.0],
				[0.72,null,cover+Vector3(0,0.02,0),null,false,-0.10,0.10,0.0],
				[0.78,null,s.handle,null,false,-0.06,0.08,0.0],
				[0.86,null,s.handle+Vector3(0,0,s.pull),null,false,-0.06,0.08,1.0],
				[0.90,null,s.handle,null,false,-0.04,0.06,0.0],
				[1.00,null,null,null,false,0.0,0.0,0.0]]
		"pistol":
			var mag: Vector3 = s.mag
			var below := mag+Vector3(-0.01,-0.05,0.0)
			return [
				[0.00,null,null,null,false,0.0,0.0,0.0],
				[0.05,below,null,null,false,0.25,0.25,0.0],
				[0.15,s.out,null,s.out+Vector3(0.01,0.05,0),false,0.30,0.30,0.0],
				[0.30,s.pouch,null,null,true,0.30,0.30,0.0],
				[0.40,below+Vector3(0,-0.04,0),null,null,true,0.30,0.30,0.0],
				[0.45,below,null,null,false,0.30,0.30,0.0],
				[0.55,s.slide,null,null,false,0.15,0.20,0.0],
				[0.68,s.slide+Vector3(0,0,s.pull),null,null,false,0.12,0.20,1.0],
				[0.80,s.slide,null,null,false,0.08,0.10,0.0],
				[1.00,null,null,null,false,0.0,0.0,0.0]]
	# Aptvere: labā plauksta pie aizslēga roktura; kreisā paliek uz priekšlodes.
	var handle: Vector3 = s.handle
	var up := handle+Vector3(0,0.035,0)
	var back := up+Vector3(0,0,s.pull)
	var charger: Vector3 = s.charger
	return [
		[0.00,null,null,null,false,0.0,0.0,0.0],
		[0.10,null,handle,null,false,-0.30,0.18,0.0],
		[0.16,null,up,null,false,-0.32,0.18,0.3],
		[0.24,null,back,null,false,-0.34,0.18,1.0],
		[0.34,null,s.pouch,null,true,-0.34,0.20,1.0],
		[0.44,null,charger+Vector3(0.0,0.06,0),null,true,-0.34,0.22,1.0],
		[0.52,null,charger+Vector3(0.0,0.03,0),null,true,-0.34,0.22,1.0],
		[0.62,null,charger+Vector3(0.0,0.0,0),null,true,-0.34,0.22,1.0],
		[0.70,null,back,null,false,-0.34,0.20,1.0],
		[0.80,null,up,null,false,-0.32,0.18,0.3],
		[0.86,null,handle,null,false,-0.28,0.16,0.0],
		[1.00,null,null,null,false,0.0,0.0,0.0]]

# Stāvoklis brīdī t (0..1). grip_l, grip_r — tvērienu vietas ieroča telpā (tām aizstāj null). Atgriež:
# {"L","R": mērķis vai null (uz tvēriena), "mag": magazīnas centrs vai null, "prop": bool, "roll","pitch": rad, "bolt": 0..1,
#  "weight": 0..1 — cik tālu no parastās turēšanas (ieroča pagrieziens un rokas)}.
static func pose(kind: String, t: float, grip_l: Vector3, grip_r: Vector3) -> Dictionary:
	var frames := keys(kind)
	t = clampf(t,0.0,1.0)
	var index := 0
	while index<frames.size()-2 and t>float(frames[index+1][0]): index += 1
	var a: Array = frames[index]
	var b: Array = frames[index+1]
	var span := maxf(0.0001,float(b[0])-float(a[0]))
	var w := smoothstep(0.0,1.0,(t-float(a[0]))/span)
	var s: Dictionary = SPOTS.get(kind,{})
	var home_mag: Vector3 = s.get("mag",Vector3.ZERO)
	var out := {"roll":lerpf(a[5],b[5],w),"pitch":lerpf(a[6],b[6],w),"bolt":lerpf(a[7],b[7],w),"prop":bool(a[4]) if w<0.5 else bool(b[4])}
	for side in [["L",1,grip_l],["R",2,grip_r]]:
		var from: Variant = a[side[1]]
		var to: Variant = b[side[1]]
		out[side[0]] = null if from==null and to==null else (side[2] if from==null else from).lerp(side[2] if to==null else to,w)
	var mag_a: Variant = a[3]
	var mag_b: Variant = b[3]
	out["mag"] = null if mag_a==null and mag_b==null else (home_mag if mag_a==null else mag_a).lerp(home_mag if mag_b==null else mag_b,w)
	# Magazīna, kas „ārā” (starp izņemšanu un jaunās ielikšanu), modelī nav redzama: jaunā ir rekvizīts plaukstā.
	var gone: Vector2 = {"box":Vector2(0.40,0.62),"belt":Vector2(0.38,0.62),"pistol":Vector2(0.15,0.43)}.get(family(kind),Vector2(2,2))
	out["mag_gone"] = t>gone.x and t<gone.y
	out["weight"] = smoothstep(0.0,0.08,t)*(1.0-smoothstep(0.90,1.0,t))
	return out

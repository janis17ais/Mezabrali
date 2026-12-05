extends RefCounted
# Trāpījuma iespēja uz vienu šāvienu atkarībā no attāluma — vienāda savējiem (ally.gd) un pretiniekam (scenario.gd crossfire()).
#
# Pamats ir mērījums, nevis minējums: ASV armijas Operāciju izpētes biroja ziņojums ORO-T-160 „Operational Requirements for
# an Infantry Hand Weapon” (N. Hitchman, 1952; https://archive.org/stream/DTIC_AD0000346/DTIC_AD0000346_djvu.txt), Fortbeninga
# šaušanas izmēģinājumi ar šauteni M1 pa cilvēka silueta mērķi, kas parādās uz 3 sekundēm, strēlnieks guļus.
# Zemākās kvalifikācijas strēlnieki („marksmen”), šaujot pa vienam, trāpīja (1. un 2. izmēģinājuma vidējais):
#   110 jardi (100 m) — 0,61;  205 jardi (187 m) — 0,22;  265 jardi (242 m) — 0,27;  310 jardi (283 m) — 0,23.
# Labākie strēlnieki („experts”): 0,88; 0,40; 0,47; 0,41. Par 500 jardiem ziņojums saka tikai „neapmierinoši” — vērtība
# 500 m (0,08) un tuvāk par 100 m (0,65) ir autora pieņēmums.
# 3. izmēģinājumā mērķis parādījās negaidīti uz 1 sekundi: 110 jardos trāpīja 0,27–0,50, 265 jardos 0,06. Kaujā mērķis kustas
# un slēpjas, tāpēc visam piemērots reizinātājs COMBAT = 0,6 — autora izvēle starp abiem izmēģinājumu veidiem.
#
# Pārējiem ieročiem trāpījumu tabulu avotos nav (padomju pamācības dod tikai attālumu, līdz kuram „labākie rezultāti”:
# šautenei 400 m, PPŠ īsām kārtām 200 m un garām 100 m, DP līdz 800 m). Tāpēc tiem ņemta tā pati līkne, izstiepta vai saspiesta
# pēc ieroča tāluma (stretch), un reizināta ar prasmi/kārtas izkliedi (skill) — abi ir autora izvēle, nevis avota skaitlis.
const CURVE := [Vector2(0,0.65),Vector2(100,0.61),Vector2(187,0.22),Vector2(242,0.27),Vector2(283,0.23),Vector2(500,0.08)]
const COMBAT := 0.6
# Iznīcinātāju bataljona kaujinieks („istrebiķelis”) šauj par 20 % sliktāk nekā mežabrāļi un čekisti (lietotāja norāde, 0.99.10).
const MILITIA := 0.8
# Pretinieka ieroči (range — tālākais attālums, kurā šauj) un trāpījuma postījums; vienādi pa spēlētāju (guard.gd
# shoot_if_clear()) un pa viņa biedriem (scenario.gd crossfire()). Postījums ir autora izvēle.
const GUARD := {"mosin":{"range":500.0,"skill":1.0,"stretch":1.0,"damage":34},"ppsh":{"range":200.0,"skill":0.5,"stretch":2.0,"damage":14},"dp27":{"range":800.0,"skill":0.22,"stretch":0.625,"damage":20},"mp40":{"range":200.0,"skill":0.5,"stretch":2.0,"damage":12}} # mp40 — Kabiles iznīcinātājiem (vācu automāti, Bambals); kā PPŠ, postījums mazāks — autora izvēle

# Šautenes līkne attālumā meters (lineāri starp mērījumu punktiem; tālāk par pēdējo — pēdējā vērtība).
static func rifle(meters: float) -> float:
	if meters<=CURVE[0].x: return CURVE[0].y
	for index in range(1,CURVE.size()):
		if meters<=CURVE[index].x:
			return lerpf(CURVE[index-1].y,CURVE[index].y,(meters-CURVE[index-1].x)/(CURVE[index].x-CURVE[index-1].x))
	return CURVE[CURVE.size()-1].y

# spec: {"skill": reizinātājs, "stretch": ar cik reizina attālumu, pirms skatās šautenes līknē}.
static func chance(spec: Dictionary, meters: float) -> float:
	return clampf(rifle(meters*float(spec.get("stretch",1.0)))*float(spec.get("skill",1.0))*COMBAT,0.0,0.95)

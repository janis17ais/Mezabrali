extends RefCounted
# Pistoļu modeļi (ieroča telpa: stobrs uz -Z, augšup +Y, metri). Modeļi no Sketchfab ar licenci CC BY 4.0:
#   p38  — „Pistol Walther P38 (FREE)”, autors artyrlevitsky (īsais variants: garums 158 mm, grauds uz aizslēga);
#   tt33 — „TT-33 Tokarev (game ready)”, autors filiphak (garums 200 mm).
# Tos sagatavo tests/import_pistols.gd (tekstūras samazinātas līdz 1024, pagriezti ieroča telpā).
# Punkti mērīti modeļos: tēmēkļa iegriezums, grauda virsotne, spala vidus, stobra gals.
const METALLIC := 0.45
const KINDS := {
	"p38": {"rear":Vector3(0,0.0290,0.018),"front":Vector3(0,0.0296,-0.097),"grip":Vector3(0,-0.050,0.012),"muzzle":Vector3(0,0.0185,-0.111)},
	"tt33": {"rear":Vector3(0,0.0288,0.021),"front":Vector3(0,0.0269,-0.140),"grip":Vector3(0,-0.054,0.015),"muzzle":Vector3(0,0.0170,-0.149)}}

func build(root: Node3D, kind: String) -> void:
	var spec: Dictionary = KINDS[kind]
	var model: Node3D = load("res://assets/models/"+kind+".scn").instantiate()
	model.name = "Model"
	# Tekstūrās tērauds ir pilnībā metālisks; apmākušās dienas gaismā tas atspīd tikai miglu un izskatās melns,
	# tāpēc metāliskumu samazina (materiāls ir kopīgs visiem šī modeļa eksemplāriem, pietiek ar vienu reizi).
	for part in model.find_children("*","MeshInstance3D",true,false):
		for surface in range(part.mesh.get_surface_count()):
			var material: BaseMaterial3D = part.mesh.surface_get_material(surface)
			if material!=null: material.metallic = minf(material.metallic,METALLIC)
	root.add_child(model)
	root.set_meta("front_sight",spec["front"])
	root.set_meta("rear_sight",spec["rear"])
	root.set_meta("grip_r",spec["grip"])
	root.set_meta("muzzle",spec["muzzle"])
	root.set_meta("pistol_kind",kind)

# Modeļa garums pa stobra asi (pārbaudēm).
func length(root: Node3D) -> float:
	var near := 10.0
	var far := -10.0
	for part in root.find_children("*","MeshInstance3D",true,false):
		var box: AABB = part.transform*part.mesh.get_aabb()
		near = minf(near,box.position.z)
		far = maxf(far,box.end.z)
	return far-near

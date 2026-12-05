extends SceneTree
# Kopš 0.47 spēlē ir lejupielādēti MG 34 un MP 40 modeļi (tests/import_models.gd); šis skripts vairs netiek lietots un
# saglabā savus vienkāršotos modeļus ar citu vārdu (mp40_vienkarss, mg34_vienkarss), lai īstos nepārrakstītu.
# Izveido MP 40 un MG 34 modeļus no vienkāršām ģeometriskām formām un .json ar tvērienu vietām.
# Izmēri pēc ieroču tehniskajiem datiem: MP 40 — garums ar atlocītu laidi 833 mm, stobrs 251 mm, magazīna 32 patronām;
# MG 34 — garums 1219 mm, stobrs 627 mm, bungas magazīna 50 patronām kreisajā pusē. Sīkas detaļas nav atveidotas.
# Ieroča telpa kā pārējiem modeļiem: stobrs pa -Z, labās rokas tvēriens pie (0; -0,04; 0,06), metri.
# Palaišana: godot --headless --path project -s res://tests/bake_weapons.gd
const STEEL := Color("23272a")
const DARK := Color("15181a")
const BAKELITE := Color("3a2418")
var holder: Node3D
var materials := {}

func _initialize() -> void:
	call_deferred("run")

func mat(color: Color, rough: float, metal: float) -> StandardMaterial3D:
	var key := color.to_html()+str(rough)
	if not materials.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_color = color
		made.roughness = rough
		made.metallic = metal
		materials[key] = made
	return materials[key]

func part(mesh: Mesh, at: Vector3, color: Color, turn := Vector3.ZERO, rough := 0.55, metal := 0.6) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	mesh.surface_set_material(0,mat(color,rough,metal))
	node.mesh = mesh
	node.position = at
	node.rotation = turn
	holder.add_child(node)
	node.owner = holder
	return node

func box(at: Vector3, size: Vector3, color: Color, turn := Vector3.ZERO, rough := 0.55, metal := 0.6) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	part(mesh,at,color,turn,rough,metal)

# Cilindrs gar Z asi no z0 līdz z1.
func tube(y: float, z0: float, z1: float, radius: float, color: Color, x := 0.0, end_radius := -1.0) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if end_radius<0.0 else end_radius
	mesh.bottom_radius = radius
	mesh.height = absf(z1-z0)
	mesh.radial_segments = 14
	mesh.rings = 1
	part(mesh,Vector3(x,y,(z0+z1)*0.5),color,Vector3(-PI/2,0,0)) # augša (top) skatās uz -Z

func save(kind: String, info: Dictionary) -> void:
	var packed := PackedScene.new()
	packed.pack(holder)
	ResourceSaver.save(packed,"res://assets/models/"+kind+".scn")
	var file := FileAccess.open("res://assets/models/"+kind+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify(info,"  "))
	file.close()
	holder.free()
	print("BAKED ",kind)

func mp40() -> void:
	holder = Node3D.new()
	holder.name = "mp40"
	tube(-0.02,0.07,-0.20,0.019,STEEL)                       # aizslēga kārba
	tube(-0.02,-0.20,-0.235,0.016,DARK)                      # stobra uzgrieznis
	tube(-0.02,-0.235,-0.415,0.008,STEEL)                    # stobrs
	tube(-0.02,-0.395,-0.42,0.011,DARK)                      # stobra gala uzgrieznis
	box(Vector3(0,-0.038,-0.31),Vector3(0.012,0.022,0.11),DARK) # atbalsta sliece zem stobra
	box(Vector3(0,0.006,-0.385),Vector3(0.006,0.03,0.008),DARK) # grauds
	tube(0.006,-0.37,-0.40,0.012,DARK)                       # grauda aizsargs
	box(Vector3(0,0.006,-0.03),Vector3(0.016,0.016,0.03),DARK)  # tēmēklis
	tube(-0.02,-0.11,-0.125,0.006,DARK,-0.028)               # aizslēga rokturis (kreisajā pusē)
	box(Vector3(0,-0.055,-0.04),Vector3(0.034,0.05,0.25),BAKELITE,Vector3.ZERO,0.7,0.0) # apakšējā kārba (bakelīts)
	box(Vector3(0,-0.075,-0.165),Vector3(0.03,0.075,0.04),STEEL) # magazīnas ligzda
	box(Vector3(0,-0.21,-0.165),Vector3(0.022,0.20,0.03),DARK)   # magazīna 32 patronām
	box(Vector3(0,-0.11,0.065),Vector3(0.03,0.11,0.04),BAKELITE,Vector3(0.22,0,0),0.7,0.0) # pistoles rokturis
	box(Vector3(0,-0.092,0.01),Vector3(0.006,0.004,0.07),DARK)   # mēlītes skava
	box(Vector3(0,-0.078,0.015),Vector3(0.005,0.025,0.006),DARK,Vector3(0.3,0,0)) # mēlīte
	for side in [-1,1]: tube(-0.05,0.09,0.41,0.005,STEEL,side*0.014) # atlocītās laides stieņi
	box(Vector3(0,-0.07,0.415),Vector3(0.036,0.11,0.012),STEEL)  # pleca balsts
	save("mp40_vienkarss",{"grip_r":[0,0,0],"grip_l":[0,-0.085,-0.165],"muzzle":[0,-0.02,-0.42],"length":0.833,"front_sight":[0,0.021,-0.385]})

func mg34() -> void:
	holder = Node3D.new()
	holder.name = "mg34"
	tube(-0.015,-0.17,-0.72,0.021,STEEL)                     # stobra apvalks
	for index in range(9): tube(-0.015,-0.22-index*0.055,-0.235-index*0.055,0.0225,DARK) # apvalka caurumu rindas (tumšas joslas)
	tube(-0.015,-0.72,-0.79,0.014,DARK,0.0,0.02)             # liesmas slāpētājs
	box(Vector3(0,-0.02,-0.03),Vector3(0.046,0.066,0.30),STEEL)  # aizslēga kārba
	box(Vector3(0,0.02,-0.07),Vector3(0.04,0.016,0.20),DARK)     # vāks
	box(Vector3(0,0.036,-0.01),Vector3(0.018,0.028,0.012),DARK)  # tēmēklis
	box(Vector3(0,0.03,-0.68),Vector3(0.005,0.05,0.008),DARK)    # grauds
	var drum := CylinderMesh.new()                               # bungas magazīna kreisajā pusē
	drum.top_radius = 0.07; drum.bottom_radius = 0.07; drum.height = 0.055; drum.radial_segments = 20
	part(drum,Vector3(-0.055,-0.045,-0.10),DARK,Vector3(0,0,PI/2))
	box(Vector3(0,-0.11,0.065),Vector3(0.032,0.11,0.042),BAKELITE,Vector3(0.22,0,0),0.7,0.0) # pistoles rokturis
	box(Vector3(0,-0.092,0.005),Vector3(0.006,0.004,0.08),DARK)  # mēlītes skava
	box(Vector3(0,-0.035,0.20),Vector3(0.04,0.06,0.16),BAKELITE,Vector3.ZERO,0.7,0.0)  # laides kakls
	box(Vector3(0,-0.05,0.34),Vector3(0.042,0.11,0.16),BAKELITE,Vector3.ZERO,0.7,0.0)  # laide
	box(Vector3(0,-0.05,0.425),Vector3(0.044,0.115,0.012),STEEL) # laides gals
	for side in [-1,1]: tube(-0.045,-0.36,-0.66,0.005,DARK,side*0.014) # pielocītas divkājas
	tube(-0.03,-0.655,-0.675,0.026,DARK)                     # divkāju apskava
	box(Vector3(0.03,-0.01,-0.02),Vector3(0.012,0.012,0.05),DARK) # aizslēga rokturis (labajā pusē)
	save("mg34_vienkarss",{"grip_r":[0,0,0],"grip_l":[0,-0.05,-0.42],"muzzle":[0,-0.015,-0.79],"length":1.219,"front_sight":[0,0.055,-0.68]})

func run() -> void:
	mp40()
	mg34()
	quit()

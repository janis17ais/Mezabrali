extends RefCounted
var count := 0
func build(landscape: RefCounted) -> void:
	var rng:=RandomNumberGenerator.new();rng.seed=281948
	var crowns: Array[Transform3D]=[]
	var trunks: Array[Transform3D]=[]
	for i in range(4200):
		var p:=Vector3(rng.randf_range(-590,135),0,rng.randf_range(-130,530))
		if p.x>-530 and p.x<75 and p.z>-70 and p.z<470:continue
		if landscape.road_distance(p)<3.4:continue
		p=landscape.on_ground(p)
		var height:=rng.randf_range(3.1,4.4)
		var basis:=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(1.4,height,1.4))
		crowns.append(Transform3D(basis,p))
		trunks.append(Transform3D(basis,p+Vector3.UP*3.2*height))
	count=crowns.size()
	landscape.add_multimeshes(landscape.game.art.pine_mesh(),crowns,290,landscape.game.art.impostor_mesh("pine"))
	var trunk:=CylinderMesh.new();trunk.height=6.4;trunk.bottom_radius=0.25;trunk.top_radius=0.1;trunk.radial_segments=7
	trunk.material=landscape.game.art.pbr("bark_brown_01",0.7)
	landscape.add_multimeshes(trunk,trunks,290)

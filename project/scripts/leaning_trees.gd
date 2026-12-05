extends RefCounted
var landscape: RefCounted:
	get:return game.landscape
var game: Node3D
var trees: Array=[]
func segment(parent: Node3D,a: Vector3,b: Vector3,radius: float,solid: bool=true,wood: bool=false) -> void:
	var length:=a.distance_to(b)
	if length<0.01:return
	var basis:=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	var mesh:=MeshInstance3D.new();var cylinder:=CylinderMesh.new();cylinder.height=length;cylinder.bottom_radius=radius;cylinder.top_radius=radius*0.67;cylinder.radial_segments=9
	mesh.mesh=cylinder;mesh.position=(a+b)*0.5;mesh.basis=basis;mesh.visibility_range_end=180;parent.add_child(mesh)
	mesh.material_override=game.material(Color("a28a63")) if wood else game.art.pbr("bark_brown_01",0.7)
	if solid:
		var body:=StaticBody3D.new();body.position=mesh.position;body.basis=basis;parent.add_child(body)
		var collision:=CollisionShape3D.new();var shape:=CapsuleShape3D.new();shape.radius=radius;shape.height=length+radius*2;collision.shape=shape;body.add_child(collision)
		for step in range(int(ceil(length))+1):
			var point:=a.lerp(b,float(step)/maxf(1,ceil(length)))
			if point.y-landscape.height_at(point.x,point.z)<2.2:landscape.blockers.append(point)
func permitted(point: Vector3) -> bool:
	return point.x> -515 and point.x<60 and point.z> -55 and point.z<450 and landscape.road_distance(point)>7 and landscape.pond_radius(point)>1.6 and point.distance_to(game.FARM)>35 and point.distance_to(game.BUNKER)>20 and point.distance_to(game.START)>12
func build() -> void:
	var rng:=RandomNumberGenerator.new();rng.seed=210548
	for attempt in range(2000):
		if trees.size()>=12:break
		var candidate: Vector3=landscape.tree_positions[rng.randi_range(0,landscape.tree_positions.size()-1)]
		if trees.size()<2:
			var preferred: Vector3=Vector3(-75,0,40) if trees.is_empty() else Vector3(-145,0,120)
			var nearest:=INF
			for standing in landscape.tree_positions:
				var distance: float=standing.distance_squared_to(preferred)
				if distance<nearest:nearest=distance;candidate=standing
		var other: Vector3=landscape.on_ground(candidate)
		var angle:=rng.randf_range(0,TAU)
		var direction:=Vector3(cos(angle),0,sin(angle))
		var base: Vector3=landscape.on_ground(other-direction*rng.randf_range(8,11))
		if not permitted(base) or not permitted(other):continue
		var spaced:=true
		for previous in trees:
			if base.distance_to(previous.base)<55:spaced=false
		if not spaced:continue
		var on_tree: bool=trees.size()%2==0
		var bottom:=base+Vector3.UP*0.55
		var support:=other+Vector3.UP*rng.randf_range(4.3,5.6)
		var tip: Vector3=support+(support-bottom).normalized()*1.7 if on_tree else landscape.on_ground(base+direction*8+Vector3(-direction.z,0,direction.x)*3)+Vector3.UP*4.2
		var clear:=true
		for standing in landscape.tree_positions:
			if on_tree and Vector2(standing.x-other.x,standing.z-other.z).length()<0.1:continue
			var point:=Vector2(standing.x,standing.z)
			var closest:=Geometry2D.get_closest_point_to_segment(point,Vector2(base.x,base.z),Vector2(tip.x,tip.z))
			if point.distance_squared_to(closest)<0.64:clear=false;break
		if not clear:continue
		var root:=Node3D.new();root.name="LeaningTree%02d"%trees.size();game.add_child(root)
		segment(root,base,bottom,0.28)
		segment(root,bottom,tip,0.24)
		# Pale broken hinge and uneven splinters at the original stump.
		segment(root,bottom-Vector3.UP*0.06,bottom+Vector3.UP*0.025,0.22,false,true)
		for i in range(4):
			var offset:=Vector3(cos(i*1.7)*0.18,0,sin(i*1.7)*0.18)
			segment(root,bottom+offset-Vector3.UP*0.17,bottom+offset+Vector3.UP*rng.randf_range(0.1,0.35),0.025,false,true)
		var feet: Array=[]
		if not on_tree:
			var side:=Vector3(-direction.z,0,direction.x)
			for pair in [[0.58,-1.0],[0.78,1.0]]:
				var joint: Vector3=bottom.lerp(tip,pair[0])
				var foot: Vector3=landscape.on_ground(joint+side*pair[1]*1.4+direction*0.9,0.04)
				var elbow: Vector3=joint.lerp(foot,0.52)+side*pair[1]*0.35-direction*0.3
				segment(root,joint,elbow,0.11);segment(root,elbow,foot,0.072);feet.append(foot)
				segment(root,joint.lerp(foot,0.7),foot+direction*0.7,0.045,false)
		for i in range(7):
			var joint: Vector3=bottom.lerp(tip,0.35+i*0.085)
			var branch: Vector3=Vector3(-direction.z,0.2,direction.x)*(1 if i%2==0 else -1)
			var end: Vector3=joint+branch*rng.randf_range(0.7,1.8)+direction*0.6
			segment(root,joint,end,0.055,i%3==0)
			segment(root,end,end+direction*0.6+Vector3.UP*0.25,0.018,false)
		trees.append({"node":root,"base":base,"bottom":bottom,"tip":tip,"on_tree":on_tree,"support":support,"standing":other,"feet":feet})

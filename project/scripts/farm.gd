extends RefCounted
var game: Node3D
var windows: Array = []
func timber(pos: Vector3, size: Vector3, solid: bool = true) -> MeshInstance3D:
	var m = game.box(game,pos,size,Color("776145"),solid); m.material_override=game.art.pbr("weathered_brown_planks",0.7);return m
func side_walls() -> void:
	for x in [17.0,27.0]:
		timber(Vector3(x,0.6,-20),Vector3(0.3,1.2,9))
		timber(Vector3(x,2.75,-20),Vector3(0.3,0.9,9))
		for segment in [[-24.5,-22.65],[-21.35,-18.65],[-17.35,-15.5]]:
			timber(Vector3(x,1.75,(segment[0]+segment[1])/2),Vector3(0.3,1.1,segment[1]-segment[0]))
		for z in [-18.0,-22.0]:
			var glass = preload("res://scripts/breakable_glass.gd").new(); glass.game=game; glass.position=Vector3(x,1.75,z);game.add_child(glass);glass.build();windows.append(glass)
			for dx in [-0.2,0.2]:
				for dy in [-0.58,0.58]:timber(Vector3(x+dx,1.75+dy,z),Vector3(0.09,0.09,1.45),false)
				for dz in [-0.68,0,0.68]:timber(Vector3(x+dx,1.75,z+dz),Vector3(0.09,1.2,0.06),false)
func outbuilding(center: Vector3, size: Vector3, title: String) -> void:
	var floor_y: float = game.landscape.height_at(center.x,center.z)
	center.y=floor_y
	timber(center+Vector3(0,-0.05,0),Vector3(size.x,0.1,size.z))
	for side in [-1,1]:timber(center+Vector3(side*size.x/2,size.y/2,0),Vector3(0.25,size.y,size.z))
	timber(center+Vector3(0,size.y/2,-size.z/2),Vector3(size.x,size.y,0.25))
	for side in [-1,1]:timber(center+Vector3(side*(size.x/4+0.4),size.y/2,size.z/2),Vector3(size.x/2-0.8,size.y,0.25))
	timber(center+Vector3(0,size.y-0.2,size.z/2),Vector3(1.6,0.4,0.25))
	game.add_door(center+Vector3(-0.8,0,size.z/2),1.6,size.y-0.4,title)
	for side in [-1,1]:
		var roof=timber(center+Vector3(side*size.x/4,size.y+0.45,0),Vector3(size.x*0.6,0.16,size.z+0.8));roof.rotation.z=side*-0.3
func build() -> void:
	# Partition with a doorway separates living/kitchen space from the bedroom.
	timber(Vector3(18.7,1.4,-20.3),Vector3(3.4,2.8,0.13))
	timber(Vector3(25,1.4,-20.3),Vector3(4,2.8,0.13))
	timber(Vector3(21.7,2.65,-20.3),Vector3(2.6,0.3,0.13))
	var stove=game.box(game,Vector3(23,0.85,-22),Vector3(1.25,1.7,1.25),Color("b2a28c"));stove.name="HouseStove"
	game.box(game,Vector3(23,3,-22),Vector3(0.65,2.6,0.65),Color("a29482"))
	game.box(game,Vector3(23,0.65,-21.35),Vector3(0.65,0.5,0.05),Color("252724"),false)
	timber(Vector3(25.6,0.46,-18.4),Vector3(1.2,0.92,2.3))
	game.box(game,Vector3(25.6,0.94,-18.4),Vector3(1.25,0.06,2.35),Color("aaa18b"))
	game.cylinder(game,Vector3(25.5,1.08,-18.1),0.22,0.25,0.24,Color("343936"))
	timber(Vector3(24.8,1.9,-16.1),Vector3(2.2,0.12,0.5),false)
	for i in range(4):game.cylinder(game,Vector3(24.1+i*0.4,2.05,-16.1),0.09,0.08,0.22,Color("a5a291"))
	for p in [Vector3(20.8,0,-18.2),Vector3(23.3,0,-17.8)]:
		timber(p+Vector3(0,0.45,0),Vector3(0.55,0.1,0.55));timber(p+Vector3(0,0.9,0.24),Vector3(0.55,0.8,0.08))
		for x in [-0.2,0.2]:
			for z in [-0.2,0.2]:timber(p+Vector3(x,0.2,z),Vector3(0.06,0.4,0.06))
	timber(Vector3(18.5,0.33,-22.7),Vector3(1.5,0.65,2.3))
	game.box(game,Vector3(18.5,0.72,-22.7),Vector3(1.4,0.16,2.2),Color("5d6350"),false)
	game.box(game,Vector3(18.5,0.85,-23.5),Vector3(1.1,0.16,0.45),Color("bbb6a1"),false)
	timber(Vector3(20.1,0.5,-23.5),Vector3(0.7,1,0.65))
	timber(Vector3(25.7,1,-23.6),Vector3(1.5,2,0.7))
	outbuilding(Vector3(34,0,-21),Vector3(6,3.2,8),"Kūts durvis")
	for z in [-23,-20]:
		timber(Vector3(34,0.6,z),Vector3(5,1.2,0.1));game.box(game,Vector3(32,0.2,z+0.8),Vector3(1.3,0.4,1.3),Color("8f7c45"))
	outbuilding(Vector3(35,0,9),Vector3(4.5,2.5,4),"Pirts durvis")
	var y: float = game.landscape.height_at(35,9)
	timber(Vector3(33.6,y+0.55,8.8),Vector3(0.8,0.12,2.8));game.box(game,Vector3(36,y+0.5,7.8),Vector3(0.7,1,0.7),Color("65635b"))

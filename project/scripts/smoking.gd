extends Node3D
var guard: CharacterBody3D
var game: Node3D
var next_pause := 75.0
var remaining := 0.0
var elapsed := 0.0
var cigarette: Node3D
var ember: MeshInstance3D
var smoke: CPUParticles3D
var pauses := 0
var matchstick: Node3D
var matchbox: Node3D
var flame: MeshInstance3D
var mouth_held:=false
func _ready() -> void:
	next_pause=randf_range(45,95)+game.guards.size()*19
	cigarette=Node3D.new();add_child(cigarette)
	var paper=game.cylinder(cigarette,Vector3(0,0,-0.032),0.0035,0.0035,0.064,Color("d7c9a7"));paper.rotation.x=PI/2
	ember=game.art.ellipsoid(cigarette,Vector3(0,0,-0.066),Vector3(0.008,0.008,0.008),Color("c34c1c"))
	var hot:=StandardMaterial3D.new();hot.albedo_color=Color("d45b22");hot.emission_enabled=true;hot.emission=Color("e65b16");hot.emission_energy_multiplier=0.6;ember.material_override=hot
	smoke=CPUParticles3D.new();smoke.amount=14;smoke.lifetime=2.5;smoke.direction=Vector3.UP;smoke.spread=18;smoke.gravity=Vector3(0,0.04,0);smoke.initial_velocity_min=0.06;smoke.initial_velocity_max=0.12;smoke.scale_amount_min=0.3;smoke.scale_amount_max=1.1
	var quad:=QuadMesh.new();quad.size=Vector2(0.07,0.07);smoke.mesh=quad
	var mat:=StandardMaterial3D.new();mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.albedo_color=Color(0.73,0.76,0.75,0.14);mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED;mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;quad.material=mat
	var haze:=GradientTexture2D.new();haze.width=32;haze.height=32;haze.fill=GradientTexture2D.FILL_RADIAL;haze.fill_from=Vector2(0.5,0.5);haze.fill_to=Vector2(1,0.5)
	var fade:=Gradient.new();fade.set_color(0,Color.WHITE);fade.set_color(1,Color(1,1,1,0));haze.gradient=fade;mat.albedo_texture=haze
	var gradient:=Gradient.new();gradient.set_color(0,Color(1,1,1,0.4));gradient.set_color(1,Color(1,1,1,0));smoke.color_ramp=gradient
	add_child(smoke)
	matchstick=Node3D.new();add_child(matchstick)
	game.box(matchstick,Vector3(0,0,-0.023),Vector3(0.002,0.002,0.045),Color("bda174"),false)
	flame=game.art.ellipsoid(matchstick,Vector3(0,0.006,-0.047),Vector3(0.008,0.021,0.008),Color("ffa732"));flame.material_override=hot
	matchbox=Node3D.new();add_child(matchbox)
	game.box(matchbox,Vector3.ZERO,Vector3(0.036,0.012,0.052),Color("c5af84"),false)
	game.box(matchbox,Vector3(0.019,0,0),Vector3(0.002,0.011,0.045),Color("693a27"),false)
	cancel()
func cancel() -> void:
	remaining=0;elapsed=0;mouth_held=false
	if matchstick!=null:matchstick.hide();matchbox.hide()
	if cigarette!=null:cigarette.hide();smoke.emitting=false
func update(delta: float, threatened: bool) -> bool:
	if threatened or guard.dead or guard.state!="PATROL" or game.squad.engaged:
		if remaining>0:next_pause=randf_range(75,160)
		cancel();return false
	if remaining>0:
		remaining=maxf(0,remaining-delta);elapsed+=delta
		if remaining<=0:cancel();next_pause=randf_range(90,180)
		return remaining>0
	next_pause-=delta
	if next_pause<=0:
		remaining=randf_range(10,15);elapsed=0;next_pause=0;pauses+=1;return true
	return false
func pose() -> void:
	if remaining<=0:return
	var rig: Skeleton3D=guard.model.get_meta("skeleton")
	var head: Vector3=guard.model.to_local(rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Head")).origin)
	var t:=fposmod(elapsed,5.0)
	var puff:=smoothstep(0,0.9,t)*(1-smoothstep(2.7,3.7,t))
	var low: Vector3 =guard.model.to_global(Vector3(0.27,head.y-0.46,-0.20))
	var mouth: Vector3 =guard.model.to_global(Vector3(0.06,head.y-0.025,-0.10))
	var tip: Vector3 =low.lerp(mouth,puff)
	cigarette.show();cigarette.global_position=tip;cigarette.global_basis=guard.model.global_basis
	# Labā plauksta: pirksti uz mutes pusi un augšup, delna pret seju; kreisā tur sērkociņu kastīti delnā.
	var direction: Vector3=guard.model.global_basis*Vector3(-0.72,0.55,-0.42).normalized()
	var palm: Vector3=guard.model.global_basis*Vector3(0.25,-0.2,0.95).normalized()
	mouth_held=elapsed<2.0 or fposmod(elapsed-2.0,8.0)>3.0
	if mouth_held:cigarette.global_position=mouth
	matchstick.visible=elapsed<2.0;matchbox.visible=elapsed<2.0;flame.visible=elapsed>0.5 and elapsed<1.85
	if elapsed<2.0:
		var box_at: Vector3=guard.model.to_global(Vector3(-0.07,head.y-0.29,-0.23))
		matchbox.global_position=box_at;matchbox.global_basis=guard.model.global_basis
		var strike: Vector3=box_at+guard.model.global_basis*Vector3(0.04+sin(elapsed*10)*0.025,0.025,0)
		matchstick.global_position=strike.lerp(mouth+guard.model.global_basis*Vector3(0.01,-0.012,-0.025),smoothstep(0.55,1.0,elapsed));matchstick.global_basis=guard.model.global_basis
		var box_along: Vector3=guard.model.global_basis*Vector3(0.75,0.25,-0.6).normalized()
		var box_palm: Vector3=guard.model.global_basis*Vector3(0.1,0.9,0.4).normalized()
		game.art.fit_arm(rig,"L",box_at-box_along*0.075-box_palm*0.02)
		var left_wrist:=rig.find_bone("Fist.L")
		var left_pose:=rig.get_bone_global_pose(left_wrist)
		left_pose.basis=game.art.hand_basis(rig,"l",(rig.global_basis.inverse()*box_along).normalized(),(rig.global_basis.inverse()*box_palm).normalized())
		rig.set_bone_global_pose(left_wrist,left_pose)
		game.art.fit_arm(rig,"R",matchstick.global_position-direction*0.075)
	elif not mouth_held:game.art.fit_arm(rig,"R",tip-direction*0.135-palm*0.012)
	var wrist:=rig.find_bone("Fist.R")
	var wrist_pose:=rig.get_bone_global_pose(wrist)
	var y: Vector3=(rig.global_basis.inverse()*direction).normalized()
	var z: Vector3=(rig.global_basis.inverse()*palm).normalized();z=(z-y*z.dot(y)).normalized()
	if not mouth_held or elapsed<2.0:
		wrist_pose.basis=game.art.hand_basis(rig,"r",y,z);rig.set_bone_global_pose(wrist,wrist_pose)
	for digit in range(1,6):
		for segment in range(1,4):
			var bone:=rig.find_bone("finger%d_%d.r"%[digit,segment])
			game.art.curl_finger(rig,bone,"r",0.18 if digit in [2,3] and not mouth_held else 0.7)
	ember.material_override.emission_energy_multiplier=0.6+puff*2
	smoke.global_position=cigarette.to_global(Vector3(0,0,-0.066))
	smoke.direction=(Vector3.UP+game.weather.wind_flow()*0.4).normalized();smoke.emitting=true
func _process(_delta: float) -> void:
	if not is_instance_valid(game):return
	smoke.speed_scale=1.0 if game.active() else 0.0

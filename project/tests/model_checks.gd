extends RefCounted
# Tēlu modeļu ģeometrijas labojumu pārbaudes (scripts/model_fixes.gd).
func run(test: Node,game: Node3D) -> void:
	var fixes=game.art.model_fixes
	# Čekista paraugs bez wardrobe.vary_guard() izmaiņām: šīs pārbaudes mēra pašu modeli, nevis katra čekista augumu un seju.
	var plain_chekist: Node3D=game.art.person(game,Color("575b4b"))
	plain_chekist.position=game.guards[1].position+Vector3(0,40,0)
	for actor in [game.player.model,game.guards[0].model,plain_chekist]:
		var kind: String=actor.get_meta("cast")
		var body: Node3D=actor.get_node("Body")
		var rig: Skeleton3D=body.find_child("Skeleton3D",true,false)
		var face: MeshInstance3D=body.find_child("FaceMesh",true,false)
		var original: ArrayMesh=load("res://assets/models/"+kind+".scn").instantiate().find_child("FaceMesh",true,false).mesh
		var points: PackedVector3Array=face.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var before: PackedVector3Array=original.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		test.check(points.size()==before.size() and face.mesh.get_blend_shape_count()==original.get_blend_shape_count(),"repaired face keeps its topology and expressions: "+kind)
		var neck_y: float=rig.get_bone_global_rest(rig.find_bone("Neck")).origin.y
		var widest_before:=0.0;var widest_after:=0.0;var moved_above:=0.0;var moved_count:=0
		for i in range(points.size()):
			if before[i].y<neck_y+0.005:
				widest_before=maxf(widest_before,absf(before[i].x));widest_after=maxf(widest_after,absf(points[i].x))
			elif before[i].y>neck_y+0.045:
				moved_above=maxf(moved_above,points[i].distance_to(before[i]))
				if points[i].distance_to(before[i])>0.0001:moved_count+=1
		test.check(widest_after<=widest_before and widest_after<0.085,"neck base stays inside the collar: %s %.3f -> %.3f" % [kind,widest_before,widest_after])
		test.check(moved_above<0.02 and moved_count*50<points.size(),"above the neck only the seam and pinholes are stitched: %s %d points, %.4f m" % [kind,moved_count,moved_above])
		var base_shapes:=original.surface_get_blend_shape_arrays(0)
		var shapes:=face.mesh.surface_get_blend_shape_arrays(0)
		var drift:=0.0
		for shape in range(shapes.size()):
			var a: PackedVector3Array=shapes[shape][Mesh.ARRAY_VERTEX]
			var b: PackedVector3Array=base_shapes[shape][Mesh.ARRAY_VERTEX]
			for i in range(0,a.size(),7):drift=maxf(drift,((a[i]-points[i])-(b[i]-before[i])).length())
		test.check(drift<0.0001,"expression offsets are unchanged by the neck repair: "+kind)
		var texture: Texture2D=face.mesh.surface_get_material(0).albedo_texture
		var image:=texture.get_image()
		var darkest:=1.0
		for y in range(0,image.get_height(),9):
			for x in [0,1,image.get_width()-2,image.get_width()-1]:
				var c:=image.get_pixel(x,y);darkest=minf(darkest,maxf(c.r,maxf(c.g,c.b)))
		test.check(darkest>0.05 and face.mesh.surface_get_material(0).resource_name=="PhotographicSkin13","skin texture has no black edge at the back-of-head seam: %s %.2f" % [kind,darkest])
		var uv: PackedVector2Array=face.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var seam:={};var widest_gap:=0.0
		for i in range(points.size()):
			if uv[i].x<0.002:seam[roundi(uv[i].y*20000.0)]=points[i]
		for i in range(points.size()):
			if uv[i].x>0.998 and seam.has(roundi(uv[i].y*20000.0)):
				var gap: float=points[i].distance_to(seam[roundi(uv[i].y*20000.0)])
				if gap<0.012:widest_gap=maxf(widest_gap,gap)
		var rows:={}
		for i in range(points.size()):
			if absf(uv[i].x-roundf(uv[i].x))<0.0005:
				var row:=roundi(uv[i].y*20000.0)
				if rows.has(row) and points[i].distance_to(rows[row])<0.006:widest_gap=maxf(widest_gap,points[i].distance_to(rows[row]))
				else:rows[row]=points[i]
		test.check(widest_gap<0.001,"back-of-head seam is welded shut: %s %.4f m" % [kind,widest_gap])
		var visible_high:=0
		var neck_limit: float=neck_y-0.02
		for button in body.find_children("CoatButton*","MeshInstance3D",true,false):
			if button.visible and button.mesh.get_aabb().get_center().y>neck_limit:visible_high+=1
		test.check(visible_high==0,"no coat button floats on the neck: "+kind)
		for side in ["l","r"]:
			var fist:=rig.find_bone("Fist."+side.to_upper())
			var palm_local: Vector3=(rig.get_bone_global_rest(fist).basis.orthonormalized().inverse()*((rig.get_bone_global_rest(rig.find_bone("finger2_1."+side)).origin-rig.get_bone_global_rest(fist).origin).cross(rig.get_bone_global_rest(rig.find_bone("finger5_1."+side)).origin-rig.get_bone_global_rest(fist).origin)).normalized())*(-1.0 if side=="l" else 1.0)
			var wanted_along:=Vector3(0.2,0.1,-1).normalized();var wanted_palm:=Vector3(0,1,0)
			var basis: Basis=game.art.hand_basis(rig,side,wanted_along,wanted_palm)
			var middle: Vector3=(rig.get_bone_global_rest(fist).basis.orthonormalized().inverse()*(rig.get_bone_global_rest(rig.find_bone("finger3_1."+side)).origin-rig.get_bone_global_rest(fist).origin)).normalized()
			test.check((basis*middle).dot(wanted_along)>0.97 and (basis*palm_local).dot(wanted_palm)>0.9,"hand frame points fingers and palm where asked: %s %s" % [kind,side])
			var index:=rig.find_bone("finger3_2."+side)
			game.art.curl_finger(rig,rig.find_bone("finger3_1."+side),side,0.0)
			game.art.curl_finger(rig,index,side,0.0)
			var open_rotation:=rig.get_bone_pose_rotation(index)
			test.check(open_rotation.angle_to(rig.get_bone_rest(index).basis.get_rotation_quaternion())<0.01,"uncurled finger keeps its rest pose: %s %s" % [kind,side])
			var palm_world: Vector3=rig.get_bone_global_pose(fist).basis.orthonormalized()*palm_local
			var before_dir: Vector3=(rig.get_bone_global_pose(rig.find_bone("finger3_3."+side)).origin-rig.get_bone_global_pose(index).origin).normalized()
			game.art.curl_finger(rig,index,side,0.9)
			var after_dir: Vector3=(rig.get_bone_global_pose(rig.find_bone("finger3_3."+side)).origin-rig.get_bone_global_pose(index).origin).normalized()
			test.check(after_dir.dot(palm_world)>before_dir.dot(palm_world)+0.4,"finger curls towards the palm: %s %s" % [kind,side])
		var top: float=fixes.head_top(face)
		match kind:
			"cekists":
				var crown: MeshInstance3D=body.find_child("Cap_NKVD",true,false)
				var bounds:=crown.mesh.get_aabb()
				var band: Array=fixes.slice(crown.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX],bounds.position.y+0.004,0.006)
				var head: Array=fixes.slice(points,bounds.position.y+0.004,0.006)
				var slack: float=(band[1]-band[0])-(head[1]-head[0])
				test.check(slack>0.004 and slack<0.03,"service cap band matches head width: slack %.3f m" % slack)
				test.check(absf((band[0]+band[1])-(head[0]+head[1]))<0.01,"service cap is centred on the head")
			"istrebikelis":
				var cap: MeshInstance3D=body.find_child("FlatCap",true,false)
				var peak: MeshInstance3D=body.find_child("FlatPeak",true,false)
				var bounds:=cap.mesh.get_aabb()
				test.check(bounds.end.y>top+0.008 and bounds.end.y<top+0.04,"flat cap crown clears the scalp")
				var eye_y: float=body.find_child("Eyeball13_l",true,false).mesh.get_aabb().get_center().y
				test.check(bounds.position.y>eye_y+0.01 and bounds.position.y<eye_y+0.04,"flat cap band sits between brow and crown")
				var head_bone:=rig.find_bone("Head")
				var bones: PackedInt32Array=cap.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES]
				test.check(bones[0]==head_bone and cap.mesh.surface_get_material(0)!=null and peak.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES][0]==head_bone,"rebuilt flat cap follows the head bone")
				test.check(peak.mesh.get_aabb().end.z>bounds.end.z-0.03+0.02,"flat cap peak projects forward")
			"partizans":
				var uniform: MeshInstance3D=body.find_child("Uniform",true,false)
				var source: ArrayMesh=load("res://assets/models/partizans.scn").instantiate().find_child("Uniform",true,false).mesh
				test.check(uniform.mesh.get_surface_count()==source.get_surface_count() and uniform.mesh.get_aabb().size.z<=source.get_aabb().size.z+0.0001,"slimmed sleeves keep every uniform surface")
				var arm:=rig.find_bone("UpperArm.L")
				var from:=rig.get_bone_global_rest(arm).origin
				var axis:=(rig.get_bone_global_rest(rig.find_bone("LowerArm.L")).origin-from).normalized()
				var radius:=[0.0,0.0]
				var index:=0
				for mesh: ArrayMesh in [source,uniform.mesh]:
					for surface in range(mesh.get_surface_count()):
						var arrays: Array=mesh.surface_get_arrays(surface)
						var v: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var b: PackedInt32Array=arrays[Mesh.ARRAY_BONES];var w: PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
						var per:=b.size()/v.size()
						for i in range(v.size()):
							for slot in range(per):
								if b[i*per+slot]==arm and w[i*per+slot]>0.8:
									var rel:=v[i]-from;radius[index]=maxf(radius[index],(rel-axis*rel.dot(axis)).length())
					index+=1
				test.check(radius[1]<radius[0]*0.8 and radius[1]>radius[0]*0.6,"upper sleeve is slimmer: %.3f -> %.3f m" % radius)
				test.check(absf(top*body.scale.y-1.85)<0.005 and absf(body.scale.x-body.scale.y)<0.0001,"courier stands 1.85 m tall: %.3f m" % (top*body.scale.y))
				var coat: Texture2D=null
				for surface in range(uniform.mesh.get_surface_count()):
					if uniform.mesh.surface_get_material(surface).resource_name=="Material.003":coat=uniform.mesh.surface_get_material(surface).albedo_texture
				test.check(coat!=null and coat.get_width()==2048 and coat!=source.surface_get_material(1).albedo_texture,"coat uses the cleaned texture")
				var peak: MeshInstance3D=body.find_child("CapPeak",true,false)
				var flap: MeshInstance3D=body.find_child("CapFlap",true,false)
				test.check(peak.mesh.get_aabb().end.z>flap.mesh.get_aabb().end.z+0.03 and flap.mesh.get_aabb().position.y<top-0.07,"field cap sits lower with a rebuilt peak")
	var hands: Node3D=game.player.sight_weapon.find_child("FirstPersonHands",true,false)
	test.check(hands!=null,"first-person hands exist")
	if hands!=null:
		var fp_rig: Skeleton3D=hands.find_child("Skeleton3D",true,false)
		var shoulder_x: float=absf(fp_rig.get_bone_global_rest(fp_rig.find_bone("UpperArm.L")).origin.x)
		var nearest:=10.0;var stray:=0
		for sleeve in hands.find_children("SleeveFP*","MeshInstance3D",true,false):
			for surface in range(sleeve.mesh.get_surface_count()):
				var sleeve_arrays: Array=sleeve.mesh.surface_get_arrays(surface)
				var sleeve_points: PackedVector3Array=sleeve_arrays[Mesh.ARRAY_VERTEX]
				if sleeve_points.size()<12:stray+=1
				var sleeve_indices: PackedInt32Array=sleeve_arrays[Mesh.ARRAY_INDEX]
				for index in sleeve_indices:nearest=minf(nearest,absf(sleeve_points[index].x))
		test.check(nearest>shoulder_x+0.02 and stray==0,"first-person sleeves start below the shoulder: %.3f m from the centre, shoulder at %.3f" % [nearest,shoulder_x])
		var shoulder_ahead: float=-game.player.sight_weapon.to_local(fp_rig.global_transform*fp_rig.get_bone_global_rest(fp_rig.find_bone("UpperArm.L")).origin).z
		test.check(shoulder_ahead<-0.4,"first-person shoulders sit at the camera, not in front of it: %.2f m along the rifle" % shoulder_ahead)
	var coat_image:=Image.new()
	coat_image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/textures/characters26/partizans-coat.png"))
	var green:=0
	for area in [Rect2i(1780,440,260,320),Rect2i(1300,1200,140,170)]:
		for y in range(area.position.y,area.end.y):
			for x in range(area.position.x,area.end.x):
				var c:=coat_image.get_pixel(x,y)
				if c.g-c.r>0.04 and c.g-c.b>0.07 and c.g>0.37:green+=1
	test.check(green<20,"courier coat carries no rank chevron: %d green pixels" % green)
	var smoker=game.guards[0]
	var smoker_state: String=smoker.state
	smoker.state="PATROL";smoker.smoking.remaining=12;smoker.smoking.elapsed=3.0
	game.art.animate(smoker.model,0,0,false,false,0,0,false,0.1);smoker.smoking.pose()
	var smoke_rig: Skeleton3D=smoker.model.get_meta("skeleton")
	var smoke_fist:=smoke_rig.find_bone("Fist.R")
	var rest_origin: Vector3=smoke_rig.get_bone_global_rest(smoke_fist).origin
	var rest_palm: Vector3=(smoke_rig.get_bone_global_rest(smoke_rig.find_bone("finger2_1.r")).origin-rest_origin).cross(smoke_rig.get_bone_global_rest(smoke_rig.find_bone("finger5_1.r")).origin-rest_origin).normalized()
	var palm_now: Vector3=smoke_rig.global_basis.orthonormalized()*(smoke_rig.get_bone_global_pose(smoke_fist).basis.orthonormalized()*(smoke_rig.get_bone_global_rest(smoke_fist).basis.orthonormalized().inverse()*rest_palm))
	test.check(palm_now.dot(smoker.model.global_basis.z.normalized())>0.6,"smoking hand turns its palm to the face: %.2f" % palm_now.dot(smoker.model.global_basis.z.normalized()))
	smoker.smoking.cancel();smoker.state=smoker_state
	for carrier in [game.player.model,game.guards[0].model,plain_chekist]:
		var carry_rig: Skeleton3D=carrier.get_meta("skeleton")
		var carried: Node3D=carrier.get_node("Torso/Weapon")
		if carried.get_meta("pistol",false):continue
		carrier.set_meta("aim_weight",0.0)
		for frame in range(30):game.art.animate(carrier,0,0,false,false,0,0,false,0.016)
		var carry_fist:=carry_rig.find_bone("Fist.R")
		var carry_origin: Vector3=carry_rig.get_bone_global_rest(carry_fist).origin
		var carry_palm: Vector3=(carry_rig.get_bone_global_rest(carry_rig.find_bone("finger2_1.r")).origin-carry_origin).cross(carry_rig.get_bone_global_rest(carry_rig.find_bone("finger5_1.r")).origin-carry_origin).normalized()
		var palm_world: Vector3=carry_rig.global_basis.orthonormalized()*(carry_rig.get_bone_global_pose(carry_fist).basis.orthonormalized()*(carry_rig.get_bone_global_rest(carry_fist).basis.orthonormalized().inverse()*carry_palm))
		var gun_up: Vector3=carried.global_basis.y.normalized()
		var wrist_height: float=(carry_rig.global_transform*carry_rig.get_bone_global_pose(carry_fist).origin-carried.to_global(carried.get_meta("grip_r"))).dot(gun_up)
		test.check(palm_world.dot(gun_up)<-0.7 and wrist_height>0.03,"right hand rests on the stock from above: %s palm %.2f, wrist %.3f m" % [carrier.get_meta("cast"),palm_world.dot(gun_up),wrist_height])
		var sling: MeshInstance3D=carrier.get_node_or_null("Sling")
		var sling_ok: bool=sling!=null and sling.visible and sling.mesh.get_surface_count()==1
		var highest:=-10.0;var ends:=10.0
		if sling_ok:
			var strap: PackedVector3Array=sling.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for point in strap:highest=maxf(highest,point.y)
			ends=maxf(carrier.to_global(strap[0]).distance_to(carried.to_global(game.art.SLING_POINTS[carried.get_meta("weapon_kind","kar98")][0])),carrier.to_global(strap[strap.size()-1]).distance_to(carried.to_global(game.art.SLING_POINTS[carried.get_meta("weapon_kind","kar98")][1])))
		var neck_height: float=carrier.to_local(carry_rig.global_transform*carry_rig.get_bone_global_pose(carry_rig.find_bone("Neck")).origin).y
		test.check(sling_ok and ends<0.03 and highest>neck_height,"carried weapon hangs on a sling over the shoulders: %s ends %.3f m, top %.2f m, neck %.2f m" % [carrier.get_meta("cast"),ends,highest,neck_height])
		for frame in range(40):game.art.animate(carrier,0,0,false,true,0,0,false,0.016)
		var slack_top:=-10.0
		if sling_ok:
			for point in sling.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:slack_top=maxf(slack_top,point.y)
		test.check(sling_ok and slack_top<carrier.to_local(carried.global_position).y,"aimed weapon lets the sling hang below it: %s sling top %.2f m, weapon %.2f m" % [carrier.get_meta("cast"),slack_top,carrier.to_local(carried.global_position).y])
		var aim_eye: Vector3=carrier.get_meta("aim_eye")
		var rear_world: Vector3=carried.to_global(carried.get_meta("rear_sight"))
		var front_world: Vector3=carried.to_global(carried.get_meta("front_sight"))
		var sight_line: Vector3=(front_world-rear_world).normalized()
		var eye_miss: float=(aim_eye-rear_world).cross(sight_line).length()
		var relief: float=(rear_world-aim_eye).dot(sight_line)
		test.check(eye_miss<0.002 and relief>0.05 and sight_line.dot(-carrier.global_basis.z.normalized())>0.999,"right eye is level with rear and front sight: %s off the line %.4f m, %.2f m behind the rear sight" % [carrier.get_meta("cast"),eye_miss,relief])
		var joint_local: Vector3=carrier.to_local(carry_rig.global_transform*carry_rig.get_bone_global_pose(carry_rig.find_bone("UpperArm.R")).origin)
		var butt_local: Vector3=carrier.to_local(carried.to_global(carried.get_meta("butt")))
		test.check(butt_local.z<joint_local.z-0.05 and butt_local.distance_to(joint_local)<0.16,"stock butt rests against the front of the shoulder: %s %.3f m in front of the joint, %.3f m away" % [carrier.get_meta("cast"),joint_local.z-butt_local.z,butt_local.distance_to(joint_local)])
		var hands_apart: float=(carry_rig.get_meta("palm_L")-carry_rig.get_meta("palm_R")).dot(sight_line)
		var slide_aimed: float=carry_rig.get_meta("grip_slide_L",Vector3.ZERO).length()
		var palm_miss: float=carry_rig.get_meta("palm_L").distance_to(carried.to_global(carried.get_meta("grip_l"))+carry_rig.get_meta("grip_slide_L",Vector3.ZERO))
		test.check(hands_apart>0.22 and slide_aimed<0.09 and palm_miss<0.02,"support hand holds the fore-end well ahead of the firing hand: %s %.2f m apart, slid back %.3f m, off the grip %.3f m" % [carrier.get_meta("cast"),hands_apart,slide_aimed,palm_miss])
		var arm_rest: float=0.0
		for pair in [["UpperArm.L","LowerArm.L"],["LowerArm.L","Fist.L"]]:arm_rest+=carry_rig.get_bone_global_rest(carry_rig.find_bone(pair[0])).origin.distance_to(carry_rig.get_bone_global_rest(carry_rig.find_bone(pair[1])).origin)
		var face_mesh: MeshInstance3D=carrier.get_node("Body").find_child("FaceMesh",true,false)
		var stature: float=fixes.head_top(face_mesh)
		test.check(absf(arm_rest/stature-0.31)<0.004,"arm from shoulder to wrist is 0.31 of the height: %s %.3f" % [carrier.get_meta("cast"),arm_rest/stature])
		var strays:=0
		var coat: MeshInstance3D=carrier.get_node("Body").find_child("Uniform",true,false)
		for surface in range(coat.mesh.get_surface_count()):
			var coat_arrays: Array=coat.mesh.surface_get_arrays(surface)
			var coat_points: PackedVector3Array=coat_arrays[Mesh.ARRAY_VERTEX]
			var coat_bones: PackedInt32Array=coat_arrays[Mesh.ARRAY_BONES]
			var coat_weights: PackedFloat32Array=coat_arrays[Mesh.ARRAY_WEIGHTS]
			var slots: int=coat_bones.size()/coat_points.size()
			for i in range(coat_points.size()):
				if absf(coat_points[i].x)>0.16 or coat_points[i].y>carry_rig.get_bone_global_rest(carry_rig.find_bone("Chest")).origin.y:continue
				for slot in range(slots):
					if coat_weights[i*slots+slot]>0.02 and str(carry_rig.get_bone_name(coat_bones[i*slots+slot])).contains("Arm."):strays+=1
		test.check(strays==0,"nothing at the belt is tied to the arm bones: %s %d points" % [carrier.get_meta("cast"),strays])
		var neck_bone:=carry_rig.find_bone("Neck");var head_bone:=carry_rig.find_bone("Head")
		var neck_span: float=carry_rig.get_bone_global_pose(head_bone).origin.distance_to(carry_rig.get_bone_global_pose(neck_bone).origin)
		var rest_span: float=carry_rig.get_bone_global_rest(head_bone).origin.distance_to(carry_rig.get_bone_global_rest(neck_bone).origin)
		var head_rise: float=carrier.to_local(carry_rig.global_transform*carry_rig.get_bone_global_pose(head_bone).origin).y-carrier.to_local(carry_rig.global_transform*carry_rig.get_bone_global_pose(neck_bone).origin).y
		test.check(absf(neck_span-rest_span)<0.003 and head_rise>0.02,"aiming head stays on top of the neck: %s neck %.3f m (rest %.3f), rise %.3f m" % [carrier.get_meta("cast"),neck_span,rest_span,head_rise])
		for frame in range(40):game.art.animate(carrier,0,0,false,false,0,0,false,0.016)
	for shooter in [game.player.model,game.guards[0].model,plain_chekist]:
		var shooter_rig: Skeleton3D=shooter.get_meta("skeleton")
		var sidearm: Node3D=shooter.get_node("Torso/Weapon")
		var equipped: int=shooter.get_meta("equipment",0)
		game.art.weapon_model(sidearm,true);shooter.set_meta("equipment",1);shooter.set_meta("aim_weight",0.0)
		for frame in range(50):game.art.animate(shooter,0,0,false,true,0,0,false,0.016)
		var kind_name: String=sidearm.get_meta("pistol_kind","")
		var length: float=game.art.pistols.length(sidearm)
		test.check(kind_name==("p38" if shooter.get_meta("cast")=="partizans" else "tt33") and length>0.15 and length<0.21 and sidearm.find_children("*","MeshInstance3D",true,false).size()>=1,"pistol is a sized model of a real type: %s %s, %.3f m" % [shooter.get_meta("cast"),kind_name,length])
		var pistol_eye: Vector3=shooter.get_meta("aim_eye")
		var pistol_rear: Vector3=sidearm.to_global(sidearm.get_meta("rear_sight"))
		var pistol_line: Vector3=(sidearm.to_global(sidearm.get_meta("front_sight"))-pistol_rear).normalized()
		var pistol_miss: float=(pistol_eye-pistol_rear).cross(pistol_line).length()
		test.check(pistol_miss<0.002 and pistol_line.dot(-shooter.global_basis.z.normalized())>0.999 and absf(pistol_rear.y-pistol_eye.y)<0.003,"pistol is aimed at eye level through its sights: %s off the line %.4f m" % [shooter.get_meta("cast"),pistol_miss])
		var arm_now: float=(shooter_rig.get_bone_global_pose(shooter_rig.find_bone("UpperArm.R")).origin.distance_to(shooter_rig.get_bone_global_pose(shooter_rig.find_bone("Fist.R")).origin))
		var arm_full: float=shooter_rig.get_bone_global_rest(shooter_rig.find_bone("UpperArm.R")).origin.distance_to(shooter_rig.get_bone_global_rest(shooter_rig.find_bone("LowerArm.R")).origin)+shooter_rig.get_bone_global_rest(shooter_rig.find_bone("LowerArm.R")).origin.distance_to(shooter_rig.get_bone_global_rest(shooter_rig.find_bone("Fist.R")).origin)
		var wrist_miss: float=(shooter_rig.global_transform*shooter_rig.get_bone_global_pose(shooter_rig.find_bone("Fist.R")).origin).distance_to(sidearm.to_global(sidearm.get_meta("grip_r")+game.art.PISTOL_WRIST))
		var free_hand: float=(shooter_rig.global_transform*shooter_rig.get_bone_global_pose(shooter_rig.find_bone("Fist.L")).origin).distance_to(sidearm.global_position)
		test.check(arm_now/arm_full>0.93 and wrist_miss<0.01 and free_hand>0.35,"pistol is held in the outstretched right hand only: %s arm %.2f of full length, wrist off %.3f m, left hand %.2f m away" % [shooter.get_meta("cast"),arm_now/arm_full,wrist_miss,free_hand])
		game.art.weapon_model(sidearm,false);shooter.set_meta("equipment",equipped);shooter.set_meta("aim_weight",0.0)
		for frame in range(10):game.art.animate(shooter,0,0,false,false,0,0,false,0.016)
	# Skats no tēla acīm.
	var walker: Node3D=game.player
	var third_pivot: Vector3=walker.pivot.position
	test.check(InputMap.has_action("view") and InputMap.action_get_events("view").size()==1 and get_bound_key("view")==KEY_ALT and (InputMap.action_get_events("view")[0] as InputEventKey).location==KEY_LOCATION_LEFT,"eye view is switched with the left Alt key")
	var weapon_before: int=game.combat.weapon
	game.combat.switch_to(3);game.combat.aiming=false
	walker.set_first_person(true)
	var eye_miss: float=walker.pivot.position.distance_to(walker.eye_point())
	test.check(walker.first_person and not walker.model.visible and walker.arm.spring_length==0.0 and eye_miss<0.01 and not walker.sight_weapon.visible,"eye view puts the camera in the character's eyes and hides the body: off %.3f m" % eye_miss)
	var eye_height_now: float=walker.eye_point().y
	test.check(eye_height_now>1.66 and eye_height_now<1.80,"eye view height matches a 1.85 m man: %.2f m" % eye_height_now)
	for kind in [0,1]:
		game.combat.switch_to(kind);walker.update_view()
		var held: Vector3=walker.sight_weapon.position
		test.check(walker.sight_weapon.visible and held.y<-0.1 and held.x>0.1 and held.z<-0.3,"eye view shows the carried weapon lowered at the right: weapon %d at %s" % [kind,held])
	game.combat.switch_to(0);game.combat.aiming=true;walker.update_view()
	var sight_now: Vector3=walker.sight_weapon.transform*walker.sight_weapon.get_meta("front_sight",Vector3.ZERO)
	test.check(walker.sight_weapon.visible and absf(sight_now.x)<0.002 and absf(sight_now.y)<0.002,"aiming in eye view brings the front sight to the middle of the view: %s" % sight_now)
	game.combat.aiming=false
	walker.set_prone(true)
	for frame in range(60):
		walker.model.set_meta("prone",true)
		game.art.animate(walker.model,0,0,false,false,0,0,false,0.016)
	walker.set_first_person(true)
	var prone_eye: float=walker.eye_point().y
	test.check(prone_eye<0.6 and walker.pivot.position.distance_to(walker.eye_point())<0.01,"eye view follows the head when lying down: %.2f m" % prone_eye)
	walker.set_prone(false)
	for frame in range(60):
		walker.model.set_meta("prone",false)
		game.art.animate(walker.model,0,0,false,false,0,0,false,0.016)
	walker.pitch=1.0;walker.set_first_person(false)
	test.check(not walker.first_person and walker.model.visible and walker.arm.spring_length==4.0 and not walker.sight_weapon.visible and walker.pitch<=0.35 and walker.pivot.position.distance_to(third_pivot)<0.01,"switching back restores the view from behind")
	game.combat.switch_to(weapon_before)
	# Gaita.
	var Gait=game.art.Gait
	test.check(Gait.cycle(1.5)<Gait.cycle(3.3) and Gait.cycle(3.3)<Gait.cycle(5.2) and Gait.contact(1.5)>0.55 and Gait.contact(3.3)<0.45 and Gait.contact(5.2)<Gait.contact(3.3),"stride lengthens with speed and running has a flight phase: cycle %.2f/%.2f/%.2f m, contact %.2f/%.2f/%.2f" % [Gait.cycle(1.5),Gait.cycle(3.3),Gait.cycle(5.2),Gait.contact(1.5),Gait.contact(3.3),Gait.contact(5.2)])
	for pace in [1.5,3.3,5.2]:
		var cadence: float=2.0*pace/Gait.cycle(pace)
		var slip: float=0.0
		for sample in range(1,8):
			var at: float=Gait.contact(pace)*0.75*sample/8.0
			slip=maxf(slip,absf((Gait.foot(pace,false,at+0.001).x-Gait.foot(pace,false,at).x)/0.001+Gait.cycle(pace)))
		test.check(cadence>1.7 and cadence<3.6 and slip<0.01,"feet do not slide and the step rate is human at %.1f m/s: %.1f steps per second" % [pace,cadence])
	var runner: Node3D=game.guards[0].model
	var runner_rig: Skeleton3D=runner.get_meta("skeleton")
	var runner_speed: Variant=runner.get_meta("gait_speed",0.0)
	runner.set_meta("move_local",Vector3.FORWARD)
	var leans: Array=[]
	for pace in [0.0,1.5,3.3,5.2]:
		runner.set_meta("gait_speed",pace)
		var worst_reach: float=0.0
		var lowest: float=9.0
		var highest: float=0.0
		var hips_low: float=9.0
		var hips_high: float=0.0
		var tilt_sum: float=0.0
		for sample in range(16):
			var at_phase: float=TAU*sample/16.0
			for frame in range(40 if sample==0 else 2):game.art.animate(runner,at_phase,1.5 if pace>2.8 else minf(1,pace),false,false,0,0,false,0.016)
			var hips_at: Vector3=runner.to_local(runner_rig.global_transform*runner_rig.get_bone_global_pose(runner_rig.find_bone("Hips")).origin)
			var neck_at: Vector3=runner.to_local(runner_rig.global_transform*runner_rig.get_bone_global_pose(runner_rig.find_bone("Neck")).origin)
			tilt_sum+=atan2(hips_at.z-neck_at.z,neck_at.y-hips_at.y)
			hips_low=minf(hips_low,hips_at.y);hips_high=maxf(hips_high,hips_at.y)
			for side in ["L","R"]:
				var share: float=fposmod(at_phase/TAU+(0.0 if side=="L" else 0.5),1.0)
				var wanted: Vector3=Gait.foot(pace,false,share)
				var ankle_at: Vector3=runner.to_local(runner_rig.global_transform*runner_rig.get_bone_global_pose(runner_rig.find_bone("LowerLeg."+side+"_end")).origin)
				var blend: float=clampf(pace/0.8,0,1)
				worst_reach=maxf(worst_reach,Vector2(ankle_at.y-0.105-wanted.y*blend,float(runner.get_meta("ankle_rest",0.04))-ankle_at.z-wanted.x*blend).length())
				lowest=minf(lowest,ankle_at.y);highest=maxf(highest,ankle_at.y)
		leans.append(tilt_sum/16.0)
		test.check(worst_reach<0.02 and lowest>0.09,"legs reach every footfall without stretching at %.1f m/s: off by %.3f m, ankle %.2f to %.2f m" % [pace,worst_reach,lowest,highest])
		if pace>0: test.check(hips_high-hips_low>0.02 and hips_high-hips_low<0.10,"hips rise and fall with the steps at %.1f m/s: %.3f m" % [pace,hips_high-hips_low])
		else: test.check(hips_high-hips_low<0.002 and highest<0.12,"standing still the body does not bob")
	test.check(leans[1]-leans[0]<0.06 and leans[2]-leans[0]>0.10 and leans[3]-leans[0]>0.22 and leans[3]>leans[2],"body leans forward the faster it runs: walk %.2f, jog %.2f, sprint %.2f rad more than standing" % [leans[1]-leans[0],leans[2]-leans[0],leans[3]-leans[0]])
	runner.set_meta("gait_speed",runner_speed)
	for frame in range(40):game.art.animate(runner,0,0,false,false,0,0,false,0.016)
	plain_chekist.queue_free()

func get_bound_key(action: String) -> int:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey: return event.physical_keycode
	return 0

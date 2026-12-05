extends RefCounted
# Sākotnējo tēlu modeļu labojumi ielādes brīdī (pašas .scn datnes netiek mainītas):
#  - ādas tekstūra bez melnās malas, kas pakausī veidoja melnu svītru;
#  - kakla pamatnes āda vairs nespraucas cauri mēteļa pleciem;
#  - čekista formas cepure sašaurināta līdz galvas platumam;
#  - iznīcinātāja žokejcepurei izcelts virsas kupols (cauri tam spīdēja galvvidus)
#    un nags uzbūvēts no jauna;
#  - partizāna cepure nolaista zemāk uz pieres.
# Modeļa telpā seja skatās +Z virzienā, Y ir augšup, mērvienība — metri.
var cache := {}
# Vēlamais augums bez cepures (m); sākotnējais partizāna modelis bija 1,98 m.
const HEIGHT := {"partizans":1.85}

func apply(body: Node3D, kind: String) -> void:
	var rig: Skeleton3D = body.find_child("Skeleton3D",true,false)
	var face: MeshInstance3D = body.find_child("FaceMesh",true,false)
	if rig==null or face==null: return
	tuck_neck(face,rig)
	smooth_normals(face)
	retexture(face,"res://assets/textures/characters26/"+kind+"-skin.png")
	hide_neck_buttons(body,rig)
	for instance in body.find_children("*","MeshInstance3D",true,false):
		if not str(instance.name).begins_with("Hand_"): detach_from_arms(instance,rig)
	for hand in body.find_children("Hand_*","MeshInstance3D",true,false): slim_limbs(hand,rig,finger_factors(rig))
	if HEIGHT.has(kind): body.scale = Vector3.ONE*(HEIGHT[kind]/head_top(face))
	match kind:
		"cekists":
			var crown: MeshInstance3D = body.find_child("Cap_NKVD",true,false)
			var visor: MeshInstance3D = body.find_child("Visor",true,false)
			if crown!=null:
				var fit := cap_fit(face,crown)
				reshape(crown,"nkvd",fit)
				if visor!=null: reshape(visor,"nkvd",fit)
		"istrebikelis":
			var cap: MeshInstance3D = body.find_child("FlatCap",true,false)
			var peak: MeshInstance3D = body.find_child("FlatPeak",true,false)
			var eye: MeshInstance3D = body.find_child("Eyeball13_l",true,false)
			if cap!=null and eye!=null:
				var band := rebuild_flat_cap(cap,face,rig,eye.mesh.get_aabb().get_center().y+0.024)
				if peak!=null: rebuild_peak(peak,rig,band,0.042,0.004)
		"partizans":
			for title in ["CapCrown","CapFlap","CapPeak","Cockade"]:
				var part: MeshInstance3D = body.find_child(title,true,false)
				if part!=null: reshape(part,"field",func(p: Vector3) -> Vector3: return p+Vector3(0,-0.012,0.004))
			var uniform: MeshInstance3D = body.find_child("Uniform",true,false)
			# Mēteļa tekstūrā bija iezīmētas melnas siksnu paliekas; izlabotā datnē tās aizpildītas ar audumu.
			if uniform!=null:
				uniform.mesh = uniform.mesh.duplicate()
				retexture(uniform,"res://assets/textures/characters26/partizans-coat.png","Material.003")
			var arms := {"Shoulder.L":0.93,"Shoulder.R":0.93,"UpperArm.L":0.68,"UpperArm.R":0.68,"LowerArm.L":0.88,"LowerArm.R":0.88}
			if uniform!=null: slim_limbs(uniform,rig,arms)
			for band in body.find_children("Armband*","MeshInstance3D",true,false): slim_limbs(band,rig,arms)
			var flap: MeshInstance3D = body.find_child("CapFlap",true,false)
			# Cepures aizmugurē bija šaura sprauga, caur kuru spīdēja mati.
			if flap!=null: smooth_normals(flap,0.07)
			var brim: MeshInstance3D = body.find_child("CapPeak",true,false)
			if flap!=null and brim!=null: rebuild_peak(brim,rig,flap.mesh.get_aabb(),0.055,0.010)
	lengthen_arms(body,rig,head_top(face)*ARM_SHARE)

# Modeļu rokas bija īsas (plecs–plaukstas locītava 0,26–0,29 no auguma; cilvēkam ap 0,31), tāpēc tēmējot kreisā roka
# neaizsniedza priekšložu. Augšdelmu un apakšdelmu vienmērīgi izstiepj gar kaulu asīm: pārvieto tīklu virsotnes,
# kaulu miera vietas un ādas piesaistes (bind) — miera pozā tīkls un skelets atkal sakrīt, plaukstas nemainās.
const ARM_SHARE := 0.31
func lengthen_arms(body: Node3D, rig: Skeleton3D, length: float) -> void:
	var plan := {}
	var chain := {}
	var old_rest := {}
	for side in ["L","R"]:
		var upper := rig.find_bone("UpperArm."+side)
		var lower := rig.find_bone("LowerArm."+side)
		var fist := rig.find_bone("Fist."+side)
		if upper<0 or lower<0 or fist<0: continue
		var shoulder := rig.get_bone_global_rest(upper).origin
		var elbow := rig.get_bone_global_rest(lower).origin
		var wrist := rig.get_bone_global_rest(fist).origin
		var current := shoulder.distance_to(elbow)+elbow.distance_to(wrist)
		if current<0.01 or length<=current*1.005: continue
		plan[side] = [shoulder,(elbow-shoulder).normalized(),shoulder.distance_to(elbow),elbow,(wrist-elbow).normalized(),elbow.distance_to(wrist),length/current,lower,fist]
		# Katram rokas ķēdes kaulam: 1 — augšdelma ķēde, 2 — arī apakšdelma ķēde.
		chain[upper] = [side,1]
		var queue := [lower]
		while not queue.is_empty():
			var bone: int = queue.pop_back()
			chain[bone] = [side,2]
			for child in rig.get_bone_children(bone): queue.append(child)
	if plan.is_empty(): return
	for bone in chain: old_rest[bone] = rig.get_bone_global_rest(bone)
	var label := ""
	for side in plan: label += "%s%.4f" % [side,plan[side][6]]
	for instance in body.find_children("*","MeshInstance3D",true,false):
		if instance.mesh==null or not instance.mesh is ArrayMesh: continue
		var source: ArrayMesh = instance.mesh
		var key := "arms/%s/%d" % [label,source.get_rid().get_id()]
		if not cache.has(key):
			var touched := false
			var result := ArrayMesh.new()
			for index in range(source.get_blend_shape_count()): result.add_blend_shape(source.get_blend_shape_name(index))
			result.blend_shape_mode = source.blend_shape_mode
			for surface in range(source.get_surface_count()):
				var arrays := source.surface_get_arrays(surface)
				var blends := source.surface_get_blend_shape_arrays(surface)
				var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				if arrays[Mesh.ARRAY_BONES]!=null and arrays[Mesh.ARRAY_WEIGHTS]!=null:
					var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
					var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
					var per := bones.size()/points.size()
					var moves := {}
					for i in range(points.size()):
						var shares := {}
						for slot in range(per):
							var weight := weights[i*per+slot]
							if weight<=0.0 or not chain.has(bones[i*per+slot]): continue
							var entry: Array = chain[bones[i*per+slot]]
							if not shares.has(entry[0]): shares[entry[0]] = Vector2.ZERO
							shares[entry[0]] += Vector2(weight,weight if entry[1]==2 else 0.0)
						var shift := Vector3.ZERO
						for side in shares:
							var arm: Array = plan[side]
							var gain: float = arm[6]-1.0
							shift += arm[1]*gain*clampf((points[i]-arm[0]).dot(arm[1]),0,arm[2])*shares[side].x
							shift += arm[4]*gain*clampf((points[i]-arm[3]).dot(arm[4]),0,arm[5])*shares[side].y
						if shift!=Vector3.ZERO:
							moves[i] = shift
							points[i] += shift
					if not moves.is_empty():
						touched = true
						arrays[Mesh.ARRAY_VERTEX] = points
						for blend in blends:
							var shaped: PackedVector3Array = blend[Mesh.ARRAY_VERTEX]
							for i in moves: shaped[i] += moves[i]
							blend[Mesh.ARRAY_VERTEX] = shaped
				result.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays,blends,{},source.surface_get_format(surface)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
				result.surface_set_material(surface,source.surface_get_material(surface))
				result.surface_set_name(surface,source.surface_get_name(surface))
			cache[key] = result if touched else source
		if cache[key]!=source:
			var values := []
			for index in range(instance.get_blend_shape_count()): values.append(instance.get_blend_shape_value(index))
			instance.mesh = cache[key]
			for index in range(values.size()): instance.set_blend_shape_value(index,values[index])
	for side in plan:
		for bone in [plan[side][7],plan[side][8]]:
			var rest := rig.get_bone_rest(bone)
			rest.origin *= plan[side][6]
			rig.set_bone_rest(bone,rest)
	for bone in chain: rig.reset_bone_pose(bone)
	# Ādas piesaistes: kauliem, kuru miera vieta mainījās, piesaisti pārrēķina tā, lai miera pozā tīkls paliek uz vietas.
	for instance in body.find_children("*","MeshInstance3D",true,false):
		if instance.skin==null:
			if not rig.has_meta("rest_skin"): rig.set_meta("rest_skin",rig.create_skin_from_rest_transforms())
			instance.skin = rig.get_meta("rest_skin")
			continue
		var skin_key := "skin/%s/%d" % [label,instance.skin.get_rid().get_id()]
		if not cache.has(skin_key):
			var skin: Skin = instance.skin.duplicate()
			for bind in range(skin.get_bind_count()):
				var bone := skin.get_bind_bone(bind)
				if bone<0 and skin.get_bind_name(bind)!=&"": bone = rig.find_bone(skin.get_bind_name(bind))
				if bone<0: bone = bind
				if not old_rest.has(bone): continue
				skin.set_bind_pose(bind,rig.get_bone_global_rest(bone).affine_inverse()*old_rest[bone]*skin.get_bind_pose(bind))
			cache[skin_key] = skin
		instance.skin = cache[skin_key]

# Dažas virsotnes pie jostas un gurniem (somas, siksnu gali) modelī bija piesaistītas rokas kauliem, jo miera pozā
# plaukstas karājas tām blakus; paceļot rokas, tās izstiepās garās plāksnēs. Svaru, kas pieder rokas kaulam, bet
# virsotne ir tālāk par ARM_REACH no šī kaula ass, pārdala pārējiem virsotnes kauliem vai rumpja kaulam pēc augstuma.
const ARM_REACH := 0.11
func detach_from_arms(instance: MeshInstance3D, rig: Skeleton3D) -> void:
	if instance.mesh==null or not instance.mesh is ArrayMesh: return
	var source: ArrayMesh = instance.mesh
	var key := "detach/%d" % source.get_rid().get_id()
	if not cache.has(key):
		var segments := {}
		for side in ["L","R"]:
			for title in ["UpperArm."+side,"LowerArm."+side,"Fist."+side]:
				var bone := rig.find_bone(title)
				if bone<0: continue
				var children := rig.get_bone_children(bone)
				var from := rig.get_bone_global_rest(bone).origin
				var to := rig.get_bone_global_rest(children[0]).origin if not children.is_empty() else from
				if title.begins_with("Fist."): to = from+(from-rig.get_bone_global_rest(rig.get_bone_parent(bone)).origin).normalized()*0.12
				segments[bone] = [from,to]
		var torso := []
		for title in ["Hips","Spine","Spine1","Chest"]:
			var bone := rig.find_bone(title)
			if bone>=0: torso.append([rig.get_bone_global_rest(bone).origin.y,bone])
		var touched := false
		var result := ArrayMesh.new()
		for index in range(source.get_blend_shape_count()): result.add_blend_shape(source.get_blend_shape_name(index))
		result.blend_shape_mode = source.blend_shape_mode
		for surface in range(source.get_surface_count()):
			var arrays := source.surface_get_arrays(surface)
			var blends := source.surface_get_blend_shape_arrays(surface)
			if arrays[Mesh.ARRAY_BONES]!=null and arrays[Mesh.ARRAY_WEIGHTS]!=null and not torso.is_empty():
				var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
				var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
				var per := bones.size()/points.size()
				for i in range(points.size()):
					var stray := 0.0
					var kept := 0.0
					for slot in range(per):
						var weight := weights[i*per+slot]
						if weight<=0.0: continue
						var bone := bones[i*per+slot]
						if segments.has(bone):
							var from: Vector3 = segments[bone][0]
							var along: Vector3 = segments[bone][1]-from
							var t := clampf((points[i]-from).dot(along)/maxf(along.length_squared(),0.000001),0,1)
							if points[i].distance_to(from+along*t)>ARM_REACH:
								stray += weight
								weights[i*per+slot] = 0.0
								continue
						kept += weight
					if stray<=0.0: continue
					touched = true
					if kept>0.001:
						for slot in range(per): weights[i*per+slot] *= (kept+stray)/kept
					else:
						var nearest: int = torso[0][1]
						for entry in torso:
							if points[i].y>=entry[0]: nearest = entry[1]
						bones[i*per] = nearest
						weights[i*per] = stray
				arrays[Mesh.ARRAY_BONES] = bones
				arrays[Mesh.ARRAY_WEIGHTS] = weights
			result.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays,blends,{},source.surface_get_format(surface)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			result.surface_set_material(surface,source.surface_get_material(surface))
			result.surface_set_name(surface,source.surface_get_name(surface))
		cache[key] = result if touched else source
	if cache[key]!=source:
		var values := []
		for index in range(instance.get_blend_shape_count()): values.append(instance.get_blend_shape_value(index))
		instance.mesh = cache[key]
		for index in range(values.size()): instance.set_blend_shape_value(index,values[index])

func points_of(instance: MeshInstance3D) -> PackedVector3Array:
	return instance.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

func head_top(face: MeshInstance3D) -> float:
	return face.mesh.get_aabb().end.y

# Šķērsgriezuma robežas augstumā y: [x_min, x_max, z_min, z_max].
func slice(points: PackedVector3Array, y: float, half: float) -> Array:
	var box := [INF,-INF,INF,-INF]
	for p in points:
		if absf(p.y-y)<=half:
			box[0] = minf(box[0],p.x); box[1] = maxf(box[1],p.x)
			box[2] = minf(box[2],p.z); box[3] = maxf(box[3],p.z)
	return box

# Formas cepures apmale jāsaskaņo ar galvas šķērsgriezumu apmales augstumā.
func cap_fit(face: MeshInstance3D, crown: MeshInstance3D) -> Callable:
	var bounds := crown.mesh.get_aabb()
	var band_y := bounds.position.y+0.004
	var band := slice(points_of(crown),band_y,0.006)
	var head := slice(points_of(face),band_y,0.006)
	var ease := 0.007
	var scale_x := clampf((head[1]-head[0]+2*ease)/(band[1]-band[0]),0.6,1.0)
	var scale_z := clampf((head[3]-head[2]+2*ease)/(band[3]-band[2]),0.9,1.12)
	var from := Vector3((band[0]+band[1])*0.5,bounds.position.y,(band[2]+band[3])*0.5)
	var to := Vector3((head[0]+head[1])*0.5,bounds.position.y,(head[2]+head[3])*0.5)
	return func(p: Vector3) -> Vector3:
		return Vector3(to.x+(p.x-from.x)*scale_x,to.y+(p.y-from.y)*0.9,to.z+(p.z-from.z)*scale_z)

# Zem kakla pamatnes sejas tīkls izplešas plecos un spraucas cauri apģērbam; to
# savelk līdz kakla šķērsgriezumam, lai āda paliktu zem apkakles.
func tuck_neck(face: MeshInstance3D, rig: Skeleton3D) -> void:
	var head_y := rig.get_bone_global_rest(rig.find_bone("Head")).origin.y
	var neck_y := rig.get_bone_global_rest(rig.find_bone("Neck")).origin.y
	var neck := slice(points_of(face),head_y-0.03,0.008)
	if neck[0]==INF: return
	var centre := Vector2((neck[0]+neck[1])*0.5,(neck[2]+neck[3])*0.5)
	var radius := Vector2((neck[1]-neck[0])*0.5+0.003,(neck[3]-neck[2])*0.5+0.003)
	var start := neck_y+0.04
	reshape(face,"neck",func(p: Vector3) -> Vector3:
		if p.y>=start: return p
		var weight := smoothstep(start,start-0.03,p.y)
		var offset := Vector2(p.x-centre.x,p.y*0.0+p.z-centre.y)
		var reach := Vector2(offset.x/radius.x,offset.y/radius.y).length()
		if reach<=1.0: return p
		var pulled := offset/reach
		return Vector3(centre.x+lerpf(offset.x,pulled.x,weight),p.y,centre.y+lerpf(offset.y,pulled.y,weight)))

# Aizstāj virsmas krāsu tekstūru ar izlabotu datni; materiāla nosaukums un pārējās kartes paliek.
# Pirmās personas rokas: tie paši roku labojumi, tīrā mēteļa tekstūra un piedurknes bez pleca daļas,
# kas tēmējot aizsedza ekrāna malas (plecs šajā skatā atrodas kameras priekšā).
func apply_first_person(hands: Node3D) -> void:
	var rig: Skeleton3D = hands.find_child("Skeleton3D",true,false)
	if rig==null: return
	var fingers := finger_factors(rig)
	for hand in hands.find_children("Hand_*","MeshInstance3D",true,false):
		slim_limbs(hand,rig,fingers)
	for sleeve in hands.find_children("SleeveFP*","MeshInstance3D",true,false):
		sleeve.mesh = sleeve.mesh.duplicate()
		retexture(sleeve,"res://assets/textures/characters26/partizans-coat.png","Material.003")
		slim_limbs(sleeve,rig,{"UpperArm.L":0.68,"UpperArm.R":0.68,"LowerArm.L":0.88,"LowerArm.R":0.88})
		trim_shoulder(sleeve,rig)

func trim_shoulder(instance: MeshInstance3D, rig: Skeleton3D) -> void:
	var source: ArrayMesh = instance.mesh
	var key := "trim/%d" % source.get_rid().get_id()
	if not cache.has(key):
		var limit := 0.0
		for side in ["L","R"]:
			var shoulder := rig.get_bone_global_rest(rig.find_bone("UpperArm."+side)).origin
			var elbow := rig.get_bone_global_rest(rig.find_bone("LowerArm."+side)).origin
			limit = maxf(limit,absf(shoulder.x)+absf(elbow.x-shoulder.x)*0.15)
		var mesh := ArrayMesh.new()
		for surface in range(source.get_surface_count()):
			var arrays := source.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if points.size()<12: continue # modelī palikuši nejauši plākšņi ar somas materiālu
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var kept := PackedInt32Array()
			for t in range(0,indices.size(),3):
				if absf(points[indices[t]].x)>limit and absf(points[indices[t+1]].x)>limit and absf(points[indices[t+2]].x)>limit:
					kept.append(indices[t]); kept.append(indices[t+1]); kept.append(indices[t+2])
			if kept.is_empty(): continue
			arrays[Mesh.ARRAY_INDEX] = kept
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},source.surface_get_format(surface))
			mesh.surface_set_material(mesh.get_surface_count()-1,source.surface_get_material(surface))
		cache[key] = mesh
	instance.mesh = cache[key]

func retexture(instance: MeshInstance3D, path: String, material_name: String="") -> void:
	if not cache.has(path):
		var image := Image.new()
		if not FileAccess.file_exists(path) or image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:
			cache[path] = null
		else:
			image.generate_mipmaps()
			cache[path] = ImageTexture.create_from_image(image)
	if cache[path]==null: return
	for surface in range(instance.mesh.get_surface_count()):
		var original: Material = instance.mesh.surface_get_material(surface)
		if not original is StandardMaterial3D: continue
		if not material_name.is_empty() and original.resource_name!=material_name: continue
		var key := "material/%s/%d" % [path,surface]
		if not cache.has(key):
			var material: StandardMaterial3D = original.duplicate()
			material.albedo_texture = cache[path]
			cache[key] = material
		instance.mesh.surface_set_material(surface,cache[key])

# Sejas tīkla šuves sametināšana, sīko caurumu aizvēršana un normāļu pārrēķins
# (pakausī bija zvaigznītes formas caurums). Normāles pārrēķina no trijstūriem, apvienojot
# virsotnes ar vienādu atrašanās vietu, lai UV šuves nebūtu redzamas.
func smooth_normals(instance: MeshInstance3D, hole_limit: float=0.02) -> void:
	var source: ArrayMesh = instance.mesh
	var key := "normals/%d" % source.get_rid().get_id()
	if not cache.has(key):
		var result := ArrayMesh.new()
		for index in range(source.get_blend_shape_count()): result.add_blend_shape(source.get_blend_shape_name(index))
		result.blend_shape_mode = source.blend_shape_mode
		for surface in range(source.get_surface_count()):
			var arrays := source.surface_get_arrays(surface)
			var blends := source.surface_get_blend_shape_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var old: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var moves := {}
			# UV šuves abas malas vietām nesakrita; tās sametina viduspunktā.
			if arrays[Mesh.ARRAY_TEX_UV]!=null:
				var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
				var edge := {}
				for i in range(points.size()):
					if uv[i].x<0.002:
						var row := roundi(uv[i].y*20000.0)
						if not edge.has(row): edge[row] = []
						edge[row].append(i)
				for i in range(points.size()):
					if uv[i].x<=0.998: continue
					for other in edge.get(roundi(uv[i].y*20000.0),[]):
						var gap: Vector3 = points[other]-points[i]
						if gap.length()>0.00002 and gap.length()<0.012:
							moves[i] = gap*0.5
							moves[other] = -gap*0.5
				for i in moves: points[i] += moves[i]
				# Vietām šuve ir pāršķelta arī tad, ja abām malām ir viens un tas pats u (tieši 0 vai 1): tādas rindas savelk kopā.
				var column := {}
				for i in range(points.size()):
					if absf(uv[i].x-roundf(uv[i].x))>0.0005: continue
					var row := roundi(uv[i].y*20000.0)
					if not column.has(row): column[row] = []
					column[row].append(i)
				for row in column:
					var members: Array = column[row]
					var centre := Vector3.ZERO
					for i in members: centre += points[i]
					centre /= members.size()
					var widest := 0.0
					for i in members: widest = maxf(widest,points[i].distance_to(centre))
					if widest<0.00002 or widest>0.006: continue
					for i in members:
						moves[i] = moves.get(i,Vector3.ZERO)+centre-points[i]
						points[i] = centre
			var group := PackedInt32Array(); group.resize(points.size())
			var seen := {}
			for i in range(points.size()):
				var cell := Vector3i((points[i]*20000.0).round())
				if not seen.has(cell): seen[cell] = i
				group[i] = seen[cell]
			# Sīki caurumi: brīvo malu cilpas, kas ir mazākas par hole_limit (acu un mutes atveres ir lielākas), savelk viduspunktā.
			var edges := {}
			for t in range(0,indices.size(),3):
				for corner in range(3):
					var from := group[indices[t+corner]]
					var to := group[indices[t+(corner+1)%3]]
					if from==to: continue
					var id := Vector2i(mini(from,to),maxi(from,to))
					edges[id] = edges.get(id,0)+1
			var links := {}
			for id in edges:
				if edges[id]!=1: continue
				for pair in [[id.x,id.y],[id.y,id.x]]:
					if not links.has(pair[0]): links[pair[0]] = []
					links[pair[0]].append(pair[1])
			var visited := {}
			var target := {}
			for start in links:
				if visited.has(start): continue
				var loop := [start]
				visited[start] = true
				var cursor := 0
				while cursor<loop.size():
					for next in links[loop[cursor]]:
						if not visited.has(next):
							visited[next] = true
							loop.append(next)
					cursor += 1
				var box := AABB(points[loop[0]],Vector3.ZERO)
				var centre := Vector3.ZERO
				for member in loop:
					box = box.expand(points[member])
					centre += points[member]
				if box.size.length()<hole_limit:
					for member in loop: target[member] = centre/loop.size()
			for i in range(points.size()):
				if not target.has(group[i]): continue
				var move: Vector3 = target[group[i]]-points[i]
				moves[i] = moves.get(i,Vector3.ZERO)+move
				points[i] += move
			for blend in blends:
				var shaped: PackedVector3Array = blend[Mesh.ARRAY_VERTEX]
				for i in moves: shaped[i] += moves[i]
				blend[Mesh.ARRAY_VERTEX] = shaped
			arrays[Mesh.ARRAY_VERTEX] = points
			var sums := PackedVector3Array(); sums.resize(points.size())
			for i in range(points.size()): group[i] = seen[Vector3i((points[i]*20000.0).round())] if seen.has(Vector3i((points[i]*20000.0).round())) else group[i]
			for t in range(0,indices.size(),3):
				var a := points[indices[t]]; var b := points[indices[t+1]]; var c := points[indices[t+2]]
				var face_normal := (c-a).cross(b-a)
				for corner in range(3): sums[group[indices[t+corner]]] += face_normal
			var fresh := PackedVector3Array(); fresh.resize(points.size())
			var agree := 0.0
			for i in range(points.size()):
				fresh[i] = sums[group[i]].normalized()
				agree += fresh[i].dot(old[i])
			# Trijstūru tinuma virziens nav zināms iepriekš: ja vairums jauno normāļu ir pretēji vecajām, apgriež.
			if agree<0.0:
				for i in range(points.size()): fresh[i] = -fresh[i]
			for i in range(points.size()):
				if fresh[i].length()<0.5: fresh[i] = old[i]
			for blend in blends:
				var shaped: PackedVector3Array = blend[Mesh.ARRAY_NORMAL]
				for i in range(shaped.size()): shaped[i] = (fresh[i]+shaped[i]-old[i]).normalized()
				blend[Mesh.ARRAY_NORMAL] = shaped
			arrays[Mesh.ARRAY_NORMAL] = fresh
			result.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays,blends,{},source.surface_get_format(surface)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			result.surface_set_material(surface,source.surface_get_material(surface))
			result.surface_set_name(surface,source.surface_get_name(surface))
		cache[key] = result
	instance.mesh = cache[key]

# Mēteļa pogas visiem tēliem ir vienā augstumā; īsākajam tēlam augšējā nonāk uz kakla ādas.
func hide_neck_buttons(body: Node3D, rig: Skeleton3D) -> void:
	var limit := rig.get_bone_global_rest(rig.find_bone("Neck")).origin.y-0.02
	for button in body.find_children("CoatButton*","MeshInstance3D",true,false):
		if button.mesh.get_aabb().get_center().y>limit: button.hide()

# Pirksti sākotnēji ir resni kā cimdā; tos sašaurina ap katra pirksta kaula asi.
func finger_factors(rig: Skeleton3D) -> Dictionary:
	var factors := {}
	for index in range(rig.get_bone_count()):
		var title := rig.get_bone_name(index)
		if title.begins_with("finger"): factors[title] = 0.74 if title.begins_with("finger1") else 0.70
	return factors

# Sašaurina tīklu ap kaulu asīm (piedurknes, pirksti); ietekme proporcionāla virsotnes svaram
# pie šī kaula, tāpēc pāreja uz blakus kauliem paliek gluda.
func slim_limbs(instance: MeshInstance3D, rig: Skeleton3D, factors: Dictionary) -> void:
	var source: ArrayMesh = instance.mesh
	var key := "slim/%d" % source.get_rid().get_id()
	if not cache.has(key):
		var axes := {}
		for title in factors:
			var bone := rig.find_bone(title)
			if bone<0: continue
			var children := rig.get_bone_children(bone)
			var from := rig.get_bone_global_rest(bone).origin
			# Pēdējam posmam (pirksta galam) bērna nav: ass turpina vecāka virzienu.
			var along := (rig.get_bone_global_rest(children[0]).origin-from) if not children.is_empty() else (from-rig.get_bone_global_rest(rig.get_bone_parent(bone)).origin)
			axes[bone] = [from,along.normalized(),float(factors[title])]
		var result := ArrayMesh.new()
		for surface in range(source.get_surface_count()):
			var arrays := source.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var per := bones.size()/points.size()
			for i in range(points.size()):
				var shift := Vector3.ZERO
				for slot in range(per):
					var bone := bones[i*per+slot]
					if not axes.has(bone) or weights[i*per+slot]<=0.0: continue
					var relative: Vector3 = points[i]-axes[bone][0]
					var radial: Vector3 = relative-axes[bone][1]*relative.dot(axes[bone][1])
					shift += radial*(axes[bone][2]-1.0)*weights[i*per+slot]
				points[i] += shift
			arrays[Mesh.ARRAY_VERTEX] = points
			result.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays,[],{},source.surface_get_format(surface)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			result.surface_set_material(surface,source.surface_get_material(surface))
			result.surface_set_name(surface,source.surface_get_name(surface))
		cache[key] = result
	instance.mesh = cache[key]

# Pārbūvē tīklu ar pārvietotām virsotnēm; saglabā skeleta svarus, mīmikas formas un materiālus.
func reshape(instance: MeshInstance3D, label: String, mover: Callable) -> void:
	var source: ArrayMesh = instance.mesh
	var key := "%s/%d" % [label,source.get_rid().get_id()]
	if not cache.has(key):
		var result := ArrayMesh.new()
		for index in range(source.get_blend_shape_count()): result.add_blend_shape(source.get_blend_shape_name(index))
		result.blend_shape_mode = source.blend_shape_mode
		for surface in range(source.get_surface_count()):
			var arrays := source.surface_get_arrays(surface)
			var blends := source.surface_get_blend_shape_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var moved := PackedVector3Array(); moved.resize(points.size())
			for i in range(points.size()): moved[i] = mover.call(points[i])
			for blend in blends:
				var shaped: PackedVector3Array = blend[Mesh.ARRAY_VERTEX]
				for i in range(shaped.size()): shaped[i] += moved[i]-points[i]
				blend[Mesh.ARRAY_VERTEX] = shaped
			arrays[Mesh.ARRAY_VERTEX] = moved
			result.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays,blends,{},source.surface_get_format(surface)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			result.surface_set_material(surface,source.surface_get_material(surface))
			result.surface_set_name(surface,source.surface_get_name(surface))
		cache[key] = result
	instance.mesh = cache[key]

# Žokejcepure no jauna: sākotnējā bija plakana lēca virs galvas, kurai cauri spīdēja
# galvvidus. Jaunā apmale apņem galvu (uz pieres augstāk, pakausī zemāk), mala pārkaras
# pāri apmalei, virsa ir lēzens, uz priekšu slīps kupols. Atgriež apmales robežas nagam.
func rebuild_flat_cap(cap: MeshInstance3D, face: MeshInstance3D, rig: Skeleton3D, brow_y: float) -> AABB:
	var front_y := brow_y+0.026
	var back_y := brow_y-0.004
	var head := slice(points_of(face),front_y-0.006,0.008)
	var centre := Vector2((head[0]+head[1])*0.5,(head[2]+head[3])*0.5)
	var radius := Vector2((head[1]-head[0])*0.5+0.006,(head[3]-head[2])*0.5+0.006)
	var band := AABB(Vector3(centre.x-radius.x,front_y-0.007,centre.y-radius.y),Vector3(radius.x*2,0.03,radius.y*2))
	var key := "flatcap/%d" % cap.mesh.get_rid().get_id()
	if not cache.has(key):
		var bone := rig.find_bone("Head")
		var top := head_top(face)+0.016
		var segments := 40
		# Katram gredzenam: [rādiusa reizinātājs, rādiusa pielikums sānos, pielikums priekšā, augstuma daļa līdz virsai]
		var rings := [[1.0,0.0,0.0,0.0],[1.0,0.008,0.018,0.14],[1.0,0.014,0.030,0.30],[1.0,0.017,0.034,0.46],[0.98,0.014,0.030,0.62],[0.92,0.008,0.020,0.77],[0.80,0.002,0.010,0.88],[0.62,0.0,0.004,0.95],[0.42,0.0,0.0,0.985],[0.20,0.0,0.0,1.0]]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ring in rings:
			for step in range(segments):
				var angle := TAU*step/segments
				var front := 0.5+0.5*cos(angle)
				var grow: float = lerpf(ring[1],ring[2],front*front)
				var base := lerpf(back_y,front_y,front)
				var crown := top-0.014*front*front*front
				st.set_bones(PackedInt32Array([bone,0,0,0]))
				st.set_weights(PackedFloat32Array([1,0,0,0]))
				st.set_uv(Vector2(float(step)/segments,ring[3]))
				st.add_vertex(Vector3(centre.x+(radius.x*ring[0]+grow)*sin(angle),lerpf(base,crown,ring[3]),centre.y+(radius.y*ring[0]+grow)*cos(angle)-0.004*ring[3]))
		st.set_bones(PackedInt32Array([bone,0,0,0]))
		st.set_weights(PackedFloat32Array([1,0,0,0]))
		st.set_uv(Vector2(0.5,1.0))
		st.add_vertex(Vector3(centre.x,top-0.004,centre.y-0.004))
		for ring in range(rings.size()-1):
			for step in range(segments):
				var a := ring*segments+step
				var b := ring*segments+(step+1)%segments
				for index in [a,b,a+segments,b,b+segments,a+segments]: st.add_index(index)
		var apex := rings.size()*segments
		for step in range(segments):
			for index in [(rings.size()-1)*segments+step,(rings.size()-1)*segments+(step+1)%segments,apex]: st.add_index(index)
		st.generate_normals()
		var mesh := st.commit()
		mesh.surface_set_material(0,cap.mesh.surface_get_material(0))
		cache[key] = mesh
	cap.mesh = cache[key]
	return band

# Cepures nags: pusmēness no cepures priekšējās apakšmalas uz priekšu un viegli uz leju.
# Sākotnējie nagi bija robaini; šis sākas cepures iekšpusē (inset), lai nepaliktu sprauga.
func rebuild_peak(peak: MeshInstance3D, rig: Skeleton3D, cap: AABB, reach: float, inset: float) -> void:
	var key := "peak/%d" % peak.mesh.get_rid().get_id()
	if not cache.has(key):
		var head := rig.find_bone("Head")
		var centre := Vector2(cap.get_center().x,cap.get_center().z)
		var radius := Vector2(cap.size.x*0.5-inset,cap.size.z*0.5-inset)
		var base_y := cap.position.y+0.007
		var steps := 20
		var rows := 4
		var grid := []
		for layer in range(2):
			for row in range(rows+1):
				for step in range(steps+1):
					var angle := lerpf(-1.0,1.0,float(step)/steps)
					var out := float(row)/rows
					var length := (reach+inset)*sqrt(maxf(0.0,cos(angle*PI*0.5)))
					var rim := Vector2(centre.x+radius.x*sin(angle),centre.y+radius.y*cos(angle))
					var forward := Vector2(sin(angle)*0.35,1.0).normalized()
					var flat := rim+forward*length*out
					grid.append(Vector3(flat.x,base_y-out*out*0.011-layer*0.0035*(1.0-out*0.6),flat.y))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var width := steps+1
		var layer_size := (rows+1)*width
		var faces := []
		for row in range(rows):
			for step in range(steps):
				var a := row*width+step
				faces.append([a,a+width,a+1]); faces.append([a+1,a+width,a+width+1])
				faces.append([layer_size+a,layer_size+a+1,layer_size+a+width]); faces.append([layer_size+a+1,layer_size+a+width+1,layer_size+a+width])
		for step in range(steps):
			var a := rows*width+step
			faces.append([a,layer_size+a,a+1]); faces.append([a+1,layer_size+a,layer_size+a+1])
		for triangle in faces:
			for index in triangle:
				st.set_bones(PackedInt32Array([head,0,0,0]))
				st.set_weights(PackedFloat32Array([1,0,0,0]))
				st.add_vertex(grid[index])
		st.generate_normals()
		var mesh := st.commit()
		mesh.surface_set_material(0,peak.mesh.surface_get_material(0))
		cache[key] = mesh
	peak.mesh = cache[key]

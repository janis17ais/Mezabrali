extends RefCounted
# 0.99.36 (lietotājs: „kāpēc sāk bremzēt pat ar tik zemas kvalitātes grafiku”): ēkas ir uzbūvētas no daudzām atsevišķām kastēm
# (game.gd box()) — katra ir savs objekts, katram savs materiāls, tātad katra ir atsevišķs zīmēšanas izsaukums (un vēl viens
# ēnu kartē). Kabilē tādu kastu bija vairāki tūkstoši. Šeit kastes ar vienādu izskatu apvieno vienā tīklā: katras kastes
# virsotnes, normāles un faktūras koordinātes tiek pārnestas nemainītas (tikai pārvietotas uz savu vietu ēkā), materiāls ir
# tas pats, tāpēc izskats nemainās. Sadursmes (StaticBody3D) paliek, pārceltas tieši zem ēkas ar to pašu novietojumu.

# Apvieno parts (MeshInstance3D, tiešie holder bērni) — viens tīkls katram izskatam. Atgriež jaunos mezglus: apvienotos tīklus
# un pārceltās sadursmes (lai tos var paslēpt kopā, piemēram, nodegušas mājas jumtu).
static func join(holder: Node3D, parts: Array, title: String) -> Array:
	var groups := {}
	var materials := {}
	var shadows := {}
	for part in parts:
		var mat: Material = part.material_override
		var key: Variant = mat
		if mat is StandardMaterial3D and mat.albedo_texture==null and mat.normal_texture==null:
			key = "%s|%.3f|%.3f|%d|%d|%d" % [mat.albedo_color.to_html(),mat.roughness,mat.metallic,mat.cull_mode,mat.transparency,mat.shading_mode]
		key = [key,part.cast_shadow,part.material_overlay]
		if not groups.has(key):
			groups[key] = SurfaceTool.new()
			groups[key].begin(Mesh.PRIMITIVE_TRIANGLES)
			materials[key] = mat
			shadows[key] = part.cast_shadow
		groups[key].append_from(part.mesh,0,part.transform)
	var made: Array = []
	for key in groups:
		var node := MeshInstance3D.new()
		node.name = title
		node.mesh = groups[key].commit()
		node.material_override = materials[key]
		node.material_overlay = key[2]
		node.cast_shadow = shadows[key]
		holder.add_child(node)
		made.append(node)
	for part in parts:
		for body in part.get_children():
			if body is StaticBody3D:
				var place: Transform3D = part.transform*body.transform
				part.remove_child(body)
				holder.add_child(body)
				body.transform = place
				made.append(body)
		holder.remove_child(part)
		part.free()
	return made

# Kastes, ko var apvienot: redzamas, BoxMesh, bez savu bērnu izņemot sadursmes, ne no saraksta keep.
static func boxes(holder: Node3D, keep: Array) -> Array:
	var out: Array = []
	for child in holder.get_children():
		if not (child is MeshInstance3D) or not child.visible or not (child.mesh is BoxMesh) or child in keep: continue
		if child.get_children().any(func(c): return not (c is StaticBody3D)): continue
		out.append(child)
	return out

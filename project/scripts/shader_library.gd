extends RefCounted
# Spēles ēnotāji rakstīti OpenGL (Compatibility) renderim, kur krāsu aprēķini notiek
# sRGB telpā un dzinējs ALBEDO/EMISSION pārvērš lineārā telpā pēc fragment() beigām.
# Forward+ renderis to nedara: tur tās pašas konstantes iznāktu ~3× gaišākas. Tāpēc
# Forward+ variantam tekstūras nolasa bez sRGB dekodēšanas un pārvēršanu pieliek beigās,
# lai abi kvalitātes režīmi lietotu vienas un tās pašas krāsas.
static var cache := {}

# Krāsas ēnotājiem jānodod kā vektori: Forward+ renderis Color vērtības pats pārvērš
# lineārā telpā, un kopā ar pārvēršanu fragment() beigās tās kļūtu divreiz tumšākas.
static func rgba(color: Color) -> Vector4:
	return Vector4(color.r,color.g,color.b,color.a)

static func rgb(color: Color) -> Vector3:
	return Vector3(color.r,color.g,color.b)

static func fetch(name: String) -> Shader:
	var forward := RenderingServer.get_current_rendering_method()=="forward_plus"
	var key := name+("/forward" if forward else "/compat")
	if cache.has(key): return cache[key]
	var result: Shader = load("res://scripts/"+name+".gdshader")
	var code := result.code.replace("\r\n","\n")
	var adapted := forward_plus_code(code) if forward else compatibility_code(code)
	if adapted!=code:
		result = Shader.new()
		result.code = adapted
	cache[key] = result
	return result

# Zemvirsmas izkliede ir tikai Forward+ renderī.
static func compatibility_code(code: String) -> String:
	if not code.contains("SSS_STRENGTH"): return code
	var lines := PackedStringArray()
	for line in code.split("\n"):
		if not line.contains("SSS_STRENGTH"): lines.append(line.replace(", sss_mode_skin",""))
	return "\n".join(lines)

static func forward_plus_code(code: String) -> String:
	code = code.replace("\r\n","\n")
	if not code.strip_edges().begins_with("shader_type spatial"): return code
	var hint := RegEx.new()
	hint.compile(":\\s*source_color\\s*,\\s*")
	code = hint.sub(code,": ",true)
	hint.compile(":\\s*source_color\\s*(?=[=;])")
	code = hint.sub(code," ",true)
	var start := code.find("void fragment")
	if start<0: return code
	var cursor := code.find("{",start)
	var depth := 0
	while cursor<code.length():
		var symbol := code[cursor]
		if symbol=="{": depth += 1
		elif symbol=="}":
			depth -= 1
			if depth==0: break
		cursor += 1
	if depth!=0: return code
	var convert := "vec3 srgb_in(vec3 c){return mix(pow((max(c,vec3(0.0))+vec3(0.055))/1.055,vec3(2.4)),max(c,vec3(0.0))/12.92,lessThan(c,vec3(0.04045)));}\n"
	return code.substr(0,start)+convert+code.substr(start,cursor-start)+"\nALBEDO=srgb_in(ALBEDO);\nEMISSION=srgb_in(EMISSION);\n"+code.substr(cursor)

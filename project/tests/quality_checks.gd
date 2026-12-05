extends RefCounted
# Kvalitātes režīmu un tēlu materiālu pārbaudes.
func run(test: Node,game: Node3D) -> void:
	var quality=game.get_node("/root/Quality")
	var args: PackedStringArray=quality.restart_arguments(PackedStringArray(["--path","C:/spele/project","--rendering-method","gl_compatibility","--rendering-driver","opengl3"]),PackedStringArray(["--fullscreen-test"]))
	test.check(args==PackedStringArray(["--path","C:/spele/project","--rendering-method","forward_plus","--","--fullscreen-test","--quality-restarted"]),"quality restart keeps project path and switches renderer once")
	var again: PackedStringArray=quality.restart_arguments(PackedStringArray(["--path","p"]),PackedStringArray(["--quality-restarted"]))
	test.check(again.count("--quality-restarted")==1,"restart flag is never duplicated")
	test.check(not quality.restarting and quality.high==(RenderingServer.get_current_rendering_method()=="forward_plus"),"automated runs never trigger a renderer restart")
	var library=load("res://scripts/shader_library.gd")
	var sample:="shader_type spatial;\nuniform sampler2D soil : source_color, repeat_enable;\nuniform vec4 tint:source_color=vec4(1.0);\nfloat f(){return 1.0;}\nvoid fragment(){ if(UV.x>2.0){discard;} ALBEDO=texture(soil,UV).rgb*tint.rgb; }\n"
	var forward: String=library.forward_plus_code(sample)
	test.check(not forward.contains("source_color") and forward.contains("repeat_enable") and forward.count("ALBEDO=srgb_in(ALBEDO);")==1 and forward.strip_edges().ends_with("}"),"Forward+ shader variant keeps sRGB-authored colours")
	test.check(forward.find("ALBEDO=srgb_in")>forward.find("ALBEDO=texture") and forward.find("vec3 srgb_in")<forward.find("void fragment"),"colour conversion runs after the original fragment code")
	test.check(library.forward_plus_code("shader_type sky;\nvoid sky(){COLOR=vec3(1.0);}")=="shader_type sky;\nvoid sky(){COLOR=vec3(1.0);}","sky shaders are left untouched")
	test.check(not library.compatibility_code("render_mode a, sss_mode_skin;\nvoid fragment(){\nSSS_STRENGTH = 1.0;\n}").contains("sss"),"OpenGL variant drops Forward+ only skin scattering")
	var settings=game.get_node("/root/UserSettings")
	test.check(settings.values.has("quality") and settings.values.quality is int,"settings expose graphics quality")
	test.check(settings.save_settings("user://test-quality.cfg"),"quality setting can be saved")
	var config:=ConfigFile.new();config.load("user://test-quality.cfg")
	test.check(config.get_value("game","quality",-1)==settings.values.quality,"saved settings contain graphics quality")
	DirAccess.remove_absolute("user://test-quality.cfg")
	test.check(settings.panel.find_child("Quality",true,false) is OptionButton,"settings window has a quality selector")
	for actor in [game.player.model,game.guards[0].model,game.guards[1].model]:
		var kind: String=actor.get_meta("cast")
		var body: Node3D=actor.get_node("Body")
		var face: MeshInstance3D=body.find_child("FaceMesh",true,false)
		var skin: Material=face.get_surface_override_material(0)
		test.check(skin is ShaderMaterial and (skin.get_shader_parameter("skin_texture")==face.mesh.surface_get_material(0).albedo_texture or (actor.has_meta("look") and skin.get_shader_parameter("skin_texture")==game.art.wardrobe.texture(str(actor.get_meta("look").face)))),"skin shader keeps the photographic texture or its wardrobe variant: "+kind)
		test.check(quality.high or not skin.shader.code.contains("SSS_STRENGTH"),"low quality skin shader has no Forward+ only features: "+kind)
		test.check(face.mesh.get_blend_shape_count()==6,"facial blend shapes survive material upgrade: "+kind)
		for part in ["Eyeball13_l","Iris13_r","Pupil13_l"]:
			var eye: MeshInstance3D=body.find_child(part,true,false)
			var plane: PackedVector2Array=eye.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
			var extent:=0.0
			for point in plane:extent=maxf(extent,maxf(absf(point.x),absf(point.y)))
			test.check(plane.size()==eye.mesh.surface_get_array_len(0) and absf(extent-1.0)<0.02 and eye.get_surface_override_material(0) is ShaderMaterial,"eye part carries centred shading coordinates: %s %s" % [kind,part])
			test.check(eye.skin!=null or eye.get_parent() is Skeleton3D,"eye part stays attached to the skeleton: %s %s" % [kind,part])
		var uniform_mesh: MeshInstance3D=body.find_child("Uniform",true,false)
		var shaded:=0
		for surface in range(uniform_mesh.mesh.get_surface_count()):
			if uniform_mesh.get_surface_override_material(surface) is ShaderMaterial:shaded+=1
		test.check(shaded==uniform_mesh.mesh.get_surface_count(),"every uniform surface uses sky-lit materials: "+kind)
	var mosin: MeshInstance3D=game.guards[0].model.find_child("HeldWeapon",true,false)
	var wood: Material=mosin.get_surface_override_material(0)
	test.check(wood is ShaderMaterial and wood.get_shader_parameter("brightness")<1.0 and wood.get_shader_parameter("albedo_tex")!=null,"rifle keeps its texture with toned-down varnish")
	quality.set_sky_ambient(Color.WHITE,0.5)
	test.check(absf(quality.sky_ambient.r-0.5)<0.001 and absf(quality.sky_ambient.b-0.5)<0.001,"character sky light follows ambient energy")
	game.weather.update_sky()
	test.check(quality.sky_ambient.r>0.0 and quality.sky_ambient.r<0.5,"weather drives character sky light")

extends RefCounted
var game: Node3D
var materials: Dictionary={}
var scene: PackedScene=preload("res://assets/models/roe26/roe.scn")
func build(root: Node3D) -> Dictionary:
	var model: Node3D=scene.instantiate();model.name="TexturedRoeDeer";root.add_child(model)
	var rig: Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
	var animation: AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
	animation.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in animation.get_animation_list():animation.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end=190
		for index in range(mesh.mesh.get_surface_count()):
			if materials.has(index):mesh.set_surface_override_material(index,materials[index]);continue
			var source: Material=mesh.get_active_material(index)
			if source is StandardMaterial3D:
				var mat: StandardMaterial3D=source.duplicate();mat.roughness=0.95;mat.roughness_texture=null;mat.metallic=0;mat.metallic_texture=null;mat.normal_enabled=false;mat.albedo_color=Color(0.72,0.75,0.78);mat.metallic_specular=0.12
				if mat.albedo_texture!=null:
					var image:=mat.albedo_texture.get_image();image.generate_mipmaps();mat.albedo_texture=ImageTexture.create_from_image(image)
				mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				materials[index]=mat;mesh.set_surface_override_material(index,mat)
	var legs: Array=[]
	for tag in ["FL","FR","HL","HR"]:legs.append({"upper":rig.find_bone(tag+"_upper"),"lower":rig.find_bone(tag+"_lower"),"hoof":rig.find_bone(tag+"_hoof")})
	animation.play("Idle");animation.advance(0)
	return {"model":model,"body":model,"rig":rig,"animation":animation,"legs":legs,"gait":0.0,"clip":"Idle"}
func animate(a: Dictionary,delta: float,speed: float) -> void:
	var v: Dictionary=a.visual
	var clip: String="Run" if speed>3.5 else "Walk" if speed>0.05 else "Idle"
	var hz: float=3.0 if clip=="Run" else maxf(0.3,speed/1.0) if clip=="Walk" else 0.5
	a.phase=fposmod(a.phase+delta*hz,1.0)
	var anim: AnimationPlayer=v.animation
	if v.clip!=clip:anim.play(clip,0.15 if delta>0 else 0.0);v.clip=clip
	anim.advance(delta);anim.seek(a.phase*anim.get_animation(clip).length,true)
	v.gait=1.0 if clip=="Run" else 0.0

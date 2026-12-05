extends SceneTree
var capture: AudioEffectCapture
var listener: AudioListener3D
var sound: AudioStreamPlayer3D
func _initialize() -> void:call_deferred("run")
func sample(at: Vector3, yaw: float) -> Vector2:
	listener.rotation.y=yaw;sound.position=at;sound.stop();sound.play()
	await create_timer(0.15).timeout
	capture.clear_buffer()
	await create_timer(1.0).timeout
	var frames:=capture.get_buffer(capture.get_frames_available())
	var energy:=Vector2.ZERO
	for frame in frames:energy+=Vector2(frame.x*frame.x,frame.y*frame.y)
	return energy/maxi(1,frames.size())
func run() -> void:
	AudioServer.add_bus();var index:=AudioServer.bus_count-1;AudioServer.set_bus_name(index,"SpatialTest")
	capture=AudioEffectCapture.new();capture.buffer_length=2;AudioServer.add_bus_effect(index,capture)
	AudioServer.set_bus_volume_db(0,-70)
	var host:=Node3D.new();root.add_child(host)
	var camera:=Camera3D.new();host.add_child(camera);camera.make_current()
	listener=AudioListener3D.new();host.add_child(listener);listener.make_current()
	sound=AudioStreamPlayer3D.new();sound.bus="SpatialTest";sound.stream=AudioStreamWAV.load_from_file("res://assets/audio/bark.wav");host.add_child(sound)
	var spatial=load("res://scripts/sound.gd").new();spatial.configure_distance(sound,"bark");spatial.free()
	var left: Vector2=await sample(Vector3(-18,0,-5),0)
	var right: Vector2=await sample(Vector3(18,0,-5),0)
	var turned: Vector2=await sample(Vector3(18,0,-5),PI)
	var far: Vector2=await sample(Vector3(200,0,-5),0)
	print("SPATIAL_ENERGY left=",left," right=",right," turned=",turned," far=",far)
	var ok:=left.x>left.y*1.5 and right.y>right.x*1.5 and turned.x>turned.y*1.5 and far.length()<0.00000001
	print("SPATIAL_AUDIO_OK" if ok else "SPATIAL_AUDIO_FAIL")
	host.free();sound=null;listener=null;capture=null;AudioServer.remove_bus(index);AudioServer.set_bus_volume_db(0,0);quit(0 if ok else 1)

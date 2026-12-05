extends SceneTree
class Host:
	extends Node3D
	var replay: Node
	var test_mode:=false
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var host:=Host.new();root.add_child(host)
	var camera:=Camera3D.new();host.add_child(camera);camera.make_current()
	var bus:=AudioServer.get_bus_index("Ambience")
	var capture:=AudioEffectCapture.new();capture.buffer_length=3;AudioServer.add_bus_effect(bus,capture)
	AudioServer.set_bus_volume_db(0,-70)
	var sound=load("res://scripts/sound.gd").new();sound.game=host;host.add_child(sound);sound.set_process(false);sound.ambience.stop();capture.clear_buffer()
	sound.play_at("crow",Vector3(4,0,-4),-3)
	var player: AudioStreamPlayer3D=sound.get_child(sound.get_child_count()-1)
	var stream: AudioStreamWAV=player.stream
	await create_timer(2.0).timeout
	var frames:=capture.get_buffer(capture.get_frames_available());var energy:=0.0
	for frame in frames:energy+=frame.length_squared()
	print("CROW_MEASURE duration=",stream.get_length()," stereo=",stream.stereo," range=",player.max_distance," energy=",energy)
	var ok:=stream.stereo==false and absf(stream.get_length()-6.8)<0.05 and player.max_distance==60 and energy>0.001
	print("CROW_AUDIO_OK duration=",stream.get_length()," frames=",frames.size()," energy=",energy) if ok else push_error("CROW_AUDIO_FAIL")
	host.free();capture=null;AudioServer.remove_bus(bus);AudioServer.set_bus_volume_db(0,0)
	quit(0 if ok else 1)

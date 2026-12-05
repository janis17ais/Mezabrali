extends SceneTree
func _initialize() -> void:call_deferred("run")
func run() -> void:
 var s=root.get_node("UserSettings");s.open()
 for i in range(5):await process_frame
 print("WINDOW ",s.panel.size)
 var page=s.panel.get_child(0).get_child(0)
 for child in page.get_children():print(child.name," size ",child.size," min ",child.get_combined_minimum_size()," pos ",child.position)
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://../../art17/settings-debug.png")
 quit()

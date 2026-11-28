extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var town = load("res://Town.gd").new()
	root.add_child(town)
	await process_frame
	root.size = Vector2i(1100,460)
	RenderingServer.set_default_clear_color(Color("b2bd93"))
	for child in town.get_children(): child.hide()
	var positions := [Vector2(130,270),Vector2(330,270),Vector2(530,270),Vector2(730,270),Vector2(930,270)]
	for i in range(5):
		var npc = town.visitors[i]
		npc.show()
		npc.position = positions[i]
		npc.show_frame(0,1)
	for i in range(5):
		town.pets[i].show()
		town.pets[i].position = Vector2(130+i*200,400)
	town.set_script(null)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()

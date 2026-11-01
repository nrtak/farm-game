extends SceneTree
func _initialize():call_deferred("run")
func run():
 root.size=Vector2i(1600,1000)
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.clock_minutes=780;f.day=1;f.season_scenery.update(f.day)
 f.travel_to("town",f.town.G.project(Vector2(1280,1000)),false)
 f.farmer.hide()
 for sprite in f.town.visuals.building_sprites:sprite.set_meta("entrance",preload("res://world/angled/WorldPerspective.gd").BASIS*(f.player.position-f.TOWN_ORIGIN)+f.town.visuals.G.ORIGIN)
 f.hud.hide();f.festival_active=true;f.camera.zoom=Vector2.ONE*.46
 await create_timer(.7).timeout;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/town-overview.png")
 print("PASS: town rows and columns overview captured");quit()

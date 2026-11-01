extends SceneTree
func _initialize():call_deferred("run")
func run():
 var output=OS.get_cmdline_user_args()[0]
 root.size=Vector2i(1311,603)
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.clock_minutes=780;f.day=1;f.season_scenery.update(f.day);f.interior_progress.story={"intro":true}
 var cases=[["farm",Vector2(1485,300),"farm-town"],["farm",Vector2(1950,1000),"crop-field"],["farm",Vector2(950,690),"farmhouse"],["farm",Vector2(2200,1780),"farm-river"],["mountain",Vector2(800,1100),"highlands-town"],["mountain",Vector2(1500,900),"highlands-tea"],["tea",Vector2(750,675),"tea-fields"],["historic",Vector2(1440,1000),"shrine-town"],["historic",Vector2(1100,600),"shrine-garden"],["harbor",Vector2(1540,585),"beach-town"],["harbor",Vector2(1080,650),"beach"],["harbor",Vector2(660,400),"boardwalk-landing"],["town",f.town.G.project(Vector2(1300,850)),"village"],["town",f.town.G.project(Vector2(1670,970)),"civic-street"],["town",f.town.G.project(Vector2(1300,1180)),"market-street"],["town",f.town.G.project(Vector2(1300,320)),"paving-highlands"],["town",f.town.G.project(Vector2(360,320)),"paving-shrine"],["waterfall",Vector2(800,800),"waterfall"],["road",Vector2(500,500),"country-road"]]
 for c in cases:
  f.travel_to(c[0],c[1],false);f.toast_time=0
  await create_timer(.55).timeout;await RenderingServer.frame_post_draw
  assert(root.get_texture().get_image().save_png(output+"/"+c[2]+".png")==OK)
  print("CAPTURE: "+c[2])
 f.travel_to("mountain",Vector2(1500,900),false)
 for season in [1,2,3]:
  f.day=season*28+1;f.toast_time=0;f.season_scenery.update(f.day)
  await create_timer(.3).timeout;await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(output+"/season-"+str(season)+".png")
 if OS.get_environment("FARM_BAKE_TERRAIN")!="1":
  for surface in preload("res://world/angled/TerrainFinish.gd").natural_surfaces.values():assert(surface.texture is CompressedTexture2D,"Current terrain uses prepared textures")
 print("PASS: entire outdoor map and seasonal ground review captured");quit()

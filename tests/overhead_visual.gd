extends SceneTree
func _initialize():call_deferred("run")
func run():
 var output=OS.get_cmdline_user_args()[0]
 root.size=Vector2i(1311,603)
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.clock_minutes=780;f.day=1;f.season_scenery.update(f.day);f.interior_progress.story={"intro":true}
 for node in root.find_children("*","",true,false):
  if node.get_script()==preload("res://Npc.gd") or node.get_script()==preload("res://AmbientPet.gd"):
   node.set_physics_process(false);node.set_process(false)
 var cases=[["town",f.town.G.project(Vector2(1300,1000)),"town"],["town",f.town.G.project(Vector2(1300,690)),"civic-street"],["farm",Vector2(1280,680),"farm"],["farm",Vector2(775,650),"home-entrance"],["farm",Vector2(1800,590),"barn-entrance"],["mountain",Vector2(1450,900),"highlands-tea"],["harbor",Vector2(1080,650),"beach"],["harbor",Vector2(-350,190),"tidepool"],["historic",Vector2(1240,700),"shrine-garden"]]
 for c in cases:
  f.travel_to(c[0],c[1],false);f.toast_time=0;f.perspective.cancel_outdoor_pan()
  f.update_walk(0,false,f.perspective.BASIS.affine_inverse()*Vector2.DOWN)
  await create_timer(.5).timeout;await RenderingServer.frame_post_draw
  assert(root.get_texture().get_image().save_png(output+"/"+c[2]+".png")==OK)
  print("CAPTURE: "+c[2])
 root.size=Vector2i(852,393);await process_frame
 for area in ["farm","town"]:
  f.travel_to(area,f.town.G.project(Vector2(1300,1000)) if area=="town" else Vector2(1280,680),false);f.toast_time=0;f.layout_ui()
  await create_timer(.4).timeout;await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(output+"/phone-"+area+".png")
 f.enter_house();f.close_dialogue();await create_timer(.4).timeout;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(output+"/home-interior.png")
 print("PASS: actual overhead prototype rendered across connected areas and phone sizes")
 quit()

extends SceneTree
var f
var output:String
func _initialize():
 call_deferred("run")
func shot(area:String,point:Vector2,name:String,day:int=1):
 f.day=day;f.season_scenery.update(day);f.clock_minutes=780
 f.travel_to(area,point,false);f.close_dialogue();f.toast_time=0;f.perspective.cancel_outdoor_pan()
 f.update_walk(0,false,Vector2.DOWN);f.queue_redraw()
 await create_timer(.25).timeout;await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_png(output+"/"+name+".png")==OK)
 print("CAPTURE: "+name)
func run():
 output=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(output)
 root.size=Vector2i(1311,603)
 f=load("res://Main.tscn").instantiate();f.SAVE_FILE="user://audit_visual_"+str(Time.get_ticks_usec())+".json";root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true}
 for node in root.find_children("*","",true,false):
  if node.get_script()==preload("res://Npc.gd") or node.get_script()==preload("res://AmbientPet.gd"):
   node.set_physics_process(false);node.set_process(false)
 await shot("mountain",Vector2(700,690),"highlands-spring")
 await shot("mountain",Vector2(700,690),"highlands-winter",85)
 root.size=Vector2i(852,393);await process_frame
 f.interior_progress.greenhouse=true
 await shot("farm",Vector2(650,1630),"greenhouse-exterior")
 f.enter_shop("Barn",true);f.close_dialogue()
 await create_timer(.3).timeout;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(output+"/barn-interior.png")
 f.enter_shop("Police Box",true);f.close_dialogue()
 await create_timer(.3).timeout;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(output+"/police-interior.png")
 await shot("tea",Vector2(600,900),"tea-pond")
 preload("res://PlayerComfort.gd").set_pin(f,"Tea parcel → Naomi")
 await create_timer(.2).timeout;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(output+"/pinned-request.png")
 f.open_map();await create_timer(.2).timeout;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(output+"/world-map.png")
 print("PASS: actual Highlands seasons, greenhouse, interiors and map captured for bug review")
 quit()

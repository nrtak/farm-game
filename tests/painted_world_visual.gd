extends SceneTree
var f
var output:String
func _initialize():call_deferred("run")
func capture(name:String):
 f.toast_time=0;f.close_dialogue();f.refresh_hud();f.message_label.hide();f.perspective.cancel_outdoor_pan()
 f.update_walk(0,false,Vector2.DOWN)
 await create_timer(.35).timeout;await RenderingServer.frame_post_draw
 var path=output+"/"+name+".png"
 assert(root.get_texture().get_image().save_png(path)==OK)
 print("CAPTURE: "+name)
func run():
 var args=OS.get_cmdline_user_args();output=args[0];DirAccess.make_dir_recursive_absolute(output)
 root.size=Vector2i(1311,603)
 f=load("res://Main.tscn").instantiate();f.SAVE_FILE="user://painted_art_capture_"+str(Time.get_ticks_usec())+".json";root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.interior_progress.story={"intro":true};f.day=1;f.clock_minutes=780
 for node in root.find_children("*","",true,false):
  if node.get_script()==preload("res://Npc.gd") or node.get_script()==preload("res://AmbientPet.gd"):
   node.set_physics_process(false);node.set_process(false)
 f.interior_progress.greenhouse=true
 var outside=[["town",f.town.G.project(Vector2(1300,1000)),"town-market"],["town",f.town.G.project(Vector2(1300,690)),"civic-street"],["farm",Vector2(1280,680),"farmyard"],["farm",Vector2(650,1630),"greenhouse-exterior"],["mountain",Vector2(950,550),"highlands"],["tea",Vector2(1050,760),"tea-country"],["harbor",Vector2(1080,650),"beach"],["harbor",Vector2(-480,200),"tidepool-cove"],["historic",Vector2(1240,700),"shrine-garden"]]
 if "--interiors-only" in args:outside=[]
 for c in outside:
  f.travel_to(c[0],c[1],false);await capture(c[2])
 f.enter_house();f.player.position=f.ROOM_ORIGIN+Vector2(620,570);await capture("home-interior")
 var rooms=f.shops.keys()
 if "--quick" in args:rooms=["Barn","Police Box","General Store","School","Greenhouse","Café","Carpentry"]
 for room in rooms:
  f.enter_shop(room,true);f.player.position=f.SHOP_ORIGIN+f.shops[room].safe_point(Vector2(550,530))
  await capture("inside-"+str(room).to_lower().replace(" ","-").replace("é","e"))
 f.enter_shop("Greenhouse",true)
 var beds=preload("res://FarmBuildings.gd").greenhouse(f)
 var crops=["Turnip","Golden Melon","Giant Pumpkin","Snow Cauliflower","Kale"]
 for i in range(beds.size()):
  beds[i].crop=crops[i%crops.size()];beds[i].stage=3;f.shops.Greenhouse.queue_redraw()
 f.player.position=f.SHOP_ORIGIN+f.shops.Greenhouse.safe_point(Vector2(550,650));await capture("greenhouse-planted")
 root.size=Vector2i(852,393);await process_frame
 f.enter_shop("Police Box",true);f.player.position=f.SHOP_ORIGIN+f.shops["Police Box"].safe_point(Vector2(550,530));await capture("phone-police")
 f.travel_to("farm",Vector2(650,1630),false);await capture("phone-greenhouse")
 print("PASS: painted outdoor world, home, furnished building interiors and phone-size views captured from the actual game")
 quit()

extends SceneTree
var f
var output:String
func _initialize():call_deferred("run")
func shot(name:String):
	f.toast_time=0;f.refresh_hud()
	await create_timer(.4).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output+"/"+name+".png")
func run():
	output=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(output)
	root.size=Vector2i(1311,603)
	f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
	f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.clock_minutes=780;f.interior_progress.story={"intro":true}
	for point in [[Vector2(775,640),"home"],[Vector2(1485,300),"farm-town"],[Vector2(1900,1770),"river"]]:
		f.travel_to("farm",point[0],false);await shot(point[1])
	for i in range(9):f.plots[i].stage=3;f.plots[i].crop=["Turnip","Potato","Strawberry"][i%3]
	f.travel_to("farm",Vector2(1400,1170),false);await shot("crops")
	for point in [["mountain",Vector2(800,1190),"highlands-town"],["harbor",Vector2(1480,585),"harbor-town"],["harbor",Vector2(1020,670),"tidepool"]]:
		f.travel_to(point[0],point[1],false);await shot(point[2])
	for room in ["Barn","Police Box","Fire Station","Town Hall"]:
		f.enter_shop(room,true);f.player.position=f.SHOP_ORIGIN+Vector2(550,500);await shot(room.to_lower().replace(" ","-"))
	f.travel_to("town",f.town.G.project(Vector2(840,1510)),false);await shot("village-farm-approach")
	f.travel_to("mountain",Vector2(1427,750),false);await shot("highland-garden")
	f.day=85;f.open_service("General Store");await shot("winter-seeds")
	f.close_dialogue();f.day=1;f.interior_progress.greenhouse=true;f.enter_shop("Greenhouse",true)
	var beds=f.FarmBuildings.greenhouse(f)
	for i in range(beds.size()):beds[i].crop=f.CROPS.keys()[i];beds[i].stage=3
	f.player.position=f.SHOP_ORIGIN+Vector2(550,620);await shot("greenhouse")
	print("PASS: feedback reference screenshots captured");quit()

extends SceneTree
func _initialize():call_deferred("run")
func run():
	var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
	f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true};f.clock_minutes=800
	for b in f.town.BUILDINGS:
		f.travel_to("town",b.back,false);f.door_retry=0
		f.player.position=f.TOWN_ORIGIN+b.door+(b.back-b.door).normalized()*35
		f.player.velocity=(f.TOWN_ORIGIN+b.door-f.player.position).normalized()*100
		f.close_dialogue()
		f.update_walk(0,true,f.player.velocity.normalized())
		f.check_walk_exits()
		assert(f.location=="town","Walking past a door stays outdoors")
		f.refresh_hud()
		assert(f.action_button.visible and f.action_button.text==("Enter" if f.phone_ui.thumb_layout else "Enter\n"+b.name),"Storefront entrance")
		assert(f.shown_entrance==b.name and f.action_button.accessibility_name=="Enter "+b.name,"Named storefront entrance")
		f.action_button.pressed.emit()
		assert(f.location=="shop" and f.shop_name==b.name,"Approaching entrance: "+b.name)
	for offset in [Vector2(-20,30),Vector2(0,35),Vector2(20,30)]:
		f.travel_to("farm",f.farmhouse.DOOR_POSITION+offset,false);f.close_dialogue();f.door_retry=0
		f.player.velocity=-offset.normalized()*100
		f.update_walk(0,true,Vector2.UP)
		f.check_walk_exits();assert(not f.inside_house,"Doorstep waits for intentional entry")
		f.refresh_hud()
		assert(f.action_button.visible and f.action_button.text==("Enter" if f.phone_ui.thumb_layout else "Enter\nHome"))
		assert(f.shown_entrance=="Home" and f.action_button.accessibility_name=="Enter Home")
		f.action_button.pressed.emit();assert(f.inside_house,"Intentional home entry from either side of the doorstep")
		f.leave_house();f.close_dialogue();await process_frame
	var stick=f.joystick
	var touch=InputEventScreenTouch.new();touch.index=3;touch.pressed=true;touch.position=stick.global_position+stick.size/2+Vector2(25,0);stick._input(touch)
	assert(stick.finger==3 and stick.direction.x>0)
	touch.canceled=true;stick._input(touch);assert(stick.finger==-1 and stick.direction==Vector2.ZERO,"Canceled touch releases movement")
	stick.finger=4;stick.direction=Vector2.RIGHT;stick._notification(Control.NOTIFICATION_APPLICATION_PAUSED)
	assert(stick.finger==-1 and stick.direction==Vector2.ZERO,"Backgrounding releases movement")
	assert(not f.REGIONAL_ROOMS.has("Mountain Carpentry"))
	assert(not preload("res://ApprovedMapLayout.gd").doors("mountain").has("Mountain Carpentry"))
	for x in range(250,2751,250):
		assert(not f.is_walkable(Vector2(x,1920)),"Continuous southern river barrier")
		assert(f.is_walkable(Vector2(x,1740)),"Southern bank remains walkable")
	f.enter_shop("Barn",true);await physics_frame
	for y in range(320,740,30):assert(f.shops.Barn.is_walkable(Vector2(550,y)),"Open barn aisle")
	print("PASS: forgiving town/home entrances, canceled and suspended touch cleanup, one carpentry, southern river and barn aisle")
	quit()

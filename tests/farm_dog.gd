extends SceneTree
const Dog=preload("res://FarmDog.gd")
func _initialize(): call_deferred("run")
func run():
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.window_focused=true
 f.interior_progress.story={"intro":true};f.clock_minutes=800;f.coins=100
 f.enter_shop("Ranch",true);f.day=6;Dog.adopt(f,"Mochi");assert(not Dog.owned(f))
 f.day=7;Dog.offer(f);f.close_dialogue();assert(not Dog.owned(f),"An offer does not adopt automatically")
 f.travel_to("farm",Vector2(930,705),false);f.clock_minutes=420
 for d in range(7,30):
  f.day=d
  if not f.is_rainy_day(): break
 assert(Dog.maybe_visit(f) and is_instance_valid(f.farm_visitor))
 f.close_dialogue();assert(not Dog.maybe_visit(f),"Declining waits before another invitation")
 f.enter_shop("Ranch",true);f.day=7;f.clock_minutes=800
 Dog.adopt(f,"  Sora  ");assert(Dog.owned(f) and Dog.state(f).name=="Sora")
 Dog.adopt(f,"Other");assert(Dog.state(f).name=="Sora")
 Dog.buy_food(f);assert(f.coins==80 and Dog.state(f).food==20)
 f.close_dialogue();f.travel_to("farm",Vector2(930,705),false);f.day=1
 var dog=f.get_node("FarmDog");dog.set_process(false);await physics_frame;dog._process(.1)
 assert(dog.visible and f.polish.clear_position(dog.pet.position))
 f.perspective._process(0)
 var pet_art=dog.pet.shiba_sprite
 var display_rect=pet_art.get_global_transform_with_canvas()*pet_art.get_rect()
 var farmer_rect=f.farmer.get_global_transform_with_canvas()*f.farmer.get_rect()
 # A sitting Shiba fills about three quarters of its animation frame.
 var frame_ratio=display_rect.size.y/farmer_rect.size.y
 assert(display_rect.size.y/f.get_viewport_rect().size.y>.10,"Puppy remains easy to see at walking zoom")
 assert(frame_ratio>.52 and frame_ratio<.74,"Puppy's padded artwork frame stays smaller than the farmer: %f" % frame_ratio)
 var yard_spot:Vector2=dog.safe_point(dog.pet.position+Vector2(44,16))
 dog.pet.position=yard_spot
 f.enter_house();dog._process(.1)
 assert(not dog.visible and not Dog.nearby(f),"The daytime dog stays outside when the player enters")
 f.leave_house();dog._process(.1)
 assert(dog.visible and dog.pet.position.is_equal_approx(yard_spot),"Quick re-entry preserves the dog's yard position")
 f.player.position=dog.pet.position+Vector2(40,0)
 for action in ["fed","petted","played"]: Dog.care(f,action);Dog.care(f,action)
 assert(Dog.state(f).food==19 and Dog.state(f).affection==6 and Dog.state(f).fed_days==1)
 Dog.state(f).food=0;Dog.menu(f);f.day=2;Dog.care(f,"fed")
 assert(Dog.state(f).fed_days==1 and f.dialogue_text.text.contains("No dog meals"))
 f.close_dialogue();f.player.position+=Vector2(500,0);Dog.care(f,"petted")
 assert(Dog.state(f).affection==6,"Care requires standing near your dog")
 Dog.state(f).arrival=7;f.day=34;Dog.state(f).fed_days=14;assert(not Dog.adult(f))
 f.day=35;assert(Dog.adult(f));Dog.state(f).fed_days=13;assert(not Dog.adult(f))
 Dog.state(f).fed_days=14;f.clock_minutes=1200;dog._process(.1);assert(not dog.visible)
 f.set_location(true,f.ROOM_ORIGIN+Vector2(610,595));await physics_frame;dog._process(.1)
 assert(dog.visible and f.polish.clear_position(dog.pet.position),"Dog shelters in a walkable part of the house")
 var indoor_spot:Vector2=dog.pet.position
 f.leave_house();dog._process(.1)
 assert(not dog.visible and not Dog.nearby(f),"The dog stays indoors when the player steps outside at night")
 f.enter_house();dog._process(.1)
 assert(dog.visible and dog.pet.position.is_equal_approx(indoor_spot))
 assert(not dog.segment_clear(dog.pet.position,f.ROOM_ORIGIN+Vector2(0,0)),"Dog never follows through a wall")
 f.save_game(false);var saved=f.read_saved_json(f.SAVE_FILE).interior_progress.dog
 assert(saved.name=="Sora" and saved.fed_days==14 and saved.affection==6)
 f.day=8;f.clock_minutes=800;dog._process(.1)
 assert(dog.visible and f.is_rainy_day(),"Rain keeps the dog in the farmhouse during the day")
 f.leave_house();dog._process(.1)
 assert(not dog.visible,"Exiting into the rain leaves the dog indoors")
 f.enter_house();dog._process(.1)
 assert(dog.visible and dog.pet.position.is_equal_approx(indoor_spot))
 f.queue_free();await create_timer(.3).timeout
 print("PASS: optional dog adoption, daily care, food purchases, growth, safe shelter and saved companion")
 quit()

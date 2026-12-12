extends SceneTree
var failures:Array[String]=[]
func _initialize():call_deferred("run")
func check(ok:bool,message:String):
 if not ok:failures.append(message);print("FAIL: "+message)
func layer_for(f,host):
 for layer in f.perspective.layers:
  if layer.host==host and layer.kind in ["home","room"]:return layer
 return null
func buttons(node,result:Array):
 if node is Button:result.append(node)
 for child in node.get_children():buttons(child,result)
func run():
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true};f.clock_minutes=780
 for size in [Vector2i(1024,768),Vector2i(852,393)]:
  root.size=size;await process_frame
  for level in [0,1,2]:
   f.interior_progress.home=level;f.interior.apply_upgrade(level);f.set_location(true,f.ROOM_ORIGIN+Vector2(850,580));await process_frame;f.perspective._process(0)
   var r=f.interior.FLOOR;var visible=Rect2(Vector2.ZERO,f.get_viewport_rect().size)
   for corner in [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]:
    var pos=corner.lerp(r.get_center(),.12)
    f.player.position=f.ROOM_ORIGIN+pos
    f.perspective._process(.016)
    var bounds=f.farmer.get_global_transform_with_canvas()*f.farmer.get_rect()
    check(visible.encloses(bounds),"Expanded home follows farmer to each corner at "+str(size)+" level "+str(level))
 var expansion=preload("res://HomeExpansion.gd")
 var roles=[[expansion.STORAGE,"interior-special",4],[expansion.LINEN,"interior-special",5],[expansion.PANTRY,"interior-north",5],[expansion.STOVE,"interior-special",2]]
 var home=layer_for(f,f.interior)
 for item in roles:
  var foot=Vector2(item[0].get_center().x,item[0].end.y);var found=false
  for prop in home.props:
   if prop.get_meta("art_foot").distance_to(foot)<1:found=prop.get_meta("painted_art")==item[1] and prop.get_meta("art_index")==item[2]
  check(found,"Expanded home furniture matches its storage, linen, pantry or cooking interaction: "+str(item[2])+" at "+str(foot))
 for a in home.props:
  for b in home.props:
   var af:Vector2=a.get_meta("art_foot");var bf:Vector2=b.get_meta("art_foot")
   if absf(af.x-bf.x)<40 and af.y<bf.y-24:
    var above=home.B*a.transform*Rect2(Vector2.ZERO,a.texture.get_size())
    var below=home.B*b.transform*Rect2(Vector2.ZERO,b.texture.get_size())
    check(below.position.y>=above.end.y,"Expanded-home furniture remains visually separated within each column")
 for room in ["School","Fishing Shop","Harbor Homes","Veterinarian"]:
  f.enter_shop(room,true);await process_frame
  for prop in layer_for(f,f.shops[room]).props:
   var foot:Vector2=prop.get_meta("art_foot")
   if foot.x>750 and prop.get_meta("painted_art")=="interior-special" and prop.get_meta("art_index") in [5,10,11,14]:
    check(prop.get_meta("facing")=="east","Special furniture along east wall faces into the room: "+room)
    check(prop.texture.atlas.resource_path.contains("special-east"),"Special east furniture uses its turned artwork: "+room)
 f.interior_progress.greenhouse=true;f.enter_shop("Greenhouse",true);await process_frame
 check(layer_for(f,f.shops.Greenhouse).has_meta("water_source"),"Greenhouse refill instructions have a visible water source")
 var buildings=preload("res://FarmBuildings.gd")
 f.player.position=f.SHOP_ORIGIN+buildings.CISTERN_APPROACH;await physics_frame
 check(f.polish.clear_position(f.player.position),"Cistern refill approach is body-clear")
 check(not f.shops.Greenhouse.is_walkable(buildings.CISTERN),"Visible cistern has a matching physical footprint")
 f.resources.state().water=0;f.close_dialogue();f.refresh_hud()
 check(f.action_button.text=="Refill","Cistern action is identified clearly")
 f.action_button.pressed.emit();await process_frame
 var refill_buttons=[];buttons(f.dialogue_panel,refill_buttons);var found=false
 for button in refill_buttons:
  if button.text=="Refill watering can":found=true;button.pressed.emit();break
 check(found and f.resources.state().water==24,"Actual cistern button fills the watering can")
 f.close_dialogue();f.player.position=f.SHOP_ORIGIN+f.shops.Greenhouse.ENTRY
 f.polish.plan(f.SHOP_ORIGIN+buildings.CISTERN)
 check(not f.polish.path.is_empty(),"Tap route reaches the visible cistern")
 if not f.polish.path.is_empty():check(f.polish.path[-1].distance_to(f.SHOP_ORIGIN+buildings.CISTERN)<100,"Cistern tap stops within refill reach")
 for point in f.polish.path:check(f.polish.clear_position(point),"Cistern route respects physical clearance")
 f.player.position=f.SHOP_ORIGIN+buildings.CISTERN;f.save_game(false);f.load_game();await physics_frame
 f.polish.recover_player()
 check(f.location=="shop" and f.shop_name=="Greenhouse" and f.polish.clear_position(f.player.position),"Legacy save inside the new cistern footprint recovers safely")
 if failures.is_empty():print("PASS: expanded-home framing, interaction-matched home furniture, correctly turned east furniture and a visible greenhouse refill point")
 quit(0 if failures.is_empty() else 1)

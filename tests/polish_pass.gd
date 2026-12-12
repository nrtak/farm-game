extends SceneTree
func _initialize():call_deferred("run")
func run():
 root.size=Vector2i(874,402) # Landscape iPhone, with room for vertical tracking.
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true};f.clock_minutes=780
 f.perspective._process(0)
 var fade=f.perspective.door_transition
 fade.elapsed=fade.DURATION;fade.observe("outside");fade.update_veil()
 assert(not fade.shade.visible,"Walking between connected outdoor areas stays seamless")
 f.enter_shop("Police Box",true);f.perspective._process(0)
 assert(fade.elapsed==0 and fade.shade.visible,"A doorway starts the short visual transition")
 assert(fade.shade.mouse_filter==Control.MOUSE_FILTER_IGNORE and fade.old_view.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Fade never captures touch input")
 var framing=root.canvas_transform
 var previous=framing
 var stride=Vector2(0,-20)
 for step in range(12):
  f.player.position+=stride;f.perspective._process(.05)
  var view=root.canvas_transform
  assert(view.x==framing.x and view.y==framing.y,"Indoor walking keeps zoom and orientation steady")
  var shift=view.origin-previous.origin
  assert(absf(shift.x)<.01 and shift.y>=0 and shift.y<view.basis_xform(stride).length(),"Camera follows without reversing the farmer's motion")
  previous=view
 assert(previous.origin.y>framing.origin.y,"The indoor camera follows the walk up the aisle")
 f.perspective._process(.2)
 assert(root.canvas_transform.is_equal_approx(previous),"The indoor camera stays still once the farmer stops")
 fade._process(2)
 assert(not fade.shade.visible and not fade.old_view.visible and fade.old_frame==null,"Fade and screenshot are fully released")
 fade.observe("outside");fade._process(.04);fade.observe("inside:home");fade._process(2)
 assert(not fade.shade.visible,"Rapid room changes cannot leave the screen covered")
 fade.observe("outside",false);fade.elapsed=fade.DURATION
 fade.observe("inside:home",false);fade.update_veil()
 assert(not fade.shade.visible,"Initial character selection/restoration can skip the fade")
 var count=0
 for layer in f.perspective.layers:
  for sprite in layer.props:
   if not sprite.has_meta("verge_garden"):continue
   var foot=sprite.get_meta("verge_garden");assert(layer.garden_clear(foot),"Every planted cluster has a route/building clearance")
   assert(sprite.get_child_count()==0,"Garden details add no hidden collision")
   count+=1
 assert(count>=6,"Unused regional verges receive curated planted clusters")
 var cove=preload("res://world/angled/TidepoolCove.gd")
 var cove_count=0
 for node in f.get_children():
  if node.get_script()!=cove:continue
  for child in node.get_children():
   if child.has_meta("cove_garden"):
    assert(cove.garden_clear(child.get_meta("cove_garden")),"Cove plants preserve the broad access and water viewing edge");cove_count+=1
 assert(cove_count>0,"The cove has low coastal planting")
 var ground
 for child in f.town.visuals.get_children():
  if child.get_script()==preload("res://world/town/TownGround.gd"):ground=child
 assert(ground!=null)
 assert(ground.verge_depth(Vector2(1300,985))>32,"The middle of a cross street stays fully paved")
 var main_street=ground.data.roads.filter(func(r): return ground.G.rect(r).has_point(Vector2(1300,1100))).front()
 assert(ground.verge_depth(Vector2(main_street[0]+1,1100))<3,"Exposed paving shoulder receives the narrow earth blend")
 print("PASS: finite touch-transparent doorway fade, smooth indoor camera tracking, rapid-change/startup recovery, "+str(count)+" road-safe garden details, "+str(cove_count)+" coastal plants and merged paving verge")
 quit()

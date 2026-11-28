extends SceneTree
const VIS=preload("res://world/overhead/CharacterVisibility.gd")
var f
func _initialize():call_deferred("run")
func check(ok:bool,message:String):
 assert(ok,message)
func layer_for(room):
 for layer in f.perspective.layers:
  if layer.kind=="room" and layer.host==f.shops[room]:return layer
 return null
func run():
 f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true};f.clock_minutes=780
 for room in f.shops:
  f.enter_shop(room,true);await process_frame;f.perspective._process(0)
  for npc in f.shops[room].get_children():
   if npc.get_script()!=preload("res://Npc.gd") or not npc.visible:continue
   check(VIS.effective_depth(npc.sprite)==f.perspective.depth(npc.global_position),"Resident uses current world-foot depth in "+room)
 f.enter_shop("General Store",true);await process_frame;f.perspective._process(0)
 var layer=layer_for("General Store");var npc=f.shops["General Store"].residents[0]
 # This is a body-clear, reachable spot behind the east counter, found in the live layout.
 var covered=f.SHOP_ORIGIN+Vector2(906,545)
 check(f.polish.clear_position(covered),"Behind-counter example is a real walkable spot")
 f.polish.plan(covered);check(not f.polish.path.is_empty(),"Covered position can be reached through the room")
 f.polish.path.clear();npc.global_position=covered;f.player.position=f.SHOP_ORIGIN+Vector2(550,600)
 npc.z_index=5;f.perspective._process(0)
 check(npc.z_index==f.perspective.depth(covered),"Presentation restores depth after legacy routine changes")
 var affected=[]
 for prop in layer.props:
  var masks=VIS.regions_for(prop,[VIS.body(npc.sprite,layer.B)],layer.B)
  if not masks.is_empty():affected.append(prop)
 check(not affected.is_empty(),"Resident overlap with real painted furniture is reproduced")
 for prop in affected:
  check(f.perspective.character_visibility.applied.has(prop),"Covered residents receive local reveal regions")
  check(prop.modulate.a==1.0,"Whole furniture remains solid")
  check(prop.material.get_shader_parameter("person_count")>0,"Reveal is present on the renderer")
  check(prop.material.get_shader_parameter("season")==0.0,"Indoor reveal is not season-tinted")
  var in_front=VIS.body(npc.sprite,layer.B);in_front.depth=VIS.effective_depth(prop)+1
  check(VIS.regions_for(prop,[in_front],layer.B).is_empty(),"People in front do not fade foreground artwork")
  var behind=VIS.body(npc.sprite,layer.B)
  check(VIS.regions_for(prop,[behind,behind],layer.B).size()==2,"Multiple covered people can be revealed together")
  var crowd=[];crowd.resize(12);crowd.fill(behind)
  check(VIS.regions_for(prop,crowd,layer.B).size()==VIS.MAX_PEOPLE,"Crowds respect the renderer region limit")
 npc.position=Vector2(550,410);f.player.position=covered;f.perspective._process(0)
 check(not f.perspective.character_visibility.applied.is_empty(),"Farmer receives the same protection")
 root.size=Vector2i(852,393);await process_frame;f.perspective._process(0)
 check(not f.perspective.character_visibility.applied.is_empty(),"Reveal works at phone viewport size")
 f.player.position=f.SHOP_ORIGIN+Vector2(550,600);f.perspective._process(0)
 for prop in affected:
  check(not f.perspective.character_visibility.applied.has(prop),"Reveal clears when the person moves away")
  check(prop.material==null and prop.use_parent_material,"Original material inheritance is restored")
 f.travel_to("town",f.town.G.project(Vector2(1300,1000)),false);await process_frame;f.perspective._process(0)
 var building=f.town.visuals.building_sprites[0]
 var shape=(f.perspective.BASIS*building.global_transform)*building.get_rect()
 var behind={"bounds":shape.grow(-8),"depth":VIS.effective_depth(building)-1}
 var helper=VIS.new();f.day=57;helper.update(f,[],[building])
 # Exercise town's nested transform and relative depths directly.
 check(not VIS.regions_for(building,[behind],f.perspective.BASIS).is_empty(),"Town building reveal uses actual global bounds and inherited depth")
 var fake=Sprite2D.new();var image=Image.create(32,32,false,Image.FORMAT_RGBA8);image.fill(Color.WHITE);fake.texture=ImageTexture.create_from_image(image);root.add_child(fake)
 fake.global_position=f.player.global_position-Vector2(0,70);fake.scale=Vector2.ONE*6;fake.z_as_relative=false;fake.z_index=4000
 helper.update(f,[],[fake])
 check(helper.applied.has(fake),"Deleted-object recovery starts with an actual active reveal")
 check(fake.material.get_shader_parameter("season")==2.0,"Outdoor reveal preserves the current autumn palette")
 fake.queue_free();await process_frame;helper.update(f,[],[])
 check(helper.applied.is_empty(),"Deleted occluders do not leave stale reveal state")
 print("PASS: current resident depths in every room; reachable farmer and resident occlusion; front/back sorting; multiple people; phone view; local opacity and material restoration; town inherited transforms")
 quit()

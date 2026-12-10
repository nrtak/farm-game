extends SceneTree
func _initialize():call_deferred("run")
func run():
 var art=preload("res://world/painted/PaintedArt.gd")
 for sheet in ["interior-north","interior-east","interior-special"]:
  for index in range(16):assert(art.texture(sheet,index)!=null,"Complete painted furniture atlas: "+sheet)
 for material in ["material-wood-floor","material-stone-floor","material-plaster-wall","material-timber-wall","material-sand"]:assert(art.material_texture(material)!=null,"Painted surface exported: "+material)
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true}
 for room in f.shops:
  f.enter_shop(room,true);await process_frame
  var found=false
  for layer in f.perspective.layers:
   if layer.kind!="room" or layer.host!=f.shops[room]:continue
   found=true
   for prop in layer.props:
    assert(prop.has_meta("painted_art"),"All interior furnishing slots use the current painted set: "+room)
    assert(not (prop.get_meta("painted_art") in ["interior-north","interior-east"] and prop.get_meta("art_index")==15),"Old linen-cabinet slots must not become soil growing beds: "+room)
    if room in ["Clinic","Veterinarian","Fire Station"]:assert(not (prop.get_meta("painted_art") in ["interior-north","interior-east"] and prop.get_meta("art_index")==9),"Medical and fire rooms must not use the police desk")
    if room=="Onsen Resort" and prop.get_meta("painted_art")=="interior-special" and prop.get_meta("art_index")==13:
     assert((layer.B*prop.transform*Rect2(Vector2.ZERO,prop.texture.get_size())).size.x>40,"Bath uses its own furnishing slot, not its distance from itself")
   if room in ["Blacksmith","Carpentry"]:
    var machines=layer.props.filter(func(p):return p.get_meta("painted_art")=="workshop-machines")
    assert(machines.size()==2 and layer.props.size()==3,"Two machines and one service counter: "+room)
    assert(machines[0].get_meta("art_index")!=machines[1].get_meta("art_index"),"Distinct workshop tools")
   for west in [true,false]:
    var pieces=[]
    for prop in layer.props:
     var foot:Vector2=prop.get_meta("art_foot")
     if (foot.x<360 if west else foot.x>750):pieces.append(prop)
    pieces.sort_custom(func(a,b):return a.get_meta("art_foot").y<b.get_meta("art_foot").y)
    for i in range(1,pieces.size()):
     var previous=layer.B*pieces[i-1].transform*Rect2(Vector2.ZERO,pieces[i-1].texture.get_size())
     var current=layer.B*pieces[i].transform*Rect2(Vector2.ZERO,pieces[i].texture.get_size())
     assert(current.position.y>=previous.end.y,"Visible wall furniture is separated, including tall turned shelves: "+room)
  assert(found,"Every building interior is covered: "+room)
  if room in ["Fishing Shop","Restaurant"]:
   assert(f.shops[room].residents[0].position.y>=400,"Shopkeeper stands in front of tall furnishings in the overhead view")
 f.travel_to("farm",Vector2(1280,680),false)
 f.interior_progress.greenhouse=true;await process_frame
 for layer in f.perspective.layers:
  if layer.kind!="farm":continue
  assert(layer.greenhouse_visual.visible,"Purchased greenhouse is visible")
  var s=layer.greenhouse_visual
  var foot=(layer.B*s.transform)*Vector2(s.texture.get_width()*.5,s.texture.get_height())
  assert(foot.distance_to(layer.B*f.FarmBuildings.GREENHOUSE_DOOR)<.1,"Painted greenhouse threshold equals the live door")
 for i in range(f.FarmBuildings.GREENHOUSE_APPROACH.size()-1):
  var a=f.FarmBuildings.GREENHOUSE_APPROACH[i];var b=f.FarmBuildings.GREENHOUSE_APPROACH[i+1]
  for step in range(21):assert(f.is_walkable(a.lerp(b,step/20.0)),"Painted greenhouse approach stays clear of the purchased building")
 f.interior_progress.greenhouse=false;await process_frame
 for layer in f.perspective.layers:
  if layer.kind=="farm":assert(not layer.greenhouse_visual.visible,"Unpurchased greenhouse remains hidden")
 for s in f.town.visuals.building_sprites:assert(is_equal_approx(s.scale.x,s.scale.y),"Town building proportions are not squashed")
 print("PASS: current painted materials and complete room furniture coverage, native building proportions, purchased greenhouse visibility and aligned threshold")
 quit()

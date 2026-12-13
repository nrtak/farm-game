extends Node2D
# A single optional companion; it never occupies a collision body or a barn stall.
const ART="res://assets/shiba-walk-rest-v1.png"
var farm
var pet
var home:=Vector2.ZERO
var pet_area:=""
var target:=Vector2.ZERO
var follow:=false
var poll:=0.0
var idle:=0.0
var sniff:=0.0
var outing:=0.0
var trail:Array[Vector2]=[]
static func state(f) -> Dictionary:
 if not f.interior_progress.get("dog") is Dictionary: f.interior_progress.dog={}
 var s:Dictionary=f.interior_progress.dog
 s.food=clampi(int(s.get("food",0)),0,999)
 s.affection=clampi(int(s.get("affection",0)),0,100)
 return s
static func owned(f) -> bool: return bool(state(f).get("adopted",false))
# Both maps use the same growth proportions for the eight Shiba poses.
static func art_scale(is_adult:bool)->float:
 return .78 if is_adult else .58
static func adult(f) -> bool:
 return grown(state(f),f.day)
static func grown(s:Dictionary,day:int)->bool:
 return s.get("adopted",false) and day-int(s.get("arrival",day))>=28 and int(s.get("fed_days",0))>=14
static func shelters(day:int,minute:float)->bool:
 return minute>=1140 or preload("res://WeatherLife.gd").forecast(day) in ["Rain","Hurricane","Heatwave"]
static func home_area(day:int,minute:float)->String:
 return "house" if shelters(day,minute) else "farm"

func setup(f) -> void:
 farm=f;name="FarmDog";z_index=8
 visible=false
 pet=preload("res://AmbientPet.gd").new();pet.kind="shiba";pet.artwork=ART;add_child(pet)
func safe_point(preferred:Vector2) -> Vector2:
 if farm.polish.clear_position(preferred): return preferred
 for radius in range(24,241,24):
  for i in range(16):
   var p:Vector2=preferred+Vector2.from_angle(i*TAU/16)*radius
   if farm.polish.clear_position(p): return p
 return farm.player.position
func segment_clear(start:Vector2,finish:Vector2) -> bool:
 var count:int=maxi(1,ceili(start.distance_to(finish)/10.0))
 for i in range(count+1):
  if not farm.polish.clear_position(start.lerp(finish,float(i)/count)): return false
 return true
func sync_location() -> void:
 if not owned(farm):
  visible=false;pet_area="";return
 var area=home_area(farm.day,farm.clock_minutes)
 visible=not farm.choosing_character and farm.location==area
 if not visible:
  if area!=pet_area:pet_area=""
  follow=false;target=pet.position;trail.clear();return
 # Crossing a doorway leaves the dog where it was. Only a change in its own
 # weather or evening routine places it at the other resting spot.
 if pet_area!=area:
  pet_area=area;follow=false
  home=safe_point(farm.ROOM_ORIGIN+Vector2(610,595) if area=="house" else farm.farmhouse.DOOR_POSITION+Vector2(85,120))
  pet.position=home;target=home;idle=0;sniff=0;outing=0;trail.clear()
func _process(delta:float) -> void:
 if farm==null: return
 sync_location()
 if not visible:return
 pet.affection_time=maxf(0,pet.affection_time-delta)
 if not farm.window_focused or farm.paused_by_player or farm.dialogue_open or farm.sleep_in_progress:
  pet.wait=1;pet.resting=farm.sleep_in_progress;pet.update_shiba();return
 # Trail points let the dog round a corner without cutting across the well.
 var owner:Vector2=farm.player.position
 var gap:float=pet.position.distance_to(owner)
 var daytime=farm.clock_minutes<1140
 if not daytime:follow=false;target=pet.position;trail.clear()
 if daytime and gap<160 and not follow:follow=true
 poll-=delta
 if poll<=0:
  poll=.22
  if not farm.polish.clear_position(pet.position):pet.position=safe_point(home);target=pet.position;trail.clear()
  if follow:
   if trail.is_empty() or trail.back().distance_to(owner)>38:
    trail.append(owner)
    if trail.size()>28:trail.pop_front()
   while not trail.is_empty() and trail.front().distance_to(pet.position)<36:trail.pop_front()
   if gap>135:
    var goal=owner+Vector2(80 if pet.position.x>owner.x else -80,44)
    if segment_clear(pet.position,goal):
     target=goal;trail.clear()
    elif not trail.is_empty() and segment_clear(pet.position,trail.front()):target=trail.front()
   elif gap<95:target=pet.position
 if gap>270 or not daytime:sniff=0
 if target.distance_to(pet.position)>6:
  outing+=delta;idle=0
  if outing>6.5 and gap<230 and daytime:sniff=1.1;outing=0
 else:idle+=delta
 sniff=maxf(0,sniff-delta)
 var direction:Vector2=target-pet.position
 if sniff>0:
  pet.wait=1;pet.resting=false
 elif direction.length()>6:
  var next:Vector2=pet.position+direction.normalized()*minf(clampf(gap*1.3,112,360)*delta,direction.length())
  if segment_clear(pet.position,next):
   pet.travel+=pet.position.distance_to(next);pet.position=next;pet.wait=0;pet.resting=false
   if absf(direction.x)>1: pet.facing=signf(direction.x)
  else: target=pet.position;pet.wait=1
 else: pet.wait=1;pet.resting=not daytime or idle>8
 if is_instance_valid(pet.shiba_sprite):
  pet.shiba_sprite.rotation=pet.facing*(.11+.05*sin(sniff*13)) if sniff>0 else 0.0
 pet.update_shiba();pet.queue_redraw();queue_redraw()
func _draw() -> void:
 if not visible: return
 draw_circle(home+Vector2(-35,0),23,Color("a68d64"))
 draw_circle(home+Vector2(-35,-3),17,Color("d2be94"))
 draw_circle(home+Vector2(30,0),11,Color("758f96"))
 draw_circle(home+Vector2(30,-2),7,Color("b3d6d6"))
 if pet.position.distance_to(farm.player.position)<150:
  var label=str(state(farm).get("name","Mochi"))
  var basis=farm.perspective.presentation_basis()
  var height=82.0*art_scale(adult(farm))+6.0
  draw_set_transform_matrix(basis.affine_inverse()*Transform2D(0,basis*pet.position))
  var font=ThemeDB.fallback_font
  var width=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
  var baseline=Vector2(-width*.5,-height)
  var farmer_bounds=(basis*farm.farmer.global_transform)*farm.farmer.get_rect()
  farmer_bounds.position-=basis*pet.position
  var name_bounds=Rect2(baseline-Vector2(0,font.get_ascent(13)),Vector2(width,font.get_height(13)))
  if farmer_bounds.grow(3).intersects(name_bounds):
   baseline.x=farmer_bounds.end.x+5 if farmer_bounds.get_center().x<0 else farmer_bounds.position.x-width-5
  draw_string_outline(font,baseline,label,HORIZONTAL_ALIGNMENT_LEFT,-1,13,3,Color("493b2d"))
  draw_string(font,baseline,label,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("fff2d6"))
static func nearby(f) -> bool:
 var node=f.get_node_or_null("FarmDog")
 return owned(f) and node!=null and node.visible and f.location==home_area(f.day,f.clock_minutes) and node.pet.position.distance_to(f.player.position)<105
static func panel(f,title:String,text:String): return preload("res://EverydayLife.gd").panel(f,title,text)
static func menu(f) -> void:
 if not owned(f): offer(f);return
 var s:Dictionary=state(f)
 var c=panel(f,str(s.get("name","Mochi"))+" · "+("Dog" if adult(f) else "Puppy"),"Together %d days · Affection %d / 100\nFood: %d · %s today · %s today\nYour dog stays home in bad weather and rests indoors at night." % [maxi(1,f.day-int(s.arrival)+1),s.affection,s.food,"Fed" if int(s.get("fed",-1))==f.day else "Not fed","Played" if int(s.get("played",-1))==f.day else "Not played"])
 if nearby(f):
  for entry in [["Feed one dog meal","fed"],["Pet","petted"],["Play together","played"]]:
   var b=f.make_button(entry[0],care.bind(f,entry[1]));b.disabled=int(s.get(entry[1],-1))==f.day;c.add_child(b)
 elif f.location==home_area(f.day,f.clock_minutes): c.add_child(f.make_button("Whistle",whistle.bind(f)))
 elif f.location in ["farm","house"]:
  f.dialogue_text.text+="\n"+("%s is in the farmhouse." if home_area(f.day,f.clock_minutes)=="house" else "%s is out in the farmyard.") % s.name
 if f.location=="shop" and f.shop_name=="Ranch": c.add_child(f.make_button("10 dog meals · ¥20",buy_food.bind(f)))
 c.add_child(f.make_button("Back",f.close_dialogue))
static func offer(f) -> void:
 if owned(f): menu(f);return
 var allowed:bool=f.day>=7 and ((f.location=="shop" and f.shop_name=="Ranch") or (f.location=="farm" and int(state(f).get("offer_day",-1))==f.day))
 var c=panel(f,"A home for a puppy","Renji is looking for a home for a young Shiba. Adoption is free and includes ten dog meals. The puppy grows after 28 days together and at least 14 days of feeding. It does not take a barn stall.")
 if not allowed:
  f.dialogue_text.text="Visit Renji at the town ranch from Spring 7 onward to meet a puppy. Adoption is optional."
 else:
  var name_field:=LineEdit.new();name_field.text="Mochi";name_field.max_length=16;name_field.custom_minimum_size.y=48;c.add_child(name_field)
  c.add_child(f.make_button("Adopt this puppy",func(): adopt(f,name_field.text)))
 c.add_child(f.make_button("Maybe later",f.close_dialogue))
static func adopt(f,chosen_name:String) -> void:
 if owned(f) or f.day<7: return
 if not ((f.location=="shop" and f.shop_name=="Ranch") or (f.location=="farm" and int(state(f).get("offer_day",-1))==f.day)): return
 var s:Dictionary=state(f);var clean:String=chosen_name.strip_edges().left(16)
 s.adopted=true;s.name="Mochi" if clean.is_empty() else clean;s.arrival=f.day;s.food=10;s.affection=0;s.fed_days=0
 f.save_game(false);preload("res://EverydayLife.gd").remember(f,"Welcome home, "+s.name,"A Shiba puppy joined your family.")
 var c=panel(f,"Welcome home, "+s.name,"Renji brings a bed and a little food bowl to your farm. Your puppy is waiting at home. Visit the ranch for dog meals; feeding, petting and play build your bond.")
 c.add_child(f.make_button("See you at home",f.close_dialogue))
static func care(f,kind:String) -> void:
 if not nearby(f) or kind not in ["fed","petted","played"]: return
 var s:Dictionary=state(f)
 if int(s.get(kind,-1))==f.day: return
 if kind=="fed":
  if s.food<1:
   if f.dialogue_open: f.dialogue_text.text="No dog meals left. Buy ten meals for ¥20 at the town ranch. You can still pet and play with your companion today."
   else: f.say("Buy dog meals at the town ranch.")
   return
  s.food-=1;s.fed_days=int(s.get("fed_days",0))+1
 s[kind]=f.day;s.affection=mini(100,s.affection+{"fed":1,"petted":2,"played":3}[kind]);f.save_game(false)
 var node=f.get_node("FarmDog");node.pet.affection_time=3
 f.close_dialogue()
 if kind=="played":
  node.follow=true
  var goal:Vector2=node.pet.position+Vector2(70,0)
  if node.segment_clear(node.pet.position,goal): node.target=goal
 f.say({"fed":s.name+" enjoys a meal.","petted":s.name+" leans into your hand.","played":s.name+" bounds beside you, tail wagging."}[kind])
static func whistle(f) -> void:
 var node=f.get_node_or_null("FarmDog")
 f.close_dialogue()
 if node==null or not node.visible:
  f.say("Your dog is resting in the farmhouse." if home_area(f.day,f.clock_minutes)=="house" else "Your dog is out in the farmyard.")
  return
 var goal:Vector2=f.player.position+Vector2(80,45)
 if node.segment_clear(node.pet.position,goal): node.follow=true;node.target=goal;f.say("Your dog comes when you call.")
 else: f.say("Your dog hears you. Move onto the same open path to call it over.")
static func buy_food(f) -> void:
 if not owned(f) or f.location!="shop" or f.shop_name!="Ranch": return
 if f.coins<20 or state(f).food>989: return
 f.coins-=20;state(f).food+=10;f.save_game(false);menu(f)
static func maybe_visit(f) -> bool:
 if owned(f) or f.day<7 or f.clock_minutes>=720 or f.is_rainy_day(): return false
 if f.day-int(state(f).get("offer_day",-100))<7: return false
 state(f).offer_day=f.day;f.save_game(false)
 var visitor=preload("res://Npc.gd").new()
 f.farm_visitor=visitor;f.add_child(visitor)
 visitor.setup("Renji",preload("res://CharacterArt.gd").walk("Renji"))
 visitor.position=f.farm_visitor_point()
 visitor.z_index=5;visitor.face_player(f.player.position)
 var c=f.make_modal("Renji",true)
 f.dialogue_text.text="A little Shiba has been following me around the ranch. I think a farm like yours could be a good home. Would you like to meet the puppy? No pressure—you can visit us later."
 c.add_child(f.make_button("Meet the puppy",offer.bind(f)));c.add_child(f.make_button("Another time",f.close_dialogue))
 return true

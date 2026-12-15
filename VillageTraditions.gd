extends RefCounted
# Everything below is optional progress, independent of chapter and vote gates.
const DOCK=Vector2(423,495)
const FLAGS=["Sunrise","Tea hills","Moon tide"]
static func state(f)->Dictionary:
	if not f.interior_progress.get("traditions") is Dictionary:f.interior_progress.traditions={}
	var s:Dictionary=f.interior_progress.traditions
	# Previous saves already paid for the basket. Invite them without paying twice.
	if f.interior_progress.get("meal_request","")=="completed" and not s.has("memory") and not s.has("supper_day"):
		s.supper_day=f.day
	return s
static func saved(f)->Dictionary:
	var goods=state(f).get("basket",{})
	return goods if goods is Dictionary else {}
static func can_save(f)->bool:
	return f.interior_progress.get("meal_request","")=="accepted" and saved(f).is_empty()
static func reserve(f,first:String):
	if not can_save(f) or int(f.produce.get(first,0))<1:return
	var second=first
	if int(f.produce[first])<2:
		for key in f.produce:
			if key!=first and f.produce[key]>0:
				second=key
				break
		if second==first:return
	var basket={}
	# Move these to the pickup basket. Shipping, storage, gifts and recipes
	# now see only the uncommitted quantity, even after a save and reload.
	for key in [first,second]:
		f.produce[key]-=1
		basket[key]=int(basket.get(key,0))+1
	var s=state(f)
	s.basket=basket
	s.collect=f.day+1
	f.save_game(false)
	journal(f)
static func collect(f):
	var s=state(f)
	if saved(f).is_empty() or f.day<int(s.collect) or f.interior_progress.get("meal_request","")!="accepted":return
	s.erase("basket")
	s.erase("collect")
	f.interior_progress.meal_request="completed"
	f.coins+=40
	f.friendship.Seira=mini(100,int(f.friendship.get("Seira",0))+2)
	delivered(f)
static func delivered(f):
	var s=state(f)
	s.supper_day=f.day
	f.save_game(false)
	say(f,"Seira","Here’s ¥40 for the vegetables.","Shall we have supper at your farm tonight?","I’ll set the table",f.close_dialogue)
static func visit(f)->bool:
	var s=state(f)
	if not saved(f).is_empty() and f.day>=int(s.get("collect",f.day+1)):
		say(f,"Seira","I’m here for the supper basket.","Thank you for saving these for us.","Hand it over",collect.bind(f))
		return true
	if supper_ready(f):
		supper(f)
		return true
	return false
static func supper_ready(f)->bool:
	return f.location=="farm" and not f.inside_house and not f.festival_active and state(f).has("supper_day") and (f.day>int(state(f).supper_day) or f.clock_minutes>=1080)
static func supper(f):
	if not supper_ready(f):return
	var s=state(f)
	s.erase("supper_day")
	s.memory=f.day
	f.save_game(false)
	load("res://VillageStoryPage.gd").new().feast(f)
static func say(f,who,a,b,answer,fn):
	load("res://VillageStoryPage.gd").new().dialogue(f,who,a,b,answer,fn)
static func journal(f):
	load("res://FieldJournal.gd").new().journal(f)
static func memory(f):
	load("res://VillageStoryPage.gd").new().memory(f)
static func boat_stage(f)->int:
	return clampi(int(state(f).get("boat",0)),0,5)
static func dock_action(f)->String:
	if f.location!="harbor" or f.festival_active or f.fishing_active:return ""
	if (f.player.position-f.REGION_ORIGINS.harbor).distance_squared_to(DOCK)>135*135:return ""
	match boat_stage(f):
		0:return "Meet Ken"
		1:return "Tea lesson"
		2:return "Raise flag"
		3:return "First boat" if f.day>int(state(f).raised) else "Check flag"
		4:return "Pour tea" if f.day>=int(state(f).served)+7 else "Check kettle"
		_:return "Share tea"
static func at_tea(f)->bool:
	return f.location=="tea" or (f.location=="shop" and f.shop_name=="Tea Farmhouse")
static func begin(f):
	if boat_stage(f)!=0:return
	state(f).boat=1
	f.save_game(false)
	f.close_dialogue()
	f.say("Ask Mika about the first picking at the Tea Farmhouse.")
static func lesson(f):
	if not at_tea(f) or boat_stage(f)!=1:return
	say(f,"Mika","Pick the bud and the two soft leaves below it.","The big leaves stay on the bush.","Show me",show_shoot.bind(f))
static func show_shoot(f):
	load("res://VillageStoryPage.gd").new().picking(f)
static func pick(f):
	if not at_tea(f) or boat_stage(f)!=1:return
	state(f).boat=2
	f.tea_lesson_seen=true
	f.save_game(false)
	f.close_dialogue()
	f.say("Mika packed the first picking. Bring it to the harbor flagpole.")
static func flags(f,selected=0):
	load("res://VillageStoryPage.gd").new().flags(f,selected)
static func raise_flag(f,selected:int):
	if boat_stage(f)!=2 or dock_action(f)=="" or selected<0 or selected>=FLAGS.size():return
	var s=state(f)
	s.flag=selected
	s.raised=f.day
	s.boat=3
	f.save_game(false)
	f.close_dialogue()
	f.say("The first boat returns tomorrow. Meet Ken at the flagpole.")
static func dock(f):
	if dock_action(f)=="":return
	var s=state(f)
	match boat_stage(f):
		0:say(f,"Ken","Your gran used to fly a flag on that post.","It meant hot tea for the first boat home.","Let’s do it",begin.bind(f))
		1:say(f,"Ken","Mika knows which leaves to pick.","Ask at the Tea Farmhouse in the east.","I’ll visit",f.close_dialogue)
		2:flags(f)
		3:
			if f.day<=int(s.raised):
				f.say("The first boat returns tomorrow.")
				return
			s.boat=4
			s.served=f.day
			f.save_game(false)
			say(f,"Ken","I saw your flag before I could see the pier.","Been a long time since I hurried home.","Tea’s ready",f.close_dialogue)
		4:
			if f.day<int(s.served)+7:
				var days_left=int(s.served)+7-f.day
				f.say("Masao takes his turn tomorrow." if days_left==1 else "Masao takes his turn in %d days."%days_left)
				return
			s.boat=5
			s.shared=f.day
			f.health=minf(100,f.health+5)
			f.save_game(false)
			say(f,"Masao","Sit down a minute. I’ve got the kettle.","That cup on the end is yours.","Stay a while",f.close_dialogue)
		5:
			if int(s.get("shared",-1))==f.day or f.health>=100:
				f.say("Come back for tea when you need a rest. One cup a day.")
				return
			s.shared=f.day
			f.health=minf(100,f.health+5)
			f.save_game(false)
			f.say("A warm cup at the pier. Health +5.")

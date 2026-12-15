extends "res://FieldPage.gd"
const Story=preload("res://VillageTraditions.gd")
const Daily=preload("res://EverydayLife.gd")
const Comfort=preload("res://PlayerComfort.gd")
func journal(f):
	var s=Story.state(f)
	open(f,"Field Journal","%s %d   ·   Year %d"%[f.SEASONS[int((f.day-1)/28)%4],1+(f.day-1)%28,1+int((f.day-1)/112)])
	rule(474,93,2,238)
	var title="Today on the farm"
	var hint="Plant a seed, then water the bed."
	var art="Turnip"
	var request=f.interior_progress.get("meal_request","")
	var action=Callable()
	var caption=""
	if s.has("supper_day"):
		title="The village supper"
		hint="Meet Naomi outside your home after 6 PM. If you miss supper, stop by the next day."
		if Story.supper_ready(f):
			caption="Join supper"
			action=Story.supper.bind(f)
	elif not Story.saved(f).is_empty():
		title="The village supper"
		var goods=[]
		for crop in Story.saved(f):goods.append("%d × %s"%[Story.saved(f)[crop],crop])
		hint=", ".join(goods)+" set aside. "+("Meet Seira by your front door." if f.day>=int(s.collect) else "Seira will visit your farm tomorrow.")
	elif request=="accepted":
		title="Seira’s supper basket"
		hint="Set aside two harvested crops in your bag for Seira’s next visit."
		action=f.open_backpack
		caption="Open bag"
	elif f.harvests>=3 and request in ["declined",""]:
		title="The village supper"
		hint="Seira needs two vegetables for supper. She’ll pay ¥40 when she collects them."
		caption="Help Seira"
		action=preload("res://VolunteerRequests.gd").choose_delivery.bind(f,true)
	elif f.harvests>0 or Story.boat_stage(f)>0:
		title="Tea for the First Boat"
		art="Tea leaves"
		hint=["Meet Ken at the bare flagpole by the western harbor pier.","Ask Mika for a picking lesson at the Tea Farmhouse.","Take Mika’s tea to the harbor flagpole and choose your flag.","Return to the flagpole the day after raising your flag.","Masao will put the kettle on a week after Ken’s visit.","Stop at the flagpole for a cup of tea and 5 HP once a day."][Story.boat_stage(f)]
		if Story.at_tea(f) and Story.boat_stage(f)==1:
			caption="Ask Mika"
			action=Story.lesson.bind(f)
		elif Story.dock_action(f)!="":
			caption=Story.dock_action(f)
			action=Story.dock.bind(f)
	else:
		for p in f.plots:
			if p.stage==3:
				hint="Pick a ripe crop and take it to the shipping station."
				break
			if p.stage>0:hint="Water dry soil each day. Crops grow overnight."
	item(art,89,151,90)
	label(title,160,95,303,99,25,PINE,true)
	label(hint,37,195,411,115,21)
	if s.has("memory") and not action.is_valid():
		caption="Supper memory"
		action=Story.memory.bind(f)
	label("The village vote",508,84,380,49,27,PINE,true)
	var vote=f.interior_progress.get("story",{})
	var deadline="End of Year 2" if int(vote.get("vote_day",224))==224 else "Day %d"%int(vote.vote_day)
	label("Stewardship earned" if vote.get("won",false) else "%s   ·   %d / 14 votes"%[deadline,f.Stewardship.yes_votes(f)],510,132,407,32,19,GOLD,true)
	var i=0
	for row in [["Turnip","Crops harvested",f.harvests,30],["Lumber","Patches restored",int(f.interior_progress.get("restoration",0)),2],["Sea Bream","Room activities",f.interior_progress.get("activities",[]).size(),5]]:
		var y=170+i*53
		item(row[0],533,y+21,43)
		label(row[1],568,y,240,32,19,INK,true)
		label("%d / %d"%[row[2],row[3]],806,y,110,32,19,PINE,true,HORIZONTAL_ALIGNMENT_RIGHT)
		var bar=ProgressBar.new()
		bar.position=Vector2(568,y+35)
		bar.show_percentage=false
		bar.max_value=row[3]
		bar.value=row[2]
		bar.add_theme_stylebox_override("background",style("e5dcc2",4))
		bar.add_theme_stylebox_override("fill",style(["679353","bb733f","448583"][i],4))
		add_child(bar)
		bar.size=Vector2(345,9)
		i+=1
	button("All pages",32,355,157,62,Daily.journal.bind(f))
	button("Requests",199,355,164,62,preload("res://VolunteerRequests.gd").journal.bind(f))
	button("Vote guide",373,355,164,62,preload("res://StoryArc.gd").vote_progress.bind(f))
	if action.is_valid():button(caption,547,355,217,62,action,true)
	button("Close",774,355,152,62,f.close_dialogue,not action.is_valid())
func bag(f,category="All",selected="",page=0):
	open(f,"Backpack","%d / %d items"%[f.backpack_count(),f.BACKPACK_SIZES[f.backpack_level]])
	var keys=[]
	for key in Daily.carried(f):
		if category=="All" or category==Daily.category(f,key):keys.append(key)
	var x=32
	for filter in ["All","Crops","Fish","Materials","Animal products"]:
		var w=170 if filter=="Animal products" else 127
		button(filter,x,91,w,51,refresh_bag.bind(filter,"",0),filter==category,18)
		x+=w+8
	button("More  ›",780,91,146,51,Daily.bag.bind(f,category),false,19)
	if keys.is_empty():
		label("Nothing here yet. Your seeds and tools have their own space.",58,184,852,125,24,PINE,true,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		if not keys.has(selected):selected=keys[page*8]
		for j in range(8*page,mini(keys.size(),8*page+8)):
			var k=keys[j]
			var left=32+(j%4)*107
			var top=154+(int(j/4)%2)*98
			var tile=button("",left,top,95,90,refresh_bag.bind(category,k,page),k==selected)
			tile.accessibility_name="%s × %d"%[k,f.carried_count(k)]
			item(k,left+48,top+33,59)
			label("× "+str(f.carried_count(k)),left,top+59,95,28,17,PAPER if k==selected else PINE,true,HORIZONTAL_ALIGNMENT_CENTER)
		label(selected,485,154,422,44,28,PINE,true)
		label("Ships for ¥%d each"%Daily.price(f,selected) if Daily.price(f,selected)>0 else "Pack two at the Tea Farmhouse.",485,198,430,33,20,QUIET)
		var can_book=Story.can_save(f) and f.CROPS.has(selected) and preload("res://VolunteerRequests.gd").delivery_ready(f)
		if can_book:
			var two=f.produce[selected]>=2
			label("Keep these out of the shipping box.",485,235,440,40,19)
			button("Save 2 for Seira" if two else "Save 1 + another crop for Seira",485,283,438,56,Story.reserve.bind(f,selected),true,20)
		elif not Story.saved(f).is_empty():
			label("Seira’s two crops are safe in the pickup basket.",485,243,420,80,21,PINE)
		else:
			label("Protected from shipping" if Daily.state(f).protected.get(selected,false) else "See item details for gifts, storage and shipping protection.",485,240,405,92,20)
		button("Item details",485,355,221,59,Daily.details.bind(f,selected))
		if keys.size()>8:
			button("Next items",259,355,180,59,refresh_bag.bind(category,"",(page+1)%ceili(keys.size()/8.0)),false,19)
	button("Journal",33,355,163,59,Story.journal.bind(f))
	button("Close",743,355,180,59,f.close_dialogue)
func refresh_bag(filter,selected,page):
	get_script().new().bag(farm,filter,selected,page)
func shop(f,selected="",page=0,qty=1,note=""):
	open(f,"General Store","¥%d in hand"%f.coins)
	var stock=[]
	var all_year=f.interior_progress.get("greenhouse",false)
	for crop in f.CROPS:
		if all_year or preload("res://CropCatalog.gd").in_season(crop,f.day):stock.append(crop)
	if not stock.has(selected):selected=stock[page*3]
	portrait("Keiko",30,92,209,244)
	label("Seeds · all seasons" if all_year else f.SEASONS[int((f.day-1)/28)%4]+" seeds",257,83,275,54,23,PINE,true)
	button("Backpacks",537,87,172,51,f.open_backpack_shop,false,19)
	button("More seeds  ›",722,87,202,51,refresh_store.bind("",(page+1)%ceili(stock.size()/3.0),1),false,19)
	for j in range(page*3,mini(stock.size(),page*3+3)):
		var k=stock[j]
		var x=256+224*(j%3)
		var b=button("",x,148,214,148,refresh_store.bind(k,page,qty),k==selected)
		b.accessibility_name=k+" seeds"
		item(k,x+107,191,75)
		var dye=PAPER if k==selected else INK
		label(k,x,228,214,32,19,dye,true,HORIZONTAL_ALIGNMENT_CENTER)
		label("¥%d  ·  %d nights"%[f.CROPS[k].pack,f.CROPS[k].days],x,260,214,28,17,dye,false,HORIZONTAL_ALIGNMENT_CENTER)
	var price=qty*f.CROPS[selected].pack
	var left=f.coins-price
	var full=f.seed_count(selected)+5*qty>999
	label(note if note!="" else ("Seed bag full" if full else ("Short by ¥%d"%-left if left<0 else "%d seeds   ·   ¥%d left after purchase"%[qty*5,left])),257,300,665,46,21,GOLD,true)
	button("Close",35,355,160,59,f.close_dialogue)
	button("−",253,355,74,59,refresh_store.bind(selected,page,qty-1)).disabled=qty<=1
	label("%d pack%s"%[qty,"s" if qty>1 else ""],327,355,127,59,19,PINE,true,HORIZONTAL_ALIGNMENT_CENTER)
	button("+",454,355,74,59,refresh_store.bind(selected,page,qty+1)).disabled=qty>=20
	button("Buy seeds   ·   ¥%d"%price,559,355,365,59,buy.bind(selected,page,qty),true).disabled=left<0 or full
func refresh_store(crop,page,qty):
	get_script().new().shop(farm,crop,page,qty)
func buy(crop,page,qty):
	farm.purchase_crop_seeds(crop,qty)
	get_script().new().shop(farm,crop,page,1,farm.dialogue_text.text)
func preferences(f):
	open(f,"Settings","Sound and play")
	var prefs=Comfort.settings(f)
	rule(479,96,2,237)
	var i=0
	for row in [["music_volume","Music",.45],["effects_volume","All effects",.65],["ambience_volume","Nature",1.0],["footstep_volume","Footsteps",1.0]]:
		var y=98+62*i
		label(row[1],36,y,129,48,20,INK,true)
		var bar=HSlider.new()
		bar.name=row[0]
		bar.position=Vector2(167,y)
		bar.size=Vector2(207,48)
		bar.step=5
		bar.value=100*float(prefs.get(row[0],row[2]))
		bar.add_theme_stylebox_override("slider",style("e5d9bd",6))
		bar.get_theme_stylebox("slider").content_margin_top=10
		bar.add_theme_stylebox_override("grabber_area",style("498562",6))
		add_child(bar)
		var amount=label("%d%%"%bar.value,378,y,80,48,19,PINE,true,HORIZONTAL_ALIGNMENT_RIGHT)
		bar.value_changed.connect(change_volume.bind(row[0],amount))
		bar.drag_ended.connect(func(_changed):f.save_game(false))
		i+=1
	i=0
	for row in [["large_text","Text size","Larger","Standard"],["right_stick","Action buttons","Left","Right"],["manual_doors","Auto-enter doors","Off","On"],["reduce_motion","Reduce motion","On","Off"]]:
		var y=96+i*62
		label(row[1],505,y,229,51,20,INK,true)
		button(row[2] if prefs.get(row[0],false) else row[3],745,y,177,51,toggle.bind(row[0]),false,19)
		i+=1
	button("More controls",34,355,233,59,Comfort.open_controls.bind(f))
	button("Sound options",280,355,224,59,preload("res://GameAudio.gd").menu.bind(f))
	button("Done",694,355,227,59,finish,true)
func change_volume(value,key,amount):
	Comfort.settings(farm)[key]=value/100.0
	amount.text="%d%%"%value
	farm.sound.apply_volumes()
func toggle(key):
	var prefs=Comfort.settings(farm)
	prefs[key]=not prefs.get(key,false)
	farm.layout_ui()
	farm.save_game(false)
	get_script().new().preferences(farm)
func finish():
	farm.save_game(false)
	farm.close_dialogue()

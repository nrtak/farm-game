extends RefCounted
const GUESTS := ["Mika", "Naomi", "Sachiko", "Chanel", "Haruka", "Emi"]
const BLENDS := ["Fresh green", "Roasted", "Strong green"]
const BREWS := ["Cool water · short steep", "Hot water · short steep", "Hot water · long steep"]
const PREFERENCES := [0,1,0,1,2,2]
static func available(farm) -> bool:
	return farm.location=="shop" and farm.shop_name=="Tea Farmhouse"
static func guest_index(farm) -> int:
	return posmod(farm.day-1,GUESTS.size())
static func guest_panel(farm,column):
	var frame=PanelContainer.new()
	var paper=preload("res://ButtonArt.gd").panel()
	paper.bg_color=Color("e5edda")
	paper.shadow_size=0
	frame.add_theme_stylebox_override("panel",paper)
	var face=TextureRect.new()
	face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	face.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture=preload("res://CharacterArt.gd").portrait(GUESTS[guest_index(farm)])
	frame.add_child(face)
	var row=column.get_parent()
	row.add_child(frame)
	row.move_child(frame,0)
	frame.custom_minimum_size.x=184
	farm.limit_modal_width(953)
	farm.dialogue_text.add_theme_font_size_override("font_size",20)
	farm.dialogue_text.size_flags_vertical=Control.SIZE_SHRINK_BEGIN

static func blends(farm,column,options:Array,callback:Callable):
	var row=HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	row.size_flags_vertical=Control.SIZE_EXPAND_FILL
	column.add_child(row)
	for i in options.size():
		var button=farm.make_button(options[i],callback.bind(i))
		button.icon=null
		button.custom_minimum_size=Vector2(0,125)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		for state in ["normal","hover","pressed"]:
			var style=button.get_theme_stylebox(state).duplicate()
			style.content_margin_top=70
			button.add_theme_stylebox_override(state,style)
		var cup=preload("res://TeaCup.gd").new()
		cup.brew=i
		button.add_child(cup)
		cup.scale=Vector2.ONE*.76
		button.resized.connect(func():cup.position=Vector2((button.size.x-cup.size.x*cup.scale.x)/2,maxf(0,button.size.y*.5-68)))
		row.add_child(button)

static func open(farm) -> void:
	if not available(farm): return
	farm.close_dialogue()
	var column=farm.make_modal("Tea tasting")
	guest_panel(farm,column)
	fit_choices(farm)
	var guest:String=GUESTS[guest_index(farm)]
	if int(farm.interior_progress.get("tasting_day",-1))==farm.day:
		farm.dialogue_text.text="Today's tasting is finished. A new guest visits tomorrow.\n"+str(farm.interior_progress.get("tasting_result",""))
	else:
		farm.dialogue_text.text="Tea with %s    •    Tea leaves × %d\nPick a blend. Serving costs one handful of leaves, once a day."%[guest,farm.tea_leaves]
		blends(farm,column,BLENDS,func(index):choose_brew(farm,index))
	column.add_child(farm.make_button("Close",farm.close_dialogue))
static func choose_brew(farm, blend:int) -> void:
	if not available(farm) or blend<0 or blend>=BLENDS.size(): return
	farm.close_dialogue()
	var column=farm.make_modal("Brew "+BLENDS[blend])
	fit_choices(farm)
	guest_panel(farm,column)
	farm.dialogue_text.text="Cool water keeps green tea gentle. Steep roasted leaves briefly in hot water, or steep longer for a stronger cup."
	blends(farm,column,BREWS,func(index):confirm(farm,blend,index))
	column.add_child(farm.make_button("Back",open.bind(farm)))
static func confirm(farm, blend:int, brew:int) -> void:
	if not available(farm): return
	farm.close_dialogue()
	var column=farm.make_modal("Ready to serve")
	guest_panel(farm,column)
	farm.dialogue_text.text="%s\n%s\nServe to %s for 1 handful of leaves. A thoughtful brew earns a little more friendship and payment."%[BLENDS[blend],BREWS[brew],GUESTS[guest_index(farm)]]
	column.add_child(farm.make_button("Serve · 1 leaf",serve.bind(farm,blend,brew)))
	column.add_child(farm.make_button("Change brew",choose_brew.bind(farm,blend)))
	column.add_child(farm.make_button("Cancel",farm.close_dialogue))
static func serve(farm, blend:int, brew:int) -> void:
	if not available(farm) or blend<0 or blend>=3 or brew<0 or brew>=3: return
	if int(farm.interior_progress.get("tasting_day",-1))==farm.day: return
	if farm.tea_leaves<1:
		farm.dialogue_text.text="You need one handful of fresh tea leaves. Pick some in the tea fields and come back. Nothing has been spent."
		return
	var index:int=guest_index(farm)
	var guest:String=GUESTS[index]
	var well_brewed:bool=blend==brew
	var favorite:bool=blend==PREFERENCES[index]
	var payment:int=10+(10 if well_brewed else 0)+(5 if favorite else 0)
	var friendship:int=1+(1 if well_brewed else 0)+(1 if favorite else 0)
	farm.tea_leaves-=1
	farm.coins+=payment
	farm.friendship[guest]=mini(100,int(farm.friendship.get(guest,0))+friendship)
	farm.interior_progress["tasting_day"]=farm.day
	var response:String="The flavor is balanced. Thank you for brewing this for me!" if well_brewed else "Thank you! Try matching the water and steeping time to the leaves next time."
	if favorite: response+=" This is my favorite blend."
	var result:String=response+"\n¥%d earned · Friendship +%d"%[payment,friendship]
	farm.interior_progress["tasting_result"]=result
	farm.interior_progress["tastings"]=int(farm.interior_progress.get("tastings",0))+1
	var notes:Dictionary=farm.interior_progress.get("tasting_notes",{})
	if favorite: notes[guest]=BLENDS[blend]
	farm.interior_progress["tasting_notes"]=notes
	farm.save_game(false)
	farm.refresh_hud()
	farm.close_dialogue()
	var column=farm.make_modal(guest,true)
	farm.dialogue_text.text=result
	var cup=preload("res://TeaCup.gd").new()
	cup.brew=blend
	column.add_child(cup)
	column.add_child(farm.make_button("Finish tasting",farm.close_dialogue))
static func notebook(farm) -> void:
	if not available(farm): return
	farm.close_dialogue()
	var column=farm.make_modal("Tasting notebook",false,false,false)
	farm.limit_modal_width(948)
	var notes:Dictionary=farm.interior_progress.get("tasting_notes",{})
	var count=int(farm.interior_progress.get("tastings",0))
	farm.dialogue_text.hide()
	var grid=GridContainer.new()
	grid.name="GuestCards"
	grid.size_flags_vertical=Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",10)
	column.add_child(grid)
	for guest in GUESTS:
		var known=notes.has(guest)
		var detail=str(notes[guest]) if known else "♡  Unknown"
		var tint=Color("deedd1") if known else Color("f4e5c9") if guest==GUESTS[guest_index(farm)] else Color("fffaf0")
		var card=preload("res://MenuTiles.gd").portrait_card(guest,detail,tint)
		if guest==GUESTS[guest_index(farm)]:
			var today=Label.new()
			today.text="Today"
			today.add_theme_font_size_override("font_size",16)
			today.add_theme_color_override("font_color",Color("84502d"))
			card.get_child(0).get_child(1).add_child(today)
		grid.add_child(card)
	var footer=HBoxContainer.new()
	footer.add_theme_constant_override("separation",14)
	column.add_child(footer)
	var progress=Label.new()
	progress.text="%d tastings    •    %d / %d favorites"%[count,notes.size(),GUESTS.size()]
	progress.add_theme_font_size_override("font_size",20)
	progress.add_theme_color_override("font_color",Color("264f40"))
	footer.add_child(progress)
	var bar=ProgressBar.new()
	bar.max_value=GUESTS.size()
	bar.value=notes.size()
	bar.show_percentage=false
	bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size.y=12
	for state in ["background","fill"]:
		var strip=StyleBoxFlat.new()
		strip.set_corner_radius_all(6)
		strip.bg_color=Color("dfd5bd") if state=="background" else Color("50835c")
		bar.add_theme_stylebox_override(state,strip)
	footer.add_child(bar)
	var done=farm.make_button("Close",farm.close_dialogue)
	preload("res://ButtonArt.gd").apply(done,true)
	done.custom_minimum_size=Vector2(145,58)
	footer.add_child(done)
	var panel=farm.dialogue_panel.get_child(0)
	var resize=func():
		var size=farm.get_viewport_rect().size
		var safe=farm.hud_insets(size)
		grid.columns=3 if size.x-safe.x-safe.z>=765 else 2
		panel.offset_bottom=-safe.w
		panel.offset_top=-minf(size.y-safe.y, safe.w+(416 if grid.columns==3 else 620))
	farm.get_viewport().size_changed.connect(resize)
	grid.tree_exiting.connect(func():farm.get_viewport().size_changed.disconnect(resize))
	resize.call()

static func fit_choices(farm) -> void:
	farm.dialogue_panel.get_child(0).offset_top=-minf(430,farm.get_viewport_rect().size.y-36)
	farm.dialogue_text.add_theme_font_size_override("font_size",20)

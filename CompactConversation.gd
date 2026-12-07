extends Node

var panel:PanelContainer
var column:VBoxContainer
var picture:TextureRect
var body:Label
var actions:HBoxContainer
var pager:HBoxContainer
var previous:Button
var next:Button
var counter:Label
var close:Button
var buttons:Array[Button]=[]
var page:=0
var queued:=false
signal primary_changed(control:Button)
var primary:Button
var fitted_page:=-1

func setup(box:PanelContainer,content:VBoxContainer,portrait:Texture2D,dismiss:Callable):
	name="ConversationPages"
	panel=box
	column=content
	body=column.get_child(1)
	var paper=StyleBoxFlat.new()
	paper.bg_color=Color("f3ddba")
	paper.border_color=Color("b98e60")
	paper.set_border_width_all(3)
	paper.set_corner_radius_all(10)
	for side in [SIDE_LEFT,SIDE_RIGHT]:paper.set_content_margin(side,14)
	for side in [SIDE_TOP,SIDE_BOTTOM]:paper.set_content_margin(side,9)
	panel.add_theme_stylebox_override("panel",paper)
	var row=column.get_parent()
	row.add_theme_constant_override("separation",14)
	picture=TextureRect.new()
	picture.name="SpeakerPortrait"
	picture.visible=portrait!=null
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if portrait:
		var bust=AtlasTexture.new()
		bust.atlas=portrait
		var speaker=column.get_child(0).text
		var mouths=preload("res://Relationships.gd").MOUTHS
		if mouths.has(speaker):
			var center:Vector2=mouths[speaker]
			var crop_width=.70
			var left=clampf(center.x-crop_width*.5,0,1.0-crop_width)
			bust.region=Rect2(left*portrait.get_width(),0,portrait.get_width()*crop_width,portrait.get_height()*(center.y+.13))
		else:bust.region=Rect2(0,0,portrait.get_width(),portrait.get_height()*.49)
		picture.texture=bust
	row.add_child(picture)
	row.move_child(picture,0)
	body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.max_lines_visible=3
	column.add_theme_constant_override("separation",4)
	actions=HBoxContainer.new()
	column.add_child(actions)
	pager=HBoxContainer.new()
	pager.alignment=BoxContainer.ALIGNMENT_END
	column.add_child(pager)
	previous=page_button("‹","Previous page",turn.bind(-1))
	counter=Label.new()
	counter.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	counter.add_theme_color_override("font_color",Color("694d36"))
	pager.add_child(counter)
	next=page_button("Next ›","Next page",turn.bind(1))
	close=page_button("Done","Close conversation",dismiss)
	close.name="DialogueClose"
	panel.resized.connect(schedule)
	column.minimum_size_changed.connect(schedule)
	column.child_entered_tree.connect(func(_child):schedule())
	get_viewport().size_changed.connect(schedule)
	schedule()

func page_button(caption:String,hint:String,action:Callable)->Button:
	var button=Button.new()
	button.text=caption
	button.tooltip_text=hint
	button.custom_minimum_size=Vector2(62,44)
	var normal=StyleBoxFlat.new()
	normal.bg_color=Color("3d6556") if caption=="Next ›" else Color("e7cda2")
	normal.set_corner_radius_all(6)
	normal.set_border_width_all(2)
	normal.border_color=Color("775f42")
	button.add_theme_stylebox_override("normal",normal)
	button.add_theme_stylebox_override("hover",normal)
	button.add_theme_color_override("font_color",Color("fff4dd") if caption=="Next ›" else Color("493526"))
	button.add_theme_color_override("font_hover_color",Color("fff4dd") if caption=="Next ›" else Color("493526"))
	button.pressed.connect(action)
	pager.add_child(button)
	return button

func schedule():
	if queued:return
	queued=true
	call_deferred("fit")

func turn(by:int):
	page+=by
	fit()

# Keep each speaker paragraph together when it fits on a fresh page.
func reading_spans(capacity:int)->Array[Vector2i]:
	var spans:Array[Vector2i]=[]
	var cursor=0
	var start=0
	var end=0
	for paragraph in body.text.split("\n",true):
		if paragraph.is_empty():
			cursor+=1
			continue
		var shaped=TextParagraph.new()
		shaped.width=maxf(1,body.size.x)
		shaped.break_flags=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
		shaped.add_string(paragraph,body.get_theme_font("font"),body.get_theme_font_size("font_size"),body.language)
		var count=maxi(1,shaped.get_line_count())
		if end>start and cursor+count-start>capacity:
			spans.append(Vector2i(start,end))
			start=cursor
		if end==start:start=cursor
		end=cursor+count
		while end-start>capacity:
			spans.append(Vector2i(start,start+capacity))
			start+=capacity
		cursor=end
	if end>start:spans.append(Vector2i(start,end))
	# Label shaping is authoritative if a locale or theme wraps text differently.
	var total=body.get_line_count()
	if cursor!=total or spans.is_empty():
		spans.clear()
		for line in range(0,maxi(total,1),capacity):spans.append(Vector2i(line,mini(line+capacity,maxi(total,1))))
	return spans

func fit():
	queued=false
	if not is_instance_valid(panel) or not panel.is_visible_in_tree():return
	for node in column.get_children():
		if node is Button:
			node.reparent(actions)
			if node.text=="Close":
				node.hide()
			else:
				buttons.append(node)
				node.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				node.custom_minimum_size.x=0
				node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var available=panel.get_parent().size
	var width=clampf(available.x-24,240,920)
	var height=clampf(available.y*.56,170,minf(280,maxf(170,available.y-18)))
	panel.anchor_left=.5
	panel.anchor_right=.5
	panel.offset_left=-width*.5
	panel.offset_right=width*.5
	panel.offset_top=-height-8
	panel.offset_bottom=-8
	picture.custom_minimum_size.x=clampf(width*.245,78,220) if picture.visible else 0.0
	# Keep a fixed reading area across text and choice pages, including large type.
	var line_height=maxi(1,body.get_line_height()+body.get_theme_constant("line_spacing"))
	var reading_height=height-18-column.get_child(0).get_combined_minimum_size().y-56
	var lines=maxi(1,floori(reading_height/line_height))
	var final_lines=maxi(1,floori((reading_height-(62 if not buttons.is_empty() else 0))/line_height))
	var spans=reading_spans(lines)
	var text_pages=spans.size()
	var final_count=spans[-1].y-spans[-1].x
	var first_choice=text_pages if not buttons.is_empty() and final_count>final_lines else text_pages-1
	var per_group=2 if column.size.x>=460 else 1
	var groups=maxi(1,ceili(float(buttons.size())/per_group))
	var pages=first_choice+groups
	page=clampi(page,0,pages-1)
	body.visible=page<text_pages
	var span=spans[mini(page,text_pages-1)]
	body.max_lines_visible=span.y-span.x
	body.lines_skipped=span.x
	var group=page-first_choice
	for i in buttons.size():buttons[i].visible=group>=0 and i/per_group==group
	actions.visible=not buttons.is_empty() and group>=0
	previous.visible=page>0
	next.visible=page<pages-1
	counter.visible=pages>1
	counter.text="%d / %d"%[page+1,pages]
	var preferred=next if next.visible else close
	if actions.visible:preferred=buttons[group*per_group]
	if preferred!=primary or fitted_page!=page:
		fitted_page=page
		primary=preferred
		primary_changed.emit(primary)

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
var farm
var role:Label
var keepsake:HBoxContainer

func setup(owner_farm,box:PanelContainer,content:VBoxContainer,portrait:Texture2D,dismiss:Callable):
	farm=owner_farm
	name="ConversationPages"
	panel=box
	column=content
	body=column.get_child(1)
	var paper=preload("res://ButtonArt.gd").panel()
	paper.border_color=Color("819d89")
	panel.add_theme_stylebox_override("panel",paper)
	var row=column.get_parent()
	row.add_theme_constant_override("separation",22)
	picture=TextureRect.new()
	picture.name="SpeakerPortrait"
	picture.visible=portrait!=null
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	# Keep the standing art inside the frame from hair to shoes.
	picture.texture=portrait
	picture.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var frame=PanelContainer.new()
	frame.visible=portrait!=null
	var mat=preload("res://ButtonArt.gd").panel()
	mat.bg_color=Color("e4ebd6")
	mat.border_color=Color("c1d0b6")
	mat.shadow_size=0
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:mat.set_content_margin(side,5)
	frame.add_theme_stylebox_override("panel",mat)
	frame.add_child(picture)
	row.add_child(frame)
	row.move_child(frame,0)
	if portrait:
		var title:Label=column.get_child(0)
		var bold=FontVariation.new()
		bold.base_font=title.get_theme_font("font")
		bold.variation_embolden=.6
		title.add_theme_font_override("font",bold)
		title.add_theme_font_size_override("font_size",30)
		var divider=StyleBoxFlat.new()
		divider.bg_color=Color.TRANSPARENT
		divider.border_color=Color("dedbc5")
		divider.border_width_bottom=2
		divider.content_margin_bottom=10
		title.add_theme_stylebox_override("normal",divider)
		role=Label.new()
		role.name="SpeakerRole"
		role.add_theme_font_size_override("font_size",19)
		role.add_theme_color_override("font_color",Color("885021"))
		title.add_child(role)
		set_role(farm.Cast.ROLES.get(title.text,{"Akira":"Mayor","Shohei":"Apprentice smith","Taro":"Police officer","Seira":"General Store","Ren":"Bath attendant","Chanel":"Onsen host","David":"Courier","Renji":"Rancher","Midori":"Veterinarian","Nao":"Teacher","Sota":"Student","Rin":"Student","Jun":"Student"}.get(title.text,"")))
		body.add_theme_constant_override("line_spacing",7)
		body.add_theme_font_size_override("font_size",maxi(23,body.get_theme_font_size("font_size")))
	body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.max_lines_visible=3
	column.add_theme_constant_override("separation",10 if portrait else 4)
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
	body.resized.connect(schedule)
	column.minimum_size_changed.connect(schedule)
	column.child_entered_tree.connect(func(_child):schedule())
	get_viewport().size_changed.connect(schedule)
	schedule()

func set_role(text:String):
	if not role:return
	role.text=text
	role.position.y=10

func favorite(item:String):
	keepsake=HBoxContainer.new()
	keepsake.name="FavoriteGift"
	keepsake.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	keepsake.add_theme_constant_override("separation",10)
	var icon=TextureRect.new()
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture=preload("res://MenuTiles.gd").item_texture(item) if item in preload("res://ItemMoment.gd").REGIONS else preload("res://ActionArt.gd").symbol(2)
	icon.custom_minimum_size=Vector2(44,42)
	keepsake.add_child(icon)
	for text in ["Favorite gift",item]:
		var label=Label.new()
		label.text=text
		label.add_theme_font_size_override("font_size",21 if text==item else 18)
		label.add_theme_color_override("font_color",Color("24634b") if text==item else Color("71583d"))
		keepsake.add_child(label)
	pager.add_child(keepsake)
	pager.move_child(keepsake,0)

func page_button(caption:String,hint:String,action:Callable)->Button:
	var button=Button.new()
	button.text=caption
	button.tooltip_text=hint
	button.custom_minimum_size=Vector2(68 if caption=="‹" else 114,58)
	preload("res://ButtonArt.gd").apply(button,caption!="‹")
	button.add_theme_font_size_override("font_size",20)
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

# Use the label's shaped lines so the final word and punctuation always survive wrapping.
func reading_spans(capacity:int)->Array[Vector2i]:
	var spans:Array[Vector2i]=[]
	var total=maxi(1,body.get_line_count())
	for first in range(0,total,capacity):
		spans.append(Vector2i(first,mini(first+capacity,total)))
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
				node.custom_minimum_size=Vector2(0,58)
				node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var available=panel.get_parent().size
	var inset=farm.hud_insets(available)
	var width=minf(900 if picture.visible else 1000,available.x-inset.x-inset.z)
	var bottom=inset.w
	panel.anchor_left=.5
	panel.anchor_right=.5
	panel.offset_left=(-width+inset.x-inset.z)*.5
	panel.offset_right=(width+inset.x-inset.z)*.5
	picture.custom_minimum_size.x=clampf(width*.22,82,214) if picture.visible else 0.0
	var line_height=maxi(1,body.get_line_height()+body.get_theme_constant("line_spacing"))
	if role:
		var title:Label=column.get_child(0)
		role.position.x=title.get_theme_font("font").get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x+(52 if title.has_node("StatusHeart") else 22)
		role.visible=role.position.x+role.get_minimum_size().x<column.size.x
	var overhead=18+column.get_child(0).get_combined_minimum_size().y+58+column.get_theme_constant("separation")*2+5
	for extra in column.get_children():
		if extra is Control and extra.visible and extra not in [column.get_child(0),body,actions,pager]:
			overhead+=extra.get_combined_minimum_size().y+4
	var reply_height=0 if buttons.is_empty() else 74
	var wanted=overhead+maxi(1,body.get_line_count())*line_height+reply_height
	var ceiling=minf(392,available.y-inset.y-bottom-10)
	var height=minf(ceiling,maxf(wanted,322 if picture.visible else 238))
	panel.offset_top=-height-bottom
	panel.offset_bottom=-bottom
	var lines=maxi(1,floori((height-overhead)/line_height))
	var final_lines=maxi(0,floori((height-overhead-reply_height)/line_height))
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
	if keepsake:keepsake.visible=pages==1 and column.size.x>keepsake.get_minimum_size().x+140
	previous.visible=page>0
	next.visible=page<pages-1
	counter.visible=pages>1
	counter.text="%d / %d"%[page+1,pages]
	close.visible=not (actions.visible and buttons.any(func(b):return b.visible and b.text in ["Not now","Cancel","Finish tasting","Back"]))
	pager.visible=close.visible or previous.visible or next.visible
	# On a reading page, keep Next in the same right-thumb position.
	if next.get_index()!=pager.get_child_count()-1:pager.move_child(next,-1)

# Eye landmarks in the standing-portrait review sheet, relative to each figure's
# horizontal center and normalized from the same 188-unit reference height.
const EYES={
 "Emi":Vector4(-7,26,6,26),"Mika":Vector4(-9,38,6,34),"Seira":Vector4(-9,27,4,24),
 "Hana":Vector4(-5,34,8,30),"Aya":Vector4(-5,32,9,33),"Yuta":Vector4(-8,30,6,28),
 "Hiro":Vector4(-8,32,5,29),"Ken":Vector4(-2,24,10,27),"Shohei":Vector4(-9,24,2,22),
 "Jiro":Vector4(-10,26,3,24),"Gen":Vector4(-8,25,4,23),"Naomi":Vector4(-10,30,3,26),
 "Taro":Vector4(-9,29,3,27),"Yumi":Vector4(-7,35,6,32),"Kenta":Vector4(-12,35,2,31),
 "Keiko":Vector4(-5,26,7,27),"Rei":Vector4(-7,32,7,29),"Masao":Vector4(-9,30,3,27),
 "Ren":Vector4(-1,26,10,29),"Renji":Vector4(-10,26,2,24),"Midori":Vector4(-6,29,8,31),
 "Sachiko":Vector4(-3,34,11,31),"Chanel":Vector4(-6,30,6,26),"David":Vector4(-8,23,4,22),
 "Sota":Vector4(-12,54,11,54),"Rin":Vector4(-5,46,19,46),"Jun":Vector4(-13,48,10,48)
}
var face:ShaderMaterial
var speaking_time:=0.0
var blink_at:=2.0
func animate_face(person:String):
	if picture.texture==null or preload("res://PlayerComfort.gd").settings(farm).get("reduce_motion",false):return
	face=picture.material as ShaderMaterial
	if not face:
		face=ShaderMaterial.new()
		face.shader=preload("res://PortraitExpression.gdshader")
		picture.material=face
	if picture.texture is AtlasTexture:
		var atlas=picture.texture
		var rect=atlas.region
		var size=atlas.atlas.get_size()
		face.set_shader_parameter("portrait_region",Vector4(rect.position.x/size.x,rect.position.y/size.y,rect.size.x/size.x,rect.size.y/size.y))
	if EYES.has(person):
		var ref:Vector4=EYES[person]
		var aspect=float(picture.texture.get_height())/picture.texture.get_width()
		face.set_shader_parameter("eyes",Vector4(.5+aspect*ref.x/188,ref.y/188,.5+aspect*ref.z/188,ref.w/188))
		face.set_shader_parameter("eye_width",aspect*minf(8,(ref.z-ref.x)*.48)/188)
		blink_at=1.7+float(person.hash()%13)*.08

func _process(delta):
	if not face or not picture.is_visible_in_tree() or not farm.window_focused:return
	speaking_time+=delta
	if speaking_time>blink_at+.15:blink_at=speaking_time+3.1+.7*sin(speaking_time)
	face.set_shader_parameter("blink",1.0-smoothstep(.025,.105,absf(speaking_time-blink_at)))
	face.set_shader_parameter("breath",.0035*sin(speaking_time*2.8))

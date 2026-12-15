extends "res://FieldPage.gd"
const Story=preload("res://VillageTraditions.gd")
const Flags=preload("res://HarborFlags.gd")
const SHOOT="""<svg xmlns="http://www.w3.org/2000/svg" width="440" height="460" viewBox="0 0 440 460">
<defs><linearGradient id="a" x2=".9" y2=".4"><stop stop-color="#cadf68"/><stop offset=".67" stop-color="#87ab37"/><stop offset="1" stop-color="#477524"/></linearGradient><linearGradient id="b" x2=".6" y2="1"><stop stop-color="#467b3c"/><stop offset="1" stop-color="#1e5736"/></linearGradient></defs>
<ellipse cx="221" cy="222" rx="202" ry="196" fill="#efedd5"/>
<path d="M204 425Q238 309 206 119" stroke="#526e30" stroke-width="12" fill="none"/><path d="M204 425Q238 309 206 119" stroke="#96b751" stroke-width="6" fill="none"/>
<g fill="url(#b)" stroke="#29532a" stroke-width="3"><path d="M217 354C154 257 113 295 26 271Q57 389 217 354Z"/><path d="M215 386Q242 268 405 286Q324 395 215 386"/></g>
<g fill="url(#a)" stroke="#497327" stroke-width="3"><path d="M219 237C135 226 89 207 67 100C149 129 187 107 219 237Z"/><path d="M217 213C227 118 310 126 368 74Q368 185 217 213Z"/><path d="M211 166C203 120 153 95 206 22Q242 126 211 166Z"/></g>
<path fill="none" stroke="#edf2b0" stroke-width="3" d="M218 239L93 128M152 181L146 148M175 201L139 197M212 218L342 105M275 165L313 158M255 181L265 154M211 155L200 73M213 352L65 300M220 381L366 304"/>
<path d="M147 264H290" stroke="#a75a2c" stroke-linecap="round" stroke-width="5" stroke-dasharray="7 10"/><circle cx="220" cy="264" r="21" stroke="#ae6224" fill="#fffaf1" stroke-width="4"/><circle cx="220" cy="264" r="10" fill="#bf6925"/></svg>"""
var knots=0
func dialogue(f,who,a,b,answer,fn):
	if f.location=="farm" and who in ["Akira","Seira"]:
		if not is_instance_valid(f.farm_visitor):
			f.farm_visitor=preload("res://Npc.gd").new()
			f.add_child(f.farm_visitor)
			f.farm_visitor.setup(who,preload("res://CharacterArt.gd").walk(who))
		var visitor=f.farm_visitor
		visitor.position=f.safe_npc_point(f.player.position+Vector2(175,-30))
		visitor.z_index=5
		visitor.face_player(f.player.position)
		visitor.label.hide()
		f.update_walk(0,false,visitor.position-f.player.position)
	open(f,"")
	f.dialogue_panel.color=Color.TRANSPARENT
	for child in get_children():child.hide()
	var bg=Panel.new()
	bg.add_theme_stylebox_override("panel",style(PAPER,17))
	bg.position=Vector2(33,296)
	bg.size=Vector2(894,139)
	add_child(bg)
	portrait(who,40,126,175,301)
	label(who,222,303,430,32,26,PINE,true)
	var px=22 if preload("res://PlayerComfort.gd").settings(f).get("large_text",false) else 20
	label(a,222,339,680,38,px)
	label(b,222,377,494,47,px)
	button(answer+"  ›",717,369,193,54,fn,true,18)
func feast(f):
	dialogue(f,"Naomi","Akira’s already back for seconds.","One sip and he knew whose recipe it was.","How? ",Story.memory.bind(f))
	if f.player.visible:
		f.player.hide()
		tree_exiting.connect(f.player.show,CONNECT_ONE_SHOT)
	var scene=preload("res://SupperTable.gd").new()
	scene.farm=f
	add_child(scene)
	move_child(scene,0)
func memory(f):
	open(f,"Farm memories","The village supper")
	portrait("Seira",77,89,276,321)
	label("Seira",410,100,460,45,33,PINE,true)
	label("General Store",411,149,460,29,20,QUIET)
	rule(411,196,475,2)
	label("Our first village supper",410,203,488,52,26,PINE,true)
	label("“He tasted the apple. Your grandma grated one into every pot.”",411,260,468,74,22)
	button("Grandma’s turnip soup  ›",400,357,492,61,preload("res://RecipeBook.gd").detail.bind(f,"turnip_soup"),true)
	button("Done",36,357,132,61,f.close_dialogue)
func picking(f):
	open(f,"The first picking","Tea Farmhouse")
	var img=Image.new()
	img.load_svg_from_string(SHOOT)
	var shoot=TextureRect.new()
	shoot.texture=ImageTexture.create_from_image(img)
	shoot.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	shoot.position=Vector2(69,84)
	shoot.size=Vector2(275,286)
	add_child(shoot)
	portrait("Mika",360,102,167,246)
	label("Two leaves and a bud",538,135,400,56,27,PINE,true)
	label("Pinch the stem at the dot.\nLeave the big leaves to grow.",539,191,390,107,22)
	var spot=Button.new()
	spot.flat=true
	spot.accessibility_name="Pinch the stem"
	spot.position=Vector2(169,212)
	spot.size=Vector2(74,74)
	spot.pressed.connect(Story.pick.bind(f))
	add_child(spot)
	button("Pick the tip",647,355,272,60,Story.pick.bind(f),true)
	back(f.close_dialogue)
func flags(f,selected:int):
	open(f,"A new harbor flag","Western Harbor")
	label("Which flag will tell the crews that tea is ready?",37,85,860,48,23)
	for i in 3:
		var x=51+296*i
		var b=button(Story.FLAGS[i],x,145,264,186,Story.flags.bind(f,i),false,22)
		b.add_theme_stylebox_override("normal",style("d9e7cd" if i==selected else PAPER,16))
		b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		b.icon=Flags.texture(i)
		b.add_theme_constant_override("icon_max_width",178)
	button("Raise the flag",637,355,273,60,Story.raise_flag.bind(f,selected),true)
	back(f.close_dialogue)
func nets(f):
	open(f,"Mending nets","Harbor Homes")
	set_meta("net",true)
	surface.show_behind_parent=true
	portrait("Ken",512,93,161,272)
	label("Ken",687,104,210,42,29,PINE,true)
	label("Tap the loose ends to close the gaps.",687,158,228,88,21)
	back(f.close_dialogue)
	next_knot()
func next_knot():
	if knots==3:
		var f=farm
		f.close_dialogue()
		var c=f.make_modal("Mending nets")
		preload("res://InteriorLife.gd").participate(f,"Harbor Homes")
		c.add_child(f.make_button("Done",f.close_dialogue))
		return
	for node in get_children():
		if node.has_meta("knot"):node.hide();node.queue_free()
	var counter=label("%d of 3 knots"%knots,687,263,211,48,22,PINE,true)
	counter.set_meta("knot",true)
	var point=GAPS[knots]
	var spot=Button.new()
	spot.flat=true
	spot.size=Vector2(86,86)
	spot.position=point-spot.size/2
	spot.accessibility_name="Tie knot"
	spot.pressed.connect(tie)
	spot.set_meta("knot",true)
	add_child(spot)
	button("Tie knot",687,353,228,60,tie,true).set_meta("knot",true)
	queue_redraw()
func tie():
	knots+=1
	next_knot()
const GAPS=[Vector2(154,184),Vector2(382,260),Vector2(268,222)]
func _draw():
	if not has_meta("net"):return
	draw_rect(Rect2(35,101,462,236),Color("235865"))
	for i in 13:
		for j in 7:
			var p=Vector2(40+i*38,108+j*38)
			draw_circle(p,3,Color("ffebbd"))
			if i==12 or j==6:continue
			if GAPS.slice(knots).has(p):continue
			for k in [0,1]:
				draw_line(p+Vector2(38*k,0),p+Vector2(38*(1-k),38),Color("ebcc91"),2,true)
	if knots<3:
		draw_arc(GAPS[knots],30,0,TAU,48,Color("ffcd64"),4,true)
		draw_circle(GAPS[knots],8,Color("fff0c6"))

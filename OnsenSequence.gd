extends Control
# The ticket is settled once, before playback. The player body stays on the
# accessible floor for autosave, while its animated double follows the deck.
const GARDEN = preload("res://world/angled/OnsenGarden.gd")
const WALK_TIME = 1.55
const JUMP_TIME = .62
const SOAK_TIME = 2.6
const IN_TIME = WALK_TIME + JUMP_TIME
const OUT_TIME = IN_TIME + SOAK_TIME
const LANDED = OUT_TIME + JUMP_TIME
const DURATION = LANDED + WALK_TIME
var farm
var elapsed := 0.0
var original_pause := false
var restored := 0
var focus := Vector2.ZERO
var zoom_weight := 0.0
var origin := Vector2.ZERO
var route := PackedVector2Array()
var total := 0.0
var actor := Node2D.new()
var sprite := Sprite2D.new()
var waterline := Node2D.new()
var caption := Label.new()
var immersion := 0.0
var lift := 0.0

func begin(f, amount:int):
	farm=f
	restored=amount
	original_pause=f.paused_by_player
	f.close_dialogue()
	f.paused_by_player=true
	f.player.velocity=Vector2.ZERO
	f.polish.path.clear()
	f.joystick.reset_stick()
	f.hud.hide()
	f.farmer.hide()
	var layer=CanvasLayer.new()
	layer.layer=15
	f.add_child(layer)
	layer.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	origin=f.player.position-f.SHOP_ORIGIN
	route.append(origin)
	# Approach from the lounge or the east counter without crossing the garden.
	if origin.y>GARDEN.WALK.y or origin.x<470:route.append(GARDEN.WALK)
	else:route.append(Vector2(GARDEN.WALK.x,maxf(origin.y,GARDEN.LANDING.y)))
	route.append(GARDEN.LANDING)
	for i in range(1,route.size()):
		total+=(GARDEN.BASIS*(route[i]-route[i-1])).length()
	actor.z_index=3500
	f.add_child(actor)
	actor.draw.connect(draw_effects)
	sprite.texture=f.active_texture
	sprite.region_enabled=true
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	actor.add_child(sprite)
	# Draw the near lip of the ripple over the submerged part of the farmer.
	waterline.draw.connect(draw_waterline.bind(waterline))
	actor.add_child(waterline)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size",29)
	caption.add_theme_color_override("font_color",Color("fff4ce"))
	caption.add_theme_color_override("font_outline_color",Color("24473c"))
	caption.add_theme_constant_override("outline_size",7)
	caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	pose()

func _process(delta:float):
	if farm==null:return
	if not preload("res://FarmBuildings.gd").inside_onsen(farm):
		finish()
		return
	if not farm.window_focused:return
	elapsed+=delta
	if elapsed>=DURATION:
		finish()
		return
	pose()

func path_point(distance:float)->Vector2:
	for i in range(1,route.size()):
		var part=(GARDEN.BASIS*(route[i]-route[i-1])).length()
		if part>0 and distance<=part:return route[i-1].lerp(route[i],maxf(0,distance/part))
		distance-=part
	return GARDEN.LANDING

func pose():
	var p:Vector2=GARDEN.BATH
	var index:=1
	var mirror:=false
	lift=0
	immersion=0
	var calm:bool=farm.get_meta("calm_scenery",false)
	zoom_weight=smoothstep(0,WALK_TIME,elapsed)*(1-smoothstep(LANDED,DURATION,elapsed))
	if calm:zoom_weight=0
	focus=Vector2(372,228)
	if elapsed<WALK_TIME or elapsed>=LANDED:
		var back=elapsed>=LANDED
		var distance=total*clampf((DURATION-elapsed if back else elapsed)/WALK_TIME,0,1)
		p=path_point(distance)
		var dir=GARDEN.BASIS*(path_point(minf(total,distance+1))-path_point(maxf(0,distance-1)))
		if back:dir=-dir
		var side=absf(dir.x)>absf(dir.y)
		mirror=side and dir.x<0
		var row=3 if side else (2 if dir.y<0 else 0)
		index=row*4+(int(distance/12)%4 if total>10 else 1)
	elif elapsed<IN_TIME or elapsed>=OUT_TIME:
		var back=elapsed>=OUT_TIME
		var u=(elapsed-OUT_TIME if back else elapsed-WALK_TIME)/JUMP_TIME
		var t=1-u if back else u
		p=GARDEN.LANDING.lerp(GARDEN.BATH,t)
		lift=4*u*(1-u)*(12 if calm else 50)
		immersion=smoothstep(.79,1,t)
		mirror=not back
		index=14 if t<.8 else 1
	else:
		immersion=1
		if not calm:p.y+=sin((elapsed-IN_TIME)*3)*4
	actor.position=farm.SHOP_ORIGIN+p
	actor.transform=Transform2D(0,Vector2.ONE/GARDEN.BASIS.get_scale(),0,actor.position)
	var frame:Rect2=farm.walk_regions[index]
	var scale_factor:float=farm.front_scale*farm.perspective.INDOOR_FARMER_SCALE
	var offset:Vector2=farm.side_offsets[index]*scale_factor
	if mirror:offset.x*=-1
	sprite.flip_h=mirror
	sprite.scale=Vector2.ONE*scale_factor
	var cut=frame.size.y*.48*immersion
	offset.y+=cut*scale_factor*.5-lift
	frame.size.y-=cut
	sprite.region_rect=frame
	sprite.position=offset
	caption.text="Refreshed!  +%d HP" % restored if elapsed>=LANDED-.15 else ""
	caption.size=Vector2(size.x,45)
	caption.position=Vector2(0,size.y*.14)
	actor.queue_redraw()
	waterline.queue_redraw()

func draw_waterline(node:Node2D):
	if immersion<.98:return
	node.draw_set_transform(Vector2.ZERO,0,Vector2(1,.2))
	node.draw_arc(Vector2.ZERO,20,0,PI,24,Color("bffff5"),5,true)

func draw_effects():
	if immersion<.1:
		actor.draw_set_transform(Vector2.ZERO,0,Vector2(1,.32))
		actor.draw_circle(Vector2.ZERO,18-lift*.11,Color(0,0,0,.2))
		actor.draw_set_transform_matrix(Transform2D.IDENTITY)
	if elapsed>=IN_TIME and elapsed<OUT_TIME:
		var t=elapsed-IN_TIME
		for i in range(2):
			var r=fmod(t+i*.6,1.2)/1.2
			actor.draw_set_transform(Vector2.ZERO,0,Vector2(1,.3))
			actor.draw_arc(Vector2.ZERO,23+45*r,0,TAU,48,Color(1,1,1,.75*(1-r)),2,true)
		actor.draw_set_transform_matrix(Transform2D.IDENTITY)
	for start in [IN_TIME,OUT_TIME]:
		var t=(elapsed-start)/.45
		if t<0 or t>1:continue
		for i in range(10):
			var a=TAU*i/10
			var drop=Vector2(cos(a)*(20+32*t),sin(a)*10-(22+i%4*5)*4*t*(1-t))
			actor.draw_circle(drop,3*(1-t),Color("c5fff6"),true,-1,true)
	var glow=(elapsed-LANDED)/.95
	if glow>=0 and glow<1:
		for i in range(7):
			var star=Vector2(cos(3.8*i)*37,-20-55*glow-i*5)
			var arm=sin(glow*PI)*5
			for axis in [Vector2.UP,Vector2.RIGHT]:
				actor.draw_line(star-axis*arm,star+axis*arm,Color("ffeb84"),2,true)

func finish():
	if farm==null:return
	var f=farm
	farm=null
	actor.hide()
	actor.queue_free()
	f.onsen_sequence=null
	f.farmer.show()
	f.hud.show()
	f.paused_by_player=original_pause
	f.refresh_hud()
	f.say("Refreshed! +%d HP" % restored)
	get_parent().queue_free()

extends Node
# World-space decorations only. All interaction and depth anchors stay at ground level.
var farm
var chatting:Array=[]
var next_chat:=3.0
var chat_left:=0.0
var shop_phase:=-1
var active_keeper
var rain_gear=[]
var wind=[]
var boats=[]
var lights=[]
var elapsed:=0.0
var interval:=0.0
var evening:=false
var season:=-1
var queued:=-1
var freight:Node2D
var calm:=false
var last_step:=0.0
var glow:GradientTexture2D

func overlay(parent:Node2D,behind:bool=false)->Node2D:
	var node=Node2D.new()
	node.show_behind_parent=behind
	parent.add_child(node)
	return node

func setup(f):
	farm=f
	name="VillageDetails"
	glow=GradientTexture2D.new()
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(.5,.5)
	glow.fill_to=Vector2(.5,1)
	glow.gradient=Gradient.new()
	glow.gradient.colors=PackedColorArray([Color(1,.78,.3,.56),Color(1,.58,.14,0)])
	for sprite in get_tree().get_nodes_in_group(&"wind_foliage"):
		wind.append([sprite,sprite.transform,sprite.get_rect().size.y,sprite.global_position.x*.006])
	for sprite in get_tree().get_nodes_in_group(&"lit_buildings"):
		var base=overlay(sprite,true)
		base.draw.connect(shadow.bind(base,sprite.get_rect()))
		var trim=overlay(sprite)
		trim.draw.connect(facade.bind(trim,sprite.get_rect(),sprite.get_meta("overhead_building","")))
		lights.append(trim)
	for layer in f.perspective.layers:
		if layer.kind=="farm":
			var station=layer.get_node("ShippingStation")
			freight=overlay(station)
			freight.draw.connect(parcel.bind(station.get_rect()))
		if layer.kind=="harbor":
			for label in ["FishingBoat","Rowboat"]:
				var hull=layer.get_node(label)
				var sea=overlay(hull,true)
				sea.draw.connect(ripples.bind(sea,hull.get_rect()))
				boats.append([hull,hull.position,sea])
	var ground=overlay(f.player,true)
	ground.draw.connect(foot_shadow.bind(ground,Vector2(36,11)))
	for root in [f.town]+f.regions.values()+f.shops.values()+[f.get_node("FarmDog")]:
		for resident in root.get_children():
			if resident.get_script() not in [preload("res://Npc.gd"),preload("res://AmbientPet.gd")]:continue
			if resident.get_script()==preload("res://Npc.gd") and root==f.town:
				var umbrella=overlay(resident)
				umbrella.draw.connect(canopy.bind(umbrella))
				umbrella.set_meta("normal_name_y",resident.label.position.y)
				umbrella.hide()
				rain_gear.append(umbrella)
			var shade=overlay(resident,true)
			shade.draw.connect(foot_shadow.bind(shade,Vector2(35,10)))

func foot_shadow(node:Node2D,r:Vector2):
	for i in range(3):
		node.draw_set_transform(Vector2(1,1),0,r*(1.0-i*.21))
		node.draw_circle(Vector2.ZERO,1,Color(.16,.11,.06,.095))

func shadow(node:Node2D,rect:Rect2):
	for i in range(4):
		node.draw_set_transform(rect.position+rect.size*Vector2(.51,.974),0,rect.size*Vector2(.53-i*.014,.071-i*.009))
		node.draw_circle(Vector2.ZERO,1,Color(.17,.12,.05,.073))

func _process(delta):
	interval+=delta
	if interval<.066:return
	var step=interval
	interval=0
	calm=preload("res://PlayerComfort.gd").settings(farm).get("reduce_motion",false)
	farm.set_meta("calm_scenery",calm)
	if not calm and farm.window_focused and not farm.dialogue_open and not farm.paused_by_player and not farm.sleep_in_progress:
		elapsed+=minf(step,.12)
	farm.set_meta("breeze",elapsed)
	if farm.window_focused and not farm.paused_by_player and not farm.dialogue_open:
		update_village(step)
	if farm.inside_house or farm.location=="shop":return
	var visible_rect=farm.get_viewport().get_canvas_transform().affine_inverse()*farm.get_viewport_rect()
	visible_rect=visible_rect.grow(460)
	# Only move scenery while the clock is running, and once more to settle it.
	var animate=not is_equal_approx(last_step,0.0 if calm else elapsed)
	last_step=0.0 if calm else elapsed
	if animate:move_scenery(visible_rect)
	update_lights(visible_rect)

func move_scenery(visible_rect:Rect2):
	# Scenery can be unloaded between area visits.
	for i in range(wind.size()-1,-1,-1):
		var entry=wind[i]
		var s=entry[0]
		if not is_instance_valid(s):
			wind.remove_at(i)
			continue
		if not calm and (not s.is_visible_in_tree() or not visible_rect.has_point(s.global_position)):continue
		var base:Transform2D=entry[1]
		var sway=0.0 if calm else .013*sin(elapsed*1.48+entry[3])+.004*sin(elapsed*2.7+entry[3])
		var offset=base.x*(sway*entry[2])
		s.transform=Transform2D(base.x,base.y-offset/entry[2],base.origin+offset)
	for i in range(boats.size()):
		var b=boats[i]
		if not calm and not b[0].is_visible_in_tree():continue
		b[0].position=b[1]+Vector2(0,0 if calm else 3.6*sin(elapsed*1.85+i*2.2))
		b[2].queue_redraw()

func update_lights(visible_rect:Rect2):
	var night=farm.clock_minutes>=1080 or farm.clock_minutes<360
	var current=int((farm.day-1)/28)%4
	var changed=night!=evening or season!=current
	season=current;evening=night
	for trim in lights:
		if changed or (trim.get_parent().get_meta("overhead_building","") in ["Home","Fishing Shop"] and visible_rect.has_point(trim.global_position)):trim.queue_redraw()
	if farm.location=="farm":
		var count=farm.shipment_count()
		if count!=queued:
			queued=count
			freight.queue_redraw()

func ripples(node:Node2D,r:Rect2):
	var mid=r.position+r.size*Vector2(.5,.76)
	node.draw_set_transform(mid,0,Vector2(1,.55))
	node.draw_circle(Vector2(6,9),r.size.x*.45,Color(.02,.19,.24,.24))
	for i in range(2):
		var fade=fmod(elapsed*.41+i*.5,1.0) if not calm else i*.5
		node.draw_arc(Vector2.ZERO,r.size.x*(.53+fade*.21),.15,PI-.15,28,Color(.8,1,1,.62*(1-fade)),4,true)

func parcel(r:Rect2):
	if queued<=0:return
	var font=ThemeDB.fallback_font
	var text=str(queued)
	var center=r.position+r.size*Vector2(.81,.38)
	var size=55
	var width=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	freight.draw_circle(center,maxf(47,width*.5+13),Color("754221"),true,-1,true)
	freight.draw_circle(center,maxf(42,width*.5+8),Color("fff1b2"),true,-1,true)
	freight.draw_string(font,center+Vector2(-width*.5,19),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("254737"))

func facade(node:Node2D,r:Rect2,title:String):
	if title in ["Mine","Greenhouse"]:return
	if evening:
		for x in [.22,.78]:
			var center=r.position+r.size*Vector2(x,.72)
			node.draw_texture_rect(glow,Rect2(center-r.size*.19,r.size*.38),false)
	if not calm and title in ["Home","Fishing Shop"] and (season==3 or evening or farm.clock_minutes<540):
		var chimney=r.position+r.size*(Vector2(.79,.07) if title=="Home" else Vector2(.75,.05))
		for i in range(5):
			var t=fmod(elapsed*.29+i*.2,1.0)
			var p=chimney+r.size*Vector2(.11*t*t+.016*sin(t*8),-.28*t)
			node.draw_circle(p,r.size.x*(.018+t*.049),Color(.98,.94,.87,.52*(1-t)),true,-1,true)
	if title not in ["Town Hall","Store","Restaurant","School","Inn","Cafe"] or season<0:return
	var hues=[["f3a6a0","fff0d7"],["64c7b5","ffdc76"],["e08038","eaca58"],["dc6051","d7f2ed"]][season]
	for side in [0.0,1.0]:
		var a=r.position+r.size*Vector2(.06+.66*side,.53)
		var b=a+Vector2(r.size.x*.22,0)
		var cord=PackedVector2Array()
		for i in range(13):
			var t=i/12.0
			cord.append(a.lerp(b,t)+Vector2(0,sin(t*PI)*r.size.y*.03))
		node.draw_polyline(cord,Color("654129"),r.size.x*.009,true)
		for i in [2,6,10]:
			var w=r.size.x*.025
			var p=cord[i]
			node.draw_colored_polygon(PackedVector2Array([p-Vector2(w,0),p+Vector2(w,0),p+Vector2(0,2*w)]),Color(hues[0 if i==6 else 1]))

func canopy(node):
	# Hold the canopy behind the head, below the name tag.
	var top=Vector2(-14,-154)
	node.draw_line(top,Vector2(-46,-70),Color("744227"),5,true)
	var tones=["355e68","578e90","548387","336776"]
	var crest=top-Vector2(0,32)
	for i in range(4):
		var left=top+Vector2(-80+i*40,24)
		var right=left+Vector2(40,0)
		var edge=top+Vector2(-51+i*34,-17)
		var panel=PackedVector2Array([left,edge,crest,right] if i==0 else ([left,crest,edge,right] if i==3 else [left,crest,right]))
		node.draw_colored_polygon(panel,Color(tones[i]))
		node.draw_colored_polygon(PackedVector2Array([left,right,left+Vector2(20,5)]),Color(tones[i]))
		node.draw_line(left,crest,Color("9db9ae"),1.8,true)
	node.draw_circle(crest,5,Color("bd8951"))

func chatter(node):
	var p=Vector2(58,-136)
	node.draw_circle(p,22,Color("62472f"),true,-1,true)
	node.draw_circle(p,19,Color("fff3d6"),true,-1,true)
	node.draw_colored_polygon(PackedVector2Array([p+Vector2(-16,5),p+Vector2(-23,21),p+Vector2(-4,12)]),Color("fff3d6"))
	for x in [-9,0,9]:node.draw_circle(p+Vector2(x,0),3,Color("376352"),true,-1,true)

func update_village(step):
	var town=farm.location=="town" and not farm.festival_active and farm.active_scene.is_empty()
	for gear in rain_gear:
		var up=town and farm.is_rainy_day() and gear.get_parent().visible
		if up!=gear.visible:
			gear.visible=up
			gear.get_parent().label.position.y=-225 if up else gear.get_meta("normal_name_y")
	var shop=farm.shops.get(farm.shop_name) if farm.location=="shop" else null
	var keeper=shop.residents[0] if shop and not shop.residents.is_empty() and shop.SALES.has(shop.kind) else null
	if keeper!=active_keeper:
		if is_instance_valid(active_keeper):active_keeper.show_frame(0,1)
		active_keeper=keeper;shop_phase=-1
	if keeper and keeper.visible:
		var work=fmod(elapsed,8.0)
		var phase=0 if calm or keeper.global_position.distance_to(farm.player.position)<160 or work>2.6 else (1 if work<2 else 2)
		if phase!=shop_phase:
			shop_phase=phase
			if phase==0:keeper.show_frame(0,1)
			else:keeper.show_frame((1 if keeper.position.x>550 else 3) if phase==1 else 2,1)
	if not chatting.is_empty():
		chat_left-=step
		for pair in chatting:
			if not pair[0].visible or pair[0].global_position.distance_to(farm.player.position)<145:chat_left=0
		if chat_left<=0 or not town:
			for pair in chatting:
				pair[0].paused=false;pair[0].show_frame(pair[1],1);pair[2].queue_free()
			chatting.clear()
		else:
			chatting[0][2].visible=chat_left>1.6
			chatting[1][2].visible=chat_left<=1.6
		return
	if not town or farm.is_rainy_day() or calm:return
	next_chat-=step
	if next_chat>0:return
	next_chat=3
	for a in farm.town.npcs:
		if not a.visible or a.paused or a.global_position.distance_to(farm.player.position)<170:continue
		for b in farm.town.npcs:
			if a==b or not b.visible or b.paused or b.global_position.distance_to(farm.player.position)<170:continue
			var gap=a.position.distance_to(b.position)
			if gap<90 or gap>220 or not farm.town.route_edge_clear(a.position,b.position):continue
			for n in [a,b]:
				var cue=overlay(n)
				cue.draw.connect(chatter.bind(cue))
				cue.visible=n==a
				chatting.append([n,n.facing,cue])
				n.paused=true
				n.face_player(b.global_position if n==a else a.global_position)
			chat_left=3.2;next_chat=12
			return

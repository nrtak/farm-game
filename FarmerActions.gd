extends Node2D
# Work in screen-facing units, relative to the player's feet. Physics and save
# coordinates stay on the floor even when a pose leans past a crop or a pier.
var mode := ""
var phase := 0.0
var target := Vector2.ZERO
var side := 1.0
var calm := false
var meal_left := 0.0
var meal_origin := Vector2.ZERO
var pier

func meal(f):
	f.update_walk(0,false,Vector2.DOWN)
	meal_left=1.22
	meal_origin=f.player.position

func sync(f,delta:float,basis:Transform2D,indoor:bool):
	var next=""
	var work=f.resources
	if meal_left>0 and (f.player.position.distance_to(meal_origin)>3 or f.sleep_in_progress or f.fishing_active):meal_left=0
	if f.sleep_in_progress:
		var sleep=f.sleep_sequence
		if sleep.phase in [1,2,3,4,5]:
			next="sleep"
			var u=clampf(sleep.elapsed/sleep.DURATIONS[sleep.phase],0,1)
			phase=smoothstep(0,1,u) if sleep.phase==1 else (1-smoothstep(0,1,u) if sleep.phase==5 else 1.0)
	elif f.fishing_active and f.location=="harbor":
		next="fish"
		phase=f.fishing_elapsed
		target=basis*(pier.fishing_float()-pier.host.fishing_spot)
	elif work.action_time>0 and work.action_kind in ["water","harvest","seed"] and (f.location=="farm" or (f.location=="shop" and f.shop_name=="Greenhouse")) and not f.inside_house:
		next=work.action_kind
		phase=clampf(1-work.action_time/.65,0,1)
		target=basis*(work.target-f.player.position)
	elif meal_left>0 and not f.dialogue_open and not f.paused_by_player:
		next="eat"
		if f.window_focused:meal_left=maxf(0,meal_left-delta)
		phase=1-meal_left/1.22
	if mode!=next:
		mode=next
		visible=not mode.is_empty()
	if mode.is_empty():return
	calm=f.get_meta("calm_scenery",false)
	side=-1.0 if target.x<0 else 1.0
	var lean=0.0
	var bob=0.0
	var size=1.0 if indoor else .84
	match mode:
		"water","seed","harvest":
			var reach=sin(phase*PI)
			lean=side*reach*(.24 if mode=="harvest" else .15)
			bob=reach*(10 if mode=="harvest" else 4)
		"fish":
			lean=side*(-.14*sin(minf(phase/.36,1)*TAU)+.055*sin(phase*3))
			bob=sin(phase*4)*1.5
		"eat":
			bob=3*sin(phase*TAU*2)
		"sleep":
			lean=-.065*phase
			bob=phase*16
	if calm:lean=0;bob=0
	var pose=Transform2D(lean,Vector2(0,bob))
	f.farmer.transform=basis.affine_inverse()*pose*basis*f.farmer.transform
	if mode=="sleep":
		# Tuck the farmer into the actual painted quilt, keeping the head on the pillow.
		var region:Rect2=f.walk_regions[1]
		var tucked=region.size.y*.45*phase
		region.size.y-=tucked
		f.farmer.region_rect=region
		f.farmer.position-=f.farmer.transform.y*(tucked*.5)
	transform=basis.affine_inverse()*Transform2D(0,Vector2.ONE*size,0,Vector2.ZERO)
	target/=size
	queue_redraw()

func _draw():
	match mode:
		"water":water()
		"fish":cast()
		"sleep":quilt()
		"eat":bite()
		"harvest","seed":
			for i in range(5):
				var u=Vector2((i-2)*6,-sin(phase*PI)*(10+i%3*5))
				draw_circle(target+u,2.2,Color("f3d18c") if mode=="seed" else Color("9bc450"),true,-1,true)

func water():
	var pour=sin(phase*PI)
	var hand=Vector2(side*(18+pour*5),-28+pour*5)
	draw_set_transform(hand,.42*side*pour,Vector2(side,1))
	draw_arc(Vector2(-5,-2),6,0,TAU,20,Color("385554"),3,true)
	draw_line(Vector2(6,0),Vector2(25,-7),Color("324e50"),6,true)
	draw_line(Vector2(6,0),Vector2(25,-7),Color("88afac"),3,true)
	draw_rect(Rect2(-6,-9,19,17),Color("345851"))
	draw_rect(Rect2(-4,-7,15,13),Color("599d95"))
	draw_rect(Rect2(-4,-6,15,3),Color("a4d8c7"))
	draw_line(Vector2(24,-11),Vector2(27,-4),Color("dfba6c"),4,true)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var tip=hand+Vector2(side*26,-7).rotated(.42*side*pour)
	for i in range(8):
		var u=(phase*1.8-i*.105)
		if u<0 or u>1:continue
		var drop=tip.lerp(target+Vector2((i-4)*3,0),u)
		drop.y-=sin(u*PI)*5
		draw_line(drop,drop+Vector2(0,3),Color("c1f5ff"),2.2,true)
	if phase>.38:draw_arc(target,4+phase*10,0,PI,16,Color(.73,.93,1,1-phase),2,true)

func cast():
	var u=smoothstep(0,.47,phase)
	var grip=Vector2(side*13,-29)
	var bite_now=phase>=2
	var tug=sin(phase*12) if bite_now and not calm else 0.0
	var tip=grip+Vector2(side*(36 if calm else lerpf(-13,36,u)),-32-8*(1-u)+tug*3)
	var bob=tip.lerp(target,u)+Vector2(0,3*tug)
	draw_line(grip,tip,Color("563724"),4,true)
	draw_line(grip,tip,Color("edb970"),2,true)
	draw_circle(grip,4,Color("345166"))
	draw_line(tip,bob,Color("fffae0"),1.2,true)
	draw_circle(bob,5,Color("fff1cc"),true,-1,true)
	draw_circle(bob+Vector2(0,-2),3.5,Color("e45b38"),true,-1,true)
	if bite_now:draw_arc(bob,11+tug*2,0,TAU,32,Color("ffdc77"),1.8,true)

func quilt():
	if phase<.85:return
	var font=ThemeDB.fallback_font
	var at=Vector2(21,-56)
	draw_string_outline(font,at,"z Z",HORIZONTAL_ALIGNMENT_LEFT,-1,14,3,Color("5f4d39"))
	draw_string(font,at,"z Z",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("fff9dc"))

func bite():
	var lift=pow(sin(phase*TAU),2)
	var bowl=Vector2(0,-25-6*lift)
	draw_circle(bowl,10,Color("8e4333"))
	draw_arc(bowl,10,0,PI,24,Color("532e26"),1.7,true)
	draw_set_transform(bowl-Vector2(0,4),0,Vector2(1,.44))
	draw_circle(Vector2.ZERO,11,Color("ffe9c8"))
	draw_circle(Vector2(-4,-1),3,Color("78a64e"))
	draw_circle(Vector2(4,2),2.8,Color("dc8540"))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var tip=bowl+Vector2(2,-5-9*lift)
	for x in [0,3]:draw_line(tip,tip+Vector2(19,-6+x),Color("6b4129"),1.6,true)
	draw_circle(tip,2.6,Color("fff0cc"))

extends Node2D
var farm
var pictures={}
const factor=960.0/1748
func _draw():
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*factor)
	supper()
func box(x,y,w,h,c,r=16,edge="",th=2,shadow=0):
	var st=StyleBoxFlat.new()
	st.set_corner_radius_all(r)
	st.bg_color=Color(c)
	if edge!="":
		st.border_color=Color(edge)
		st.set_border_width_all(th)
	if shadow:
		st.shadow_size=shadow
		st.shadow_color=Color("2b1c0e52")
		st.shadow_offset=Vector2(0,5)
	draw_style_box(st,Rect2(x,y,w,h))
func ln(x,y,u,v,c="ddcfb4",w=2):
	draw_line(Vector2(x,y),Vector2(u,v),Color(c),w,true)
func dot(x,y,r,c):
	draw_circle(Vector2(x,y),r,Color(c),true,-1,true)
func oval(x,y,rx,ry,c):
	var pts=PackedVector2Array()
	for i in 72:pts.append(Vector2(x+rx*cos(TAU*i/72),y+ry*sin(TAU*i/72)))
	draw_colored_polygon(pts,Color(c))
func glow(x,y,r,intensity):
	for i in 24:
		dot(x,y,r*(1.0-i/25.0),Color(1,.64,.2,intensity*(.022+.001*i)))
func dusk():
	draw_rect(Rect2(-500,-500,2800,1805),Color("241e5088"))
	for j in range(-2,4):
		var start=704+j*532
		var last=Vector2(start,-6)
		for k in range(1,81):
			var u=k*.0125
			var point=Vector2(start+u*532,-6+u*14+sin(u*PI)*103+j*14)
			if k==1:last=Vector2(start,-6+j*14)
			draw_line(last,point,Color("3d3024"),4,true)
			last=point
			if k%10==5:
				var x=point.x
				var y=point.y+20
				ln(x,y-21,x,y-11,"392a1b",4)
				glow(x,y,59,.85)
				box(x-6,y-14,12,7,"69401c",2)
				oval(x,y,9,11,"ffbe53")
				oval(x,y,7,9,"fffab0")
func actor(k,x,y,h,row):
	var tx=preload("res://CharacterArt.gd").walk(k)
	pictures[k]=tx
	var n=preload("res://Npc.gd").new()
	n.prepare_walk_geometry(k,tx)
	var rect=n.regions[(3 if row==1 else row)*4+1]
	n.free()
	var w=rect.size.x*h/rect.size.y
	oval(x,y-1,w*.44,10,"35211955")
	draw_set_transform(Vector2(x,y)*factor,0,Vector2(-1 if row==1 else 1,1)*factor)
	draw_texture_rect_region(tx,Rect2(-w/2,-h,w,h),rect,Color("fff1d9"))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*factor)
func soup(x,y,r):
	oval(x,y+r*.50,r*.84,r*.24,"331b1c77")
	oval(x,y+r*.31,r*.56,r*.32,"352a25")
	oval(x,y,r,r*.59,"653726")
	oval(x,y-r*.15,r,r*.53,"ffe2b4")
	oval(x,y-r*.15,r*.89,r*.42,"b64d1e")
	oval(x,y-r*.12,r*.82,r*.35,"f4ac45")
	for d in [-1,1]:
		oval(x+r*.37*d,y-r*.12,r*.2,r*.14,"fff1b8")
		oval(x+r*.22*d,y-r*.09*d,r*.12,r*.075,"578440")
	for i in 2:
		var last=Vector2(x-6+i*10,y-r*.65)
		for j in 24:
			var z=Vector2(x-6+i*10+sin(j*.25+i)*3,y-r*.65-j*r*.043)
			draw_line(last,z,Color(1,.95,.86,(24-j)*.024),2.7,true)
			last=z
func supper():
	dusk()
	glow(1000,390,522,.35)
	actor("Akira",815,380,151,0)
	actor("Naomi",978,381,164,0)
	actor("Keiko",1143,376,147,0)
	actor("Seira",661,451,166,3)
	actor(farm.character_choice,1296,453,179,1)
	oval(987,475,313,37,"40232666")
	for x in [749,1181]:
		box(x,406,26,86,"7b391e",2,"4c261d",3)
		ln(x+5,421,x+5,481,"b57841",4)
	box(720,345,514,114,"975330",6,"532e1b",4)
	box(720,337,514,103,"d9964f",7,"5f301b",3)
	for i in 4:
		ln(724,344+i*24,1228,344+i*24,"a35c31",2)
		ln(724,347+i*24,1228,347+i*24,"ebb879",2)
	box(808,340,335,123,"f6dcaa",3)
	for j in 12:ln(815+29*j,341,815+29*j,461,"af3b2940",12)
	for j in 5:ln(808,349+25*j,1143,349+25*j,"aa3e2444",12)
	ln(808,441,1143,441,"8b442567",4)
	for x in [758,1195]:
		glow(x,368,91,1)
		oval(x,389,20,7,"754424")
		box(x-10,353,20,36,"fff4ba",4,"ae6c32",2)
		oval(x,346,6,11,"ffb436")
		oval(x,349,4,8,"fffed5")
	for x in [849,1102]:
		for y in [365,416]:soup(x,y,25)
	soup(975,356,24)
	oval(975,426,67,15,"41241b77")
	box(920,393,110,36,"2f423f",13,"342923",3)
	ln(908,401,1043,401,"3e392e",7)
	soup(975,399,53)

extends Node2D

# Centre (as a fraction of the facade), width and height of the actual lintel.
const MOUNTS={
	"Inn":[.58,.49,.14], "Restaurant":[.56,.55,.20], "Store":[.56,.60,.21], "Cafe":[.56,.49,.20],
	"Town Hall":[.55,.51,.12], "Library":[.53,.43,.18], "School":[.51,.45,.16], "Hospital":[.49,.41,.2],
	"Police":[.445,.53,.21], "Fire":[.39,.54,.21], "Carpenter":[.47,.55,.22], "Blacksmith":[.49,.55,.20],
	"Ranch":[.45,.44,.20], "Vet":[.48,.58,.22], "Home":[.57,.42,.106], "Barn":[.43,.40,.17],
	"Tea Farmhouse":[.665,.53,.21], "Fishing Shop":[.66,.54,.207], "Harbor Homes":[.605,.61,.218],
	"Onsen Resort":[.63,.54,.215], "Mountain Lodge":[.56,.54,.18], "Mine":[.385,.49,.104],
	"Shrine Residence":[.55,.56,.14], "Greenhouse":[.48,.56,.135]
}
const CLOTH={"Inn":"284c64","Restaurant":"822d35","Store":"355632","Cafe":"963b34",
	"Tea Farmhouse":"2a552e","Fishing Shop":"22436a","Harbor Homes":"22436a","Onsen Resort":"92332b"}
const FABRIC="""<svg xmlns="http://www.w3.org/2000/svg" width="216" height="82" viewBox="0 0 216 82">
<defs><linearGradient id="cloth"><stop stop-color="#14351e"/><stop offset=".065" stop-color="#497442"/><stop offset=".18" stop-color="#2a552e"/><stop offset=".48" stop-color="#37633b"/><stop offset=".77" stop-color="#26502b"/><stop offset=".93" stop-color="#42683b"/><stop offset="1" stop-color="#13321c"/></linearGradient><linearGradient id="bar" x2="0%" y2="100%"><stop stop-color="#653510"/><stop offset=".3" stop-color="#e8ae4e"/><stop offset=".64" stop-color="#884412"/><stop offset="1" stop-color="#482410"/></linearGradient><linearGradient id="shade" x2="0%" y2="100%"><stop stop-color="#101b0d" stop-opacity=".7"/><stop offset=".4" stop-color="#101b0d" stop-opacity="0"/><stop offset="1" stop-color="#132c16" stop-opacity=".22"/></linearGradient></defs>
<path fill="#2e1a0b" opacity=".6" d="M15 12H202L204 75Q110 85 12 75Z"/>
<rect x="2" y="5" width="212" height="8" rx="4" fill="url(#bar)" stroke="#512405" stroke-width="2"/>
<path d="M16 8L200 8L203 70Q105 80 12 70Z" stroke="#162a15" stroke-width="2" fill="url(#cloth)"/>
<path d="M16 8L200 8L203 70Q105 80 12 70Z" fill="url(#shade)"/>
<path stroke="#dfbc6a" stroke-width="1.25" fill="none" d="M19 15L16 66Q108 76 199 66L196 15"/>
<path d="M17 16Q48 27 87 12M199 16Q171 23 149 12" fill="#a4c274" opacity=".14"/>
<g fill="url(#cloth)" stroke="#1e341b" stroke-width="1"><rect x="16" y="2" width="11" height="14" rx="3"/><rect x="189" y="2" width="11" height="14" rx="3"/><rect x="102" y="2" width="12" height="14" rx="3"/></g>
%s</svg>"""
const LEAVES='<g fill="#f5d78b"><path d="M108 64Q91 62 89 48Q105 48 108 64M109 64Q110 48 128 46Q124 63 109 64Z"/><path d="M42 57L83 56V58ZM174 57L133 56V58Z"/></g><path d="M97 54L108 65L121 52" stroke="#45643c" fill="none"/>'
const WAVES='<path d="M46 57q10 8 20 0t20 0t20 0t20 0t20 0t20 0" fill="none" stroke="#ffe6ab" stroke-width="3"/>'
static var cloth_cache={}
var cloth:Texture2D
var caption:String
var facade:String
var face:Rect2
var radius:float
var walker:Node2D
var nearby:=false
var sign_area:Rect2
var scale_factor:float
var advance:float
static var lettering:FontVariation

static func attach(sprite:Sprite2D,title:String,player:Node2D,foot:Vector2,reach:float):
	var marker=new()
	var bounds:Rect2=sprite.global_transform*sprite.get_rect()
	marker.caption="Library" if title=="Archive" else title
	marker.facade=sprite.get_meta("overhead_building",title)
	marker.radius=reach
	marker.walker=player
	marker.face=Rect2(bounds.position-foot,bounds.size)
	if lettering==null:
		lettering=FontVariation.new()
		lettering.base_font=ThemeDB.fallback_font
		lettering.variation_embolden=.45
	sprite.add_child(marker)
	marker.global_transform=Transform2D(0,foot)
	marker.layout_sign()
	return bounds

func layout_sign():
	var m=MOUNTS.get(facade,[.5,.52,.15])
	sign_area.size=face.size*Vector2(m[1],m[2])
	sign_area.position=face.position+face.size*Vector2(.5,m[0])-sign_area.size*.5
	advance=lettering.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,32).x
	scale_factor=minf((sign_area.size.x*.76)/advance,sign_area.size.y*.48/32)
	if CLOTH.has(facade):
		var dye=Color(CLOTH[facade])
		if not cloth_cache.has(dye):
			var pattern=LEAVES if facade=="Tea Farmhouse" else WAVES if facade in ["Fishing Shop","Harbor Homes"] else '<path d="M68 57H99M117 57H148M102 57L108 52L114 57L108 62Z" fill="#ffe8af" stroke="#ffe8af"/>'
			var fabric=FABRIC.replace("%s",pattern)
			for tone in ["14351e","497442","2a552e","37633b","26502b","42683b","13321c"]:
				var v=Color(tone).v-.333
				fabric=fabric.replace(tone,(dye.lightened(v) if v>0 else dye.darkened(-v)).to_html(false))
			var img=Image.new()
			img.load_svg_from_string(fabric,2.0)
			img.generate_mipmaps()
			cloth_cache[dye]=ImageTexture.create_from_image(img)
		cloth=cloth_cache[dye]
	add_to_group(&"door_nameboards")

func _process(_delta):
	if not is_visible_in_tree() or not is_instance_valid(walker):return
	var close=global_position.distance_squared_to(walker.global_position)<pow(radius*3.2,2)
	if close!=nearby:
		nearby=close
		queue_redraw()

func _draw():
	if nearby:
		var rim=PackedVector2Array()
		for i in range(33):rim.append(Vector2.from_angle(PI*i/32)*radius)
		draw_colored_polygon(rim,Color(.98,.85,.48,.22))
		draw_polyline(rim,Color(.25,.21,.14,.85),radius*.085,true)
		draw_polyline(rim,Color("ffe2a1"),radius*.045,true)
	# Ground the facade without darkening the stairs.
	for side in [-1,1]:
		draw_set_transform(face.end+Vector2(face.size.x*(side*.35-.5),-3),0,Vector2(1,.14))
		draw_circle(Vector2.ZERO,face.size.x*.19,Color("3d260e31"))
	draw_set_transform(Vector2.ZERO)
	var middle=sign_area.get_center()
	if cloth:
		draw_texture_rect(cloth,sign_area,false)
		middle.y-=sign_area.size.y*.105
	else:
		var shade={"Police":"27496a","Fire":"883226","Hospital":"2d624d","Town Hall":"345a53","School":"425a70","Vet":"386959"}.get(facade,"673e24")
		var st=StyleBoxFlat.new()
		st.bg_color=Color(shade)
		st.border_color=Color("b68043")
		st.set_border_width_all(2)
		st.set_corner_radius_all(5)
		st.shadow_color=Color("32180599")
		st.shadow_size=3
		st.shadow_offset=Vector2(0,2)
		draw_style_box(st,sign_area)
		for end in [sign_area.position.x+5,sign_area.end.x-5]:
			draw_circle(Vector2(end,middle.y),1.35,Color("f5c774"))
	draw_set_transform(middle,0,Vector2.ONE*scale_factor)
	var baseline=Vector2(-advance*.5,(lettering.get_ascent(32)-lettering.get_descent(32))*.5)
	draw_string_outline(lettering,baseline,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,32,3,Color("382212"))
	draw_string(lettering,baseline,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,32,Color("fff0ca"))

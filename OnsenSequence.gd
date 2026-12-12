extends Control
var farm
var elapsed:=0.0
var basin:ColorRect
var sprite:Sprite2D
var caption:Label
var original_pause:=false
var full_region:=Rect2()
func begin(f) -> void:
 farm=f
 original_pause=f.paused_by_player
 f.close_dialogue()
 f.paused_by_player=true
 f.player.velocity=Vector2.ZERO
 f.polish.path.clear()
 f.joystick.reset_stick()
 var layer:=CanvasLayer.new();layer.layer=15;f.add_child(layer);layer.add_child(self)
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter=Control.MOUSE_FILTER_STOP
 f.update_walk(0,false,Vector2.DOWN)
 basin=ColorRect.new()
 basin.material=preload("res://world/angled/OnsenWater.tres")
 basin.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(basin)
 sprite=Sprite2D.new();sprite.texture=f.farmer.texture;sprite.region_enabled=true;sprite.region_rect=f.farmer.region_rect
 full_region=sprite.region_rect
 sprite.scale=Vector2.ONE*(125.0/maxf(1,sprite.region_rect.size.y));add_child(sprite)
 caption=Label.new();caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;caption.add_theme_font_size_override("font_size",26);add_child(caption)
func _process(delta:float) -> void:
 if farm==null or not farm.window_focused: return
 elapsed+=delta
 var center:=size/2
 var width=minf(size.x*.84,740)
 basin.size=Vector2(width,minf(size.y*.51,width*.4))
 basin.position=center-basin.size*.5
 var start:=center+Vector2(-basin.size.x*.5-15,0)
 var pool:=center+Vector2(0,30)
 if elapsed<.8:
  var t:=elapsed/.8;sprite.position=start.lerp(pool,t)-Vector2(0,sin(t*PI)*75)
  caption.text="Into the warm springâ€¦"
 elif elapsed<2.8:
  sprite.region_rect=Rect2(full_region.position,Vector2(full_region.size.x,full_region.size.y*.52))
  sprite.position=pool+Vector2(0,-22+sin(elapsed*3)*3);caption.text="A peaceful soak   +35 HP"
 else:
  sprite.region_rect=full_region;sprite.self_modulate=Color.WHITE
  var t:=clampf((elapsed-2.8)/.8,0,1);sprite.position=pool.lerp(start,t)-Vector2(0,sin(t*PI)*65)
  caption.text="Refreshed and ready!"
 caption.position=Vector2(20,center.y+135);caption.size=Vector2(size.x-40,50)
 queue_redraw()
 if elapsed>=4.1: finish()
func finish() -> void:
 if farm==null: return
 farm.paused_by_player=original_pause
 farm.refresh_hud();farm.say("Refreshed! Health restored. Enjoy the rest of your day.")
 farm=null
 get_parent().queue_free()
func _draw() -> void:
 var c:=size/2
 draw_rect(Rect2(Vector2.ZERO,size),Color("405b49"))
 for x in range(0,int(size.x),60): draw_line(Vector2(x,c.y+115),Vector2(x,size.y),Color("536e57"),2)
 # The waterline keeps the body immersed during the soak.
 if elapsed>=.8 and elapsed<2.8:
  sprite.self_modulate=Color(1,1,1,.85)

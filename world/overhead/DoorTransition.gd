extends CanvasLayer
# Keep room changes synchronous for movement and saves. Only presentation fades.
const OUT_TIME=.10
const HOLD_TIME=.035
const IN_TIME=.20
const DURATION=OUT_TIME+HOLD_TIME+IN_TIME
var previous_scene=""
var elapsed=DURATION
var old_frame:Texture2D
var old_view:TextureRect
var shade:ColorRect
func _ready():
 layer=90
 old_view=TextureRect.new();old_view.mouse_filter=Control.MOUSE_FILTER_IGNORE
 old_view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;old_view.stretch_mode=TextureRect.STRETCH_SCALE
 add_child(old_view)
 shade=ColorRect.new();shade.color=Color("253831");shade.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(shade)
 old_view.hide();shade.hide()
func observe(scene:String,allow:bool=true):
 if previous_scene==scene:return
 var change=not previous_scene.is_empty() and (previous_scene.begins_with("inside:") or scene.begins_with("inside:"))
 previous_scene=scene
 if change and allow:begin()
func begin():
 # On a scene-change process tick, the viewport still holds the last rendered
 # frame. Cover the new scene until that frame has faded completely.
 old_frame=null
 if DisplayServer.get_name()!="headless" and Engine.get_frames_drawn()>2:
  var image=get_viewport().get_texture().get_image()
  if image!=null and not image.is_empty():old_frame=ImageTexture.create_from_image(image)
 elapsed=0.0;update_veil()
func _process(delta):
 elapsed=minf(DURATION,elapsed+delta);update_veil()
func update_veil():
 if old_view==null:return
 var size=get_viewport().get_visible_rect().size
 old_view.size=size;shade.size=size
 var active=elapsed<DURATION
 old_view.visible=active and elapsed<OUT_TIME and old_frame!=null
 old_view.texture=old_frame if old_view.visible else null
 shade.visible=active
 if not active:old_frame=null;return
 var alpha=smoothstep(0.0,OUT_TIME,elapsed) if elapsed<OUT_TIME else 1.0-smoothstep(OUT_TIME+HOLD_TIME,DURATION,elapsed)
 # Headless runs have no captured frame. The same finite timing still applies.
 if old_frame==null and elapsed<OUT_TIME:alpha=1.0
 shade.color.a=alpha

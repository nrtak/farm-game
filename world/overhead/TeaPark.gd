extends RefCounted

const WEST_SEAT := Vector2(609,1295)
const EAST_SEAT := Vector2(1095,1355)
const BENCH_SIZE := Vector2(150,35)
const BENCHES := [Rect2(WEST_SEAT-Vector2(75,35),BENCH_SIZE),Rect2(EAST_SEAT-Vector2(75,35),BENCH_SIZE)]

# Flat, spaced stones lead to the front of each seat and circle the open lawn.
static func draw_walk(canvas:CanvasItem,origin:Vector2):
 var fork=Vector2(858,1225)
 var west=WEST_SEAT+Vector2(0,53)
 var east=EAST_SEAT+Vector2(0,53)
 var lower=Vector2(848,1510)
 var curves=[
  [fork,Vector2(794,1240),Vector2(696,1343),west],
  [west,Vector2(644,1447),Vector2(741,1505),lower],
  [lower,Vector2(947,1517),Vector2(1055,1476),east],
  [east,Vector2(1030,1402),Vector2(964,1250),fork]]
 var rng=RandomNumberGenerator.new()
 rng.seed=392
 for curve in curves:
  var count=roundi((curve[0].distance_to(curve[1])+curve[1].distance_to(curve[2])+curve[2].distance_to(curve[3]))/46.0)
  for i in range(count):
   var u=float(i)/count
   var tangent=curve[0].bezier_derivative(curve[1],curve[2],curve[3],u).normalized()
   var normal=tangent.orthogonal()
   var center=origin+curve[0].bezier_interpolate(curve[1],curve[2],curve[3],u)+normal*rng.randf_range(-4,4)
   var stones=PackedVector2Array()
   var length=rng.randf_range(12,18)
   var width=rng.randf_range(13,22)
   for j in range(8):
    var angle=TAU*j/8+rng.randf_range(-.09,.09)
    stones.append(center+tangent*cos(angle)*length*rng.randf_range(.82,1.14)+normal*sin(angle)*width*rng.randf_range(.85,1.12))
   var shadow=stones.duplicate()
   for j in range(shadow.size()):shadow[j]+=Vector2(1,3)
   canvas.draw_colored_polygon(shadow,Color(.29,.26,.17,.52))
   var tone=rng.randf_range(.72,.92)
   preload("res://world/painted/PaintedArt.gd").fill(canvas,stones,"material-stone-floor",420,Color(tone*.94,tone*.98,tone*.89))
   if i%3!=1:
    var chip=center+normal*(width+3)*(-1 if i%2==0 else 1)+tangent*5
    canvas.draw_colored_polygon(PackedVector2Array([chip-tangent*4,chip+normal*2,chip+tangent*3,chip-normal*2]),Color(.62,.59,.45,.82))

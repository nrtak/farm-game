extends RefCounted
# Furniture rectangles are shared by rendering and collision; the corridor stays clear.
const STORAGE=Rect2(940,245,145,80)
const LINEN=Rect2(940,665,145,40)
const PANTRY=Rect2(1160,245,145,80)
const STOVE=Rect2(1160,370,140,45)
static func solids(level:int) -> Array:
 var result:Array=[]
 if level>=1: result.append_array([STORAGE,LINEN])
 if level>=2: result.append_array([PANTRY,STOVE])
 return result

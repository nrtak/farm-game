extends RefCounted
const FENCES={"harbor":[Rect2(785,170,40,8),Rect2(1205,170,60,8),Rect2(1370,170,55,8)]}
static func rects(area:String)->Array:return FENCES.get(area,[])

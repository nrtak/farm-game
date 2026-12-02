extends RefCounted
const FENCES={"harbor":[Rect2(785,170,40,8),Rect2(915,170,40,8),Rect2(1205,170,220,8)]}
static func rects(area:String)->Array:return FENCES.get(area,[])

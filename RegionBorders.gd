extends RefCounted
const FENCES={}
static func rects(area:String)->Array:return FENCES.get(area,[])

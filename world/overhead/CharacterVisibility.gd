extends RefCounted
# Reveal only the covered person's body, rather than fading an entire building.
const MAX_PEOPLE=8
const REVEAL=preload("res://world/overhead/CharacterReveal.gdshader")
var applied:Dictionary={}

static func effective_depth(item:CanvasItem)->int:
	var value=item.z_index
	if item.z_as_relative and item.get_parent() is CanvasItem:value+=effective_depth(item.get_parent())
	return clampi(value,-4096,4096)

static func body(sprite:Sprite2D,basis:Transform2D)->Dictionary:
	return {"bounds":(basis*sprite.global_transform)*sprite.get_rect(),"depth":effective_depth(sprite)}

static func regions_for(sprite:Sprite2D,people:Array,basis:Transform2D)->PackedVector4Array:
	var result=PackedVector4Array()
	var bounds=(basis*sprite.global_transform)*sprite.get_rect()
	var depth=effective_depth(sprite)
	for person in people:
		if depth<=person.depth:continue
		var region:Rect2=person.bounds.grow(4)
		if person.get("farmer",false) and sprite.has_meta("overhead_building"):
			region=region.grow_individual(7,2,7,14)
		if not bounds.intersects(region):continue
		var center=region.get_center();var radius=region.size*.5
		result.append(Vector4(center.x,center.y,radius.x,radius.y))
		if result.size()==MAX_PEOPLE:break
	return result

func update(farm,actors:Array,candidates:Array):
	var basis=farm.perspective.presentation_basis()
	var people:Array=[]
	if farm.player.is_visible_in_tree() and not farm.sleep_in_progress:
		var farmer=body(farm.farmer,basis)
		farmer.farmer=true
		people.append(farmer)
	for actor in actors:
		if actor.get_script()==preload("res://Npc.gd") and actor.is_visible_in_tree() and is_instance_valid(actor.sprite):people.append(body(actor.sprite,basis))
		if actor.get_script()==preload("res://AmbientPet.gd") and actor.is_visible_in_tree() and is_instance_valid(actor.shiba_sprite):people.append(body(actor.shiba_sprite,basis))
	var active:Dictionary={}
	for sprite in candidates:
		if not is_instance_valid(sprite) or not sprite.is_visible_in_tree():continue
		var regions=regions_for(sprite,people,basis)
		if regions.is_empty():continue
		if not applied.has(sprite):
			var reveal=ShaderMaterial.new();reveal.shader=REVEAL
			applied[sprite]={"material":sprite.material,"inherit":sprite.use_parent_material,"reveal":reveal}
			sprite_material(sprite,reveal)
		var material:ShaderMaterial=applied[sprite].reveal
		material.set_shader_parameter("person_count",regions.size())
		regions.resize(MAX_PEOPLE)
		material.set_shader_parameter("people",regions)
		material.set_shader_parameter("season",0.0 if farm.inside_house or farm.location=="shop" else float(int((farm.day-1)/28)%4))
		active[sprite]=true
	for sprite in applied.keys():
		if active.has(sprite):continue
		if is_instance_valid(sprite):
			sprite.material=applied[sprite].material;sprite.use_parent_material=applied[sprite].inherit
		applied.erase(sprite)

func sprite_material(sprite:Sprite2D,material:ShaderMaterial):
	sprite.use_parent_material=false;sprite.material=material

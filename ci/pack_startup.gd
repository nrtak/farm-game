extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	assert(FileAccess.file_exists("res://data/map_habitats.json"),"CPU habitat data must be in the exported pack")
	var game=load("res://Main.tscn").instantiate()
	root.add_child(game)
	for frame in range(90): await process_frame
	assert(game.choosing_character,"Fresh exported launch reaches farmer selection")
	game.choose_character("boy")
	assert(game.perspective.layers.size()==game.shops.size()+game.regions.size()+3,"Every map and interior has its new presentation layer")
	for art in ["landmarks","furniture"]:
		assert(load("res://world/angled/"+art+".png")!=null,"New world artwork packaged: "+art)
	assert(game.regions.mountain.background.resource_path.ends_with("map-mountain-open-v2.png"))
	assert(game.regions.harbor.background.resource_path.ends_with("map-harbor-open-v2.png"))
	assert(game.regions.tea.background.resource_path.ends_with("map-tea-open-v2.png"))
	for name in preload("res://CharacterArt.gd").PORTRAITS:
		assert(preload("res://CharacterArt.gd").portrait(name)!=null,"Portrait exported: "+name)
	for room in preload("res://InteriorArtwork.gd").ROOMS:
		assert(preload("res://InteriorArtwork.gd").texture(room)!=null,"Interior exported: "+room)
	for room in preload("res://TownInteriorLayout.gd").FURNITURE:
		assert(preload("res://InteriorArtwork.gd").texture(room).resource_path.ends_with("-v3.png"),"Latest town interior exported: "+room)
	assert(preload("res://RanchServices.gd").ART!=null,"Ranch and vet artwork exported")
	assert(game.shops.has("Ranch") and game.shops.has("Veterinarian"))
	assert(game.regions.waterfall.background!=null,"Waterfall art exported")
	assert(game.regions.waterfall.is_walkable(Vector2(800,700)))
	for theme in ["farm","town","nature","interior","night","rain","falls"]:
		assert(game.sound.loop_stream("res://assets/audio/music-"+theme+".wav")!=null,"Music exported: "+theme)
	assert(load("res://world/town/perimeter-shops-atlas.png")!=null,"Town frontage artwork exported")
	assert(load("res://assets/inventory-painted-atlas.png")!=null,"Painted inventory artwork exported")
	for art in ["farmhouse-single-door","furniture-east-v1","seasonal-crops","service-furniture","tidepool-cove-v1"]:
		assert(load("res://world/angled/"+art+".png")!=null,"Build 302 artwork exported: "+art)
	assert(game.CROPS.size()==19,"Seasonal crop catalog exported")
	game.interior_progress.story={"intro":true}
	game.enter_shop("Tea Processing Shed",true)
	game.tea_leaves=1
	preload("res://TeaTasting.gd").open(game)
	preload("res://TeaTasting.gd").serve(game,0,0)
	assert(game.tea_leaves==0 and game.interior_progress.tasting_day==1)
	game.close_dialogue()
	game.clock_minutes=780
	game.enter_shop("Café",true)
	preload("res://TownActivities.gd").accept_delivery(game)
	assert(game.interior_progress.cafe_delivery.status=="accepted")
	game.set_location(true,game.ROOM_ORIGIN+game.interior.BED_APPROACH)
	game.offer_sleep()
	game.sleep_until_morning()
	game.sleep_sequence.set_process(false)
	for duration in game.sleep_sequence.DURATIONS: game.sleep_sequence.step(duration)
	assert(game.day==2 and not game.sleep_in_progress)
	game.set_character("girl")
	game.save_game(false)
	game.queue_free()
	await process_frame
	var restored=load("res://Main.tscn").instantiate()
	root.add_child(restored)
	for frame in range(90): await process_frame
	assert(restored.interior_progress.cafe_delivery.status=="accepted","New request survives exported save/relaunch")
	assert(restored.day==2 and restored.character_choice=="girl")
	assert(restored.interior_progress.tasting_day==1 and restored.interior_progress.tasting_notes.Mika=="Fresh green")
	restored.queue_free()
	await process_frame
	var valley=load("res://world/river_valley/RiverValley.tscn").instantiate()
	root.add_child(valley)
	await process_frame
	assert(valley.playing and valley.facades.has("Home") and valley.bridge_decks.size()==3,"River Valley map, navigation and art load from the exported pack")
	valley.toggle_map()
	assert(valley.action.visible and valley.action.text=="Return to main farm")
	print("PASS: exported farm startup, saved relaunch and River Valley map")
	quit()

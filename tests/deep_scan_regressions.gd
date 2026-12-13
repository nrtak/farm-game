extends SceneTree
func _initialize():call_deferred("run")
func run():
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue()
 f.interior_progress.story={"intro":true}
 f.set_location(false,f.plots[0].position)
 f.window_focused=true
 for interruption in [MainLoop.NOTIFICATION_APPLICATION_PAUSED,MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT]:
  f.nearest=0;f.select_tool(0)
  f.action_button.button_down.emit()
  assert(f.repeating_tool==0,"Holding Plant starts repeat mode")
  f.propagate_notification(interruption)
  f.propagate_notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
  f.propagate_notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
  assert(f.repeating_tool==-1,"App interruptions release held tools even without a frame in the background")
  f.action_button.button_up.emit();f.press_action_button()
  assert(f.plots[0].stage==0,"A delayed release must not spend a seed")
  f.polish.plan(f.plots[1].position)
  assert(not f.polish.path.is_empty())
  f.polish.harvest_target=1
  f.propagate_notification(interruption)
  f.propagate_notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
  f.propagate_notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
  assert(f.polish.path.is_empty() and f.polish.harvest_target==-1,"An interrupted walk must not resume or harvest")
 f.action_button.button_down.emit();f.action_button.button_up.emit();f.press_action_button()
 assert(f.plots[0].stage==1,"A new tap works after resuming")
 f.plots[0].stage=2;f.plots[0].crop="Potato";f.save_game(false)
 var saved=f.read_saved_json(f.SAVE_FILE)
 saved.plots.resize(1)
 var file=FileAccess.open(f.SAVE_FILE,FileAccess.WRITE);file.store_string(JSON.stringify(saved));file.close()
 f.plots[0].stage=3;f.plots[50].stage=3;f.plots[50].crop="Strawberry"
 f.load_game()
 assert(f.plots[0].stage==2 and f.plots[0].crop=="Potato","Saved crops restore by stable index")
 assert(f.plots[50].stage==0 and f.plots[50].growth==0,"Beds absent from a legacy save cannot inherit unsaved crops")
 f.interior_progress.home=2;f.enter_house();f.open_storage()
 assert(f.dialogue_text.text.contains(str(f.storage_limit())),"Storage displays upgraded capacity")
 f.queue_free();await create_timer(.2).timeout
 print("PASS: interrupted tools and walking reset, fresh taps work, legacy crop reload replaces unsaved beds and storage UI matches upgraded capacity")
 quit()

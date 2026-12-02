extends SceneTree
func _initialize():call_deferred("run")
func run():
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.window_focused=true;f.interior_progress.story={"intro":true};f.clock_minutes=780
 f.sound.set_process(false)
 var prefs=f.sound.preferences(f);prefs.effects_volume=1.0;prefs.footstep_volume=1.0
 f.travel_to("farm",f.plots[0].position,false);f.running=false;f.sound.step_cooldown=0
 f.sound.walked(80);assert(f.sound.step_count==1 and f.sound.last_step_surface=="dirt")
 var first=f.sound.steps.stream.resource_path
 f.sound.walked(500);assert(f.sound.step_count==1,"Distance spikes cannot create a burst of footsteps")
 f.sound._process(.4);f.sound.walked(80)
 assert(f.sound.steps.stream.resource_path!=first,"Neighboring steps use different recordings")
 assert(f.sound.steps.pitch_scale>=.98 and f.sound.steps.pitch_scale<=1.02,"Natural pitch avoids the old slowed-down ringing")
 f.sound.walked(0);assert(f.sound.distance==0,"Stopping clears unfinished stride")
 var before=f.sound.step_count;f.running=true
 for i in range(240):f.sound._process(1.0/120);f.sound.walked(420.0/120)
 assert(f.sound.step_count-before>=4 and f.sound.step_count-before<=8,"Running stays below four footfalls per second")
 for field in ["window_focused","paused_by_player"]:
  var previous=f.get(field);f.set(field,field=="paused_by_player");before=f.sound.step_count;f.sound.step_cooldown=0;f.sound.walked(200)
  assert(f.sound.step_count==before,"No footfalls while paused or unfocused");f.set(field,previous)
 prefs.footstep_volume=0;before=f.sound.step_count;f.sound.walked(200);assert(f.sound.step_count==before)
 prefs.footstep_volume=1
 f.enter_house();assert(f.sound.footstep_surface()=="wood")
 f.enter_shop("Clinic",true);assert(f.sound.footstep_surface()=="stone")
 f.travel_to("harbor",Vector2(1000,650),false);assert(f.sound.footstep_surface()=="sand")
 f.player.position=f.REGION_ORIGINS.harbor+Vector2(600,300);assert(f.sound.footstep_surface()=="wood","Harbor boardwalk uses wood, not sand")
 f.travel_to("town",f.town.G.project(f.town.G.rect(f.town.data.plaza).get_center()),false);assert(f.sound.footstep_surface()=="grass","The festival lawn uses grass footsteps")
 f.travel_to("town",f.town.G.project(Vector2(1300,970)),false);assert(f.sound.footstep_surface()=="stone","The main street uses stone footsteps")
 for surface in ["grass","dirt","wood","stone","sand"]:
  for variant in range(1,4):
   var stream=load("res://assets/audio/sfx-step-"+surface+"-"+str(variant)+".wav")
   assert(stream!=null and stream.get_length()<.18)
 for key in ["spring","summer","autumn","winter","town","interior","night","rain","falls"]:
  var stream=f.sound.loop_stream("res://assets/audio/music-"+key+".wav")
  assert(stream.stereo and stream.get_length()>90 and stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,"Full stereo arrangement loops: "+key)
 print("PASS: soft varied surface footsteps; bounded walking/running cadence; pause, idle and mute guards; nine longer stereo music loops")
 quit()

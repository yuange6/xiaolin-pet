extends Node
var failures=0
var backdrop=Window.new()
var app
var probes=0
var bg=ColorRect.new()
var invalid_samples=0
func distance_rgb(a: Color,b: Color) -> float:
 return absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)
func verify(ok,label):
 print(label," ",ok)
 if not ok:failures+=1
func corners(win):
 app.set_process(false)
 win.position=backdrop.position+Vector2i(25,25)
 if not win.unfocusable:win.grab_focus()
 await get_tree().create_timer(.24).timeout
 await RenderingServer.frame_post_draw
 var img=win.get_texture().get_image()
 var ok=win.visible and win.transparent and win.transparent_bg and win.borderless
 for x in [0,img.get_width()-1]:
  for y in [0,img.get_height()-1]:
   if img.get_pixel(x,y).a>.01:ok=false
 var composited=true
 var calibrated=true
 for color in [Color("1d6049"),Color("843542")]:
  bg.color=color
  await RenderingServer.frame_post_draw
  await get_tree().create_timer(.15).timeout
  var sample=DisplayServer.screen_get_pixel(backdrop.position+Vector2i(10,10))
  var center=DisplayServer.screen_get_pixel(win.position+win.size/2)
  if distance_rgb(sample,color)>.10:
   calibrated=false
   print("CALIBRATION expected=",color," observed=",sample)
  if distance_rgb(center,sample)<.08:composited=false
  for x in [0,win.size.x-1]:
   for y in [0,win.size.y-1]:
    var c=DisplayServer.screen_get_pixel(win.position+Vector2i(x,y))
    if distance_rgb(c,sample)>.08:composited=false
 if not calibrated:invalid_samples+=1
 verify(ok and calibrated and composited,win.title+" alpha="+str(ok)+" calibrated="+str(calibrated)+" composite="+str(composited))
 app.set_process(true)
func _ready():call_deferred("run")
func run():
 var old=Save.data.duplicate(true)
 Save.data=Save.fresh()
 app=load("res://main.tscn").instantiate()
 add_child(app)
 await get_tree().process_frame
 var clicks_ok=true
 app.set_process(false)
 app.pet.grounded=true;app.pet.support_id="test_platform"
 for i in range(12):
  var click=InputEventMouseButton.new()
  click.button_index=MOUSE_BUTTON_LEFT;click.position=Vector2(108,132)
  for down in [true,false]:
   click.pressed=down
   var before=[app.pet.state,app.pet.remaining,app.pet.state_time,app.pet.velocity]
   app.desktop_input(click)
   if down:
    clicks_ok=clicks_ok and not app.start_drag_if_needed(app.drag_started+Vector2(4,1))
    clicks_ok=clicks_ok and before==[app.pet.state,app.pet.remaining,app.pet.state_time,app.pet.velocity]
   app.view.dragging=app.drag_moved;app.view.pet_state=app.pet.state;app.view.pose=app.pet.frame_info()
   app.view._process(.025)
   app.update_pet_mask()
   await RenderingServer.frame_post_draw
   clicks_ok=clicks_ok and app.view.visible and get_window().get_texture().get_image().get_used_rect().size.y>85
  clicks_ok=clicks_ok and app.pet.grounded and app.pet.support_id=="test_platform"
 verify(clicks_ok,"12 clicks preserve support and visible frames")
 var press=InputEventMouseButton.new()
 press.button_index=MOUSE_BUTTON_LEFT;press.pressed=true
 app.desktop_input(press)
 var started=app.start_drag_if_needed(app.drag_started+Vector2(9,0))
 var retained=app.start_drag_if_needed(app.drag_started)
 app.release_pet_drag()
 verify(started and retained and not app.drag_moved and not app.pet.grounded and app.pet.state!="drag","return-to-origin drag")
 var size_ok=true
 app.pet_action(15)
 var slider=app.interactions.panel.box.get_children().filter(func(c):return c is HSlider)[0]
 for pct in [50,75,105,150,200,100]:
  slider.value=pct
  await RenderingServer.frame_post_draw
  var target=Vector2i((Vector2(216,252)*pct*.01).round())
  size_ok=size_ok and app.get_window().size==target and is_equal_approx(Save.read_file(Save.PATH).pet.scale,pct*.01)
 verify(size_ok,"actual window size and saved scale")
 app.interactions.hide()
 var desk=DisplayServer.screen_get_usable_rect()
 app.get_window().position=desk.get_center()-Vector2i(108,126)
 app.pet.pos=Vector2(app.get_window().position)
 app.desktop_input(press)
 app.drag_started=Vector2(desk.get_center());app.drag_previous_mouse=app.drag_started
 app.pet_drag_offset=Vector2i(108,126)
 app.view.set_process(false)
 var poses={}
 var directions={}
 var visible_frames=true
 for step in range(30):
  var displacement=10*(step+1 if step<10 else 19-step if step<20 else -1)
  app.move_held_pet(app.drag_started+Vector2(displacement,0),1.0/24)
  app.view.face=app.pet.direction;app.view.pet_state=app.pet.state;app.view.dragging=app.drag_moved
  app.view.tilt=app.drag_tilt;app.view.travel_speed=app.drag_velocity.length()
  app.view._process(1.0/24)
  await RenderingServer.frame_post_draw
  poses[app.view.current_sprite.get("gait_frame",-1)]=true
  directions[app.view.face]=true
  visible_frames=visible_frames and get_window().get_texture().get_image().get_used_rect().size.y>85
 verify(poses.size()>=10 and directions.size()==2 and visible_frames,"drag in both directions and hold: "+str(poses.size())+" poses")
 app.release_pet_drag()
 app.view.set_process(true)
 # Leave the center of the screen unobstructed for the two-color compositor probe.
 app.pet.pos=Vector2(desk.end)-Vector2(218,254)
 app.pet.velocity=Vector2.ZERO
 app.get_window().position=Vector2i(app.pet.pos)
 app.set_process(true)
 backdrop.borderless=true
 backdrop.always_on_top=true
 backdrop.unfocusable=true
 backdrop.size=Vector2i(440,440)
 backdrop.position=DisplayServer.screen_get_usable_rect().get_center()-Vector2i(220,220)
 add_child(backdrop)
 bg.color=Color("1d6049");bg.size=Vector2(440,440);backdrop.add_child(bg)
 backdrop.show()
 app.interactions.settings()
 for child in app.interactions.panel.box.get_children():
  if child is CheckBox and child.text.contains("Ctrl+Alt"):
   for active in [false,true]:
    probes+=1
    child.button_pressed=active
    for i in range(50):
     await get_tree().create_timer(.2).timeout
     if app.probe_ok:break
    verify(app.probe_ok and app.hotkey_available==active,"probe %s"%active)
 verify(probes==2,"toggle found")
 app.stop_helper()
 for loop in range(3):
  app.interactions.settings()
  await corners(app.interactions.panel)
  app.open_bubble()
  await corners(app.bubble)
  app.bubble.dismiss()
  app.world.summon("water",app.pet.pos,app.root.theme)
  await corners(app.world.objects.water)
  app.world.summon("ball",app.pet.pos,app.root.theme)
  app.world.start_game()
  await get_tree().create_timer(.25).timeout
  await corners(app.catch_hud)
  app.world.finish_game()
  app.world.hide_all()
  app.pet.change("idle",3)
  app.open_mini_game("memory")
  await corners(app.mini_game)
  app.mini_game.finish();app.mini_game.hide()
 var fits=true
 for area in [Rect2(-1920,-400,1920,1080),Rect2(0,0,1366,728),Rect2(1366,-600,2560,1440)]:
  for scale in [.75,1.0,1.25,1.5,2.0]:
   for pos in [area.position,area.end-Vector2(216,252)*scale,area.get_center()]:
    for win in [app.interactions.panel,app.bubble,app.mini_game]:
     win.follow(pos,scale,area)
     fits=fits and area.encloses(Rect2(Vector2(win.position),Vector2(win.size)))
 verify(fits,"135 simulated placements")
 app.queue_free()
 await get_tree().process_frame
 Save.data=old;Save.write_save()
 print("INVALID_SAMPLES ",invalid_samples)
 print("NATIVE_FAILURES ",failures)
 get_tree().quit(int(failures>0))

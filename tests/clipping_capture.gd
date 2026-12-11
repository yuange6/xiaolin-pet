extends Node
func _ready():call_deferred("run")
func run():
 var app=load("res://main.tscn").instantiate();add_child(app);await get_tree().process_frame
 app.stop_helper();app.pet_menu.hide();Save.data.wear={"outfit":"","head":"","neck":"","brooch":""};app.pet.scale_factor=1;app.pet.change("groom",1000)
 for argument in OS.get_cmdline_user_args():
  if argument.begins_with("--outfit="):Save.data.wear.outfit=argument.get_slice("=",1)
 app.pet.pos=Vector2(400,300);app.pet.grounded=true;app.pet.remaining=1000
 app._process(.01);app.set_process(false);app.view.set_process(false);app.view.animation.blend=1
 app.get_window().position=Vector2i(400,300);app.get_window().size=Vector2i(216,252)
 app.view.pose=Vector2i(8,0);app.view.queue_redraw();await get_tree().process_frame;await RenderingServer.frame_post_draw
 var before="--old-mask" in OS.get_cmdline_user_args()
 if before:
  app.get_window().title="Xiaolin Clip BEFORE"
  DisplayServer.window_set_mouse_passthrough(PackedVector2Array([Vector2(42,55),Vector2(170,55),Vector2(203,140),Vector2(185,248),Vector2(38,248),Vector2(14,160)]))
 else:
  app.get_window().title="Xiaolin Clip AFTER";app.get_window().position=Vector2i(680,300);app.update_pet_mask()
 print("CLIP_READY "+("before" if before else "after"))
 print("CLIP_GEOMETRY rect=",app.view.current_sprite.rect," transform=",app.view.transform," canvas=",app.get_viewport().get_canvas_transform()," stretch=",app.get_viewport().get_stretch_transform())
 if "--auto-quit" in OS.get_cmdline_user_args():
  await get_tree().create_timer(3).timeout;app.quit_pet()

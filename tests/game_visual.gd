extends Node
func _ready():call_deferred("run")
func run():
 var app=load("res://main.tscn").instantiate();add_child(app);await get_tree().process_frame
 app.stop_helper();Save.data.wear={"outfit":"spring","head":"","neck":"","brooch":""};Save.data.energy=90
 if "--catch" in OS.get_cmdline_user_args():
  app.world.summon("ball",app.pet.pos+Vector2(-150,140),app.root.theme);app.world.start_game();app.world.game_left=600;Save.data.life.autonomy=false
  await get_tree().create_timer(2).timeout
  print("CATCH_GAME_READY mode=",app.mode," game=",app.world.game," hud=",is_instance_valid(app.catch_hud))
  if is_instance_valid(app.catch_hud):
   app.catch_hud.unfocusable=false
   print("CATCH_HUD native_id=",app.catch_hud.get_window_id()," visible=",app.catch_hud.visible," embedded=",app.catch_hud.is_embedded())
  app.world.objects.ball.unfocusable=false
  if "--capture-hud" in OS.get_cmdline_user_args():
   await RenderingServer.frame_post_draw
   app.catch_hud.get_texture().get_image().save_png("user://catch-hud-review.png")
   print("CATCH_HUD_CAPTURE ",ProjectSettings.globalize_path("user://catch-hud-review.png"));app.quit_pet()
  return
 app.open_mini_game("memory");Engine.max_fps=60
 if "--capture-attached" in OS.get_cmdline_user_args():
  await get_tree().create_timer(3).timeout;await RenderingServer.frame_post_draw
  app.mini_game.get_texture().get_image().save_png("user://attached-cards.png")
  print("ATTACHED_CARDS ",ProjectSettings.globalize_path("user://attached-cards.png"));app.quit_pet();return
 app.mini_game.close_requested.connect(func():app.quit_pet())
 print("ANIMATED_GAME_READY")

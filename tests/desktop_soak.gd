extends Node
var app
var elapsed=0.0
var duration=7200.0
var phase=-1
var phases=0
var phase_seconds=120.0
func _ready():
 for argument in OS.get_cmdline_user_args():
  if argument.begins_with("--soak-seconds="):duration=float(argument.get_slice("=",1))
  if argument.begins_with("--phase-seconds="):phase_seconds=maxf(2,float(argument.get_slice("=",1)))
 call_deferred("start")
func start():
 app=load("res://main.tscn").instantiate();add_child(app)
 Save.data.owned=app.Catalog.OUTFITS.map(func(item):return item.id)
 print("SOAK_READY monitors=%d"%DisplayServer.get_screen_count())
func _process(dt):
 if not is_instance_valid(app) or app.world==null:return
 elapsed+=dt
 var current=int(elapsed/phase_seconds)%6
 if current!=phase:
  phase=current;phases+=1;app.exercise.stop(app.pet);app.exercise_pending=false
  if is_instance_valid(app.bubble):app.bubble.dismiss()
  app.world.hide_all();app.set_life_mode("free");Save.data.quiet=false
  var outfit=app.Catalog.OUTFITS[int(elapsed/phase_seconds)%app.Catalog.OUTFITS.size()].id;Save.data.wear.outfit=outfit
  match phase:
   0:app.pet.change("sit",130);Save.data.quiet=true
   1:Save.data.energy=80;Save.data.pet.fatigue=0;Save.data.life.thirst=80;app.invite_exercise("jog")
   2:app.set_life_mode("sleep")
   3:
    Save.data.energy=80;Save.data.pet.fatigue=0;app.world.summon("ball",app.pet.pos+Vector2(-160,140),app.root.theme);app.world.summon("water",app.pet.pos+Vector2(-260,140),app.root.theme)
   4:
    if not is_instance_valid(app.bubble):
     app.bubble=app.ChatBubble.new();app.bubble.theme=app.root.theme;app.bubble.unfocusable=true;app.bubble.bridge_port=8779
     app.bubble.context_provider=func(_text):return {"behavior":"本地长测","energy":80}
     app.add_child(app.bubble)
    app.bubble.bridge_port=8779;app.bubble.unfocusable=true
    app.bubble.local_reply=func(_text):return ""
    if not app.bubble.is_inside_tree() or not is_instance_valid(app.bubble.input):push_error("Soak chat UI was not mounted");get_tree().quit(1);return
    app.bubble.follow(app.pet.pos,app.pet.scale_factor,app.pet.current_area);app.bubble.show();app.bubble.input.text="长测合成对话";app.bubble.send()
   5:app.pet.change("groom",130)
  print("SOAK_PHASE %d elapsed=%d outfit=%s"%[phase,int(elapsed),outfit])
 if elapsed>=duration:
  print("SOAK_COMPLETE elapsed=%.1f phases=%d"%[elapsed,phases]);app.quit_pet()

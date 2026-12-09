extends Node
const Brain=preload("res://scripts/pet_brain.gd")
const Body=preload("res://scripts/body.gd")
func _ready():call_deferred("run")
func run():
 var brain=Brain.new();brain.seed_rng(99)
 var areas=[Rect2(-1280,0,1280,984),Rect2(0,0,1920,1040)];brain.reset_position(areas)
 var stats=Save.fresh();var body=Body.new();var states={};var start=Time.get_ticks_msec();var errors=0
 for i in range(8*3600*10):
  body.tick(stats,.1,brain.state)
  brain.tick(.1,areas,[],Vector2(-9000,-9000),stats,{"hour":8+int(i/36000),"whole_screen":false,"icons":false})
  states[brain.state]=int(states.get(brain.state,0))+1
  for event in brain.events:
   if event.type=="need_action":
    if event.action=="drink":stats.life.thirst=minf(100,float(stats.life.thirst)+45)
    elif event.action=="feed":Save.Life.feed(stats,"meal")
  brain.events.clear()
  if not brain.pos.is_finite() or stats.energy<0 or stats.energy>100 or stats.pet.fatigue<0 or stats.pet.fatigue>100:errors+=1
 print("LIFE_STRESS simulated_hours=8 steps=288000 errors=%d states=%s wall_ms=%d"%[errors,str(states),Time.get_ticks_msec()-start])
 get_tree().quit(1 if errors else 0)

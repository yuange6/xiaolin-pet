extends Node
const Brain=preload("res://scripts/pet_brain.gd")
func _ready(): call_deferred("run")
func run():
 var start=Time.get_ticks_usec()
 var total_states={}; var discoveries=0
 var areas=[Rect2(-1280,0,1280,984),Rect2(0,0,1920,1040)]
 for seed_value in range(5):
  var p=Brain.new(); p.seed_rng(seed_value); p.reset_position(areas)
  var s={"energy":65.0,"hunger":75.0,"mood":80.0,"bond":80,"personality":[2,5,15]}
  for i in range(3600*30):
   var windows=[]
   if i%2400<1800: windows=[{"id":"moving","x":100+sin(i*.001)*80,"y":550,"w":900,"h":300}]
   var quiet=i%3000<300
   p.tick(1.0/30,areas,windows,Vector2(-9000,-9000),s,{"quiet":quiet})
   assert(p.pos.is_finite(),"position finite")
   assert(p.pos.x>=-1280 and p.pos.x+216<=1920.1,"horizontal bounds")
   assert(p.pos.y>=0 and p.pos.y+248<=1040.1,"vertical bounds")
   assert(s.energy>=0 and s.energy<=100,"energy bounds")
   total_states[p.state]=int(total_states.get(p.state,0))+1
   for event in p.events:
    if event.type=="discovery": discoveries+=1
   p.events.clear()
 print("STRESS_OK simulated_hours=5 frames=540000 discoveries=%d states=%s wall_ms=%.1f"%[discoveries,str(total_states),(Time.get_ticks_usec()-start)/1000.0])
 get_tree().quit()

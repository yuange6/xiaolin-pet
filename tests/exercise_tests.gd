extends Node
const Exercise=preload("res://scripts/exercise.gd")
const Brain=preload("res://scripts/pet_brain.gd")
var failures=0
var total=0
func check(ok: bool,message: String):
 total+=1
 if not ok:failures+=1;push_error(message)
func _ready():
 for kind in Exercise.PLANS:
  var stats=Save.fresh();var brain=Brain.new();var exercise=Exercise.new()
  check(exercise.start(kind,stats,brain),"Start "+kind)
  var visited={}
  for i in range(1200):
   if not exercise.active:break
   visited[brain.state]=true;exercise.step(.1,stats,brain)
  check(not exercise.active and exercise.events[-1].completed and visited.has("stretch") and visited.has("sit"),"Complete preparation, action and recovery: "+kind)
 var stats=Save.fresh();var brain=Brain.new();var exercise=Exercise.new()
 exercise.start("jog",stats,brain);stats.energy=10
 for i in range(150):exercise.step(.1,stats,brain)
 check(not exercise.active and not exercise.events[-1].completed and brain.state=="sit","Exhaustion ends exercise with recovery")
 stats=Save.fresh();exercise.start("rope",stats,brain);brain.change("drag",10);exercise.step(.1,stats,brain)
 check(not exercise.active and brain.state=="drag","Dragging interrupts exercise without replacing drag")
 stats.energy=5;brain.change("idle",2)
 check(not exercise.start("sprint",stats,brain),"Decline exercise when energy is low")
 print("EXERCISE: %d/%d passed"%[total-failures,total]);get_tree().quit(1 if failures else 0)

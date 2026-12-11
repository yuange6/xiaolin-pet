class_name PetExercise
extends RefCounted
const PLANS={
 "walk":[["stretch",2],["walk",30],["sit",10]],
 "jog":[["stretch",3],["jog",20],["winded",8],["sit",12]],
 "sprint":[["stretch",4],["jog",3],["sprint",6],["winded",10],["sit",15]],
 "jump":[["stretch",3],["jumping",15],["winded",8],["sit",12]],
 "rope":[["stretch",3],["rope",20],["winded",10],["sit",12]],
 "stretch":[["stretch",10],["sit",8]],
 "chase":[["stretch",2],["follow",15],["winded",8],["sit",12]],
 "obstacle":[["stretch",3],["hurdle",20],["winded",10],["sit",12]],
 "circuit":[["stretch",3],["circuit",35],["winded",12],["sit",15]],
 "aerobic":[["stretch",3],["aerobic",24],["winded",8],["sit",12]]}
const NAMES={"walk":"散步","jog":"慢跑","sprint":"短距离冲刺","jump":"轻跳","rope":"跳绳","stretch":"拉伸","chase":"追逐游戏","obstacle":"障碍挑战","circuit":"桌面巡回跑","aerobic":"轻健身操"}
var active=false
var kind=""
var phase=0
var phase_time=0.0
var elapsed=0.0
var moving_seconds=0.0
var recovering=false
var events=[]
func start(next: String,stats: Dictionary,brain) -> bool:
 if active or not PLANS.has(next) or stats.energy<45 or stats.pet.fatigue>35 or stats.life.thirst<25 or brain.state in ["sleep","dizzy","winded","drag"]:return false
 kind=next;phase=0;phase_time=0;elapsed=0;moving_seconds=0;recovering=false;active=true
 brain.change(PLANS[kind][0][0],float(PLANS[kind][0][1])+1)
 events.append({"type":"start","kind":kind});return true
func stop(brain,completed=false):
 if not active:return
 active=false
 if brain.state not in ["drag","sleep","dizzy","pet","feed","groom","caught"]:brain.change("winded" if moving_seconds>3 and not completed else "sit",10)
 events.append({"type":"finished","kind":kind,"seconds":moving_seconds,"elapsed":elapsed,"completed":completed})
func step(dt: float,stats: Dictionary,brain,paused=false):
 if not active or paused:return
 elapsed+=dt;phase_time+=dt
 var expected=str(PLANS[kind][phase][0])
 if brain.state in ["drag","sleep","dizzy","pet","feed","groom","caught"]:stop(brain);return
 if stats.energy<25 or stats.pet.fatigue>55 or stats.life.thirst<15:
  if not recovering:recovering=true;phase_time=0;brain.change("winded",15)
 if recovering:
  if phase_time>=12:stop(brain)
  return
 if brain.state=="winded" and expected!="winded":recovering=true;phase_time=0;return
 if brain.state!=expected:brain.change(expected,float(PLANS[kind][phase][1])-phase_time+1)
 if expected not in ["stretch","winded","sit"]:moving_seconds+=dt
 brain.remaining=maxf(brain.remaining,float(PLANS[kind][phase][1])-phase_time+1)
 if phase_time>=float(PLANS[kind][phase][1]):
  phase+=1;phase_time=0
  if phase>=PLANS[kind].size():stop(brain,true)
  else:brain.change(PLANS[kind][phase][0],float(PLANS[kind][phase][1])+1)

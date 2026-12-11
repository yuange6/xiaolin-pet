class_name PetAnimation
extends RefCounted
const PRIORITY={"drag":100,"dizzy":95,"winded":90,"sleep":85,"sleepy":84,"pet":75,"feed":75,"caught":75,"jumping":70,"rope":70,"hurdle":70,"circuit":70,"aerobic":70,"jog":70,"sprint":70,"think":65,"talk":65,"work":40,"slack":35,"walk":25,"look":20,"idle":10}
var state=""
var blend=1.0
func advance(next: String,dt: float):
 if next!=state:state=next;blend=0
 else:blend=minf(1,blend+dt/.22)
func can_interrupt(current: String,next: String,current_remaining: float,manual=false) -> bool:
 if current=="drag":return next=="drag" or next in ["dizzy","winded"]
 if current in ["dizzy","winded"]:return next in ["dizzy","winded","pet","soothe","sleep"]
 if current=="sleep":return manual or next=="sleepy"
 if manual:return true
 return current_remaining<=0 or int(PRIORITY.get(next,20))>=int(PRIORITY.get(current,20))

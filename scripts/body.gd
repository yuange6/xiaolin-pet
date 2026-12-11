class_name PetBody
extends RefCounted
const Life=preload("res://scripts/life.gd")
var last_velocity=Vector2.ZERO
var recent_shakes=0
var shake_window=0.0
func drag(stats: Dictionary,delta: Vector2,dt: float):
 var velocity=delta/maxf(.005,dt)
 shake_window+=dt
 if shake_window>2.5:shake_window=0;recent_shakes=0
 var reversed=(velocity.x*last_velocity.x<0 and absf(velocity.x)>220 and absf(last_velocity.x)>220) or (velocity.y*last_velocity.y<0 and absf(velocity.y)>220 and absf(last_velocity.y)>220)
 if reversed:
  recent_shakes+=1
  # It takes sustained shaking, not one direction change, to feel unwell.
  if recent_shakes>=3:stats.pet.dizziness=minf(100,float(stats.pet.dizziness)+6+minf(6,velocity.length()/250))
 if velocity.length()>80:last_velocity=velocity
func release():
 last_velocity=Vector2.ZERO;recent_shakes=0;shake_window=0
func tick(stats: Dictionary,dt: float,state: String,held=false):
 if stats.has("life"): Life.tick(stats,dt,state,held)
 var p=stats.pet
 var running=state in ["walk","jog","sprint","jumping","rope","hurdle","circuit","aerobic","flee","follow","play","paw"] and not held
 var floating=state=="float" and not held
 var resting=state in ["sit","sleep","hover","dizzy","winded","soothe"]
 if running:
  p.fatigue=minf(100,float(p.fatigue)+dt*(1.8 if state=="sprint" else 1.2 if state=="jog" else 1.1 if state in ["follow","play"] else .7))
  stats.energy=maxf(0,float(stats.energy)-dt*.028*(4 if state=="sprint" else 2.2 if state in ["rope","hurdle","circuit"] else 1.8 if state=="jog" else 1))
 elif floating:
  p.fatigue=minf(100,float(p.fatigue)+dt*.24);stats.energy=maxf(0,float(stats.energy)-dt*.012)
 else:p.fatigue=maxf(0,float(p.fatigue)-dt*(3.5 if state=="sleep" else 2.5 if resting else .35))
 p.dizziness=maxf(0,float(p.dizziness)-dt*(.6 if held else 3.0 if resting else 1.5))
func calm(stats: Dictionary):
 stats.pet.dizziness=maxf(0,float(stats.pet.dizziness)-4);stats.pet.fatigue=maxf(0,float(stats.pet.fatigue)-3)

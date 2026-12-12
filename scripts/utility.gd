class_name PetUtility
extends RefCounted
const Personality=preload("res://scripts/personality.gd")
var clock=0.0
var last={}
var recent: Array=[]
var queue: Array=[]
var expires=0.0
var reason="自由活动"
func plan_recovery():
 queue=["drink","sit"];expires=clock+90;reason="运动后补水和休息"
func advance(dt: float): clock+=dt
func choose(stats: Dictionary,options: Dictionary,rng: RandomNumberGenerator) -> String:
 var life=stats.get("life",{})
 if life.is_empty():return "legacy"
 if not life.get("autonomy",true):return "idle"
 if stats.energy<25:queue.clear();reason="恢复体力";return "sleep"
 if float(stats.pet.get("fatigue",0))>55:
  reason="累了，先坐下恢复体力";return "sit"
 var mode=str(life.get("mode","free"))
 if mode=="sleep": return "sleep"
 if mode=="quiet" or options.get("quiet",false) or options.get("focus",false): return "sit"
 if clock>expires:queue.clear()
 if not queue.is_empty() and stats.hunger>=30:
  var next=queue.pop_front()
  if next=="drink" and life.thirst>90:next=queue.pop_front() if not queue.is_empty() else "sit"
  recent.append(next);recent=recent.slice(-4);last[next]=clock
  return next
 var hour=int(options.get("hour",12))
 var traits=stats.get("growth",{}).get("traits",{})
 var laziness=float(traits.get("lazy",Personality.number("behavior_preferences.json","lazy",.25,0,1)))
 var curiosity=float(traits.get("curiosity",.65))
 var scores={"walk":20.0+float(life.vitality)*.12,"sit":12.0+float(stats.pet.fatigue)*.45,"groom":(100-float(life.cleanliness))*.7,"stretch":20.0,"look":float(life.curiosity)*.4,"idle":18.0,"drink":(100-float(life.thirst))*1.2,"work":30.0 if mode=="work" or options.get("working",false) else 5.0,"slack":10.0+laziness*30+float(life.stress)*.5,"explore":float(life.boredom)*.5+float(life.curiosity)*.2+curiosity*10}
 scores.wash=(100-float(life.cleanliness))*.8
 scores.read=12.0+curiosity*15+(6 if options.get("book",false) else 0)
 if options.get("emotion","") in ["sadness","anger"]:scores.sit+=8;scores.slack+=4
 if options.get("emotion","")=="joy":scores.walk+=float(traits.get("playful",.65))*8
 scores.write=20.0 if mode=="work" else 8.0
 scores.computer=24.0 if mode=="work" else 8.0
 scores.think=10.0+float(life.focus)*.1
 scores.lie=8.0+float(stats.pet.fatigue)*.5+laziness*12
 scores.yawn=5.0+(100-float(stats.energy))*.25
 scores.roll=8.0+float(life.boredom)*.25
 scores.tail=10.0+float(stats.mood)*.12
 scores.ear=10.0+curiosity*10
 if mode=="work":scores.work+=35;scores.walk*=.2;scores.explore*=.1;scores.sit+=10
 if Personality.in_hours(hour,"morning",6,10):scores.stretch+=10;scores.wash+=14;scores.groom+=6;scores.greet=25.0
 if Personality.in_hours(hour,"afternoon_nap",13,15) and stats.energy<70:scores.sleep=18.0+(70-float(stats.energy))*.6
 if Personality.in_hours(hour,"night",23,7):scores.sleep=35.0+(100-float(stats.energy))*.5;scores.walk*=.4
 if life.get("exercise",true) and stats.energy>55 and stats.pet.fatigue<25 and life.thirst>35 and options.get("roam",true): scores.jog=8.0+float(life.boredom)*.7
 if scores.has("jog"):
  scores.jog+=6*preload("res://scripts/growth.gd").affinity(stats.get("memories",[]),"sport","慢跑")
 if stats.hunger<30 and stats.get("food",0)>0: scores.feed=100-float(stats.hunger)
 if not options.get("roam",true): scores.erase("walk");scores.erase("explore")
 var frequency=stats.get("chat_settings",{})
 if clock-float(last.get("explore",-100000))<float(frequency.get("explore_interval",120)):scores.erase("explore")
 if clock-float(last.get("jog",-100000))<float(frequency.get("exercise_interval",600)):scores.erase("jog")
 var best="sit";var score=-INF
 var cooldowns=Personality.json_file("behavior_preferences.json").get("cooldowns",{})
 for action in scores:
  var cooldown=float(cooldowns.get(action,{"drink":120,"feed":180,"groom":90,"wash":180,"jog":120,"work":60,"read":90,"write":90,"computer":90,"roll":90,"yawn":120,"sleep":600,"greet":900}.get(action,12)))
  if clock-float(last.get(action,-1000))<clampf(cooldown,0,86400):continue
  var value=float(scores[action])+rng.randf_range(0,Personality.number("behavior_preferences.json","variation",8,0,20))-recent.count(action)*10
  if value>score: best=action;score=value
 reason={"drink":"口渴","feed":"饥饿","jog":"精力充足","read":"想读一会书","groom":"整理毛发"}.get(best,"自由活动")
 if best=="read":
  queue=["stretch","sit"];expires=clock+75
 last[best]=clock;recent.append(best);recent=recent.slice(-4)
 return best

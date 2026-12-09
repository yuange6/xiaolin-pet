class_name PetUtility
extends RefCounted
var clock=0.0
var last={}
var recent: Array=[]
func advance(dt: float): clock+=dt
func choose(stats: Dictionary,options: Dictionary,rng: RandomNumberGenerator) -> String:
 var life=stats.get("life",{})
 if life.is_empty():return "legacy"
 if not life.get("autonomy",true):return "idle"
 if stats.energy<25: return "sleep"
 if float(stats.pet.get("fatigue",0))>55: return "sit"
 var mode=str(life.get("mode","free"))
 if mode=="sleep": return "sleep"
 if mode=="quiet" or options.get("quiet",false) or options.get("focus",false): return "sit"
 var hour=int(options.get("hour",12))
 var scores={"walk":20.0+float(life.vitality)*.12,"sit":12.0+float(stats.pet.fatigue)*.45,"groom":(100-float(life.cleanliness))*.7,"stretch":20.0,"look":float(life.curiosity)*.4,"idle":18.0,"drink":(100-float(life.thirst))*1.2,"work":30.0 if mode=="work" or options.get("working",false) else 5.0,"slack":15.0+float(life.stress)*.5,"explore":float(life.boredom)*.5+float(life.curiosity)*.25}
 if hour>=23 or hour<7: scores.sleep=35.0+(100-float(stats.energy))*.5;scores.walk*=.4
 if life.get("exercise",true) and stats.energy>55 and stats.pet.fatigue<25 and life.thirst>35 and options.get("roam",true): scores.jog=8.0+float(life.boredom)*.7
 if stats.hunger<30 and stats.get("food",0)>0: scores.feed=100-float(stats.hunger)
 if not options.get("roam",true): scores.erase("walk");scores.erase("explore")
 var best="sit";var score=-INF
 for action in scores:
  if clock-float(last.get(action,-1000))<({"drink":120,"feed":180,"groom":90,"jog":120,"work":30}.get(action,12)): continue
  var value=float(scores[action])+rng.randf_range(0,8)-recent.count(action)*10
  if value>score: best=action;score=value
 last[best]=clock;recent.append(best);recent=recent.slice(-4)
 return best

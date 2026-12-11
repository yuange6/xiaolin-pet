class_name PetLife
extends RefCounted
const Personality=preload("res://scripts/personality.gd")
static var config: Dictionary={}
static var food_preferences: Dictionary={}
static func settings() -> Dictionary:
 if config.is_empty():
  var parsed=JSON.parse_string(FileAccess.get_file_as_string("res://config/life.json"))
  if parsed is Dictionary: config=parsed
 return config
static func fresh() -> Dictionary:
 return {"thirst":85.0,"boredom":12.0,"trust":30.0,"vitality":80.0,"cleanliness":90.0,"stress":5.0,"curiosity":65.0,"social_need":10.0,"focus":70.0,"energy_balance":0.0,"exercise_seconds":0.0,"activity_seconds":{},"mode":"free","autonomy":true,"exercise":true,"proactive":true,"last_proactive":0.0,"day":"","daily":{}}
static func clean(raw: Dictionary) -> Dictionary:
 var result=fresh()
 for key in result:
  var value=raw.get(key,result[key])
  if result[key] is float:
   if (value is float or value is int) and is_finite(float(value)):
    result[key]=clampf(float(value),-10000 if key=="energy_balance" else 0,10000 if key=="energy_balance" else 100000000 if key=="exercise_seconds" else 10000000000 if key=="last_proactive" else 100)
  elif typeof(value)==typeof(result[key]): result[key]=value
 if result.mode=="work":result.mode="quiet"
 if result.mode not in ["free","quiet","sleep"]: result.mode="free"
 for field in ["activity_seconds","daily"]:
  var values={}
  for key in result[field]:
   var v=result[field][key]
   if key is String and (v is float or v is int) and is_finite(float(v)): values[key.substr(0,40)]=clampf(float(v),0,100000000)
  result[field]=values
 return result
static func feed(stats: Dictionary,id: String) -> Dictionary:
 var foods=settings().get("foods",{})
 if not foods.has(id): return {"ok":false,"text":"没有这种食物。"}
 if stats.hunger>95: return {"ok":false,"text":"吃饱啦，留着下次一起吃。"}
 if stats.food<1: return {"ok":false,"text":"点心先留到明天吧。"}
 var food=foods[id];stats.food-=1
 if food_preferences.is_empty():
  food_preferences=Personality.json_file("food_preferences.json")
 stats.hunger=minf(100,float(stats.hunger)+float(food.satiety))
 stats.life.energy_balance+=float(food.energy)
 stats.mood=minf(100,float(stats.mood)+float(food.joy))
 if id=="milk": stats.life.thirst=minf(100,float(stats.life.thirst)+20)
 return {"ok":true,"text":("是喜欢的口味。" if id in food_preferences.get("likes",[]) else "今天换个口味。")+"慢慢吃完了"+str(food.name)+"。","food":id}
static func tick(stats: Dictionary,dt: float,state: String,held=false):
 if dt<=0 or not is_finite(dt): return
 var c=settings();var life=stats.life
 var activity=float(c.activity.get(state,0)) if not held else 0.0
 var rest=state in ["sit","sleep","hover","dizzy","winded","soothe","sad_rest","lie","read","slack"]
 stats.hunger=maxf(0,float(stats.hunger)-dt*float(c.hunger_per_second)*(1+activity*.25))
 life.thirst=clampf(float(life.thirst)-dt*float(c.thirst_per_second)*(1+activity),0,100)
 life.boredom=clampf(float(life.boredom)+dt*(float(c.boredom_per_second) if activity==0 and not rest else -.12 if activity>0 else 0),0,100)
 life.social_need=clampf(float(life.social_need)+dt*float(c.social_per_second),0,100)
 life.cleanliness=clampf(float(life.cleanliness)+dt*(1.1 if state=="wash" else .8 if state=="groom" else -.0015*(1+activity)),0,100)
 life.stress=clampf(float(life.stress)+dt*(-.08 if rest else .008 if stats.energy<20 else -.003),0,100)
 if rest: stats.energy=minf(100,float(stats.energy)+dt*float(c.rest_recovery_per_second)*(2 if state=="sleep" else 1))
 life.vitality=clampf(float(stats.energy)*.6+float(stats.mood)*.25+(100-float(stats.pet.fatigue))*.15,0,100)
 life.focus=move_toward(float(life.focus),maxf(10,life.vitality-life.stress*.4),dt*.04)
 life.energy_balance-=dt*float(c.basal_energy_per_second)*(1+activity*2)
 var desired=clampf(50+float(life.energy_balance)*float(c.weight_per_energy),20,80)
 stats.pet.body_weight=move_toward(float(stats.pet.body_weight),desired,dt*float(c.max_weight_step_per_second))
 if activity>0: life.exercise_seconds+=dt
 life.activity_seconds[state]=float(life.activity_seconds.get(state,0))+dt
 life.daily[state]=float(life.daily.get(state,0))+dt
static func touch(stats: Dictionary,kind: String):
 stats.life.social_need=maxf(0,float(stats.life.social_need)-8)
 stats.life.boredom=maxf(0,float(stats.life.boredom)-6)
 stats.life.trust=minf(100,float(stats.life.trust)+.02)
 if kind=="soothe": stats.life.stress=maxf(0,float(stats.life.stress)-3)
static func day_summary(day: String,totals: Dictionary) -> String:
 var pieces: Array[String]=[]
 for pair in [["walk","散步"],["jog","慢跑"],["sprint","短跑"],["follow","追逐玩耍"],["sleep","睡眠"],["groom","整理毛发"],["work","陪伴工作"],["slack","摸鱼休息"]]:
  var seconds=float(totals.get(pair[0],0))
  if seconds>=60: pieces.append(pair[1]+" %d 分钟"%int(seconds/60))
 return day+"："+("、".join(pieces) if not pieces.is_empty() else "没有足够的分钟级活动记录。")

class_name PetEmotion
extends RefCounted
static func fresh() -> Dictionary:
 return {"joy":8.0,"anger":0.0,"sadness":3.0,"comfort":65.0,"reason":"安心陪着你","social":0.0,"reason_age":0.0}
static func clean(raw: Dictionary) -> Dictionary:
 var d=fresh()
 for k in d:
  if k=="reason":
   if raw.get(k) is String: d[k]=str(raw[k]).substr(0,48)
  elif raw.get(k) is float or raw.get(k) is int: d[k]=clampf(float(raw[k]),0,100 if k!="reason_age" else 86400)
 return d
static func tick(e: Dictionary,dt: float,stats: Dictionary,resting: bool,quiet: bool):
 e.reason_age+=dt; e.joy=maxf(0,e.joy-dt*.13); e.anger=maxf(0,e.anger-dt*.4)
 e.social=minf(100,e.social+dt/90)
 var need=maxf(maxf(0,35-float(stats.hunger))*1.6,maxf(0,30-float(stats.energy))*1.4)
 need=maxf(need,e.social*.25)
 e.sadness=lerpf(e.sadness,need,1-exp(-dt/35))
 var comfortable=72 if resting or quiet else 55
 e.comfort=lerpf(e.comfort,comfortable-minf(35,need*.6),1-exp(-dt/90))
 if e.reason_age>30:
  if stats.hunger<25: e.reason="小肚子有点饿"
  elif stats.energy<20: e.reason="玩累了，想休息"
  elif e.anger>20: e.reason="刚刚被摇晃，想缓一缓"
  elif e.social>70: e.reason="想要一点轻轻的互动"
  elif e.joy>28: e.reason="还在回味刚才的开心"
  else: e.reason="安安心心待在你身边"
static func react(e: Dictionary,kind: String,favorite=false):
 e.reason_age=0; e.social=maxf(0,e.social-20)
 match kind:
  "feed": e.comfort=minf(100,e.comfort+14); e.joy=minf(100,e.joy+(22 if favorite else 12)); e.sadness=maxf(0,e.sadness-15); e.reason="吃到了最喜欢的点心" if favorite else "小肚子暖暖的"
  "head","pet","body","soothe": e.comfort=minf(100,e.comfort+16); e.anger=maxf(0,e.anger-20); e.sadness=maxf(0,e.sadness-12); e.joy=minf(100,e.joy+8); e.reason="被温柔地安抚了"
  "ear","tail","paw","double","play": e.joy=minf(100,e.joy+20); e.comfort=minf(100,e.comfort+4); e.reason="正在和你玩耍"
  "discovery": e.joy=minf(100,e.joy+35); e.reason="发现了桌面的小礼物"
  "rough": e.anger=minf(85,e.anger+35); e.comfort=maxf(15,e.comfort-12); e.reason="摇得有点晕，想缓一缓"
  "return": e.joy=minf(100,e.joy+18); e.comfort=minf(100,e.comfort+8); e.reason="又见到你了"
  "call": e.joy=minf(100,e.joy+10); e.reason="听见你的呼唤"
static func tag(e: Dictionary) -> String:
 if e.anger>=24: return "anger"
 if e.sadness>=30: return "sadness"
 if e.joy>=30: return "joy"
 return "comfort"
static func label(e: Dictionary) -> String:
 return {"joy":"喜 · 雀跃","anger":"怒 · 闹小脾气","sadness":"哀 · 有点低落","comfort":"乐 · 安心"}[tag(e)]
static func response(kind: String,e: Dictionary) -> String:
 var mood=tag(e)
 if kind=="rough": return "晕乎乎……轻一点嘛。"
 if kind=="soothe": return "呼噜……慢慢放松了。"
 if mood=="anger": return "还在闹一点小脾气……蹭蹭。"
 if mood=="sadness": return "靠近一点……现在好多了。"
 return {"head":"呼噜……♡","pet":"呼噜……♡","ear":"耳朵抖了抖。","tail":"尾巴轻轻扫过你的手。","body":"蹭蹭。♡","paw":"蹦！","double":"一起玩！✧","play":"追得到我吗？","feed":"吧唧……♡","call":"来了，来了！"}.get(kind,"♡")

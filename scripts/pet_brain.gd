class_name PetBrain
extends RefCounted
# Desktop behavior and physics are independent of native windows and rendering.
const SIZE=Vector2(216,252)
const FEET=248.0
const ACTIONS=["idle","walk","look","groom","stretch","sit"]
const Utility=preload("res://scripts/utility.gd")
var utility=Utility.new()
var rng=RandomNumberGenerator.new()
var pos=Vector2.ZERO
var velocity=Vector2.ZERO
var scale_factor=1.0
var state="idle"
var state_time=0.0
var remaining=3.0
var direction=1
var grounded=false
var manual_sleep=false
var support_id=""
var support_rect=Rect2()
var previous_mouse=Vector2(INF,INF)
var pointer_speed=0.0
var hover_time=0.0
var flee_cooldown=0.0
var event_cooldown=45.0
var affection_cooldown=0.0
var landing_time=0.0
var events: Array=[]
var next_jump=0.0
var walking_speed=68.0
var desired_speed=0.0
var office_target=0.0
var office_cooldown=0.0
var distance_walked=0.0
var surfaces: Array=[]
var air_target=Vector2.ZERO
var air_cooldown=8.0
var icon_cooldown=0.0
var icon_target={}
var active_seconds=0.0
var discovery_after=55.0
var emotion_tag="comfort"
var gaze_frame=0
var discovered_icons={}
var recent_action=""
var current_area=Rect2(0,0,1280,720)
var fixed_accumulator=0.0
func _init(): rng.randomize()
func seed_rng(value: int): rng.seed=value
func change(next: String,duration=3.0):
 state=next; state_time=0; remaining=duration;next_jump=.4
func say(text: String): events.append({"type":"say","text":text})
func area_for(point: Vector2,areas: Array) -> Rect2:
 var best=Rect2(0,0,1280,720); var distance=INF
 for rect in areas:
  if not rect is Rect2 or rect.size.x<100 or rect.size.y<100: continue
  if rect.has_point(point): return rect
  var closest=Vector2(clampf(point.x,rect.position.x,rect.end.x),clampf(point.y,rect.position.y,rect.end.y))
  var d=closest.distance_squared_to(point)
  if d<distance: distance=d; best=rect
 return best
func reset_position(areas: Array):
 current_area=area_for(pos+SIZE*.5*scale_factor,areas)
 pos=Vector2(current_area.end.x-226*scale_factor,current_area.end.y-FEET*scale_factor)
 pos.x=maxf(pos.x,current_area.position.x); velocity=Vector2.ZERO; grounded=true; support_id=""; change("idle",4)
func wake():
 manual_sleep=false; change("greet",2.4); say("睡醒啦，继续陪着你。")
func sleep_now(manual=true):
 manual_sleep=manual; change("sleep",3600); say("我在这里休息一会儿……")
func interact(kind: String):
 recent_action=kind
 if state=="sleep":
  change("sleepy",2.5);return
 if state=="slack":change("caught",2.5);return
 manual_sleep=false
 match kind:
  "feed": change("feed",3.8)
  "head","pet","body","chin","belly","hug": change("pet",2.8)
  "brush":change("groom",4)
  "ear": change("ear",1.6)
  "tail": change("tail",2.2)
  "paw": change("paw",1.8)
  "double","play": change("play",4.5)
  "soothe": change("soothe",4)
  _: change("greet",2)
func start_float(target: Vector2):
 air_target=target; support_id=""; grounded=false; velocity=Vector2.ZERO
 air_cooldown=25; change("float",maxf(3,pos.distance_to(target)/(100*scale_factor)+2))
func nearby_icon(icons: Array) -> Dictionary:
 var nearest={}; var distance=INF
 for icon in icons:
  if not icon is Dictionary: continue
  var rect=rect_of(icon)
  var d=pos.distance_to(rect.position-Vector2(80,248)*scale_factor)
  if d<distance and not discovered_icons.has(str(icon.get("id",""))): nearest=icon; distance=d
 return nearest
func icon_visit(icons: Array) -> bool:
 var target=nearby_icon(icons)
 if target.is_empty(): return false
 icon_target=target.duplicate(); var rect=rect_of(target)
 var x=rect.get_center().x-108*scale_factor
 var y=maxf(current_area.position.y,rect.position.y-FEET*scale_factor)
 var point=Vector2(clampf(x,current_area.position.x,current_area.end.x-SIZE.x*scale_factor),y)
 start_float(point); icon_cooldown=80; return true
func active_discovery(dt: float,quiet: bool):
 if quiet or state not in ["walk","float","icon_watch"]: return
 active_seconds+=dt
 if active_seconds>=discovery_after:
  active_seconds=0; discovery_after=rng.randf_range(65,140)
  events.append({"type":"discovery"})
func tick(dt: float,areas: Array,windows: Array,mouse: Vector2,stats: Dictionary,options: Dictionary):
 utility.advance(dt)
 var before_tick=pos
 var elapsed=minf(maxf(dt,0),.25)
 if previous_mouse.is_finite(): pointer_speed=mouse.distance_to(previous_mouse)/maxf(elapsed,.001)
 else: pointer_speed=0
 previous_mouse=mouse
 fixed_accumulator+=elapsed
 while fixed_accumulator>=1.0/120:
  step(1.0/120,areas,windows,mouse,stats,options)
  fixed_accumulator-=1.0/120
 active_discovery(elapsed,bool(options.get("quiet",false)) or bool(options.get("focus",false)) or bool(options.get("fullscreen",false)) or bool(options.get("paused",false)) or (state!="icon_watch" and pos.distance_to(before_tick)<.05))
func step(dt: float,areas: Array,windows: Array,mouse: Vector2,stats: Dictionary,options: Dictionary):
 if options.get("paused",false): return
 state_time+=dt; remaining-=dt
 air_cooldown=maxf(0,air_cooldown-dt); icon_cooldown=maxf(0,icon_cooldown-dt)
 emotion_tag=str(options.get("emotion","comfort"))
 office_cooldown=maxf(0,office_cooldown-dt)
 flee_cooldown=maxf(0,flee_cooldown-dt); event_cooldown=maxf(0,event_cooldown-dt); affection_cooldown=maxf(0,affection_cooldown-dt); landing_time=maxf(0,landing_time-dt)
 current_area=area_for(pos+Vector2(108,245)*scale_factor,areas)
 var quiet=bool(options.get("quiet",false)) or bool(options.get("focus",false)) or bool(options.get("fullscreen",false))
 var roam=bool(options.get("roam",true))
 var edges=bool(options.get("edges",true))
 # Keep a supported pet attached to a window when it moves; removed windows release gravity.
 var attached=false
 if support_id!="":
  for w in windows:
   if str(w.get("id",""))!=support_id: continue
   var rect=rect_of(w)
   if rect.size.x<90: continue
   var movement=rect.position-support_rect.position
   if movement.length()<300*scale_factor:
    pos+=movement; support_rect=rect; attached=true
   break
  if not attached: support_id=""; grounded=false
 var center=pos+Vector2(108,145)*scale_factor
 var relative=mouse-center
 gaze_frame=clampi(int(round((atan2(relative.y,relative.x)+PI)/TAU*7)),0,7)
 var near=mouse.distance_to(center)<105*scale_factor
 hover_time=hover_time+dt if near else 0
 if options.get("paused",false): velocity=Vector2.ZERO; return
 if state=="drag": return
 var body_stats=stats.get("pet",{})
 var dizzy=float(body_stats.get("dizziness",0));var fatigue=float(body_stats.get("fatigue",0))
 if state!="sleep" and state not in ["feed","pet","soothe"]:
  if dizzy>=35 and state!="dizzy":change("dizzy",12)
  elif fatigue>=65 and state not in ["dizzy","winded"]:change("winded",10)
 if state in ["dizzy","winded"]:
  if remaining<=0 and ((state=="dizzy" and dizzy<15) or (state=="winded" and fatigue<30)):change("idle",4)
  else:
   velocity.x=move_toward(velocity.x,0,600*scale_factor*dt);physics(dt,areas,windows if edges else []);return
 # A sleep explicitly requested by the user persists until they wake her.
 if state=="sleep":
  stats.energy=minf(100,stats.energy+dt*.16)
  if not manual_sleep and stats.energy>=88 and state_time>=90: wake()
 elif stats.energy<16 and grounded and state not in ["feed","pet","play","soothe"]:
  sleep_now(false)
 elif remaining<=0:
  if state=="float":
   pos=air_target; change("icon_watch" if not icon_target.is_empty() else "hover",rng.randf_range(5,10))
  elif state=="sleepy":sleep_now(manual_sleep)
  elif state in ["caught","feed","pet","play","greet","land","ear","tail","paw","soothe"]: change("idle",rng.randf_range(3,6))
  elif state=="icon_watch":
   discovered_icons[str(icon_target.get("id",""))]=true
   if discovered_icons.size()>12: discovered_icons.clear()
   icon_target={}; change("idle",3)
  elif (quiet or not roam or (options.get("working",false) and options.get("office",true))) and not stats.has("life"): change("sit",rng.randf_range(6,12))
  else: decide(stats,options)
 if quiet and state in ["walk","jog","sprint","look","groom","stretch","float","hover","icon_watch","flee","shelter","follow"]:
  change("sit",5)
 if not roam and state in ["walk","jog","sprint","hurdle","circuit","flee","shelter"]: change("idle",6)
 # Working pointer avoidance has hysteresis: one short retreat, then a long cooldown.
 var office=bool(options.get("office",true))
 var foreground=options.get("work_rect",Rect2())
 if office and options.get("working",false) and foreground is Rect2 and foreground.has_point(center) and office_cooldown<=0 and not quiet and grounded and roam and state in ["idle","walk","sit","look"]:
  var left=clampf(foreground.position.x-SIZE.x*scale_factor-12,current_area.position.x,current_area.end.x-SIZE.x*scale_factor)
  var right=clampf(foreground.end.x+12,current_area.position.x,current_area.end.x-SIZE.x*scale_factor)
  office_target=left if absf(left-pos.x)<absf(right-pos.x) else right
  if absf(office_target-pos.x)>30:
   direction=1 if office_target>pos.x else -1; office_cooldown=45; change("shelter",15)
 if state=="shelter" and absf(office_target-pos.x)<6: change("sit",20)

 if not quiet and office and near and pointer_speed>90 and flee_cooldown<=0 and grounded and state in ["idle","walk","sit","look"]:
  direction=-1 if mouse.x>center.x else 1
  if center.x<current_area.position.x+160*scale_factor: direction=1
  if center.x>current_area.end.x-160*scale_factor: direction=-1
  flee_cooldown=10; change("flee",1.5)
 elif not quiet and near and pointer_speed<60 and hover_time>.45 and grounded and state in ["idle","walk"]:
  change("look",rng.randf_range(2,4))
 if state in ["float","hover","icon_watch","follow"] and not quiet:
  if state=="follow":
   air_target=mouse-Vector2(108,190)*scale_factor
   air_target.x=clampf(air_target.x,current_area.position.x,current_area.end.x-SIZE.x*scale_factor)
   air_target.y=clampf(air_target.y,current_area.position.y,current_area.end.y-FEET*scale_factor)
  if state in ["float","follow"]:
   var delta=air_target-pos
   if absf(delta.x)>2: direction=1 if delta.x>0 else -1
   pos=pos.move_toward(air_target,(140 if state=="follow" else 105)*scale_factor*dt)
   if state=="float" and pos.distance_to(air_target)<1:
    pos=air_target; change("icon_watch" if not icon_target.is_empty() else "hover",rng.randf_range(5,9))
    if not icon_target.is_empty(): events.append({"type":"icon_interest","name":str(icon_target.get("name","小图标"))})
  velocity=Vector2.ZERO; grounded=false
  return
 desired_speed=0
 if state in ["walk","jog","sprint","hurdle","circuit","flee","shelter"] and not quiet and roam:
  var speed=165 if state=="sprint" else 110 if state in ["flee","jog","circuit","hurdle"] else walking_speed if state=="walk" else 82
  desired_speed=direction*speed*scale_factor
  if stats.hunger<20: desired_speed*=.7
  desired_speed*=clampf(1-fatigue/140,.45,1)
 velocity.x=move_toward(velocity.x,desired_speed,420*scale_factor*dt)
 if state in ["jumping","rope","hurdle"] and grounded and state_time>=next_jump:
  jump(300 if state=="rope" else 350);next_jump=state_time+(1.0 if state=="rope" else 1.5)
 if state in ["play","paw"] and grounded and state_time>.35 and state_time<.45: jump(315)
 if state=="stretch" and grounded and state_time>.6 and state_time<.62: jump(200)
 if state=="sleep" or quiet: velocity.x=move_toward(velocity.x,0,650*scale_factor*dt)
 if absf(velocity.x)>8: stats.energy=maxf(0,stats.energy-dt*.0015)
 physics(dt,areas,windows if edges else [])
func decide(stats: Dictionary,options: Dictionary):
 var selected=utility.choose(stats,options,rng)
 if selected not in ["legacy","explore"]:
  if selected=="sleep": sleep_now(str(stats.get("life",{}).get("mode","free"))=="sleep");return
  if selected=="jog":change("stretch",3);events.append({"type":"exercise_request"});return
  if selected in ["feed","drink"]: events.append({"type":"need_action","action":selected})
  change(selected,12 if selected in ["jog","work","slack","read","write","computer"] else 6 if selected in ["sit","walk","look","lie","think"] else 3.5)
  if selected in ["walk","jog"]:
   direction=rng.randi_range(0,1)*2-1
   walking_speed=42 if stats.life.vitality<50 else 88 if stats.life.vitality>82 and stats.mood>75 else 68
  return
 if grounded and stats.energy<25: sleep_now(false); return
 var traits=stats.get("personality",[0,0,0]); var curious=float(traits[2])/maxf(1,float(traits[0]+traits[1]+traits[2]))
 var friendly=float(traits[1])/maxf(1,float(traits[0]+traits[1]+traits[2]))
 var mood=str(options.get("emotion","comfort"))
 if mood=="anger": change("sulk",5); return
 if mood=="sadness" and rng.randf()<.5: change("sad_rest",6); return
 if options.get("icons",true) and icon_cooldown<=0 and not options.get("icon_items",[]).is_empty() and rng.randf()<.4+curious*.2:
  if icon_visit(options.get("icon_items",[])): return
 var home=options.get("favorite_spot",[])
 if options.get("whole_screen",true) and air_cooldown<=0 and stats.energy>=25 and home is Array and home.size()==2 and rng.randf()<.18:
  var remembered=Vector2(float(home[0]),float(home[1]))
  if current_area.has_point(remembered+Vector2(108,240)*scale_factor):
   remembered.x=clampf(remembered.x,current_area.position.x,current_area.end.x-SIZE.x*scale_factor)
   remembered.y=clampf(remembered.y,current_area.position.y,current_area.end.y-FEET*scale_factor)
   start_float(remembered); return
 if options.get("whole_screen",true) and air_cooldown<=0 and stats.energy>=25 and rng.randf()<.6:
  var point=Vector2(rng.randf_range(current_area.position.x,current_area.end.x-SIZE.x*scale_factor),rng.randf_range(current_area.position.y,current_area.end.y-FEET*scale_factor))
  start_float(point); return
 var roll=rng.randf()
 if friendly>.5 and roll>.9 and affection_cooldown<=0:
  affection_cooldown=180; change("greet",3)
 elif roll<.43:
  direction=rng.randi_range(0,1)*2-1; change("walk",rng.randf_range(3,7))
 elif roll<.58: change("groom",rng.randf_range(3,5))
 elif roll<.72: change("stretch",2.5)
 elif roll<.84: change("sit",rng.randf_range(5,10))
 else: change("idle",rng.randf_range(3,6))
func jump(strength: float):
 if not grounded: return
 velocity.y=-strength*scale_factor; grounded=false; support_id=""
func rect_of(w: Dictionary) -> Rect2:
 return Rect2(float(w.get("x",0)),float(w.get("y",0)),float(w.get("w",0)),float(w.get("h",0)))
func physics(dt: float,areas: Array,windows: Array):
 var before=pos
 var feet_before=pos.y+FEET*scale_factor
 if grounded and support_id=="":
  grounded=absf(feet_before-current_area.end.y)<3*scale_factor
 elif grounded and support_id!="":
  grounded=pos.x+160*scale_factor>support_rect.position.x and pos.x+56*scale_factor<support_rect.end.x
  if not grounded: support_id=""
 if not grounded: velocity.y=minf(1250*scale_factor,velocity.y+1100*scale_factor*dt)
 else: velocity.y=0
 pos+=velocity*dt
 # Turn before walking off a window ledge, without teleporting across it.
 if grounded and support_id!="" and state in ["walk","jog","sprint","hurdle","circuit","flee","shelter"]:
  var left=support_rect.position.x-56*scale_factor+8*scale_factor
  var right=support_rect.end.x-160*scale_factor-8*scale_factor
  if pos.x<left and velocity.x<0: direction=1; pos.x=maxf(pos.x,left); velocity.x=0
  if pos.x>right and velocity.x>0: direction=-1; pos.x=minf(pos.x,right); velocity.x=0
 current_area=area_for(pos+Vector2(108,245)*scale_factor,areas)
 var min_x=current_area.position.x; var max_edge=current_area.end.x
 # Merge only horizontally adjacent work areas at the pet's current height.
 # Keeping the whole connected interval avoids a half-body teleport at monitor seams.
 for _pass in range(areas.size()):
  for area in areas:
   if not area is Rect2: continue
   var feet_y=pos.y+FEET*scale_factor-1
   if feet_y<area.position.y or feet_y>area.end.y+2: continue
   if area.position.x<=max_edge+1 and area.end.x>=min_x-1:
    min_x=minf(min_x,area.position.x); max_edge=maxf(max_edge,area.end.x)
 var max_x=maxf(min_x,max_edge-SIZE.x*scale_factor)
 if pos.x<min_x: pos.x=min_x; velocity.x=0; direction=1
 if pos.x>max_x: pos.x=max_x; velocity.x=0; direction=-1
 var floor_y=current_area.end.y
 var chosen=""
 var chosen_rect=Rect2()
 var feet_after=pos.y+FEET*scale_factor
 if velocity.y>=0:
  for w in windows:
   if not w is Dictionary: continue
   var rect=rect_of(w)
   if rect.size.x<120*scale_factor or rect.position.y<current_area.position.y+FEET*scale_factor: continue
   if pos.x+160*scale_factor<=rect.position.x or pos.x+56*scale_factor>=rect.end.x: continue
   if feet_before<=rect.position.y+2 and feet_after>=rect.position.y and rect.position.y<floor_y:
    floor_y=rect.position.y; chosen=str(w.get("id","")); chosen_rect=rect
  if feet_after>=floor_y:
   var was_falling=not grounded and velocity.y>150*scale_factor
   pos.y=floor_y-FEET*scale_factor; velocity.y=0; grounded=true; support_id=chosen; support_rect=chosen_rect
   if was_falling: landing_time=.2
 # Top boundary respects a monitor's work area; no offscreen drag or jump.
 if pos.y<current_area.position.y: pos.y=current_area.position.y; velocity.y=maxf(0,velocity.y)
 # A monitor unplug or a drag into a gap is recovered safely.
 if not pos.is_finite() or pos.distance_to(before)>3000: reset_position(areas)
func drag_motion(delta: Vector2,dt: float):
 # Keep the original directional running loop while being dragged.
 state="drag"; state_time+=maxf(0,dt)
 if absf(delta.x)>=.7*scale_factor: direction=1 if delta.x>0 else -1
func frame_info() -> Vector2i:
 var row=0; var frame=0
 match state:
  "walk","jog","sprint","hurdle","circuit","float","follow","flee","shelter": row=1 if direction>0 else 2; frame=int(state_time*10)%8
  "sleep": row=7; frame=3
  "sleepy":row=7;frame=2
  "caught":row=3;frame=int(state_time*5)%4
  "pet","soothe": row=5; frame=mini(7,int(state_time*3))
  "feed": row=6; frame=int(state_time*3)%6
  "groom": row=8; frame=int(state_time*3)%6
  "stretch","play","paw","jumping","rope","aerobic": row=4; frame=mini(4,int(state_time*2))
  "look": row=9; frame=gaze_frame
  "sit","work","read","write","computer","think","slack","drink","hover","icon_watch","winded","lie": row=4; frame=0
  "wash":row=8;frame=int(state_time*3)%6
  "yawn","wake","roll":row=4;frame=mini(4,int(state_time*2))
  "dizzy": row=10;frame=int(state_time*2)%4
  "ear": row=3; frame=int(state_time*7)%4
  "tail","sulk": row=10; frame=int(state_time*4)%8
  "sad_rest": row=9; frame=7
  "drag": row=1 if direction>0 else 2; frame=int(state_time*12)%8
  "greet": row=3; frame=int(state_time*3)%4
  _: frame=int(state_time*4)%6
 if not grounded and state not in ["drag","float","follow","hover","icon_watch"]: row=4; frame=2
 if state=="idle":
  if emotion_tag=="anger": row=10; frame=2
  elif emotion_tag=="sadness": row=9; frame=7
  elif emotion_tag=="joy": row=3; frame=int(state_time*4)%4
 return Vector2i(row,frame)
func state_label() -> String:
 return {"idle":"陪伴中","walk":"散步","rope":"跳绳","jumping":"轻轻跳跃","hurdle":"障碍小跑","circuit":"桌面巡回跑","aerobic":"轻健身操","sleepy":"刚睡醒","caught":"被发现摸鱼","jog":"慢跑","sprint":"短跑","drink":"喝水","work":"陪伴工作","slack":"偷偷摸鱼","float":"冰晶巡游","hover":"停在冰晶上","icon_watch":"好奇地观察图标","follow":"追着你玩","sleep":"安静睡眠","look":"看着你","groom":"整理毛发","stretch":"伸伸懒腰","sit":"靠边休息","play":"玩耍","feed":"吃点心","pet":"享受摸摸头","drag":"跟着你跑","greet":"开心回应","dizzy":"晕乎乎地缓一会儿","winded":"跑累了休息","flee":"让开鼠标","shelter":"靠边让你工作"}.get(state,"陪伴中")

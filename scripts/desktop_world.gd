class_name PetDesktopWorld
extends Node
const ObjectWindow=preload("res://scripts/desktop_object.gd")
signal activity(action: String,text: String)
var objects: Dictionary={}
var save_state: Dictionary
var target=""
var return_origin=Vector2.ZERO
var returning=false
var toy_play_time=0.0
var toy_cooldown=0.0
var idle_seconds={}
var rounds=0
var last_toy="ball"
var score=0
var waiting_for_throw=true
var game=false
var game_left=0.0
const PROPS=["nest","bed","sofa","water","food","desk","book","computer","scale","mat","treadmill"]
const TOYS=["ball","yarn","butterfly","bubble","laser","frisbee","paper","wand"]
func summon(kind: String,where: Vector2,theme: Theme):
 if kind not in PROPS and kind not in TOYS:return
 idle_seconds[kind]=0.0
 if objects.has(kind):
  var existing=objects[kind]
  if not existing.enabled:existing.position=Vector2i(safe_position(where))
  existing.enabled=true;existing.show();return
 var object=ObjectWindow.new();object.kind=kind;object.prop=kind in PROPS;object.theme=theme;add_child(object);object.position=Vector2i(safe_position(where))
 object.moved.connect(func():
  idle_seconds[kind]=0.0
  save_positions()
  if game and kind=="ball" and not returning:waiting_for_throw=false;toy_cooldown=0
 )
 object.removed.connect(func():
  put_away(kind)
  save_positions()
  if game and kind=="ball":finish_game()
 )
 object.activated.connect(func():
  idle_seconds[kind]=0.0
  if object.prop:activity.emit("invite_prop",kind)
  else:object.velocity=Vector2(240,-220)
 )
 objects[kind]=object;save_positions()
func save_positions():
 if save_state==null:return
 save_state.clear()
 for kind in objects:
  var object=objects[kind]
  if object.enabled and object.prop:save_state[kind]=[object.position.x,object.position.y]
func put_away(kind: String):
 if not objects.has(kind):return
 var object=objects[kind]
 object.enabled=false;object.dragging=false;object.velocity=Vector2.ZERO;object.hide()
 if target==kind:target="";returning=false;toy_play_time=0
func restore(data: Dictionary,theme: Theme):
 if game:finish_game(false)
 for object in objects.values():object.queue_free()
 objects.clear();target="";returning=false
 save_state=data
 var placements=data.duplicate(true)
 for kind in placements:
  var point=placements[kind]
  if kind in PROPS and point is Array and point.size()==2 and (point[0] is int or point[0] is float) and (point[1] is int or point[1] is float):summon(kind,Vector2(float(point[0]),float(point[1])),theme)
func hide_all():
 if game:finish_game(false)
 for kind in objects:put_away(kind)
 save_positions()
 target="";returning=false
func set_display(value: bool):
 for object in objects.values():object.visible=value and object.enabled
func tick(dt: float,brain,stats: Dictionary,areas: Array,allowed: bool):
 if game and (stats.energy<40 or stats.pet.fatigue>35 or brain.state in ["sleep","winded","dizzy"]):
  finish_game(false)
 set_display(allowed)
 if not allowed:return
 toy_cooldown=maxf(0,toy_cooldown-dt)
 if game:
  game_left-=dt
  if game_left<=0:finish_game();return
 for object in objects.values():
  if object.enabled and not object.prop and not (game and object.kind=="ball"):
   idle_seconds[object.kind]=0.0 if object.dragging else float(idle_seconds.get(object.kind,0))+dt
   if idle_seconds[object.kind]>=120:
    var chasing=target==object.kind
    put_away(object.kind)
    if chasing and brain.state=="float":brain.change("idle",2)
    continue
  if object.visible:object.advance(dt,brain.area_for(Vector2(object.position),areas))
 if target!="":
  if not objects.has(target) or not objects[target].visible or stats.energy<25 or stats.pet.fatigue>55 or brain.state in ["drag","sleep","dizzy","winded"]:
   target="";returning=false;return
  var object=objects[target]
  if object.dragging and target not in ["laser","wand"]:return
  if returning:
   object.position=Vector2i(brain.pos+Vector2(140,165)*brain.scale_factor)
   if brain.pos.distance_to(return_origin)<12:
    score+=1;rounds+=1;last_toy=target
    if game:waiting_for_throw=true
    activity.emit("toy_finished","把玩具带回来了")
    target="";returning=false;toy_cooldown=12;brain.change("play",3)
    if game and rounds>=5:finish_game()
   return
  var goal=target_position(object,brain)
  if brain.pos.distance_to(goal)<45:
   if object.prop:
    var kind=target;target="";use_prop(kind,brain,stats)
   else:
    if target in ["laser","wand","paper","bubble","butterfly"]:
     var kind=target;last_toy=kind;target="";toy_cooldown=8;brain.change("paw" if kind in ["laser","wand"] else "play",3)
     if kind=="paper":object.velocity=Vector2(brain.direction*200,-90)
     elif kind=="bubble":object.enabled=false;object.hide()
     elif kind=="butterfly":object.velocity=Vector2(brain.direction*120,-90)
     activity.emit("toy_finished","和玩具互动了一会儿")
    elif target=="yarn" and toy_play_time<4:
     toy_play_time+=dt;object.velocity=Vector2(sin(toy_play_time*5)*80,0);brain.change("play",1)
    else:
     returning=true;toy_play_time=0;object.velocity=Vector2.ZERO;brain.start_float(return_origin)
   return
  brain.air_target=goal
  if brain.state!="float":brain.change("float",10)
  brain.remaining=maxf(2,brain.remaining)
  return
 if game and waiting_for_throw:return
 if toy_cooldown>0 or brain.state not in ["idle","look","walk","sit","hover","jog"]:return
 var candidates=[]
 var counts=stats.get("growth",{}).get("toy_counts",{})
 for kind in objects:
  var object=objects[kind]
  if not object.visible or (object.dragging and kind not in ["wand","laser"]) or object.prop:continue
  if game and kind!="ball":continue
  if stats.energy<40 or stats.pet.fatigue>35:return
  candidates.append(kind)
 if candidates.is_empty():return
 candidates.sort_custom(func(a,b):return minf(6,counts.get(a,0))-(7 if last_toy==a else 0)>minf(6,counts.get(b,0))-(7 if last_toy==b else 0))
 target=candidates[0];toy_play_time=0;return_origin=brain.pos;brain.start_float(target_position(objects[target],brain))
func visit(kind: String,brain):
 if game:return
 if not objects.has(kind) or not objects[kind].visible:return
 target=kind;returning=false;return_origin=brain.pos;brain.start_float(target_position(objects[kind],brain))
func use_prop(kind: String,brain,stats: Dictionary):
 match kind:
  "bed","nest","sofa":brain.sleep_now(false) if kind in ["bed","nest"] else brain.change("lie",25)
  "water":stats.life.thirst=minf(100,float(stats.life.thirst)+45);brain.change("drink",4)
  "food":activity.emit("feed","");brain.change("feed",4)
  "desk","book","computer":brain.change({"desk":"write","book":"read","computer":"computer"}[kind],25)
  "mat","treadmill":
   if stats.energy>55 and stats.pet.fatigue<25:brain.change("stretch",3);activity.emit("exercise","")
   else:brain.change("sit",12)
  "scale":activity.emit("say","当前虚拟体型指数：%d。"%int(stats.pet.body_weight));brain.change("look",4)
 activity.emit("prop_used",kind)
func start_game():
 if not objects.has("ball"):return
 var ball=objects.ball
 ball.velocity=Vector2.ZERO;ball.dragging=false;ball.enabled=true;ball.show()
 game=true;rounds=0;score=0;game_left=120;toy_cooldown=0;waiting_for_throw=true;target="";returning=false
 activity.emit("say","拖动小球抛给我吧，一起接回五次！")
func finish_game(celebrate=true):
 if not game:return
 game=false;game_left=0;target="";returning=false;waiting_for_throw=true
 toy_play_time=0;toy_cooldown=2
 put_away("ball")
 if not celebrate:
  activity.emit("game_cancelled","")
  return
 activity.emit("game_finished","接球挑战结束，这次接回了 %d 次。"%score)

func safe_position(point: Vector2) -> Vector2:
 var best=Rect2(0,0,1280,720);var distance=INF
 for i in range(DisplayServer.get_screen_count()):
  var area=Rect2(DisplayServer.screen_get_usable_rect(i))
  if area.has_point(point):best=area;break
  var d=point.distance_squared_to(area.get_center())
  if d<distance:best=area;distance=d
 return Vector2(clampf(point.x,best.position.x,best.end.x-88),clampf(point.y,best.position.y,best.end.y-76))

func target_position(object,brain) -> Vector2:
 var anchor=Vector2(150,220) if object.kind in ["water","food"] else Vector2(108,225) if object.kind in ["bed","nest","sofa"] else Vector2(150,190) if object.kind in ["desk","book","computer"] else Vector2(108,195)
 var point=Vector2(object.position)+Vector2(44,38)-anchor*brain.scale_factor
 var area=brain.current_area
 return Vector2(clampf(point.x,area.position.x,maxf(area.position.x,area.end.x-216*brain.scale_factor)),clampf(point.y,area.position.y,maxf(area.position.y,area.end.y-248*brain.scale_factor)))

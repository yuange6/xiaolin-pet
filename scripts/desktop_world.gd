class_name PetDesktopWorld
extends Node
const ObjectWindow=preload("res://scripts/desktop_object.gd")
signal activity(action: String,text: String)
var objects: Dictionary={}
var save_state: Dictionary
var target=""
var return_origin=Vector2.ZERO
var returning=false
var toy_cooldown=0.0
var rounds=0
var score=0
var game=false
var game_left=0.0
const PROPS=["bed","sofa","water","food","desk","book","computer","scale","mat","treadmill"]
const TOYS=["ball","yarn","butterfly","bubble","laser","frisbee","paper","wand"]
func summon(kind: String,where: Vector2,theme: Theme):
 if kind not in PROPS and kind not in TOYS:return
 if objects.has(kind):objects[kind].enabled=true;objects[kind].show();return
 var object=ObjectWindow.new();object.kind=kind;object.prop=kind in PROPS;object.theme=theme;add_child(object);object.position=Vector2i(safe_position(where))
 object.moved.connect(func():save_positions())
 object.removed.connect(func():save_positions())
 object.activated.connect(func():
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
func restore(data: Dictionary,theme: Theme):
 for object in objects.values():object.queue_free()
 objects.clear();target="";returning=false
 save_state=data
 var placements=data.duplicate(true)
 for kind in placements:
  var point=placements[kind]
  if kind in PROPS and point is Array and point.size()==2 and (point[0] is int or point[0] is float) and (point[1] is int or point[1] is float):summon(kind,Vector2(float(point[0]),float(point[1])),theme)
func hide_all():
 for object in objects.values():object.enabled=false;object.hide()
 target="";returning=false
func set_display(value: bool):
 for object in objects.values():object.visible=value and object.enabled
func tick(dt: float,brain,stats: Dictionary,areas: Array,allowed: bool):
 set_display(allowed)
 if not allowed:return
 toy_cooldown=maxf(0,toy_cooldown-dt)
 if game:
  game_left-=dt
  if game_left<=0:finish_game()
 for object in objects.values():
  if object.visible:object.advance(dt,brain.area_for(Vector2(object.position),areas))
 if target!="":
  if not objects.has(target) or not objects[target].visible or stats.energy<25 or stats.pet.fatigue>55 or brain.state in ["drag","sleep","dizzy","winded"]:
   target="";returning=false;return
  var object=objects[target]
  if object.dragging:return
  if returning:
   object.position=Vector2i(brain.pos+Vector2(140,165)*brain.scale_factor)
   if brain.pos.distance_to(return_origin)<12:
    score+=1;rounds+=1;activity.emit("toy_finished","把玩具带回来了")
    target="";returning=false;toy_cooldown=12;brain.change("play",3)
    if game and rounds>=5:finish_game()
   return
  var goal=Vector2(object.position)+Vector2(0,-150)*brain.scale_factor
  if brain.pos.distance_to(goal)<45:
   if object.prop:
    var kind=target;target="";use_prop(kind,brain,stats)
   else:
    returning=true;object.velocity=Vector2.ZERO;brain.start_float(return_origin)
   return
  brain.air_target=goal
  if brain.state!="float":brain.change("float",10)
  brain.remaining=maxf(2,brain.remaining)
  return
 if toy_cooldown>0 or brain.state not in ["idle","look","walk","sit","hover","jog"]:return
 for kind in objects:
  var object=objects[kind]
  if not object.visible or object.dragging or object.prop:continue
  if stats.energy<40 or stats.pet.fatigue>35:return
  target=kind;return_origin=brain.pos;brain.start_float(Vector2(object.position)+Vector2(0,-150)*brain.scale_factor);break
func visit(kind: String,brain):
 if not objects.has(kind) or not objects[kind].visible:return
 target=kind;returning=false;return_origin=brain.pos;brain.start_float(Vector2(objects[kind].position)+Vector2(0,-150)*brain.scale_factor)
func use_prop(kind: String,brain,stats: Dictionary):
 match kind:
  "bed","sofa":brain.sleep_now(false) if kind=="bed" else brain.change("sit",25)
  "water":stats.life.thirst=minf(100,float(stats.life.thirst)+45);brain.change("drink",4)
  "food":activity.emit("feed","");brain.change("feed",4)
  "desk","book","computer":brain.change("work",25)
  "mat","treadmill":
   if stats.energy>55 and stats.pet.fatigue<25:brain.change("stretch",3);activity.emit("exercise","")
   else:brain.change("sit",12)
  "scale":activity.emit("say","当前虚拟体型指数：%d。"%int(stats.pet.body_weight));brain.change("look",4)
 activity.emit("prop_used",kind)
func start_game():
 game=true;rounds=0;score=0;game_left=120;toy_cooldown=0
 activity.emit("say","接球挑战开始！两分钟内一起接回五次。右键菜单可以结束。")
func finish_game():
 if not game:return
 game=false;target="";returning=false
 activity.emit("game_finished","接球挑战结束，这次接回了 %d 次。"%score)

func safe_position(point: Vector2) -> Vector2:
 var best=Rect2(0,0,1280,720);var distance=INF
 for i in range(DisplayServer.get_screen_count()):
  var area=Rect2(DisplayServer.screen_get_usable_rect(i))
  if area.has_point(point):best=area;break
  var d=point.distance_squared_to(area.get_center())
  if d<distance:best=area;distance=d
 return Vector2(clampf(point.x,best.position.x,best.end.x-88),clampf(point.y,best.position.y,best.end.y-76))

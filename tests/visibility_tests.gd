extends Node
const View=preload("res://scripts/pet_view.gd")
const COUNTS=[6,8,8,4,5,8,6,6,6,8,8]
var failures=0
var cases=0
func _ready():call_deferred("run")
func run():
 var view=View.new()
 for row in range(COUNTS.size()):
  var frames=[]
  for column in range(COUNTS[row]):frames.append(load("res://assets/character/%d_%d.png"%[row,column]))
  view.frames.append(frames)
 add_child(view);view.set_process(false)
 var states=["idle","sleep","walk","pet","feed","stretch","groom","look","tail","read","write","computer","wash","drink","yawn","wake","lie","rope","aerobic","roll","sleepy","hover","dizzy","caught","greet","jog","sprint","winded","catch_ball","jumping","talk"]
 var outfits=[""]
 for item in preload("res://scripts/catalog.gd").all_items():
  if item.kind=="outfit":outfits.append(item.id)
 for outfit in outfits:
  view.appearance.outfit=outfit
  for state in states:
   view.pet_state=state;view.pose=Vector2i(0,0);view.face=-1;view.sparkle=1
   view.previous_sprite={};view.animation.blend=1;view.animation_key=state+":"+outfit
   view.queue_redraw();await get_tree().process_frame;await get_tree().process_frame
   if view.current_sprite.is_empty():
    push_error("No rendered sprite: "+outfit+"/"+state);failures+=1;continue
   for dragged in [false,true]:
    view.dragging=dragged;view.tilt=.035
    view._process(.016)
    var polygon=view.visible_polygon()
    for weight in [20,50,80]:
     view.body_weight=weight
     var rect: Rect2=view.current_sprite.rect
     for row in range(9):
      for column in range(9):
       var point=view.warp_point(rect.position+rect.size*Vector2(column/8.0,row/8.0))
       if view.current_sprite.flip:point.x=216-point.x
       point=view.get_transform()*point
       for factor in [.75,1,1.25,1.5]:
        var scaled=point*factor
        if not Rect2(-.1,-.1,216*factor+.2,252*factor+.2).has_point(scaled) or not Geometry2D.is_point_in_polygon(point,polygon):
         failures+=1
         if failures<8:push_error("Clipped vertex: %s/%s drag=%s weight=%s at %s"%[outfit,state,dragged,weight,point])
     cases+=1
 print("VISIBILITY: %d pose/drag/weight cases, four scale factors; %d failures"%[cases,failures])
 get_tree().quit(1 if failures else 0)

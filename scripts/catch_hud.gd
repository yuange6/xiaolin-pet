class_name PetCatchHUD
extends Window
signal stop_requested
var score=0
var remaining=120.0
var waiting=true
var result=false
var result_left=0.0
var pulse=0.0
var elapsed=0.0
var canvas: Control
var heading: Label
var hint: Label
func _init():
 title="冰晶接球";size=Vector2i(300,114);borderless=true;transparent=true;transparent_bg=true;unresizable=true;always_on_top=true;transient=false;unfocusable=true
func _ready():
 canvas=CatchCanvas.new();canvas.hud=self;canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(canvas)
 heading=Label.new();heading.text="冰晶接球";heading.position=Vector2(16,10);heading.add_theme_font_size_override("font_size",18);canvas.add_child(heading)
 hint=Label.new();hint.position=Vector2(16,39);hint.add_theme_font_size_override("font_size",13);hint.modulate=Color("b6d9e9");canvas.add_child(hint)
 var close=Button.new();close.text="×";close.position=Vector2(265,9);close.size=Vector2(24,24);canvas.add_child(close);close.pressed.connect(func():stop_requested.emit();hide())
 close_requested.connect(func():stop_requested.emit();hide())
func _unhandled_key_input(event):
 if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
  stop_requested.emit();hide()
func refresh(next_score: int,seconds: float,next_waiting: bool):
 if score!=next_score:pulse=1
 score=next_score;remaining=seconds;waiting=next_waiting;result=false
 heading.text="冰晶接球  ·  %d / 5"%score
 hint.text="拖动小球抛出，我来接！" if waiting else "正在追逐，把小球带回来…"
func end_result(next_score: int):
 score=next_score;result=true;result_left=4;pulse=1
 heading.text="五次都接到了！" if score>=5 else "这一小局结束啦"
 hint.text="配合得真好，休息一下吧。" if score>=5 else "接回 %d 次，下次再一起玩。"%score
 show()
func follow(point: Vector2,area: Rect2):
 var where=point+Vector2(108-size.x*.5,-size.y-8)
 if where.y<area.position.y:where.y=point.y+55
 position=Vector2i(Vector2(clampf(where.x,area.position.x,maxf(area.position.x,area.end.x-size.x)),clampf(where.y,area.position.y,maxf(area.position.y,area.end.y-size.y))))
func _process(dt):
 if not visible:return
 elapsed+=dt;pulse=maxf(0,pulse-dt*2)
 if result:
  result_left-=dt
  if result_left<=0:hide()
 if is_instance_valid(canvas):canvas.queue_redraw()
class CatchCanvas extends Control:
 var hud
 func _draw():
  var skin=StyleBoxFlat.new();skin.bg_color=Color("102c40f5");skin.border_color=Color("6eacc3");skin.set_border_width_all(1);skin.set_corner_radius_all(15);draw_style_box(skin,Rect2(1,1,298,112))
  for i in range(5):
   var center=Vector2(30+i*42,86);var radius=8.0+(sin(hud.pulse*PI)*2 if i==hud.score-1 else 0)
   var points=PackedVector2Array()
   for j in range(10):points.append(center+Vector2(cos(j*PI/5-PI/2),sin(j*PI/5-PI/2))*(radius if j%2==0 else radius*.45))
   draw_colored_polygon(points,Color("f2d89e") if i<hud.score else Color("31546c"))
  if not hud.result:
   draw_arc(Vector2(265,84),14,-PI/2,PI*1.5,40,Color("31546c"),3,true)
   draw_arc(Vector2(265,84),14,-PI/2,-PI/2+TAU*clampf(hud.remaining/120,0.01,1),40,Color("9ad6e8"),3,true)
  elif hud.score>=5:
   for i in range(8):
    var point=Vector2(250,83)+Vector2(cos(i*TAU/8+hud.elapsed),sin(i*TAU/8+hud.elapsed))*17
    draw_circle(point,1.5,Color("f2d89e"))

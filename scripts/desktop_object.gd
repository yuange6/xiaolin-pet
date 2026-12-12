class_name PetDesktopObject
extends Window
signal moved
signal activated
signal removed
var enabled=true
var kind="ball"
var prop=false
var velocity=Vector2.ZERO
var dragging=false
var offset=Vector2i.ZERO
var pointer_previous=Vector2i.ZERO
var elapsed=0.0
var ink: Control
var origin=Vector2.ZERO
func _init():
 size=Vector2i(88,76);unresizable=true;borderless=true;transparent=true;transparent_bg=true;always_on_top=true;transient=false
func _ready():
 var surface=ObjectInk.new();surface.object=self;surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(surface);ink=surface
 surface.gui_input.connect(handle_input)
 close_requested.connect(func():enabled=false;removed.emit();hide())
func handle_input(event):
 if event is InputEventMouseButton:
  if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:enabled=false;removed.emit();hide()
  if event.button_index==MOUSE_BUTTON_LEFT:
   dragging=event.pressed
   if dragging:offset=DisplayServer.mouse_get_position()-position;pointer_previous=DisplayServer.mouse_get_position();origin=Vector2(position)
   else:
    if Vector2(position).distance_to(origin)<5:activated.emit()
    moved.emit()
func advance(dt: float,area: Rect2):
 elapsed+=dt
 if dragging:
  var pointer=DisplayServer.mouse_get_position();velocity=(Vector2(pointer-pointer_previous)/maxf(dt,.001)).limit_length(650);pointer_previous=pointer
  var point=Vector2(pointer-offset)
  position=Vector2i(Vector2(clampf(point.x,area.position.x,area.end.x-88),clampf(point.y,area.position.y,area.end.y-76)))
 elif not prop:
  if kind in ["butterfly","bubble"]:
   velocity=velocity.move_toward(Vector2(cos(elapsed*1.7)*45,sin(elapsed*2.1)*35),dt*50)
  elif kind not in ["laser","wand"]:velocity.y+=dt*430
  elif kind=="wand":velocity=velocity.move_toward(Vector2.ZERO,dt*800)
  var target=Vector2(position)+velocity*dt
  if target.x<area.position.x or target.x+88>area.end.x:velocity.x*=-.7
  if target.y<area.position.y or target.y+76>area.end.y:velocity.y=-absf(velocity.y)*(.7 if kind=="ball" else .35);velocity.x*=.87
  position=Vector2i(Vector2(clampf(target.x,area.position.x,area.end.x-88),clampf(target.y,area.position.y,area.end.y-76)))
 ink.queue_redraw()
class ObjectInk extends Control:
 var object: Window
 func _draw():
  var t=object.elapsed;var c=Vector2(44,38);var blue=Color("9cdcef");var white=Color("e4f6fc")
  match object.kind:
   "ball":
    ellipse(Rect2(22,62,44,7),Color(.06,.16,.24,.18))
    for ring in range(20,0,-1):
     var light=1-float(ring)/20
     draw_circle(c+Vector2(-2,-3)*light,ring,Color("448eae").lerp(Color("b8edf8"),light*.86))
    var spin=t*(1.2+absf(object.velocity.x)*.008)
    for i in range(3):
     draw_arc(c,16,spin+i*TAU/3,spin+i*TAU/3+1.15,20,Color(.86,.98,1,.75),1.4,true)
    var star=PackedVector2Array()
    for i in range(8):star.append(c+Vector2(cos(i*PI/4+spin),sin(i*PI/4+spin))*(7 if i%2==0 else 3))
    draw_colored_polygon(star,Color("e5faff"))
    ellipse(Rect2(32,22,11,6),Color(1,1,1,.75));draw_arc(c,20,0,TAU,48,Color("b8edf8"),1,true)
   "yarn":
    draw_circle(c,21,Color("b9b2e1"))
    for i in range(5):draw_arc(c+Vector2(i*2-4,0),17,-1.7,1.7,20,white,1)
    draw_polyline(PackedVector2Array([Vector2(65,40),Vector2(78,51),Vector2(72,64)]),white,2)
   "butterfly":
    var flap=absf(sin(t*9))*9+5
    ellipse(Rect2(c+Vector2(-flap-5,-13),Vector2(flap,25)),Color("c3b7ed"));ellipse(Rect2(c+Vector2(3,-13),Vector2(flap,25)),blue);draw_line(c-Vector2(0,13),c+Vector2(0,15),white,3)
   "bubble":draw_circle(c,21,Color(.6,.85,1,.17));draw_arc(c,21,0,TAU,30,blue,2);draw_arc(c,15,3.7,4.7,10,white,3)
   "laser":draw_circle(c,7,Color(1,.4,.5,.25));draw_circle(c,3,Color("ff819e"))
   "frisbee":ellipse(Rect2(12,27,64,20),blue);ellipse(Rect2(22,31,44,10),Color("527b9e"))
   "paper":draw_colored_polygon(PackedVector2Array([Vector2(25,25),Vector2(49,18),Vector2(64,33),Vector2(58,55),Vector2(33,57),Vector2(20,41)]),white);draw_line(Vector2(29,29),Vector2(50,47),blue,2)
   "wand":draw_line(Vector2(14,64),Vector2(50,12),Color("c8a6b5"),4);draw_polyline(PackedVector2Array([Vector2(50,12),Vector2(68,24),Vector2(66,48)]),white,1);draw_circle(Vector2(66,52),8,blue)
   "nest":
    ellipse(Rect2(5,17,78,52),Color("527b9e"));ellipse(Rect2(16,27,56,34),Color("b6ddeb"));ellipse(Rect2(25,31,38,23),Color("334d6a"))
   "bed","sofa":
    draw_style_box(rounded(Color("527b9e")),Rect2(4,25,80,43));draw_style_box(rounded(blue),Rect2(10,31,68,29));draw_style_box(rounded(white),Rect2(14,33,25,14))
   "water","food":
    ellipse(Rect2(10,28,68,35),Color("527b9e"));ellipse(Rect2(14,25,60,24),blue if object.kind=="water" else Color("ddbf96"))
    if object.kind=="food":
     for i in range(5):draw_circle(Vector2(26+i*8,35+(i%2)*5),4,Color("af7c62"))
   "desk","computer","book":
    draw_style_box(rounded(Color("91aabd")),Rect2(9,40,70,10));draw_line(Vector2(16,49),Vector2(16,70),blue,4);draw_line(Vector2(71,49),Vector2(71,70),blue,4)
    if object.kind=="computer":draw_style_box(rounded(Color("527b9e")),Rect2(23,9,44,30));draw_rect(Rect2(28,14,34,20),Color("b5e6ee"))
    else:draw_colored_polygon(PackedVector2Array([Vector2(20,28),Vector2(42,24),Vector2(66,28),Vector2(64,40),Vector2(42,36),Vector2(20,40)]),white)
   "mat","treadmill":
    draw_style_box(rounded(blue),Rect2(5,43,78,24))
    for i in range(5):draw_line(Vector2(14+i*12,46),Vector2(20+i*12,63),Color("527b9e"),1)
    if object.kind=="treadmill":draw_line(Vector2(72,44),Vector2(72,12),white,3);draw_line(Vector2(72,12),Vector2(56,12),white,3)
   "scale":draw_style_box(rounded(white),Rect2(13,30,62,35));draw_rect(Rect2(31,35,26,12),blue)
 func rounded(color: Color) -> StyleBoxFlat:
  var result=StyleBoxFlat.new();result.bg_color=color;result.set_corner_radius_all(7);return result
 func ellipse(rect: Rect2,color: Color):
  draw_set_transform(rect.get_center(),0,rect.size*.5);draw_circle(Vector2.ZERO,1,color);draw_set_transform(Vector2.ZERO)

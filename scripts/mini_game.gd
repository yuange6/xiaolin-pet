class_name PetMiniGame
extends Window
signal finished(kind: String,score: int)
signal character_reaction(state: String)
const DESIGN=Vector2(252,268)
var kind="memory"
var character_frames: Array=[]
var character_appearance={"outfit":"","head":"","neck":"","brooch":""}
var character_weight=50.0
var stage: Control
var result_time=0.0
var status: Label
var detail: Label
var cards: Array=[]
var opened: Array=[]
var matched: Array=[]
var buttons: Array=[]
var turns=0
var score=0
var locked=true
var left=90.0
var generation=0
var ended=false
var elapsed=0.0
var playing=false
var particles: Array=[]
var restart: Button
func _init():
 title="小凛身边的星片";size=Vector2i(DESIGN);borderless=true;transparent=true;transparent_bg=true;unresizable=true;always_on_top=true;transient=false
func _ready():
 content_scale_size=Vector2i(DESIGN);content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 stage=MemoryStage.new();stage.game=self;stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);stage.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(stage)
 status=Label.new();status.position=Vector2(4,2);status.add_theme_font_size_override("font_size",13);status.add_theme_color_override("font_color",Color("dff6ff"));add_child(status)
 detail=Label.new();detail.visible=false;add_child(detail)
 restart=control_button("重新开始",Vector2(4,237),Vector2(118,26));restart.pressed.connect(start)
 var close=control_button("结束并退出",Vector2(130,237),Vector2(118,26));close.pressed.connect(func():finish();hide())
 close_requested.connect(func():finish();hide());start()
func control_button(text: String,where: Vector2,dimensions: Vector2) -> Button:
 var button=Button.new();button.text=text;button.position=where;button.size=dimensions
 var skin=StyleBoxFlat.new();skin.bg_color=Color("18364d");skin.border_color=Color("49768d");skin.set_border_width_all(1);skin.set_corner_radius_all(9);button.add_theme_stylebox_override("normal",skin)
 var hover=skin.duplicate();hover.bg_color=Color("25516a");button.add_theme_stylebox_override("hover",hover);add_child(button);return button
func start():
 generation+=1;var expected=generation
 ended=false;result_time=0;locked=true;playing=false;left=90;score=0;turns=0;elapsed=0;opened.clear();matched.clear();particles.clear()
 for button in buttons:remove_child(button);button.queue_free()
 buttons.clear();cards=[0,1,2,0,1,2];cards.shuffle()
 for i in range(6):
  var card=GameCard.new();card.value=cards[i];card.position=Vector2(5+(i%3)*83,34+int(i/3)*100);card.size=Vector2(76,88);add_child(card);buttons.append(card)
  card.pressed.connect(func():choose(i));card.reveal(true)
 status.text="先记住图案，星片即将翻面…";detail.text="我也会一起记。
找到两张一样的，就让它们亮起来。";react("look")
 await get_tree().create_timer(1.8).timeout
 if expected!=generation or ended:return
 for card in buttons:card.reveal(false)
 await get_tree().create_timer(.3).timeout
 if expected!=generation or ended:return
 locked=false;playing=true;update_status()
func choose(index: int):
 if ended or locked or not playing or index<0 or index>=buttons.size() or index in matched or index in opened:return
 opened.append(index);buttons[index].reveal(true)
 if opened.size()!=2:return
 locked=true;turns+=1;var expected=generation;var pair=opened.duplicate();var correct=cards[pair[0]]==cards[pair[1]]
 await get_tree().create_timer(.34 if correct else .8).timeout
 if expected!=generation or ended:return
 if correct:
  score+=1;matched.append_array(pair)
  for i in pair:buttons[i].matched=true;burst(buttons[i].position+buttons[i].size*.5)
  detail.text=["这一对亮起来了。","配合得不错，继续找下一对。","我记得那边还有一张。","慢慢来，不用急。"][score%4];react("greet")
 else:
  for i in pair:buttons[i].shake();buttons[i].reveal(false)
  detail.text="差一点。
记下它们的位置，下一次就更容易了。";react("look")
 opened.clear();locked=false;update_status()
 if score==3:finish()
func react(next: String):
 character_reaction.emit(next)
func burst(where: Vector2):
 for i in range(14):particles.append({"position":where,"velocity":Vector2(cos(i*TAU/14),sin(i*TAU/14))*randf_range(35,110),"life":1.0,"color":Color("f3ddaa") if i%3==0 else Color("9cdff1")})
func update_status():
 if ended:return
 status.text="星片 %d / 3   ·   %d 次   ·   %d 秒"%[score,turns,ceili(left)]
func _process(dt):
 if not visible:return
 elapsed+=dt
 if ended:
  result_time+=dt
  if result_time>4:hide()
 if playing and not ended:
  left=maxf(0,left-dt);update_status()
  if left<=0:finish()
 for particle in particles:
  particle.position+=particle.velocity*dt;particle.velocity.y+=dt*80;particle.life-=dt
 particles=particles.filter(func(particle):return particle.life>0)
 if is_instance_valid(stage):stage.queue_redraw()
func finish():
 if ended:return
 ended=true;playing=false;locked=true
 if score==3:
  status.text="三对星片全部点亮了！";detail.text="我们把这一小片星空
记住了。做得很好。";react("greet")
  burst(Vector2(64,100));burst(Vector2(192,180))
 else:status.text="这次点亮了 %d 对，休息一下也很好。"%score;detail.text="谢谢你陪我玩。
想再试一次时，我还在这里。";react("look")
 finished.emit("memory",score)
func follow(point: Vector2,factor: float,area: Rect2):
 var fitted=DESIGN.min((area.size-Vector2(16,16)).max(Vector2(160,180)))
 if size!=Vector2i(fitted):size=Vector2i(fitted)
 var right=point.x+216*factor+8
 var x=right if right+size.x<=area.end.x else point.x-size.x-8
 position=Vector2i(clampf(x,area.position.x,maxf(area.position.x,area.end.x-size.x)),clampf(point.y+252*factor-size.y,area.position.y,maxf(area.position.y,area.end.y-size.y)))
func _unhandled_key_input(event):
 if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:finish();hide()
class MemoryStage extends Control:
 var game
 func _draw():
  for particle in game.particles:
   var alpha=clampf(particle.life,0,1);var color=particle.color;color.a=alpha
   draw_line(particle.position-Vector2(3,0),particle.position+Vector2(3,0),color,1.5);draw_line(particle.position-Vector2(0,3),particle.position+Vector2(0,3),color,1.5)
class GameCard extends Control:
 signal pressed
 var value=0
 var face_up=false
 var matched=false
 var flip_scale=1.0
 var hover=0.0
 var wobble=0.0
 var tween: Tween
 func _ready():
  mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;focus_mode=Control.FOCUS_ALL;tooltip_text=""
  gui_input.connect(func(event):
   if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:pressed.emit()
   elif event is InputEventKey and event.pressed and event.keycode in [KEY_SPACE,KEY_ENTER]:pressed.emit()
  )
 func reveal(next: bool):
  if is_instance_valid(tween):tween.kill()
  tween=create_tween();tween.tween_property(self,"flip_scale",.02,.11).set_trans(Tween.TRANS_QUAD)
  tween.tween_callback(func():face_up=next)
  tween.tween_property(self,"flip_scale",1.0,.14).set_trans(Tween.TRANS_QUAD)
 func shake():wobble=1
 func _process(dt):
  hover=move_toward(hover,1.0 if get_rect().has_point(get_parent().get_mouse_position()) else 0.0,dt*7);wobble=maxf(0,wobble-dt*3);queue_redraw()
 func _draw():
  var center=size*.5;var offset=Vector2(sin(wobble*30)*wobble*4,0)
  draw_set_transform(center+offset,0,Vector2(flip_scale*(1+hover*.025),1+hover*.025))
  var rect=Rect2(-center,size);var skin=StyleBoxFlat.new();skin.set_corner_radius_all(13);skin.set_border_width_all(1)
  skin.bg_color=Color("e6f0f4") if face_up else Color("1c3a53");skin.border_color=Color("f2d79e") if matched else Color("8cc6dc") if hover>.2 else Color("40667f")
  skin.shadow_color=Color(0,0,0,.24);skin.shadow_size=4;skin.shadow_offset=Vector2(0,3);draw_style_box(skin,rect)
  if face_up:draw_symbol(value)
  else:
   draw_arc(Vector2.ZERO,24,0,TAU,32,Color("47738e"),1)
   for i in range(6):
    var direction=Vector2(cos(i*TAU/6),sin(i*TAU/6));draw_line(direction*6,direction*17,Color("86b6cc"),2)
   draw_circle(Vector2.ZERO,3,Color("a6d4e2"))
  if matched:draw_arc(Vector2.ZERO,35,0,TAU,40,Color(.8,.63,.3,.28),2)
  draw_set_transform(Vector2.ZERO)
 func draw_symbol(symbol: int):
  match symbol:
   0:
    for i in range(6):
     var direction=Vector2(cos(i*TAU/6),sin(i*TAU/6));var normal=direction.orthogonal();draw_line(direction*2,direction*27,Color("4f9abb"),3,true)
     draw_line(direction*16,direction*10+normal*7,Color("4f9abb"),2,true);draw_line(direction*16,direction*10-normal*7,Color("4f9abb"),2,true)
    draw_circle(Vector2.ZERO,4,Color("9edbe9"))
   1:
    var leaf=PackedVector2Array([Vector2(-22,23),Vector2(-24,2),Vector2(-12,-20),Vector2(20,-29),Vector2(23,-6),Vector2(13,12)])
    draw_colored_polygon(leaf,Color("5caa90"));draw_line(Vector2(-18,22),Vector2(15,-22),Color("c6e7b4"),2,true)
    for i in range(3):draw_line(Vector2(-12+i*7,15-i*10),Vector2(-20+i*8,1-i*10),Color("b0d7aa"),1.5,true)
   2:
    var points=PackedVector2Array()
    for i in range(10):points.append(Vector2(cos(i*PI/5-PI/2),sin(i*PI/5-PI/2))*(29 if i%2==0 else 13))
    draw_colored_polygon(points,Color("dfb768"));draw_line(Vector2(-6,-13),Vector2(-11,1),Color("fff1c3"),3,true)
   3:
    draw_circle(Vector2.ZERO,28,Color("a7a8cf"));draw_circle(Vector2(13,-9),24,Color("e6f0f4"));draw_circle(Vector2(-15,8),3,Color("c9c9e5"));draw_circle(Vector2(-8,19),2,Color("c9c9e5"))
   4:
    var diamond=PackedVector2Array([Vector2(0,-31),Vector2(24,-9),Vector2(17,18),Vector2(0,31),Vector2(-18,17),Vector2(-24,-9)])
    draw_colored_polygon(diamond,Color("70b9ce"));draw_colored_polygon(PackedVector2Array([Vector2(0,-31),Vector2(5,2),Vector2(-24,-9)]),Color("bce8ed"));draw_colored_polygon(PackedVector2Array([Vector2(5,2),Vector2(24,-9),Vector2(17,18),Vector2(0,31)]),Color("448cae"));draw_line(Vector2(-24,-9),Vector2(5,2),Color("e2f5f4"),1.5,true)
   5:
    for i in range(5):draw_circle(Vector2(cos(i*TAU/5-PI/2),sin(i*TAU/5-PI/2))*17,13,Color("dba6b9"))
    draw_circle(Vector2.ZERO,10,Color("edcf8f"));draw_circle(Vector2(-2,-2),3,Color("fff0c1"))

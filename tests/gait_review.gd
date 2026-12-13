extends Node2D
const View=preload("res://scripts/pet_view.gd")
const Catalog=preload("res://scripts/catalog.gd")
const COUNTS=[6,8,8,4,5,8,6,6,6,8,8]

func _ready():
 var weight_mode="--weight" in OS.get_cmdline_user_args()
 var frames=[]
 for row in range(COUNTS.size()):
  var items=[]
  for i in range(COUNTS[row]): items.append(load("res://assets/character/%d_%d.png"%[row,i]))
  frames.append(items)
 var board=SubViewport.new()
 board.size=Vector2i(216*5,252*6)
 board.transparent_bg=true
 board.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 add_child(board)
 var outfits=[""]+Catalog.all_items().map(func(item):return item.id)
 var strip=Image.create(1296,504,false,Image.FORMAT_RGBA8)
 var actors=[]
 var failures=0
 for k in range(12):
  var t=k/12.0
  if not is_equal_approx(View.Runner.arm_angle(t)+View.Runner.arm_angle(t+.5),-.32):failures+=1
  if t<=.36 and not is_equal_approx(View.Runner.foot(t).x+t*View.Runner.STRIDE,View.Runner.foot(0).x):failures+=1
 board.size=Vector2i(432*4,252*4)
 for i in range(outfits.size()):
  for side in [-1,1]:
   var v=View.new()
   v.frames=frames;v.appearance.outfit=outfits[i];v.face=side;v.last_face=side;v.pet_state="sprint"
   v.position=Vector2((i%4)*432+(216 if side>0 else 0),int(i/4)*252)
   board.add_child(v);v.set_process(false);v.animation.blend=1;actors.append(v)
 for action in ["walk","sprint"]:
  for phase in range(24):
   for v in actors:
    v.pet_state=action;v.stride_phase=phase/24.0;v.run_mix=0 if action=="walk" else 1;v.motion_time=1;v.travel_speed=0;v._process(0);v.queue_redraw()
    if not "--raw" in OS.get_cmdline_user_args() and v.current_sprite.gait_frame!=phase:failures+=1
    var rect=v.current_sprite.rect
    if v.current_sprite.flip!=((action=="sprint" or v.current_sprite.has("runner")) and v.face<0) or not Rect2(0,0,216,252).encloses(rect):failures+=1
   for i in range(outfits.size()):
    if action=="sprint" and not "--raw" in OS.get_cmdline_user_args() and View.Runner.IDS[actors[2*i].current_sprite.runner]!=outfits[i]:failures+=1
    var l=actors[2*i].current_sprite;var r=actors[2*i+1].current_sprite
    if action=="sprint" and (l.rect!=r.rect or l.get("runner")!=r.get("runner") or l.gait_frame!=r.gait_frame):failures+=1
   await RenderingServer.frame_post_draw
   var img=board.get_texture().get_image()
   if action=="sprint" and phase%2==0:
    strip.blit_rect(img,Rect2i(1512,252,216,252),Vector2i(int(phase/2)%6*216,int(phase/12)*252))
   img.save_png("user://audit-%s-%02d.png"%[action,phase])
   for i in range(outfits.size()):
    for side in range(2):
     var sub=img.get_region(Rect2i((i%4)*432+216*side,int(i/4)*252,216,252))
     if sub.get_used_rect().size.y<80:failures+=1
 for v in actors:
  v.face=-v.face
  v._process(.045)
  if not v.current_sprite.get("turn",false):failures+=1
  for tick in 8:v._process(.04)
  if v.current_sprite.flip!=(v.face<0) or v.current_sprite.get("turn",false):failures+=1
  v.pet_state="drag";v.dragging=true;v._process(.05)
  var first=v.current_sprite.gait_frame
  v.face=-v.face;v.pose.y=3;v._process(.12)
  if v.current_sprite.flip!=(v.face<0) or not v.current_sprite.has("held"):failures+=1
  v._process(.31)
  if first==v.current_sprite.gait_frame:failures+=1
  v.pet_state="idle";v.dragging=false;v._process(.02)
  if v.animation.blend!=1:failures+=1
  v.pet_state="walk";v.travel_speed=0;v._process(.1)
  var phase_before=v.stride_phase
  v._process(.2)
  if v.stride_phase!=phase_before:failures+=1
  v.travel_speed=View.Runner.WALK;v._process(.25)
  if not is_equal_approx(v.stride_phase,.25):failures+=1
 var sequence=Image.create(864,378,false,Image.FORMAT_RGBA8)
 for k in range(24):
  for v in actors:
   v.pet_state="walk" if k<7 or k in [17,18] else "sprint" if k<17 else "idle"
   v.travel_speed=78 if v.pet_state=="walk" else 165 if k<17 else 0
   if k==0:
    v.release_time=1.0;v.motion_time=0;v.stride_phase=0
   var before=v.stride_phase
   v._process(1.0/(20 if v.pet_state=="walk" else 24))
   if k<19 and fposmod(v.stride_phase-before,1.0)>.1:failures+=1
   if k==0 and not v.current_sprite.get("turn",false):failures+=1
   if k==22 and not v.current_sprite.get("turn",false):failures+=1
   if k==23 and v.current_sprite.has("runner"):failures+=1
  await RenderingServer.frame_post_draw
  if k in [19,20,21] and not actors[15].current_sprite.has("runner"):failures+=1
  var tile=board.get_texture().get_image().get_region(Rect2i(1512,252,216,252))
  if tile.get_used_rect().size.y<150:failures+=1
  tile.resize(108,126,Image.INTERPOLATE_BILINEAR)
  sequence.blit_rect(tile,Rect2i(0,0,108,126),Vector2i(k%8*108,int(k/8)*126))
 sequence.save_png("user://transitions.png")
 strip.save_png("user://summer-cycle.png")
 print("GAIT_RESULT 14 outfits, 2 directions, 2 gaits, 24 phases, drag and release errors=",failures)
 get_tree().quit(int(failures>0))

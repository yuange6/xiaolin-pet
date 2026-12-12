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
 var args=OS.get_cmdline_user_args()
 var pass_id=args[0] if args else "1"
 var states=["idle","walk","sprint","drag","pet","feed","stretch","groom","look","tail","read","write","computer","wash","drink","yawn","wake","lie","rope","aerobic","roll","sleepy","sleep","talk"]
 board.size=Vector2i(216*8,252*3)
 var small=Image.create(8*108,3*126*4,false,Image.FORMAT_RGBA8)
 var actors=[]
 for i in range(24):
  var v=View.new()
  v.frames=frames
  board.add_child(v);v.set_process(false);actors.append(v)
 for j in range(outfits.size()):
  for i in range(24):
   var v=actors[i]
   v.appearance.outfit=outfits[j];v.pet_state=states[i];v.dragging=i==3;v.tilt=.13
   v.origin=Vector2(i%8*216,int(i/8)*252);v.face=-1 if pass_id=="4" else 1;v.pose=Vector2i.ZERO
   if int(pass_id)>=3:
    v.pet_state=["walk","sprint","drag"][int(i/8)]
    v.dragging=i>=16;v.tilt=.13*cos(TAU*i/8)
   v.motion_time=1;v.run_mix=-1;v.travel_speed=0;v.stride_phase=.0;v._process(.016);v.animation.blend=1;v.previous_sprite={}
   if int(pass_id)>=3:v.stride_phase=(i%8)/8.0
   v._process(0)
  await RenderingServer.frame_post_draw
  var img=board.get_texture().get_image()
  var sizes=[]
  for i in range(24):
   var box=img.get_region(Rect2i(i%8*216,int(i/8)*252,216,252)).get_used_rect()
   sizes.append(box.size.y)
  print(outfits[j],sizes)
  if j in [0,1,7,12]:
   img.resize(864,378,Image.INTERPOLATE_BILINEAR)
   small.blit_rect(img,Rect2i(0,0,864,378),Vector2i(0,[0,1,7,12].find(j)*378))
 small.save_png("user://poses-"+pass_id+".png")
 get_tree().quit()

class_name PetView
extends Node2D
const AnimController=preload("res://scripts/animation.gd")
var animation=AnimController.new()
var body_weight=50.0
var mesh_cache={}
var previous_sprite={}
var current_sprite={}
var animation_key=""
var origin=Vector2.ZERO
var state_clock=0.0
var travel_speed=-1.0
var stride_phase=0.0
var held_clock=0.0
var was_held=false
const TRAVEL=["walk","jog","sprint","hurdle","circuit","flee","shelter","follow","float"]
const LEFT_ROWS=["knit","stars","sakura","sailor","spring","summer","autumn","winter","velvet","noir","secret_fengguan","secret_moonlaurel"]
var stride_sets={}
var run_mix=-1.0
var motion_time=0.0
var stopping={}
var swing=0.0
var swing_speed=0.0
var release_time=1.0
static var gait_offsets=JSON.parse_string(FileAccess.get_file_as_string("res://assets/life_actions/gait_offsets.json"))
func gait_frames(id: String,left: bool,walk: bool) -> Dictionary:
 var key=id+str(left)+str(walk)
 if stride_sets.has(key):return stride_sets[key]
 var poses=[]
 if id=="":
  poses=frames[2 if left else 1]
 elif id=="mint":
  var seq=("mint_walk_left" if left else "mint_walk") if walk else ("mint_left" if left else "mint_run")
  for i in range(6):poses.append(sequence_frame(seq,i))
 elif left:
  var row=LEFT_ROWS.find(id)
  var path="res://assets/life_actions/left_%d.png"%int(row/4)
  if not sheets.has(path):sheets[path]=load(path)
  var sheet=sheets[path]
  for i in range(4):poses.append(prepared_frame(sheet,path,4*(row%4)+i,4,sheet.get_size()/4.0,"left:"+path))
 else:
  for i in range(4):poses.append(outfit_frame(id,4+i))
 var extent=Vector2.ZERO
 for tex in poses:extent=extent.max(tex.get_size())
 var fit=minf(190.0/extent.x,(198.0 if id=="" else 176.0 if id=="mint" else 187.0)/extent.y)
 var offset_key=("default" if id=="" else id)+("_l" if left else "_r")+("_walk" if walk else "_run")
 stride_sets[key]={"offsets":gait_offsets[offset_key],"poses":poses,"extent":extent,"fit":fit}
 return stride_sets[key]
const Runner=preload("res://scripts/runner.gd")
func gait_sprite(id: String):
 var walk=not dragging and pet_state in ["walk","shelter","follow"]
 if not "--raw" in OS.get_cmdline_user_args():
  current_sprite=Runner.sprite(id,stride_phase,face)
  current_sprite.pace=run_mix if run_mix>=0 else (0.0 if walk else 1.0)
  return
 var gait=gait_frames(id,walk and face<0,walk)
 var frame=int(stride_phase*gait.poses.size())%gait.poses.size()
 var tex=gait.poses[frame]
 var size=tex.get_size()*gait.fit
 var top=246-size.y
 var x=108-size.x*.5
 if id=="" or (id=="mint" and not walk):top=246-gait.extent.y*gait.fit
 if id=="mint":
  # Align the forehead rather than the animated tail or extended shoes.
  var anchors=([.33,.29,.29,.34,.29,.29] if face<0 else [.75,.69,.68,.74,.72,.68]) if walk else [.74,.78,.70,.74,.79,.70]
  x=clampf(108+(face if walk else 1)*24-size.x*anchors[frame],8,208-size.x)
 x=clampf(x+float(gait.offsets[frame]),8,208-size.x)
 current_sprite={"texture":tex,"rect":Rect2(Vector2(x,top),size),"flip":not walk and face<0,"gait_frame":frame}
const Catalog=preload("res://scripts/catalog.gd")
var frames: Array=[]
var appearance={"outfit":"","head":"","neck":"","brooch":""}
var pose=Vector2i(0,0)
var pet_state="idle"
var face=1
var emotion="comfort"
var dragging=false
var tilt=0.0
var landing=0.0
var sparkle=0.0
var elapsed=0.0
var dizziness=0.0
var cached_outfit=null
var sheets={}
var regions={}
var atlas_metadata={}
signal bounds_changed
var body_variant="normal"
func atlas(texture: Texture2D,cell: Rect2,key: String) -> AtlasTexture:
 if regions.has(key): return regions[key]
 var image=texture.get_image().get_region(Rect2i(cell))
 # Scan alpha bounds directly. Polygon tracing can become extremely slow on
 # detailed generated sprites with small disconnected translucent pixels.
 var bitmap=BitMap.new();bitmap.create_from_image_alpha(image,.5)
 var left=image.get_width();var top=image.get_height();var right=-1;var bottom=-1
 for y in range(image.get_height()):
  for x in range(image.get_width()):
   if bitmap.get_bit(x,y):
    left=mini(left,x);top=mini(top,y);right=maxi(right,x);bottom=maxi(bottom,y)
 var bounds=Rect2(Vector2.ZERO,cell.size) if right<left else Rect2(left,top,right-left+1,bottom-top+1).grow(3).intersection(Rect2(Vector2.ZERO,cell.size))
 var result=AtlasTexture.new(); result.atlas=texture; result.region=Rect2(cell.position+bounds.position,bounds.size)
 regions[key]=result; return result
func outfit_frame(id: String,index: int) -> AtlasTexture:
 if body_variant=="normal" or not ResourceLoader.exists("res://assets/"+id+".png"):
  var full=full_frame(id,index)
  if full!=null:return full
 var key=id if body_variant=="normal" else id+"_"+body_variant
 var path="res://assets/"+id+".png" if body_variant=="normal" else "res://assets/body_variants/"+key+".png"
 if not ResourceLoader.exists(path): key=id;path="res://assets/"+id+".png"
 if not sheets.has(key): sheets[key]=load(path)
 return atlas(sheets[key],Rect2((index%4)*384,(index/4 as int)*512,384,512),key+str(index))
func extra_frame(id: String,index: int) -> AtlasTexture:
 var full=full_frame(id,index+8)
 if full!=null:return full
 var key=id+"_extra"
 if not sheets.has(key): sheets[key]=load("res://assets/extra_actions/"+key+".png")
 return atlas(sheets[key],Rect2((index%4)*384,(index/4 as int)*512,384,512),key+str(index))
func portrait_texture(id: String) -> Texture2D:
 if id=="": return frames[0][0] if not frames.is_empty() else null
 if Catalog.slot(id)=="outfit": return outfit_frame(id,0)
 var detail=Catalog.detail(id)
 return outfit_frame(str(detail.outfit),0) if not detail.is_empty() else null
func _ready():
 origin=position
 # Suppress faint rectangular matte left around older outfit textures.
 var matte=Shader.new()
 matte.code="""shader_type canvas_item;
 varying vec4 tint;
 uniform vec4 follow;
 uniform vec3 neck;
 uniform bool replace_head=false;
 varying vec2 bind_pos;
 uniform vec3 eyelid;
 varying float body;
 void vertex() {
  tint=COLOR;
  bind_pos=VERTEX;
  body=0.0;
  if (COLOR.r<0.01 && COLOR.g<0.01 && COLOR.b<0.01) {
   body=1.0;
   tint=vec4(1.0);
   vec2 p=VERTEX;
   // Rotate the skull about the collar. Only the neck blends into the torso.
   vec2 joint=vec2(2.0,-43.0);
   float head=1.0-smoothstep(-61.0,-37.0,p.y);
   float c=cos(neck.z);
   float sn=sin(neck.z);
   vec2 skull=joint+mat2(vec2(c,sn),vec2(-sn,c))*(p-joint)+neck.xy;
   VERTEX=mix(p,skull,head);
   float rear=smoothstep(18.0,85.0,-p.x);
   float hair=rear*(1.0-smoothstep(-63.0,-35.0,p.y));
   float tail=rear*smoothstep(-66.0,-28.0,p.y);
   float hem=smoothstep(-23.0,16.0,p.y)*(1.0-rear);
   VERTEX.y+=dot(vec3(hair,tail,hem),follow.xyz);
   VERTEX.x+=hem*follow.w-hair*follow.x*0.33;
  }
 }
 void fragment() {
  vec4 pixel = texture(TEXTURE, UV);
  if(body>0.5 && replace_head) {
   float skull=smoothstep(-32.,-20.,bind_pos.x)*(1.-smoothstep(-52.,-44.,bind_pos.y));
   pixel.a*=1.-max(skull,1.-smoothstep(-98.,-88.,bind_pos.y));
  }
  if(body>0.5 && !replace_head && eyelid.z>0.0) {
   vec2 d=UV/TEXTURE_PIXEL_SIZE-eyelid.xy;
   float mask=1.0-smoothstep(0.77,1.0,length(d/vec2(15.0,18.0)));
   float lash=1.0-smoothstep(1.0,3.0,abs(d.y-4.0+0.042*d.x*d.x));
   pixel.rgb=mix(pixel.rgb,mix(vec3(1.0,.875,.82),vec3(.22,.145,.255),lash),mask*eyelid.z);
  }
  pixel.a *= smoothstep(0.14, 0.38, pixel.a);
  COLOR = pixel * tint;
 }"""
 var skin=ShaderMaterial.new()
 skin.shader=matte
 material=skin
const Motion=preload("res://scripts/default_motion.gd")
const AIR_PATH="res://assets/motion/airborne.png"
var rig
var walk_face
var fatigue=0.0
var grounded=true
var vertical_speed=0.0
var until_jump=1.0
var turn_left=0.0
var last_face=1
var turn_stage=-1

func flight_pose():
 if not grounded:return 5 if vertical_speed< -155 else 7 if vertical_speed>155 else 6
 if landing>.08:return 8
 if landing>0:return 3
 if until_jump>0 and until_jump<.24:return 4 if until_jump<.12 else 3
 return -1

func sync_motion(dt):
 var id=str(appearance.outfit)
 var held=dragging or pet_state=="drag"
 var gait=current_sprite.has("runner") and not held
 if gait and last_face!=face and motion_time>.24:turn_left=.30
 if not gait:turn_left=0
 last_face=face
 turn_left=maxf(0,turn_left-dt)
 turn_stage=-1
 if turn_left>0:
  turn_stage=clampi(int(absf(turn_left-.15)*20),0,2)
  current_sprite.flip=(face>0 if turn_left>.15 else face<0)
  current_sprite.turn=true
 elif gait and current_sprite.get("turn",false):
  turn_stage=clampi(int(motion_time*27),0,2) if pet_state in TRAVEL else 1
 var rest=pet_state in ["idle","sit","sleep","jumping"]
 var active=not held and (gait or (id=="" and rest and not (pet_state=="idle" and emotion in ["anger","sadness"])))
 if not active:
  if previous_sprite.has("rigged"):
   previous_sprite={};animation.blend=1
  if rig!=null:rig.visible=false
  return
 if rig==null:
  rig=Motion.new();rig.external=true;rig.auto_loop=false;rig.show_behind_parent=true
  add_child(rig)
 rig.visible=id==""
 rig.mood=1.0 if emotion=="joy" else -.55 if emotion in ["anger","sadness"] else 0.0
 rig.fatigue=clampf(fatigue/100.0,0.0,1.0)
 rig.body_scale=1.0+.045*clampf((body_weight-50)/30,-1,1)
 rig.face=(-1 if current_sprite.flip else 1) if gait else 1
 rig.action=(2 if current_sprite.pace>.5 else 1) if gait else {"sit":4,"sleep":5,"jumping":3}.get(pet_state,0)
 rig.next_action=-1;rig.turn=turn_stage;rig.jump_frame=flight_pose()
 rig.phase=current_sprite.phase if gait else 0
 rig.run=current_sprite.pace if gait else 0.0
 rig.travel=current_sprite.get("motion",1.0) if gait else 0.0
 if gait or rig.action==3:rig.sit=0;rig.sleep=0
 rig.advance(minf(dt,.08))
 if rig.visible:
  current_sprite.rigged=true
  previous_sprite={};animation.blend=1
  if not gait:current_sprite.rect=Rect2(9,15 if pet_state=="jumping" else 32,198,231 if pet_state=="jumping" else 214)

func routine_pose(id):
 if id=="":return null
 if pet_state=="sleep":
  if state_clock<.24:return outfit_frame(id,2)
  if state_clock<.65:return life_frame(id,11)
  return outfit_frame(id,3) if id in ["mint","winter","spring","sailor","secret_fengguan","secret_moonlaurel"] else life_frame(id,10)
 if pet_state=="sit" and state_clock<.14:return outfit_frame(id,0)
 if pet_state=="wake" and state_clock<.35:return life_frame(id,11)
 if pet_state=="greet":return outfit_frame(id,1) if state_clock<.67 else extra_frame(id,7)
 if pet_state=="catch_ball":return extra_frame(id,6 if fmod(state_clock,1.3)<.82 else 7)
 if pet_state=="play" or pet_state=="paw":return extra_frame(id,7 if fmod(state_clock,.92)<.54 else 4)
 if pet_state=="winded":return life_frame(id,11)
 if pet_state=="jumping":
  var f=flight_pose()
  if f in [5,6,7]:
   if not sheets.has(AIR_PATH):sheets[AIR_PATH]=load(AIR_PATH)
   var key="air:"+id
   if not regions.has(key):
    var tile=AtlasTexture.new()
    var i=Runner.IDS.find(id)
    tile.atlas=sheets[AIR_PATH]
    tile.region=Rect2(320*(i%3),int(i/3)*320,318,319)
    regions[key]=tile
   return regions[key]
  return outfit_frame(id,2 if f in [4,8] else 0)
 return null

func routine_movement():
 var t=state_clock
 var lean=0.0
 var lift=0.0
 match pet_state:
  "idle","sit","sleep","lie","sleepy","sad_rest":
   lift=-.8*(1-cos(t*(1.5 if pet_state in ["sleep","lie"] else 2.3)))
   lean=.009*sin(t*1.7)
  "groom","wash","pet","soothe","ear":lean=.034*sin(t*5);lift=-1.8*absf(sin(t*3))
  "work","read","write","computer","think","slack","talk","look","icon_watch":lean=.017*sin(t*2.8);lift=-1.4*absf(sin(t*2.1))
  "feed","drink","yawn","wake","winded":lean=.023*sin(t*3.2);lift=-2.4*absf(sin(t*2))
  "greet","tail","stretch","play","paw","catch_ball","aerobic","caught":lean=.035*sin(t*5.5);lift=-4*absf(sin(t*3.6))
  "sulk","dizzy":lean=.039*sin(t*4.2)
  "jumping","rope":lean=.02*clampf(vertical_speed/350,-1,1)
 return Vector2(lean,lift)


func _process(dt):
 elapsed+=dt;state_clock+=dt
 var key=pet_state+":"+str(appearance.outfit)
 if key!=animation_key:
  stopping={}
  if pet_state=="idle" and animation_key.ends_with(":"+str(appearance.outfit)) and current_sprite.has("runner") and not current_sprite.has("held"):
   stopping=current_sprite.duplicate()
  previous_sprite=current_sprite.duplicate();animation_key=key;state_clock=0
 animation.advance(key,dt)
 if dragging or pet_state=="drag" or pet_state in TRAVEL or previous_sprite.has("gait_frame") or previous_sprite.has("held"):
  previous_sprite={};animation.blend=1
 if was_held and not dragging:release_time=0.0
 else:release_time+=dt
 for step in range(4):
  var h=minf(dt,.08)/4
  swing_speed+=((tilt if dragging else 0.0)-swing)*185*h
  swing_speed*=exp(-14*h)
  swing+=swing_speed*h
 if dragging:
  run_mix=-1.0
  if not was_held:held_clock=0
  held_clock+=dt
  var pace=clampf(travel_speed/420.0,0.0,1.0)
  stride_phase=fposmod(held_clock*.85,1.0) if not was_held else fposmod(stride_phase+dt*lerpf(.85,1.48,pace),1.0)
 elif pet_state in TRAVEL:
  var rate=travel_speed if travel_speed>=0 else (68.0 if pet_state=="walk" else 165.0)
  var goal=0.0 if pet_state in ["walk","shelter","follow"] else 1.0
  run_mix=goal if run_mix<0 else move_toward(run_mix,goal,dt*5)
  stride_phase=fposmod(stride_phase+dt*rate/lerpf(Runner.WALK,Runner.STRIDE,run_mix),1.0)
 else:
  stride_phase=0.0;run_mix=-1.0
 was_held=dragging
 motion_time=motion_time+dt if pet_state in TRAVEL and not dragging else 0.0
 if not stopping.is_empty() and state_clock<.13 and not dragging:
  current_sprite=stopping.duplicate()
  current_sprite.turn=state_clock>=.075
  current_sprite.motion=stopping.get("motion",1.0)*(1-smoothstep(0,.13,state_clock))
  previous_sprite={};animation.blend=1
 else:
  stopping={}
  prepare_sprite()
  if current_sprite.has("runner") and not dragging:
   current_sprite.turn=motion_time<.105 and travel_speed>0
   current_sprite.motion=smoothstep(.075,.22,motion_time)
  elif release_time<.10 and pet_state=="idle":
   current_sprite=Runner.sprite(str(appearance.outfit),0,face)
   current_sprite.pace=0.0;current_sprite.turn=true
 sync_motion(dt)
 if pet_state in ["walk","shelter","follow"] and walk_face==null:
  walk_face=preload("res://scripts/walk_face.gd").new()
  add_child(walk_face)
 if walk_face!=null:walk_face.update_face(self,dt)
 var offset=Vector2.ZERO;var angle=0.0
 if not current_sprite.has("rigged") and not current_sprite.has("runner") and not dragging:
  var move=routine_movement()
  angle=move.x;offset.y=move.y
 if pet_state=="roll":angle=sin(state_clock*2)*.11
 var pivot=Vector2(108,160);var fit=1.0
 if dragging:
  angle=clampf(swing*.67+face*.032*sin(held_clock*6.0),-.11,.11)
  offset.y=-5+2*cos(held_clock*6)
  pivot=Vector2(108,145)
 elif release_time<.32:
  offset.y=-7*exp(-10*release_time)*cos(22*release_time)
  angle=swing*.35
 for sprite in [current_sprite,previous_sprite if animation.blend<1 else {}]:
  if sprite.is_empty():continue
  if dragging and sprite.has("runner"):continue
  var bounds: Rect2=sprite.rect
  for point in [bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)]:
   var relative=(point-pivot).rotated(angle)
   if absf(relative.x)>0:fit=minf(fit,102/absf(relative.x))
   if relative.y>0:fit=minf(fit,86/relative.y)
   elif relative.y<0:fit=minf(fit,154/-relative.y)
 fit=clampf(fit,.75,1)
 position=origin+pivot-pivot.rotated(angle)*fit+offset;rotation=angle;scale=Vector2.ONE*fit
 bounds_changed.emit()
 queue_redraw()
func full_frame(id: String,index: int) -> AtlasTexture:
 var path="res://assets/life_actions/"+("default" if id=="" else id)+"_full.png"
 if not ResourceLoader.exists(path):return null
 var key="full:"+id
 if not sheets.has(key):sheets[key]=load(path)
 var texture=sheets[key];var cell=texture.get_size()/Vector2(7,4)
 return prepared_frame(texture,path,index,7,cell,key)
func prepared_frame(texture: Texture2D,path: String,index: int,columns: int,cell: Vector2,key: String) -> AtlasTexture:
 var cache_key=key+":"+str(index)
 if regions.has(cache_key):return regions[cache_key]
 if not atlas_metadata.has(path):
  var manifest=path.get_basename()+".qc.json"
  var parsed=JSON.parse_string(FileAccess.get_file_as_string(manifest)) if FileAccess.file_exists(manifest) else null
  atlas_metadata[path]=parsed if parsed is Dictionary else {}
 var metadata: Dictionary=atlas_metadata[path]
 var cells=metadata.get("cells",[])
 if index>=0 and index<cells.size():
  var b=cells[index].get("packed_bounds",[])
  if b.size()==4:
   if metadata.get("free_layout",false):
    var sprite=AtlasTexture.new()
    sprite.atlas=texture
    sprite.region=Rect2(b[0],b[1],b[2],b[3]).grow(4).intersection(Rect2(Vector2.ZERO,texture.get_size()))
    regions[cache_key]=sprite
    return sprite
   var cell_origin=Vector2(index%columns,int(index/columns))*cell
   var bounds=Rect2(Vector2(float(b[0]),float(b[1]))-cell_origin,Vector2(float(b[2]),float(b[3]))).grow(3).intersection(Rect2(Vector2.ZERO,cell))
   var result=AtlasTexture.new();result.atlas=texture;result.region=Rect2(cell_origin+bounds.position,bounds.size)
   regions[cache_key]=result;return result
 return atlas(texture,Rect2(Vector2(index%columns,int(index/columns))*cell,cell),cache_key)
func full_envelope(id: String) -> Vector2:
 var path="res://assets/life_actions/"+("default" if id=="" else id)+"_full.png"
 var extent=Vector2.ZERO
 for item in atlas_metadata.get(path,{}).get("cells",[]):
  var b=item.get("packed_bounds",[])
  if b.size()==4:extent=extent.max(Vector2(float(b[2])+6,float(b[3])+6))
 return extent
func life_frame(id: String,index: int) -> AtlasTexture:
 var full=full_frame(id,index+16)
 if full!=null:return full
 var path="res://assets/life_actions/"+("default" if id=="" else id)+"_daily.png"
 if not ResourceLoader.exists(path):return null
 var key="daily:"+id
 if not sheets.has(key):sheets[key]=load(path)
 var texture=sheets[key];var cell=texture.get_size()/Vector2(4,3)
 return prepared_frame(texture,path,index,4,cell,key)
const SEQUENCES={
 "read":["read",.15,true],
 "talk": ["talk", .11, true],
 "drink": ["drink", .48, false],
 "wake": ["wake", .40, false],
 "sleepy": ["tired", .45, false],
 "winded": ["tired", .35, false],
 "lie": ["rest", .50, false],
 "greet": ["wave", .20, false],
 "catch_ball": ["catch", .16, false],
 "feed": ["eat", .40, false],
 "jumping": ["jump", .25, true],
}
func sequence_frame(name: String,index: int) -> AtlasTexture:
 var key="sequence:"+name
 var path="res://assets/life_actions/sequence_"+name+".png"
 if not sheets.has(key):
  if not ResourceLoader.exists(path):return null
  sheets[key]=load(path)
 var texture: Texture2D=sheets[key]
 return prepared_frame(texture,path,index,3,texture.get_size()/Vector2(3,2),key)
func prepare_sprite():
 if frames.is_empty():return
 var id=str(appearance.get("outfit",""));var running=pet_state in TRAVEL
 if cached_outfit!=id:
  # Keep crossfade textures alive through current_sprite and previous_sprite.
  sheets.clear();regions.clear();stride_sets.clear();mesh_cache.clear()
  cached_outfit=id
 if (running or dragging) and (id=="" or id=="mint" or id in LEFT_ROWS):
  var variant=body_variant
  body_variant="normal"
  gait_sprite(id)
  if dragging:
   current_sprite.held=true
   current_sprite.rect=Rect2(12,43,192,198)
  body_variant=variant
  return
 if id=="" and pet_state in ["idle","sit","sleep","jumping"] and not (pet_state=="idle" and emotion in ["anger","sadness"]) and not dragging:
  current_sprite={"rect":Rect2(9,32,198,214),"flip":false,"rigged":true}
  return
 var texture: Texture2D
 var reference: Texture2D
 var previous_variant=body_variant;body_variant="normal"
 var daily={"read":0,"work":1,"write":1,"computer":2,"wash":3,"drink":4,"yawn":5,"wake":6,"lie":7,"rope":8,"aerobic":9,"roll":10,"sleepy":11,"slack":0,"caught":6}
 texture=routine_pose(id)
 if texture==null and daily.has(pet_state):texture=life_frame(id,int(daily[pet_state]))
 if id!="" and not Catalog.item(id).is_empty():
  var index=3 if pet_state in ["sleep","sleepy"] else 2 if pet_state in ["hover","sit","work","read","write","computer","slack","drink","lie","icon_watch","dizzy","winded"] else 1 if pet_state in ["pet","soothe","feed","greet","ear","play","paw","caught"] or emotion=="joy" else 0
  var extra=-1
  if not running:
   if pet_state=="sulk" or (pet_state=="idle" and emotion=="anger"):extra=1
   elif pet_state=="sad_rest" or (pet_state=="idle" and emotion=="sadness"):extra=0
   elif pet_state in ["pet","soothe"]:extra=2
   elif pet_state=="feed":extra=3
   elif pet_state=="stretch":extra=4
   elif pet_state in ["groom","wash"]:extra=5
   elif pet_state in ["ear","look","icon_watch","think","talk"]:extra=6
   elif pet_state=="tail":extra=7
  if pet_state=="talk":
   texture=outfit_frame(id,0)
  if id=="mint" and texture==null and pet_state=="sit":texture=full_frame(id,30)
  if texture==null:texture=extra_frame(id,extra) if extra>=0 else outfit_frame(id,index)
  reference=outfit_frame(id,0)
 else:
  if texture==null:texture=full_frame("",int(pose.y)) if pose.x==0 else null
  if texture==null:texture=frames[pose.x][pose.y]
  reference=full_frame("",0)
  if reference==null:reference=frames[0][0]
 if dragging or pet_state=="drag":
  var beat=int(state_clock*6)%8
  texture=reference if beat in [0,1,7] else (frames[5][beat-2] if id=="" else outfit_frame(id,1) if beat in [2,6] else extra_frame(id,2))
 body_variant=previous_variant
 if id.is_empty() and not dragging:
  var sequence=SEQUENCES.get(pet_state,[])
  if pet_state=="idle" and emotion=="comfort" and fmod(state_clock,4.8)>4.35:
   sequence=["blink",.075,false]
  if not sequence.is_empty():
   var clock=fmod(state_clock,4.8)-4.35 if pet_state=="idle" else state_clock
   if pet_state=="read":clock=maxf(0,fmod(clock,6.0)-5.05)
   var tick=int(maxf(0,clock)/float(sequence[1]))
   var candidate=sequence_frame(sequence[0],tick%6 if sequence[2] and pet_state!="read" else mini(tick,5))
   if candidate!=null:
    texture=candidate
    var standing=sequence_frame(sequence[0],5 if sequence[0]=="wake" else 0)
    if standing!=null:reference=standing
 var envelope=full_envelope(id).max(reference.get_size()).max(texture.get_size())
 var factor=minf(200.0/envelope.y,190.0/envelope.x)
 if daily.has(pet_state) and id in ["knit","stars","sakura","summer","autumn","velvet","noir"]:
  # Smaller source cells in these daily sheets. Preserve seated/lying proportions.
  factor=minf(factor*1.32,minf(194.0/texture.get_width(),199.0/texture.get_height()))
 if pet_state in ["sleep","sleepy"] and id in ["summer","knit","stars","sakura","velvet","noir","autumn"]:
  factor=minf(factor*1.095,minf(190.0/texture.get_width(),198.0/texture.get_height()))
 if id=="" and pet_state=="read" and not dragging:factor=176.0/470.0
 if pet_state=="jumping" and id!="" and flight_pose() in [5,6,7]:factor=180.0/319.0
 var size=texture.get_size()*factor
 var bob=sin(elapsed*2)*1.1 if pet_state in ["sleep","hover","icon_watch","lie"] else sin(elapsed*4)*1.5 if pet_state=="drink" else 0.0
 current_sprite={"texture":texture,"rect":Rect2(Vector2(108-size.x/2,248-size.y+bob),size),"flip":false}
 if dragging or pet_state=="drag":current_sprite.held=true

func warp_point(point: Vector2) -> Vector2:
 var strength=clampf((body_weight-50)/30,-1,1)
 if point.y<=140 or point.y>=225:return point
 var vertical=sin((point.y-140)/85*PI)
 var horizontal=maxf(0,1-absf(point.x-108)/65)
 point.x+=(point.x-108)*strength*.22*vertical*horizontal
 return point
func draw_sprite(sprite: Dictionary,alpha=1.0):
 if sprite.is_empty() or alpha<=0 or sprite.has("rigged"):return
 if sprite.has("runner"):
  Runner.draw(self,sprite,alpha)
  return
 var texture=sprite.texture;var rect: Rect2=sprite.rect;rect.position.y=snappedf(rect.position.y,.5);var flipped=bool(sprite.flip)
 var shift=Vector2.ZERO
 draw_set_transform(Vector2(216,0) if flipped else Vector2.ZERO,0,Vector2(-1,1) if flipped else Vector2.ONE)
 var source=texture.atlas if texture is AtlasTexture else texture
 var region=texture.region if texture is AtlasTexture else Rect2(Vector2.ZERO,texture.get_size())
 var key=str(texture.get_instance_id())+":"+str(rect)+":"+str(snappedf(body_weight,.2))+":"+str(shift)
 if not mesh_cache.has(key):
  var vertices=PackedVector2Array();var uv=PackedVector2Array();var indices=PackedInt32Array()
  for y in range(9):
   for x in range(9):
    var fraction=Vector2(x/8.0,y/8.0);vertices.append(warp_point(rect.position+rect.size*fraction)+shift);uv.append((region.position+region.size*fraction)/source.get_size())
  for y in range(8):
   for x in range(8):
    var i=y*9+x;indices.append_array(PackedInt32Array([i,i+1,i+9,i+1,i+10,i+9]))
  var arrays=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_INDEX]=indices
  var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES);mesh_cache[key]=mesh
 draw_mesh(mesh_cache[key],source,Transform2D.IDENTITY,Color(1,1,1,alpha))
 draw_set_transform(Vector2.ZERO)
func _draw():
 # Release old meshes only before submitting either layer of a crossfade.
 if mesh_cache.size()>=128:mesh_cache.clear()
 if frames.is_empty(): return
 if pet_state in ["float","hover","icon_watch","follow"]:
  var cloud=PackedVector2Array([Vector2(65,245),Vector2(87,236),Vector2(132,236),Vector2(153,245),Vector2(132,251),Vector2(87,251)])
  draw_colored_polygon(cloud,Color(.45,.82,1,.32)); draw_polyline(cloud,Color(.7,.94,1,.75),1)
 if current_sprite.is_empty():
  prepare_sprite()
  sync_motion(0)
 var id=str(appearance.get("outfit",""))
 var blend=smoothstep(0,1,animation.blend)
 if blend<1 and not dragging:draw_sprite(previous_sprite,1-blend)
 draw_sprite(current_sprite,blend if not previous_sprite.is_empty() and not dragging else 1.0)
 expressions(id)
 if pet_state=="dizzy" or dizziness>=35:
  for i in range(3):
   var a=elapsed*2+i*TAU/3;draw_circle(Vector2(110,62)+Vector2(cos(a)*27,sin(a)*7),2.3,Color("d5e7ff"))
 if pet_state=="drink" and life_frame(id,4)==null:
  draw_style_box(bowl_style(),Rect2(140,225,48,18))
  draw_line(Vector2(144,229),Vector2(184,229),Color("93deff"),3)
  draw_circle(Vector2(152,217+sin(elapsed*7)*3),2,Color("93deff"))
 if pet_state in ["work","write","slack"] and life_frame(id,1)==null:
  draw_colored_polygon(PackedVector2Array([Vector2(143,213),Vector2(174,210),Vector2(191,220),Vector2(162,226)]),Color("c7e9ee"))
  draw_line(Vector2(163,215),Vector2(168+sin(elapsed*4)*3,200),Color("88b9d4"),2)
 if pet_state=="winded":
  draw_arc(Vector2(147,153),7,-.7,1,12,Color(.7,.88,1,.5+sin(elapsed*4)*.2),1.4)
 if pet_state=="sleep":
  draw_arc(Vector2(164,clampf(current_sprite.rect.position.y+5,70,150)+sin(elapsed)*3),5,-.4,2.4,8,Color("c2eefe"),2)
 if emotion=="anger" and not dragging:
  var p=Vector2(152,80); draw_line(p+Vector2(-4,-4),p+Vector2(-1,-1),Color("f2b8bd"),2); draw_line(p+Vector2(4,4),p+Vector2(1,1),Color("f2b8bd"),2)
 if emotion=="sadness" and not dragging: draw_circle(Vector2(150,110),2.5,Color("93caff"))
 if sparkle>0 or (emotion=="joy" and int(elapsed*2)%4==0):
  for i in range(4):
   var angle=elapsed+i*TAU/4; var p=Vector2(108,140)+Vector2(cos(angle)*70,sin(angle)*65)
   draw_line(p-Vector2(3,0),p+Vector2(3,0),Color("daf7ff"),1.5); draw_line(p-Vector2(0,3),p+Vector2(0,3),Color("daf7ff"),1.5)

# Eye centres and lip anchor in the 216x252 standing pose. Keep expression timing separate from the body.
const FEATURES={
 "mint":[111,131,125,121,135],"knit":[110,132,112,121,123],
 "stars":[111,134,114,123,126],"sakura":[112,135,113,124,125],
 "sailor":[110,134,132,123,143],"spring":[111,135,127,124,140],
 "summer":[101,125,115,114,127],"autumn":[115,138,118,128,130],
 "winter":[112,135,127,124,138],"velvet":[118,139,108,131,119],
 "noir":[113,137,114,126,126],"secret_fengguan":[116,139,135,129,146],
 "secret_moonlaurel":[117,139,126,128,138]}

func expressions(id):
 if dragging or animation.blend<.98 or current_sprite.has("runner"):return
 if pet_state in ["idle","talk"] and FEATURES.has(id) and (pet_state=="talk" or emotion not in ["anger","sadness","joy"]):
  var a=FEATURES[id]
  var period=3.72-.006*fatigue
  if fmod(elapsed+1.72,period)<.14+.0006*fatigue:
   for x in [a[0],a[1]]:
    var c=Vector2(x,a[2])
    draw_circle(c,6.4,Color("ffe1ce"),true,-1,true)
    draw_arc(c-Vector2(0,5),7.2,.72,2.42,10,Color("56364e"),1.7,true)
  if pet_state=="talk":
   var open=absf(sin(state_clock*12)*cos(state_clock*4.1))
   var lip=Vector2(a[3],a[4])
   draw_circle(lip,4.3,Color("ffe1cf"),true,-1,true)
   draw_set_transform(lip,0,Vector2(1,.18+.76*open))
   draw_circle(Vector2.ZERO,3.15,Color("913e53"),true,-1,true)
   draw_circle(Vector2(0,1),1.85,Color("f99998"),true,-1,true)
   draw_set_transform(Vector2.ZERO)
 if pet_state=="read" and id!="":
  var u=clampf((fmod(state_clock,5)-4.32)/.68,0,1)
  if u>0:
   var c=Vector2(114,156)
   var corner=Vector2(cos(PI*u)*15,-sin(PI*u)*11)
   if absf(corner.x)>1:
    draw_colored_polygon(PackedVector2Array([c,c+corner,c+corner+Vector2(0,13),c+Vector2(0,13)]),Color(.97,.95,.87,.86))
 if pet_state in ["drink","wash"] and state_clock<1.8:
  for i in 3:
   var q=fmod(state_clock*1.3+i*.33,1)
   draw_circle(Vector2(136+q*9,172-q*20),1.9,Color(.7,.88,1,1-q),true,-1,true)


func bowl_style() -> StyleBoxFlat:
 var result=StyleBoxFlat.new();result.bg_color=Color("3e819c");result.set_corner_radius_all(7);return result

func visible_polygon() -> PackedVector2Array:
 var points=PackedVector2Array()
 for sprite in [current_sprite,previous_sprite if animation.blend<1 else {}]:
  if sprite.is_empty():continue
  var bounds: Rect2=sprite.rect.grow(4)
  for point in [bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)]:
   if bool(sprite.get("flip",false)):point.x=216-point.x
   points.append(get_transform()*point)
 var effects=[]
 if pet_state=="sleep":effects.append(Rect2(150,60,30,100))
 if pet_state=="dizzy" or dizziness>=35:effects.append(Rect2(76,48,68,28))
 if sparkle>0 or emotion=="joy":effects.append(Rect2(31,68,154,144))
 if pet_state in ["float","hover","icon_watch","follow"]:effects.append(Rect2(62,232,94,20))
 for bounds in effects:
  for point in [bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)]:points.append(get_transform()*point)
 if points.is_empty():return PackedVector2Array([Vector2(0,0),Vector2(216,0),Vector2(216,252),Vector2(0,252)])
 return Geometry2D.convex_hull(points)

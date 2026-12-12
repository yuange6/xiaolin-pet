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
static var cycle_bounds=JSON.parse_string(FileAccess.get_file_as_string("res://assets/life_actions/cycle_bounds.json"))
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
func gait_sprite(id: String):
 var walk=not dragging and pet_state in ["walk","shelter","follow"]
 if not "--raw" in OS.get_cmdline_user_args():
  var path="res://assets/life_actions/cycle_%s_%s.png"%["sprint" if not walk and id=="mint" else "walk","default" if id=="" else id]
  if ResourceLoader.exists(path):
   # Select clear foot contacts instead of mixing two shoe silhouettes.
   var tick=int(stride_phase*12)%12
   var phase=tick*2
   var foot=int((tick+1)/3)%4
   var leg=0
   if id=="mint":leg=int(tick/2)*4
   elif id=="":leg=[0,3,6,9][foot]
   elif face<0:leg=[0,6,18,12][foot]
   elif id in ["sailor","spring","winter"]:leg=[0,6,12,6][foot]
   else:leg=[0,6,18,12][foot]
   var slot=leg+(0 if face<0 else 24)
   var key=path+":"+str(slot)
   if not regions.has(key):
    if not sheets.has(path):sheets[path]=load(path)
    var b=cycle_bounds[path.get_file()][slot]
    var box=Rect2(b[0],b[1],b[2],b[3])
    var initial=cycle_bounds[path.get_file()][0 if face<0 else 24]
    box=box.merge(Rect2(initial[0],initial[1],initial[2],initial[3])).merge(Rect2(24,128,168,76))
    var cell=Vector2(slot%8,int(slot/8))*Vector2(216,252)
    var tile=AtlasTexture.new()
    tile.atlas=sheets[path];tile.region=Rect2(cell+box.position,box.size)
    regions[key]={"texture":tile,"rect":box,"flip":false,"gait_frame":leg}
   current_sprite=regions[key].duplicate()
   var rig=preload("res://scripts/arm_cycle.gd").pose(id,face<0,walk,phase)
   rig.origin=Vector2(slot%8*216,int(slot/8)*252)
   rig.reference=Vector2(0,0 if face<0 else 756)
   current_sprite.rig=rig
   current_sprite.gait_frame=phase
   if walk:current_sprite.rect.position.y-=1.25*(1.0-cos(phase*TAU/12.0))
   if not walk and id!="mint":
    var lift=2.5*(1.0-cos(phase*TAU/12.0))
    current_sprite.rect.position.y-=lift
   return
 var gait=gait_frames(id,face<0,walk)
 var frame=int(stride_phase*gait.poses.size())%gait.poses.size()
 var tex=gait.poses[frame]
 var size=tex.get_size()*gait.fit
 var top=246-size.y
 var x=108-size.x*.5
 if id=="" or (id=="mint" and not walk):top=246-gait.extent.y*gait.fit
 if id=="mint":
  # Align the forehead rather than the animated tail or extended shoes.
  var anchors=([.33,.29,.29,.34,.29,.29] if face<0 else [.75,.69,.68,.74,.72,.68]) if walk else ([.20,.16,.15,.20,.16,.15] if face<0 else [.74,.78,.70,.74,.79,.70])
  x=clampf(108+face*24-size.x*anchors[frame],8,208-size.x)
 x=clampf(x+float(gait.offsets[frame]),8,208-size.x)
 current_sprite={"texture":tex,"rect":Rect2(Vector2(x,top),size),"flip":false,"gait_frame":frame}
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
 var matte=preload("res://scripts/arms.gdshader")
 var skin=ShaderMaterial.new()
 skin.shader=matte
 material=skin
func _process(dt):
 elapsed+=dt;state_clock+=dt
 var key=pet_state+":"+str(appearance.outfit)
 if key!=animation_key:
  previous_sprite=current_sprite.duplicate();animation_key=key;state_clock=0
 animation.advance(key,dt)
 if dragging or pet_state=="drag" or pet_state in TRAVEL or previous_sprite.has("gait_frame") or previous_sprite.has("held"):
  previous_sprite={};animation.blend=1
 if dragging:
  if not was_held:held_clock=0
  held_clock+=dt
  var pace=clampf(travel_speed/420.0,0.0,1.0)
  stride_phase=fposmod(held_clock*.85,1.0) if not was_held else fposmod(stride_phase+dt*lerpf(.85,1.48,pace),1.0)
 elif pet_state in TRAVEL:
  var rate=travel_speed if travel_speed>=0 else (68.0 if pet_state=="walk" else 165.0)
  stride_phase=fposmod(stride_phase+dt*rate/(78.0 if pet_state=="walk" else 98.0),1.0)
 else:stride_phase=0.0
 was_held=dragging
 prepare_sprite()
 var offset=Vector2.ZERO;var angle=0.0
 if pet_state in ["work","read","write","computer","think"]:offset.y=sin(elapsed*2)*.6
 if pet_state=="slack":angle=sin(elapsed*1.3)*.025
 elif pet_state=="caught":angle=sin(minf(state_clock,1)*PI*2)*.035
 elif pet_state in ["rope","jumping","aerobic"]:angle=sin(elapsed*5)*.035
 elif pet_state=="roll":angle=sin(state_clock*2)*.14
 var pivot=Vector2(108,160);var fit=1.0
 if dragging:
  angle=tilt+.065*sin(held_clock*6.0)
  offset.y=-6+4*cos(held_clock*6)
 for sprite in [current_sprite,previous_sprite if animation.blend<1 else {}]:
  if sprite.is_empty():continue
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
  if dragging:current_sprite.held=true
  body_variant=variant
  return
 var texture: Texture2D
 var reference: Texture2D
 var previous_variant=body_variant;body_variant="normal"
 var daily={"read":0,"work":1,"write":1,"computer":2,"wash":3,"drink":4,"yawn":5,"wake":6,"lie":7,"rope":8,"aerobic":9,"roll":10,"sleepy":11,"slack":0,"caught":6}
 if daily.has(pet_state):texture=life_frame(id,int(daily[pet_state]))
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
   texture=outfit_frame(id,1 if int(state_clock*4)%4 in [1,2] else 0)
  if id=="mint":
   if pet_state=="greet":texture=full_frame(id,29 if int(state_clock*5)%2==0 else 15)
   elif pet_state=="sit":texture=full_frame(id,30)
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
 if id=="" and pet_state=="read" and not dragging:factor=176.0/470.0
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
 if sprite.is_empty() or alpha<=0:return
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
 prepare_sprite()
 var id=str(appearance.get("outfit",""))
 if current_sprite.has("rig"):
  for key in current_sprite.rig:
   if key!="stride":material.set_shader_parameter(key,current_sprite.rig[key])
 else:material.set_shader_parameter("swing",-1.0)
 var blend=smoothstep(0,1,animation.blend)
 if blend<1 and not dragging:draw_sprite(previous_sprite,1-blend)
 draw_sprite(current_sprite,blend if not previous_sprite.is_empty() and not dragging else 1.0)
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
  draw_arc(Vector2(165,60+sin(elapsed)*3),5,-.4,2.4,8,Color("c2eefe"),2)
 if emotion=="anger" and not dragging:
  var p=Vector2(152,80); draw_line(p+Vector2(-4,-4),p+Vector2(-1,-1),Color("f2b8bd"),2); draw_line(p+Vector2(4,4),p+Vector2(1,1),Color("f2b8bd"),2)
 if emotion=="sadness" and not dragging: draw_circle(Vector2(150,110),2.5,Color("93caff"))
 if sparkle>0 or (emotion=="joy" and int(elapsed*2)%4==0):
  for i in range(4):
   var angle=elapsed+i*TAU/4; var p=Vector2(108,140)+Vector2(cos(angle)*70,sin(angle)*65)
   draw_line(p-Vector2(3,0),p+Vector2(3,0),Color("daf7ff"),1.5); draw_line(p-Vector2(0,3),p+Vector2(0,3),Color("daf7ff"),1.5)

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
 if pet_state=="sleep":effects.append(Rect2(150,48,30,30))
 if pet_state=="dizzy" or dizziness>=35:effects.append(Rect2(76,48,68,28))
 if sparkle>0 or emotion=="joy":effects.append(Rect2(31,68,154,144))
 if pet_state in ["float","hover","icon_watch","follow"]:effects.append(Rect2(62,232,94,20))
 for bounds in effects:
  for point in [bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)]:points.append(get_transform()*point)
 if points.is_empty():return PackedVector2Array([Vector2(0,0),Vector2(216,0),Vector2(216,252),Vector2(0,252)])
 return Geometry2D.convex_hull(points)

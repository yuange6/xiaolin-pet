extends RefCounted

const BODY=preload("res://assets/life_actions/runner_bodies.png")
const PARTS=preload("res://assets/life_actions/runner_accessories.png")
const IDS=["","_","mint","knit","stars","sakura","sailor","spring","summer","autumn","winter","velvet","noir","secret_fengguan","secret_moonlaurel"]
# Left, top, right, bottom, shoulder and pelvis anchors in atlas pixels.
const REGIONS=[
 [10,6,312,318,210,192,219],[326,10,614,317,521,187,529],[646,15,954,313,859,190,864],
 [11,327,314,631,213,509,222],[323,325,634,632,545,505,545],[642,328,954,632,858,507,855],
 [12,641,317,945,213,833,220],[330,643,628,945,528,825,533],[642,643,956,949,856,828,854],
 [9,955,315,1257,214,1134,220],[321,958,632,1258,516,1147,523],[642,957,952,1258,865,1134,868],
 [16,1274,318,1590,209,1456,220],[318,1272,634,1595,532,1467,532],[648,1274,957,1598,855,1474,860]]
const CLOTH=["ddeafa","bde5d6","bde5d6","fff2de","424674","ffcfdf","f0efff","f8d3df","ffded4","ce8051","edf5ff","554572","373448","d63947","fff8e7"]
const TURN=preload("res://assets/life_actions/turn.png")
const EYES=[[256,131],[560,130],[899,133],[265,448],[581,445],[907,446],[271,761],[576,764],[909,764],[265,1074],[576,1082],[909,1076],[265,1396],[570,1402],[902,1407]]
const WALK=68.0
const STRIDE=116.0

static func sprite(id,phase,face):
 var tick=int(phase*24)%24
 return {"phase":phase,"runner":maxi(0,IDS.find(id)),"flip":face<0,"rect":Rect2(6,24,204,222),"gait_frame":tick}

static func limb(v,a,b,w,c,tint):
 for i in range(3):
  var width=w-[0,1.7,4.8][i]
  var color=[Color("625779"),c,c.lightened(.28)][i]*tint
  var off=Vector2(0,-i*.55)
  v.draw_line(a+off,b+off,color,width,true)
  for point in [a,b]:v.draw_circle(point+off,width*.5,color,true,-1,true)

static func foot(p):
 # Stance velocity exactly cancels horizontal travel.
 if p<=.36:return Vector2((.18-p)*STRIDE,236)
 # Cubic control points share tangents through lift, recovery and landing.
 var a=Vector2(-.18*STRIDE,236)
 var b=Vector2(-34,211)
 var c=Vector2(15,218)
 var d=Vector2(.18*STRIDE,236)
 if p<.56:return a.bezier_interpolate(a-Vector2(STRIDE/15,0),b-Vector2(5,-5),b,(p-.36)/.2)
 if p<.8:return b.bezier_interpolate(b+Vector2(6,-6),c-Vector2(11,7),c,(p-.56)/.24)
 return c.bezier_interpolate(c+Vector2(11,7)/1.2,d+Vector2(STRIDE/15,0),d,(p-.8)/.2)

static func walk_foot(p):
 # Both feet support the body briefly during the weight transfer.
 var stance=.56
 var reach=.5*stance*WALK
 if p<=stance:return Vector2(reach-WALK*p,236)
 var u=(p-stance)/(1-stance)
 var tangent=WALK*(1-stance)/3
 var x=Vector2(-reach,0).bezier_interpolate(Vector2(-reach-tangent,0),Vector2(reach+tangent,0),Vector2(reach,0),u).x
 var lift=8.0*pow(sin(PI*u),2)*(1.0+.24*cos(PI*u))
 return Vector2(x,236-lift)

static func arm_angle(p):
 return -.16-1.04*cos(TAU*(p+.06))

# Cache bind geometry. The canvas shader applies separate hair, tail and hem weights.
static func body_mesh(v,idx,box,pivot,height):
 var key="rig"+str(idx)
 if not v.mesh_cache.has(key):
  var a=[];a.resize(Mesh.ARRAY_MAX)
  var pos=PackedVector2Array();var uv=PackedVector2Array();var triangles=PackedInt32Array()
  for y in range(17):
   for x in range(17):
    var pt=box.position+box.size*Vector2(x,y)/16
    pos.append((pt-pivot)*height);uv.append(pt/BODY.get_size())
    if x<16 and y<16:
     var k=y*17+x
     triangles.append_array(PackedInt32Array([k,k+1,k+17,k+17,k+1,k+18]))
  var tags=PackedColorArray();tags.resize(pos.size());tags.fill(Color(0,0,0,1))
  a[Mesh.ARRAY_COLOR]=tags
  a[Mesh.ARRAY_VERTEX]=pos;a[Mesh.ARRAY_TEX_UV]=uv;a[Mesh.ARRAY_INDEX]=triangles
  var mesh=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
  v.mesh_cache[key]=mesh
 return v.mesh_cache[key]

static func draw(v,s,alpha):
 var idx=s.runner
 var row=int(idx/3);var col=idx%3
 var r=REGIONS[idx]
 var motion=s.get("motion",1.0)
 var pace=s.pace
 var held=s.has("held")
 var phase=s.phase
 var wave=sin(TAU*phase)
 var stride=TAU*phase
 var sway=cos(stride+.24)*motion
 var breath=sin(v.elapsed*lerpf(3.4,6.0,pace))
 var bounce=cos(TAU*2*(phase-.16))
 var hip=Vector2(124,181+2*wave if held else 189+4*bounce)
 var lean=.025*wave if held else .074+.037*cos(TAU*2*(phase-.22))
 if not held:
  hip.y=lerpf(187+1.85*cos(2*stride-.72),hip.y,pace)
  lean=lerpf(.018+.013*sin(2*stride-.3),lean,pace)
  hip.y=lerpf(188,hip.y,motion)
  lean=(lean+.012*wave)*motion
  hip.x+=1.6*sway
  hip.y+=.65*breath
 if not held and v.rig!=null:
  hip.y=187+v.rig.vertical+1.5*v.rig.fatigue
  lean=v.rig.torso
 var height=151.0/(r[3]-r[1])
 var width=1.0+.035*clampf((v.body_weight-50)/30,-1,1)
 var size=Vector2(width,1)*height
 var pivot=Vector2(r[6],r[3]-44)
 var shoulder=hip+((Vector2(r[4],r[5])-pivot)*size).rotated(lean)
 var mirror=Transform2D(Vector2(-1,0),Vector2.DOWN,Vector2(216,0)) if s.flip else Transform2D.IDENTITY
 if s.get("turn",false):
  var edges=[4,326,644,962,1285,1617]
  var rect=Rect2([8,323,641][col],edges[row],307,edges[row+1]-edges[row])
  v.draw_set_transform_matrix(mirror)
  v.draw_texture_rect_region(TURN,Rect2(13,58,182,188),rect)
  v.draw_set_transform(Vector2.ZERO)
  return
 var white=Color(1,1,1,alpha)
 var shade=Color(.78,.78,.88,alpha)
 var shoe=Rect2([175,488,804][col],[155,475,800,1110,1435][row],145,143 if row>2 else 128)
 var sleeve=Rect2([8,324,648][col],[49,366,687,1006,1328][row],155,254)
 for far in [true,false]:
  var p=fposmod(phase+(.5 if far else 0),1)
  var tint=shade if far else white
  var root=hip+Vector2(3 if far else -3,0)
  root.x+=(-1 if far else 1)*2*sway
  var ankle=Vector2(124,0)+foot(p)
  var pitch=1.1*sin(PI*clampf((p-.36)/.46,0,1))
  ankle=(Vector2(124,0)+walk_foot(p)).lerp(ankle,pace)
  var roll=-.16*cos(PI*p/.24) if p<.12 else .41*smoothstep(.42,.62,p)-.57*smoothstep(.67,.94,p)
  pitch=lerpf(roll,pitch,pace)
  ankle.y-=lerpf((10 if roll>0 else 5)*absf(roll),0,pace)
  ankle=Vector2(root.x+(4 if far else -4),236).lerp(ankle,motion)
  pitch*=motion
  if held:
   ankle=root+Vector2(-9+12*sin(TAU*p-.45)-v.swing*55,48+3*cos(TAU*p))
   pitch=.42+.23*sin(TAU*p)
  var d=ankle-root
  # Soft extension near heel strike prevents the knee snapping straight.
  var gap=lerpf(641,729,pace)-d.length_squared()*.25
  var flex=sqrt(.5*(gap+sqrt(gap*gap+196)))
  var knee=root+d*.5+Vector2(d.y,-d.x).normalized()*flex
  v.draw_set_transform_matrix(mirror)
  limb(v,root,knee,14,Color("ffddd3"),tint)
  limb(v,knee,ankle,11,Color("40394c") if idx==12 else Color("fff4f4"),tint)
  v.draw_set_transform_matrix(mirror*Transform2D(pitch,ankle))
  v.draw_texture_rect_region(PARTS,Rect2(-10,-10,29,22),shoe,tint)
 for far in [true,false]:
  if not far:
   var box=Rect2(r[0],r[1],r[2]-r[0],r[3]-r[1])
   v.draw_set_transform_matrix(mirror*Transform2D(lean,hip))
   # Neck loads just after foot contact, then recovers over the support leg.
   var step=2*stride
   var nod=.036*cos(step-1.68)+.013*sin(stride-.48)
   var lift=1.45*cos(step-1.45)+.28*sin(stride-.5)
   var shift=.88*sin(stride-1.25)
   var head=Vector3(shift,lift,nod)*motion*lerpf(1.0,.55,pace)
   if v.rig!=null:head=Vector3(0,0,v.rig.follow_pitch-lean)
   if held:head=Vector3(-v.swing*10,1.2*wave,-v.swing*.45)
   v.material.set_shader_parameter("neck",head)
   var energy=motion*lerpf(.53,1,pace)
   var lag=v.swing*25 if held else 0.0
   v.material.set_shader_parameter("follow",Vector4(energy*4*sin(2*stride-2.35)+lag,energy*6*sin(stride-.83)+lag,energy*3*cos(2*stride-1),energy*3*sway))
   if not held and v.rig!=null:
    var drag=v.rig.springs
    v.material.set_shader_parameter("follow",Vector4(24*drag.x,31*drag.y,18*drag.z,2.5*sway))
   var blink=1-smoothstep(.03,.09,absf(fposmod(v.elapsed,3.65)-1.58))
   if not held and v.rig!=null:blink=float(v.rig.blink)
   v.material.set_shader_parameter("eyelid",Vector3(EYES[idx][0],EYES[idx][1],blink))
   v.draw_mesh(body_mesh(v,idx,box,pivot,height),BODY,Transform2D.IDENTITY.scaled(Vector2(width,1)),white)
  var p=phase+(.5 if far else 0)
  var tint=shade if far else white
  var a=(-.22+.38*sin(TAU*p) if held else arm_angle(p))
  if not held:a=lerpf(-.31-.54*cos(TAU*(p+.01)),a,pace)
  a=lerpf(-.20,a,motion)
  var start=shoulder+Vector2(15 if far else 0,2)
  start.x-=3.1*cos(TAU*(p+.09))*motion
  start.y+=1.3*sin(TAU*p)*motion-.65*breath
  var elbow=start+Vector2(sin(a),cos(a))*20
  v.draw_set_transform_matrix(mirror)
  limb(v,start,elbow,10,Color(CLOTH[idx]),tint)
  var bend=.36 if held else 1.22+.19*sin(TAU*(p-.18))
  if not held:bend=lerpf(.78-.16*cos(TAU*(p-.04)),bend,pace)
  if v.rig!=null and not held:bend+=.13*v.rig.sleeve_lag*(-1 if far else 1)
  bend=lerpf(.38,bend,motion)
  v.draw_set_transform_matrix(mirror*Transform2D(-a-bend,elbow))
  limb(v,Vector2.ZERO,Vector2(0,18),7.8,Color(CLOTH[idx]),tint)
  v.draw_texture_rect_region(PARTS,Rect2(-12,-6,24,33),sleeve,tint)
 v.draw_set_transform(Vector2.ZERO)

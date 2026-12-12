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
 if p<=.5:return Vector2((.25-p)*78,236)
 var u=2*p-1
 return Vector2(-19.5,236).bezier_interpolate(Vector2(-32.5,236),Vector2(32.5,236),Vector2(19.5,236),u)-Vector2(0,9*pow(sin(PI*u),2))

static func arm_angle(p):
 return -.16-1.04*cos(TAU*(p+.06))

static func draw(v,s,alpha):
 var idx=s.runner
 var row=int(idx/3);var col=idx%3
 var r=REGIONS[idx]
 var motion=s.get("motion",1.0)
 var pace=s.pace
 var held=s.has("held")
 var phase=s.phase
 var wave=sin(TAU*phase)
 var bounce=cos(TAU*2*(phase-.16))
 var hip=Vector2(124,181+2*wave if held else 189+4*bounce)
 var lean=.025*wave if held else .074+.037*cos(TAU*2*(phase-.22))
 if not held:
  hip.y=lerpf(188+1.6*cos(TAU*2*phase),hip.y,pace)
  lean=lerpf(.014+.012*sin(TAU*2*phase),lean,pace)
  hip.y=lerpf(188,hip.y,motion)
  lean*=motion
 var height=151.0/(r[3]-r[1])
 var width=1.0+.035*clampf((v.body_weight-50)/30,-1,1)
 var size=Vector2(width,1)*height
 var pivot=Vector2(r[6],r[3]-44)
 var shoulder=hip+((Vector2(r[4],r[5])-pivot)*size).rotated(lean)
 var mirror=Transform2D(Vector2(-1,0),Vector2.DOWN,Vector2(216,0)) if s.flip else Transform2D.IDENTITY
 var white=Color(1,1,1,alpha)
 var shade=Color(.78,.78,.88,alpha)
 var shoe=Rect2([175,488,804][col],[155,475,800,1110,1435][row],145,143 if row>2 else 128)
 var sleeve=Rect2([8,324,648][col],[49,366,687,1006,1328][row],155,254)
 for far in [true,false]:
  var p=fposmod(phase+(.5 if far else 0),1)
  var tint=shade if far else white
  var root=hip+Vector2(3 if far else -3,0)
  var ankle=Vector2(124,0)+foot(p)
  var pitch=1.1*sin(PI*clampf((p-.36)/.46,0,1))
  ankle=(Vector2(124,0)+walk_foot(p)).lerp(ankle,pace)
  pitch=lerpf(.32*sin(TAU*(2*p-1)) if p>.5 else 0.0,pitch,pace)
  ankle=Vector2(root.x+(4 if far else -4),236).lerp(ankle,motion)
  pitch*=motion
  if held:
   ankle=root+Vector2(-9+14*sin(TAU*p),48+3*cos(TAU*p))
   pitch=.42+.23*sin(TAU*p)
  var d=ankle-root
  var knee=root+d*.5+Vector2(d.y,-d.x).normalized()*sqrt(maxf(0,729-d.length_squared()*.25))
  v.draw_set_transform_matrix(mirror)
  limb(v,root,knee,14,Color("ffddd3"),tint)
  limb(v,knee,ankle,11,Color("40394c") if idx==12 else Color("fff4f4"),tint)
  v.draw_set_transform_matrix(mirror*Transform2D(pitch,ankle))
  v.draw_texture_rect_region(PARTS,Rect2(-10,-10,29,22),shoe,tint)
 for far in [true,false]:
  if not far:
   var box=Rect2(r[0],r[1],r[2]-r[0],r[3]-r[1])
   v.draw_set_transform_matrix(mirror*Transform2D(lean,hip))
   v.draw_texture_rect_region(BODY,Rect2((box.position-pivot)*size,box.size*size),box,white)
  var p=phase+(.5 if far else 0)
  var tint=shade if far else white
  var a=(-.22+.38*sin(TAU*p) if held else arm_angle(p))
  if not held:a=lerpf(-.15-.59*cos(TAU*(p+.025)),a,pace)
  a=lerpf(-.20,a,motion)
  var start=shoulder+Vector2(19 if far else 0,1)
  start.x-=2.2*cos(TAU*(p+.09))
  var elbow=start+Vector2(sin(a),cos(a))*20
  v.draw_set_transform_matrix(mirror)
  limb(v,start,elbow,10,Color(CLOTH[idx]),tint)
  var bend=.36 if held else 1.22+.19*sin(TAU*(p-.18))
  if not held:bend=lerpf(.48+.14*sin(TAU*p),bend,pace)
  bend=lerpf(.38,bend,motion)
  v.draw_set_transform_matrix(mirror*Transform2D(-a-bend,elbow))
  limb(v,Vector2.ZERO,Vector2(0,18),7.8,Color(CLOTH[idx]),tint)
  v.draw_texture_rect_region(PARTS,Rect2(-12,-6,24,33),sleeve,tint)
 v.draw_set_transform(Vector2.ZERO)

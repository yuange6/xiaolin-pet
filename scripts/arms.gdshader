shader_type canvas_item;
varying vec4 tint;
uniform float swing=-1.0;
uniform float radius=9.0;
uniform float far_width=9.0;
uniform float side=1.0;
uniform float bend=0.0;
uniform vec2 shoulder;
uniform vec2 wrist;
uniform vec2 far_hand;
uniform vec2 arm_target;
uniform vec2 origin;
uniform vec2 reference;
void vertex(){tint=COLOR;}
vec2 normal(vec2 v){return vec2(-v.y,v.x);}
vec2 sample_cell(vec2 point,vec2 px){
 return (reference+clamp(point,vec2(.5),vec2(215.5,251.5)))*px;
}
float capsule(vec2 p,vec2 a,vec2 b,float width){
 vec2 v=b-a;
 float f=clamp(dot(p-a,v)/max(1.0,dot(v,v)),0.0,1.0);
 return 1.0-smoothstep(width-1.5,width+.5,length(p-a-f*v));
}
void fragment(){
 vec4 pixel=texture(TEXTURE,UV);
 if(swing>=0.0 && abs(TEXTURE_PIXEL_SIZE.x*1728.0-1.0)<.01){
  vec2 p=UV/TEXTURE_PIXEL_SIZE-origin;
  if(p.y<208.0){
   vec4 base=texture(TEXTURE,sample_cell(p,TEXTURE_PIXEL_SIZE));
   vec2 v=wrist-shoulder;
   vec2 axis=normalize(v);
   vec2 n=normal(axis);
   // Keep the shoulder cap, displace the cuff behind the swinging arm.
   float fade=smoothstep(.01,.36,swing);
   vec2 back=vec2(-side,0.);
   float old=capsule(p,shoulder+v*.42,wrist,8.0);
   vec4 under=texture(TEXTURE,sample_cell(p+back*19.+vec2(0.,-4.),TEXTURE_PIXEL_SIZE));
   if(under.a < .5)under=texture(TEXTURE,sample_cell(p+vec2(0.,-17.),TEXTURE_PIXEL_SIZE));
   base=mix(base,under,old*fade*under.a);
   // Fold the outside silhouette behind the rib cage with a soft hem.
   float baseline=far_hand.y-far_width-3.;
   float wing=smoothstep(baseline-3.,baseline+3.,p.y)*(1.-smoothstep(far_hand.y+13.,far_hand.y+25.,p.y));
   float outside=(p.x-far_hand.x)*side+16.;
   if(outside>0. && wing>0.){
    vec2 displaced=p+vec2(side*min(20.,outside*1.6)*wing*fade,-4.*fade*wing);
    base=texture(TEXTURE,sample_cell(displaced,TEXTURE_PIXEL_SIZE));
   }
   vec2 arm=arm_target-shoulder;
   float f=dot(p-shoulder,arm)/dot(arm,arm);
   float along=clamp(f,0.,1.);
   float curve=2.*min(along,1.-along)*bend;
   vec2 src=shoulder+v*f+n*(dot(p-shoulder,normal(normalize(arm)))-curve*side);
   float w=mix(radius,6.2,smoothstep(.64,1.05,f));
   float coverage=capsule(src,shoulder,wrist,w);
   vec4 sleeve=texture(TEXTURE,sample_cell(src,TEXTURE_PIXEL_SIZE));
   base=mix(base,sleeve,coverage*sleeve.a);
   // The far cuff comes back into view behind the waist on the return step.
   vec2 rear=shoulder+vec2(-side*29.,23.);
   vec2 rel=p-rear;
   vec2 cuff_uv=far_hand+vec2(-rel.x,rel.y);
   vec4 cuff=texture(TEXTURE,sample_cell(cuff_uv,TEXTURE_PIXEL_SIZE));
   float show=smoothstep(.46,.94,swing);
   float cuff_alpha=capsule(p,rear,rear+vec2(side*10.,-2.),min(far_width,6.))*show;
   base=mix(base,cuff,cuff_alpha*cuff.a);
   pixel=mix(base,pixel,smoothstep(189.,201.,p.y));
  }
 }
 pixel.a*=smoothstep(.14,.38,pixel.a);
 COLOR=pixel*tint;
}

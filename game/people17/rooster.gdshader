shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
varying flat float keep;
vec3 bend(vec3 v,float t){
 float s=sin(t),c=cos(t);
 return vec3(v.x,c*v.y+s*v.z,c*v.z-s*v.y);
}
void vertex(){
 vec4 d=INSTANCE_CUSTOM;
 float t=d.r;
 float speed=d.g;
 float panic=d.b;
 keep=d.a;
 int tag=int(COLOR.a*255.+.5);
 vec3 p=VERTEX;
 vec3 n=NORMAL;
 float lift=.028*abs(sin(t))*speed;
 if(tag==1 || tag==2){
  float phase=t+float(tag==1)*3.1415926;
  float stride=sin(phase)*speed*.078;
  float step_up=max(0.,cos(phase))*speed*.063;
  float low=1.-smoothstep(.045,.163,p.y);
  p.z+=stride*low;
  p.y+=mix(lift,step_up,low);
 }else{
  p.y+=lift;
  if(tag==3 || tag==4){
   float side=tag==3?-1.:1.;
   float angle=side*(.10+.08*sin(t)+panic*(1.06+.77*sin(t*1.6)));
   vec2 at=vec2(side*.103,.28+lift);
   mat2 turn=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
   p.xy=turn*(p.xy-at)+at;
   n.xy=turn*n.xy;
  }else if(tag==6 || tag==5){
   vec3 pivot=vec3(0.,.312+lift,tag==6?.095:-.145);
   float angle=tag==6?(.14*sin(t*2.)*speed+.35*(1.-speed)*sin(t)):.13*sin(t);
   p=bend(p-pivot,angle)+pivot;
   n=bend(n,angle);
  }
 }
 VERTEX=p;
 NORMAL=n;
 vec3 rgb=COLOR.rgb;
 if(OUTPUT_IS_SRGB){rgb=mix(12.92*rgb,1.055*pow(max(rgb,vec3(0.)),vec3(.41666667))-.055,step(vec3(.0031308),rgb));}
 COLOR=vec4(rgb,1.);
}
void fragment(){
 if(keep<.998 && fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))))>keep){discard;}
 ALBEDO=COLOR.rgb;
 ROUGHNESS=.87;
}

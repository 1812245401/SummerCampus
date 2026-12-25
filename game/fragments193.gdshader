shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// One batch per fractured surface. Fragments share their pivot, seed and angular velocity.
uniform float age=0.;
uniform vec2 sheet_size=vec2(1.);
uniform vec2 origin=vec2(0.);
uniform float push=1.;
uniform float seed=0.;
uniform float wood=0.;
uniform float ice=0.;
uniform float drop=1.5;
varying float fade;
varying float light;
varying float crack;
varying float glint;
varying float grain;
varying float prism;
varying vec2 local;
vec2 warp(vec2 uv){
 return (uv+(vec2(1.)-abs(uv*2.))*origin)*sheet_size;
}
vec3 spin(vec3 p,vec3 axis,float t){
 return p*cos(t)+cross(axis,p)*sin(t)+axis*dot(axis,p)*(1.-cos(t));
}
void vertex(){
 vec2 pivot=warp(UV2);
 vec2 part=warp(VERTEX.xy);
 local=part;
 vec3 j=fract(COLOR.rgb+vec3(.471,.392,.274)*seed);
 vec2 away=(pivot-origin*sheet_size);
 float range=length(away);
 vec2 out2=normalize(away+vec2(.0001));
 float q=length(UV2);
 float loose=clamp(.105+j.x*.054+q*.128,.11,.264);
 if(wood>.5)loose=.025+j.b*.047;
 float speed=max(0.,age-loose);
 float angle=(j.x-.5)*speed*20.+speed*3.2;
 vec3 axis=normalize(j*2.-1.+vec3(.014,.014,.0));
 vec3 normal3=spin(vec3(0.,0.,1.),axis,angle);
 float rad=.73+j.g*1.07;
 vec3 v=vec3(out2*rad*(1.0-.43*q)+(j.yx-.5)*1.5,push*(.34+j.b*1.68));
 v.y+=.19+j.x*.71;
 v.xz*=1.+wood*.55;
 vec3 drift=v*speed;
 drift.y-=5.42*speed*speed;
 float ground_y=-drop-pivot.y;
 if(drift.y<ground_y){
  drift.y=ground_y+abs(drift.y-ground_y)*.105;
 }
 float shrink=1.-smoothstep(.46+j.y*.19,.77+j.y*.31,speed);
 VERTEX=vec3(pivot,.001*push)+drift+spin(vec3(part-pivot,VERTEX.z)*shrink,axis,angle);
 vec3 eye=normalize((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz);
 vec3 ns=normalize(mat3(MODELVIEW_MATRIX)*normal3);
 float rim=1.-abs(dot(eye,ns));
 vec3 dir=mat3(INV_VIEW_MATRIX)*reflect(eye,ns);
 light=.25+.74*smoothstep(-.1,.7,dir.y)+rim*rim*.4;
 glint=pow(max(0.,dot(dir,normalize(vec3(.17,.865,-.51)))),15.)+.24*j.g;
 crack=smoothstep(.008+range*.031,.036+range*.052,age);
 fade=shrink*smoothstep(.0,.016,age);
 grain=j.g;
 prism=smoothstep(0.,.11,speed);
}
void fragment(){
 float w=max(fwidth(UV.x),.0015);
 float edge=1.-smoothstep(.1*w,1.21*w,UV.x);
 if(wood>.5){
  float stripe=.67+.13*sin(local.y*327.+2.9*sin(local.x*7.))+.2*grain;
  vec3 bark=mix(vec3(.42,.186,.091),vec3(.95,.62,.236),grain);
  ALBEDO=bark*stripe*(.17+.94*light)+.24*edge*vec3(.8,.69,.49);
  ALPHA=fade;
 }else{
  vec3 hue=mix(vec3(.24,.57,.65),vec3(.64,.93,1.),light);
  if(ice>.5)hue=mix(hue,vec3(.08,.88,1.),.8);
  float line=edge*crack;
  vec3 bright=mix(vec3(.26,.44,.49),vec3(.91,1.,1.),.35+line*.64);
  ALBEDO=mix(hue*(.56+.86*light)+.48*glint,bright,line)+.26*line;
  ALPHA=fade*clamp(.085+.085*grain+.16*prism+line*.85+.31*glint,0.,.96);
 }
}

shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
// A single opaque room surface. No alpha-overdraw even on the globe.
// Vertex colours authored by the mesh builder are linear. The globe uses
// those same three channels as signed relief, ice cover and altitude.
varying vec3 object_metric;
varying float grain_distance;
// One persistent material per playable room; values are all zero on every
// other surface. Cubic release and a pivot live on an authored key tag.
uniform vec4 tactile17=vec4(0.);
void vertex(){
 if (UV.y>163.5 && UV.y<224.5 && (abs(UV.x-4.5)<.65)) {
  if(abs(UV.y-tactile17.y)<.25){
   VERTEX.y+=tactile17.z*max(VERTEX.z-tactile17.w,0.);
   COLOR.rgb=mix(COLOR.rgb,vec3(.866,.311,.053),clamp(-tactile17.z*12.,0.,.55));
  }
  if(abs(UV.y-tactile17.x)<.25){
   COLOR.rgb=mix(COLOR.rgb,vec3(.815,.373,.077),.36);
  }
 }
 if(tactile17.w>0. && abs(UV.x-11.)<.27 && abs(floor(UV.y*.5)+1.-tactile17.w)<.1){
  float rim=smoothstep(.76,.99,fract(UV.y*.5)*2.);
  COLOR.rgb=mix(COLOR.rgb,vec3(.939,.723,.426),rim*(.23+.48*tactile17.z));
 }
 object_metric=VERTEX;
 vec3 eye=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
 grain_distance=1.-smoothstep(2.,8.,length(eye));
}
// Filter the grid in object space: a line narrower than a pixel changes
// coverage gradually, and disappears when the grid itself is subpixel.
float delineate(vec2 p,float w){
 vec2 k=clamp(fwidth(p),vec2(.0001),vec2(1.));
 vec2 dx=abs(fract(p+.5)-.5);
 vec2 lines=1.-smoothstep(vec2(w)-k*.55,vec2(w)+k*.55,dx);
 lines*=min(vec2(1.),vec2(2.*w)/k)*(1.-smoothstep(vec2(.32),vec2(.79),k));
 return max(lines.x,lines.y);
}
float salt(vec2 p){
 vec3 t=fract(vec3(p.x,p.y,p.x)*.1031);
 t+=dot(t,t.yzx+33.33);
 return fract((t.x+t.y)*t.z);
}
vec3 to_screen(vec3 a){
 if (OUTPUT_IS_SRGB){
  vec3 lo=12.92*a;
  vec3 hi=1.055*pow(max(a,vec3(.00001)),vec3(.416666667))-.055;
  return mix(lo,hi,step(vec3(.0031308),a));
 }
 return a;
}
// A width is half a painted stroke in that layer's coordinates. Analytic
// subpixel integration; do not differentiate floor() or the stagger offset.
float hair(float distance_to_path,float halfwidth,float delta){
 float span=max(.00016,delta);
 float edge=span*.5;
 return clamp((min(halfwidth,distance_to_path+edge)-max(-halfwidth,distance_to_path-edge))/span,0.,1.);
}
float pinline(float s,float w,float delta){
 return hair(abs(fract(s+.5)-.5),w,delta)*(1.-smoothstep(.27,.83,delta));
}
// The celadon surfaces have an original repeated wave and leaf study,
// differentiated by glaze. No alphatest or decals required.
vec3 underglaze(vec3 base,vec2 uv){
 float h=mod(uv.y,2.);
 float type=floor(uv.y*.5);
 float theta=((uv.x-11.)/.46+.5)*6.2831853;
 float dh=fwidth(uv.y);
 float phi=theta*(10.-type);
 float edge=hair(h-.941,.006,dh)+hair(h-.912,.0036,dh)+hair(h-.141,.006,dh);
 float title=.595+.043*sin(phi);
 float stroke=hair(h-title,.006,dh+.043*abs(cos(phi))*fwidth(phi));
 float middle=hair(h-.676,.0045,dh)+hair(h-.516,.0045,dh);
 float leaf=length(vec2(2.6*cos(phi*.5),(h-.592)*20.));
 stroke=max(stroke,.74*(1.-smoothstep(.35,.76,leaf)));
 float line=clamp(edge+middle+stroke,0.,1.);
 vec3 pigment=type==1.?vec3(.74,.508,.284):vec3(.013,.055,.126);
 float glaze_boost=type==2.?.84:.61;
 float near_enough=1.-smoothstep(.014,.049,dh);
 float mottle=.019*sin(theta*19.+h*8.)+.014*sin(theta*29.+h*5.)+.022*sin(h*117.+sin(3.*theta));
 vec3 body=base*(1.+near_enough*mottle);
 return mix(body,pigment,line*glaze_boost*near_enough);
}
vec3 etude(vec3 base,vec2 uv){
 float turn=floor(uv.y*.5);
 vec2 p=vec2((uv.x-12.)/.46+.5,mod(uv.y,2.));
 p.x=mix(p.x,1.-p.x,turn);
 vec2 k=fwidth(p);
 p.y=.93-p.y;
 float row=p.y*4.56;
 float current=floor(row);
 float u=fract(row);
 float bar=p.x*9.;
 float cell=floor(bar);
 float rise=mod(3.*cell+2.*current+4.*turn,7.)-3.;
 float note_head=.426+.070*rise;
 float note_x=fract(bar)-.46;
 float oval=length(vec2(note_x*4.62,(u-note_head+note_x*.073)*15.));
 float note=1.-smoothstep(.65,1.08+min(.4,k.x*14.),oval);
 float stem=hair(note_x-.183,.022,k.x*9.)*step(u,note_head)*step(note_head-.246,u);
 float fence=hair(p.x-.065,.005,k.x)+hair(p.x-.928,.006,k.x);
 float baseband=smoothstep(.19,.231,u)*(1.-smoothstep(.64,.686,u));
 float staffs=hair(u-.238,.014,k.y*4.56)+hair(u-.344,.014,k.y*4.56)+hair(u-.45,.014,k.y*4.56)+hair(u-.556,.014,k.y*4.56)+hair(u-.662,.014,k.y*4.56);
 float mark=max(.75*staffs+.8*fence*baseband,(note+stem)*step(.09,p.x)*step(p.x,.91));
 mark*=step(.061,p.x)*step(p.x,.936)*step(.0,row)*step(row,4.);
 return mix(base,vec3(.058,.052,.044),min(1.,mark)*(1.-smoothstep(.024,.069,max(k.x,k.y))));
}
vec3 xuan(vec3 base,vec2 uv){
 vec2 q=vec2((uv.x-14.)/.47+.5,uv.y);
 vec2 p=(q-.5)/vec2(.305,.426);
 vec2 k=fwidth(p);
 vec2 bounds=vec2(1.5,1.);
 vec2 inside=bounds-abs(p);
 float solid=max(pinline(p.x-.5,.005,k.x),pinline(p.y,.005,k.y));
 float faint=max(pinline(p.x,.002,k.x),pinline(p.y-.5,.002,k.y));
 float crop=smoothstep(-.018,.0,min(inside.x,inside.y));
 return mix(base,vec3(.511,.074,.043),crop*(solid*.58+faint*.28));
}
void fragment(){
 float m=floor(UV.x+.5);
 vec3 a=COLOR.rgb;
 float metal=1.-step(.3,abs(m-1.));
 float glaze=float(m==6.||m==11.);
 float rough=.72;
 float ao=(.68+.32*smoothstep(0.,.36,object_metric.y));
 if(m==2.){
  float x=object_metric.x+object_metric.z*.16;
  float y=object_metric.z+object_metric.y;
  float wav=2.41*sin(x*4.82)+.63*sin(y*5.17);
  float grain=144.*y+wav;
  float close_enough=1.-smoothstep(.32,2.95,fwidth(grain));
  a*=1.+(.043*sin(grain)+.018*sin(grain*1.7))*grain_distance*close_enough;
  rough=.58;
 }else if(m==3.){
  float thread=object_metric.y*570.+(object_metric.z+object_metric.x)*31.;
  a*=1.+.029*sin(thread)*grain_distance*(1.-smoothstep(.35,3.,fwidth(thread)));
  rough=.91;
 }else if(m==4.){rough=.87;}
 else if(m==5.){rough=.64;}
 else if(m==7.){
  vec2 uv=vec2((UV.x-7.)/.48+.5,UV.y);
  float k=max(.005,fwidth(a.r)*.65);
  float land=smoothstep(.5-k,.5+k,a.r);
  float shelf=1.-smoothstep(.02,.24,abs(a.r-.5));
  vec3 water=mix(vec3(.026,.156,.243),vec3(.082,.392,.46),.28*a.b+.72*shelf);
  vec3 continent=mix(vec3(.122,.287,.128),vec3(.713,.555,.318),smoothstep(.12,.91,a.b));
  vec3 base=mix(water,continent,land);
  float net=delineate(uv*vec2(24.,12.),.009);
  float equator=delineate(vec2(.5,uv.y*2.),.0039);
  a=mix(base,vec3(.832,.856,.801),a.g);
  a=mix(a,vec3(.917,.783,.479),net*.54);
  a=mix(a,vec3(.701,.239,.070),equator*.82);
  rough=.38;
 }else if(m==8.||m==9.){
  vec2 v=object_metric.xz;
  float slab=m==8.?1.:0.;
  vec2 t=v*mix(vec2(.887,5.28),vec2(1.666667),slab);
  vec2 dp=fwidth(t);
  t.x+=(1.-slab)*mod(floor(t.y),3.)*.333333;
  float seam=max(pinline(t.x,m==8.?.00315:.00165,dp.x),pinline(t.y,m==8.?.00315:.00815,dp.y));
  float dust=salt(floor(v*243.))-.5;
  float pad=salt(floor(t))-.5;
  float factor=1.-smoothstep(.003,.017,length(fwidth(v)));
  float grain=sin(149.*v.y+2.75*sin(5.98*v.x)+3.*sin(12.2*v.y));
  a*=(1.+.041*pad+.072*factor*mix(grain,dust,slab))*(1.-.37*seam);
  ao=1.;rough=.51+.07*slab;
 }else if(m==10.){
  vec2 v=vec2(object_metric.y,object_metric.x+object_metric.z);
  float gap=delineate(v*vec2(1.8,1.42),.004);
  float lit=.91+.09*smoothstep(.7,2.36,object_metric.y);
  a*=lit*(1.-.37*gap);
  rough=.89;
 }
 if(m==11.){
  a=underglaze(a,UV);
  rough=.38;
 }else if(m==12.){
  a=etude(a,UV);rough=.81;
 }else if(m==13.){
  vec2 v=object_metric.xz*286.;
  vec2 k=fwidth(v);
  float detail=1.-smoothstep(.25,.75,max(k.x,k.y));
  vec2 d=fract(v+.5)-.5;
  float hole=1.-smoothstep(.12,.36,length(d));
  a*=1.+(.40-1.1*hole)*detail;
  rough=.68;
 }else if(m==14.){
  a=xuan(a,UV);
  rough=.86;
 }
 ALBEDO=to_screen(a*ao);
 METALLIC=.42*metal;
 ROUGHNESS=mix(mix(rough,.41,metal),.245,glaze);
 SPECULAR=.32+.1*glaze+.085*metal;
}

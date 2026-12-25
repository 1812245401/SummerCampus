shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
varying vec3 p;
varying vec3 face;
varying vec4 batch;
varying flat float family;
void vertex(){
 p=VERTEX;
 face=NORMAL;
 family=UV.x;
 batch=INSTANCE_CUSTOM;
}
float soft_dot(vec2 v,float r,float blur){
 float t=dot(v,v);
 return 1.0-smoothstep(max(0.,r-blur)*max(0.,r-blur),(r+blur)*(r+blur),t);
}
void fragment(){
 vec3 c=COLOR.rgb;
 float kind=family;
 float h=clamp(p.y,0.,1.);
 float seed=batch.w;
 float shine=.26;
 float rough=.54;
 float metal=.035;
 vec3 delta=fwidth(p);
 if(kind<.5){
  c*=.84+.16*h;
  rough=.69;
 }else if(kind<1.5){
  // Pale laminate, tiny molded trough for chalk or a pen.
  vec2 groove=vec2(max(0.,abs(p.x-.001)-.077),p.z-.284);
  float rim=soft_dot(groove,.019,.0016+delta.x*.5);
  float hole=soft_dot(groove,.015,.002+delta.z*.45);
  float grain=sin(p.z*34.+seed)*sin(p.x*79.-p.z*6.34+seed)*.006;
  c*=vec3(1.01+grain,1.+grain,.99+grain)*(.985+.026*seed+.052*rim-.22*hole);
  // A narrow soft contact under each book. Uplight under the panel remains subtle.
  if(batch.z>.5){
   vec2 d=max(abs(p.xz-vec2(-.047,-.142))-vec2(.129,.099),vec2(0.));
   c*=.74+.26*smoothstep(.0,.018,length(d));
  }
  if(batch.y>.5){
   vec2 d=max(abs(p.xz-vec2(.046,.099))-vec2(.141,.088),vec2(0.));
   c*=.80+.20*smoothstep(.0,.0085,length(d));
  }
  rough=.46;
 }else if(kind<2.5){
  // Molded gray resin gets slightly grayer where it meets the frame.
  c*=.917+seed*.066+.032*face.y;
  if(p.x>.245 && p.y>.55)c*=.80+.20*smoothstep(.599,.653,h);
  rough=.45;
 }else if(kind<5.5){
  rough=.48;metal=.30;shine=.34;
  if(kind>3.5)c*=1.-.20*smoothstep(.66,.748,h);
  if(kind>4.5 && abs(face.z)>.83){
   // Stamped rib and two rows of adjustment marks on each side.
   float dx=min(abs(p.x+.056),abs(p.x-.064));
   vec2 uv=vec2(dx,(fract((h-.565)/.021+.5)-.5)*.021);
   float sharpness=1.-smoothstep(.0025,.019,max(delta.x,delta.y));
   float blank=smoothstep(.561,.581,h)*(1.-smoothstep(.685,.721,h));
   float hole_stamp=soft_dot(uv,.0044,.0007+delta.x*.3);
   c*=1.-hole_stamp*blank*(.27+.62*sharpness);
   c*=.89+.14*sharpness*smoothstep(.014,.017,dx);
  }
  if(kind<3.5)c*=.61+.39*smoothstep(.0,.24,h);
 }else if(kind<6.5){
  c*=batch.xyz;
  rough=.62;
  if(face.y>.9 && h>.022&&h<.0246){
   float d=abs(p.z-.087);
   c*=.84+.19*smoothstep(.0,.008,d);
  }
 }else if(kind<7.5){
  float line=(.95+.041*sin(p.y*2400.));
  c*=mix(1.,line,1.-smoothstep(.00035,.0025,delta.y));
  rough=.78;
 }else if(kind<8.5){
  rough=.71;
  EMISSION=c*.025;
 }else if(kind<9.5){
  float dr=1.-smoothstep(.001,.008,max(max(delta.x,delta.z),delta.y));
  float m=sin((p.z+p.x*.5)*1372.)*sin(p.y*1231.);
  c*=batch.xyz*(.75+.245*smoothstep(.0,.315,h)+.071*m*dr);
  rough=.88;
 }
 if(kind>9.5 && kind<10.5){
  float a=p.z;
  float b=p.y;
  float key=seed*6.28318;
  vec2 uv=vec2(a,b);
  float f=1.-smoothstep(.0014,.018,fwidth(a));
  float knot=length((uv-vec2(.185*cos(6.*key),.24*sin(key+.4)))*vec2(1.,.50));
  float s=a+.012*sin(b*4.1+key)+.053*exp(-6.3*knot);
  float grain=.033*sin(s*43.3+key)+.017*sin(s*93.+1.1*key);
  grain+=f*(.023*sin(s*228.0+key)+.011*sin(s*485.-key));
  grain+=.053*sin(knot*174.)*exp(-15.*knot)*f;
  float margin=.50-max(abs(a),abs(b));
  float seam=.68+.32*smoothstep(.0,.014,margin);
  c=batch.rgb*(1.+grain)*seam*(.85+.145*smoothstep(-.51,-.25,b));
  rough=.53;metal=.0;shine=.29;
 }else if(kind>10.5){
  float cloth=mix(.89,1.08,.5+.5*sin(p.x*37.7+seed));
  float wav=1.-smoothstep(.0,.005,fwidth(p.y));
  float hem=1.-.13*(1.-smoothstep(.006,.011,abs(p.y-.876)))+.04*wav*sin(p.y*623.);
  c*=batch.xyz*cloth*hem*vec3(1.,1.01,1.035);
  rough=.865;metal=.0;shine=.27;
 }
 ALBEDO=c;ROUGHNESS=rough;METALLIC=metal;SPECULAR=shine;
}

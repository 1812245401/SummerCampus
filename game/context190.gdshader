shader_type spatial;
render_mode diffuse_lambert,specular_schlick_ggx;
varying vec3 pt;
varying vec3 norm_ws;
void vertex(){
 pt=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 norm_ws=normalize(mat3(MODEL_MATRIX)*NORMAL);
}
float crossbar(float v,float halfwidth){
 float w=max(.002, fwidth(v));
 float d=abs(fract(v+.5)-.5);
 return mix(clamp((halfwidth+.5*w-d)/w,0.,min(1.,2.*halfwidth/w)),2.*halfwidth,smoothstep(.64,1.0,w));
}
void fragment(){
 vec3 c=COLOR.rgb;
 vec3 n=normalize(norm_ws);
 float u=abs(n.z)>.70?pt.x:pt.z;
 float h=pt.y;
 float rough=.82;
 float metal=0.;
 // Keep the shared roads, stripes, street lamps and horizontal surfaces untouched.
 bool strips=(c.b>c.r*1.31 && c.b<.33);
 bool wall=(c.r>c.g && c.g>c.b && c.g<.90);
 if(h>.3 && (wall||strips)){
  float apartment=step(.34,c.r)*step(.35,c.b)*step(.74,c.b/max(c.r,.008));
  bool high=h>13.66 || pt.z < -190.;
  float repeat_y=high?3.05:3.25;
  float unit=high?1.42:1.68;
  float by=h/repeat_y;
  float bx=u/unit;
  float wave=fract(sin(dot(floor(vec2(bx*.5,by)),vec2(85.3,19.7)))*186.38);
  float line=crossbar(bx,.026);
  float course=crossbar(by-.105,.043);
  float light=smoothstep(-.55,.55,reflect(-normalize(mat3(INV_VIEW_MATRIX)*VIEW),n).y);
  if(strips && (h<9.5 || high) && abs(n.y)<.23){
   float rail=crossbar(by-.708,.015);
   vec3 sky=mix(vec3(.046,.073,.087),vec3(.154,.24,.33),light);
   vec3 glass=mix(sky,vec3(.21,.24,.22),.24*step(.77,wave));
   c=glass*(.65+.46*wave)*(.88+.12*sin(14.*bx));
   c=mix(c,vec3(.022,.033,.042),max(line,rail));
   c*=.55+.45*smoothstep(.10,.29,abs(fract(by)-.87));
   rough=.32;metal=.18;
  }else if(strips && h>9.5){
   c=mix(vec3(.046,.069,.102),vec3(.10,.128,.152),.3+.6*crossbar(u*1.68,.09));
   rough=.49;metal=.21;
  }else if(wall){
   float edge=crossbar(u/4.92,.038);
   float rnd=fract(sin(dot(floor(pt.xz*.021),vec2(1.047,5.73)))*71.28);
   float diff=clamp(pow(max(c.r,.001),.8),.0,1.);
   vec3 tint=mix(vec3(.47,.356,.27),vec3(.575,.572,.525),.53*rnd+.37*apartment);
   c=mix(c,tint*diff,.69)*(.84+.16*smoothstep(.0,2.2,h));
   if(abs(n.y)<.25){
    float band=(high?.78:.55)+.22*smoothstep(.13,.59,abs(fract(by)-.88));
    c*=.98-.23*course-.13*edge;
    c*=mix(1.,band,1.-smoothstep(.05,.46,abs(fract(by)-.89)));
    if(!high)c*=1.-.43*smoothstep(9.38,10.13,h);
   }
  }
 }
 ALBEDO=c;
 ROUGHNESS=rough;
 METALLIC=metal;
 SPECULAR=.29;
}

shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform vec3 stripe:source_color=vec3(1.,.71,.38);
uniform float team=0.;
uniform float portrait=0.;
varying flat float pigment;
varying vec3 enamel;
varying vec3 object_coord;
varying float pulse;
void vertex(){
 vec3 spot=MODEL_MATRIX[3].xyz;
 float phase=dot(spot.xz,vec2(.079,.13));
 float t=TIME+phase;
 float code=COLOR.a;
 pigment=code;
 enamel=COLOR.rgb;
 pulse=.5+.5*cos(t*3.68);
 object_coord=VERTEX;
 if(VERTEX.y<.616){
  float sway=sin(t*3.18+VERTEX.x*4.15);
  VERTEX.z+=sway*max(.0,.601-VERTEX.y)*.205;
  VERTEX.x+=.041*sin(t*3.18+.77)*max(0.,.602-VERTEX.y);
 }
 if(code>.78){
  float blink=1.-smoothstep(.0,.029,abs(fract(t*.248)-.692));
  VERTEX.y=mix(VERTEX.y,1.126,blink*.945);
 }
}
void fragment(){
 vec3 c=enamel;
 float metal=.14;
 float rough=.325;
 float light=.0;
 float fresnel=1.-max(dot(NORMAL,VIEW),0.);
 float contour=fresnel*fresnel;
 vec3 edge=vec3(.138,.258,.32)*contour;
 if(pigment<.11){
  // Slightly matte polymer with an edge picked up by the cool overhead light.
  c*=.847+.139*smoothstep(.67,1.49,object_coord.y);
  vec3 accent=OUTPUT_IS_SRGB?stripe:sqrt(stripe);
  float flank=smoothstep(.573,.714,abs(object_coord.x));
  float band=1.-smoothstep(.044,.078,abs(object_coord.y-1.46));
  float badge=max(.70*flank,.86*band);
  c=mix(c,accent*vec3(.88,.89,.88),team*badge);
  light=.059+team*badge*.27;
 }else if(pigment<.22){
  metal=.52;rough=.339;
  if(abs(object_coord.y-.682)<.122){
   c=mix(c,OUTPUT_IS_SRGB?stripe:sqrt(stripe),team*.71);
   light=team*.38;
  }
 }else if(pigment<.38){
  vec3 view=reflect(-VIEW,NORMAL);
  float band=smoothstep(.13,.58,view.y);
  float edge_line=1.-smoothstep(.015,.092,abs(view.y-.483));
  edge+=vec3(.048,.146,.255)*(.14+.61*band+.19*edge_line);
  metal=.31;rough=.198;
 }else if(pigment<.76 || pigment>.85){
  if(pigment>.59 && pigment<.76)c=mix(c,OUTPUT_IS_SRGB?stripe:sqrt(stripe),team);
  metal=.03;rough=.28;
  light=.83+.157*pulse;
  if(pigment>.85)light=.99;
  if(pigment>.85 && pigment<.93)c=mix(c,OUTPUT_IS_SRGB?stripe:sqrt(stripe),.52*team);
 }else{
  c=vec3(.035,.076,.13);
  metal=.1;rough=.179;
 }
 c*=mix(.89,1.,portrait);
 vec3 shine=c*light+edge;
 ALBEDO=(OUTPUT_IS_SRGB?c:pow(max(c,vec3(.0001)),vec3(2.15)))*(1.-.84*light);
 EMISSION=OUTPUT_IS_SRGB?shine:pow(max(shine,vec3(.0001)),vec3(1.82));
 ROUGHNESS=rough;
 METALLIC=metal;
}

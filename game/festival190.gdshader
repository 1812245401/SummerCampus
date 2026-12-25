shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
// A printed backdrop for a fictional student festival, composed at the panel's 7:3 aspect.
float ridge(float x,float t){
 return sin(x*.83+t)*.056+sin(x*2.41+t*6.)*.034+sin(x*8.5+2.53*t)*.018+sin(21.*x+6.23*t)*.006;
}
void fragment(){
 vec2 p=vec2(UV.x,1.-UV.y);
 vec2 scaled=p*vec2(2.333,1.);
 vec3 c=mix(vec3(.085,.36,.44),vec3(.018,.131,.216),smoothstep(.2,.95,p.y));
 vec2 sun=scaled-vec2(1.935,.597);
 float disc=length(sun);
 c+=vec3(.53,.32,.14)*.49*exp(-disc*3.);
 c=mix(c,vec3(1.,.754,.373),1.-smoothstep(.217,.221,disc));
 for(int j=0;j<4;j++){
  float f=float(j);
  float h=.434-.083*f+ridge(scaled.x*4.+f*11.,.92+f)+.038*cos(10.*p.x+f);
  float edge=1.-smoothstep(h-.004,h+.004,p.y);
  vec3 ink=mix(vec3(.12,.41,.40),vec3(.008,.061,.09),f*.324);
  c=mix(c,ink*(.81+.4*max(0.,h-p.y)),edge);
 }
 float foil=1.-smoothstep(.0005,.004,abs(.189+ridge(scaled.x*3.1,2.1)-p.y));
 c=mix(c,vec3(.826,.58,.27),foil*.64);
 ALBEDO=c;
}

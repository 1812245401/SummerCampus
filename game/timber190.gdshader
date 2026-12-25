shader_type spatial;
uniform float worn=0.;
varying vec3 local;
varying vec3 wall;
void vertex(){
 local=VERTEX;
 wall=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 n=mat3(INV_VIEW_MATRIX)*NORMAL;
 vec2 uv=abs(n.x)>.6?vec2(local.z,local.y):local.xy;
 if(abs(n.y)>.6)uv=local.xz;
 float knot=sin((uv.x+.14*wall.y)*17.)*.54+sin(8.*uv.y);
 float fibers=sin(uv.y*89.+4.*knot+.57*sin(wall.x*29.+wall.z*31.));
 float grain=sin(uv.y*34.+1.4*knot);
 vec3 c=mix(vec3(.225,.089,.031),vec3(.41,.209,.067),.58+.20*grain+.16*fibers);
 float edge=max(abs(uv.x),abs(uv.y));
 c*=1.-.29*smoothstep(.42,.5,edge);
 if(abs(uv.x)>.432)c=vec3(.085,.124,.129);
 if(abs(abs(uv.x)-.402)<.015)c=vec3(.676,.444,.148);
 if(abs(uv.x)<.084 && abs(uv.y)<.31){
  float stripe=abs(fract((uv.x*5.8+uv.y-.2)*2.)-.5);
  c=mix(vec3(.061,.145,.139),vec3(.575,.862,.73),smoothstep(.23,.28,stripe));
 }
 if(worn>.5){
  float d=abs(uv.y-.18*cos(uv.x*23.)-.089*grain);
  c*=.51+.49*smoothstep(.018,.052,d);
 }
 ALBEDO=c;
 ROUGHNESS=.73;
}

shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Per-vertex linear colour from local model; one material for all small
// fixtures. Cloth and wood are lightly modulated at close range only.
varying vec3 object_metric;
varying float grain_distance;
void vertex(){
 object_metric=VERTEX;
 vec3 v=(MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz;
 grain_distance=1.0-smoothstep(2.0,7.2,length(v));
}
void fragment(){
 float m=floor(UV.x+.5);
 vec3 a=COLOR.rgb;
 float metal=1.0-step(.3,abs(m-1.));
 float glaze=step(5.5,m);
 float rough=.73;
 if (m==2.0){
  float x=object_metric.x;
  float y=object_metric.z+object_metric.y;
  a*=1.0+.043*sin(322.*y+1.26*sin(x*5.12)+.64*sin(y*4.))*grain_distance;
  rough=.61;
 }else if(m==3.0){
  float thread=object_metric.y*570.+(object_metric.z+object_metric.x)*31.;
  a*=1.0+.018*sin(thread)*grain_distance;
  rough=.92;
 }else if(m==4.0){rough=.87;}
 else if(m==5.0){rough=.67;}
 float ao=mix(.65,1.,smoothstep(.0,.32,object_metric.y))*(.91+.09*clamp(NORMAL.y+.7,0.,1.));
 ALBEDO=a*ao;
 METALLIC=metal*.46;
 ROUGHNESS=mix(mix(rough,.41,metal),.23,glaze);
 SPECULAR=.34+.17*glaze+.09*metal;
}

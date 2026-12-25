shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D mineral:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fired:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 world;
varying vec3 direction;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 direction=normalize(mat3(MODEL_MATRIX)*NORMAL);
}
void fragment(){
 vec2 p=abs(direction.x)>.7?world.zy:world.xy;
 float g=texture(mineral,p*.61+vec2(.19,.37)).g;
 g=OUTPUT_IS_SRGB?g:sqrt(max(g,0.));
 float cloud=.51+.49*sin(1.33*p.x+.65*sin(1.28*p.y));
 float aging=(.03+.07*cloud)*smoothstep(.28,.70,g);
 float role=UV.x;
 vec3 stone=mix(vec3(.594,.592,.572),vec3(.68,.684,.661),aging);
 vec3 reveal=vec3(.278,.293,.298);
 if(role>2.5){
  stone=mix(vec3(.332,.347,.338),vec3(.388,.394,.374),g);
 }else if(role>1.5){
  vec3 raw=texture(fired,p*.41).rgb;
  vec3 tile=OUTPUT_IS_SRGB?raw:sqrt(max(raw,vec3(.0)));
  float mortar=(1.-smoothstep(.055,.178,tile.r-tile.g))*smoothstep(.104,.394,tile.g);
  float brush=dot(tile,vec3(.34,.53,.13));
  // Match the adjacent fired brick's hue without leaving a darker decal
  // from the discarded full-length pale edge.
  stone=mix(vec3(.503,.301,.231)*(.78+.42*brush),vec3(.372,.324,.286),mortar*.78);
 }else if(role>.5){
  stone=reveal;
 }
 vec3 coat=stone*(.884+.16*g);
 ALBEDO=OUTPUT_IS_SRGB?coat:pow(coat,vec3(2.2));
 ROUGHNESS=.84-.06*g;
 SPECULAR=.31;
}

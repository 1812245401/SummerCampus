shader_type spatial;
render_mode cull_disabled;
uniform sampler2D kiln : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
 vec3 col=texture(kiln,UV).rgb;
 float face=smoothstep(-111.0,-106.55,wp.z);
 float under=1.0-smoothstep(11.4,12.0,wp.y);
 float shade=(1.0-smoothstep(7.5,12.0,abs(wp.x-148.0)))*under;
 float damp=1.0-smoothstep(0.0,1.7,wp.y);
 vec3 pigment=vec3(.194,.090,.072);
 // Retain brick irregularities without the original dark brown cast.
 float clay=dot(col,vec3(.55,.35,.10));
 vec3 body=pigment*clamp(.52+clay*5.6,.54,1.65)+.39*col;
 ALBEDO=mix(col,mix(col,body,.79)*(1.0-.26*shade-.24*damp),face);
 ROUGHNESS=.86;
 SPECULAR=.19;
}


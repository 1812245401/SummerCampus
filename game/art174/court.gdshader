shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D mineral:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float front_face_x;
varying vec3 world;
varying vec3 face_axis;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 face_axis=abs(normalize(mat3(MODEL_MATRIX)*NORMAL));
}
void fragment(){
 float role=UV.x;
 bool mineral_surface=role<.5 || (role>4.5 && role<5.5);
 vec3 rgb=COLOR.rgb;
 float inset=smoothstep(.077,1.01,front_face_x-world.x);
 float rough=.88;
 float metal=0.;
 if(mineral_surface){
  vec2 p=face_axis.x>.70?world.zy:(face_axis.y>.70?world.zx:world.xy);
  float raw=texture(mineral,p*.66).g;
  float grain=OUTPUT_IS_SRGB?raw:sqrt(max(raw,.0));
  float cool=.56+.44*sin(p.x*.84+sin(p.y*.99))*sin(p.y*1.35+.38*p.x);
  float dirt=smoothstep(.28,.71,grain)*cool*.10;
  vec3 srgb=pow(max(rgb,vec3(.000001)),vec3(1./2.2));
  srgb=mix(srgb,vec3(.57,.584,.56),dirt)*(.535+.092*grain)*(1.-.41*inset);
  rgb=OUTPUT_IS_SRGB?srgb:pow(srgb,vec3(2.2));
  rough=.90-.05*grain;
 }else{
  rgb=OUTPUT_IS_SRGB?pow(max(rgb,vec3(.000001)),vec3(1./2.2)):rgb;
  float far= smoothstep(3.65,13.0,length(VERTEX));
  float muted=(1.-.28*inset)*(role>1.5?1.-.20*far:1.);
  rgb*=OUTPUT_IS_SRGB?muted:pow(muted,2.2);
  if(role>.5&&role<1.5){metal=.36; rough=.53;}
  else if(role>1.5&&role<2.5){metal=.60;rough=.41;}
  else if(role>3.5&&role<4.5){metal=.18;rough=.44;}
  else if(role>5.5&&role<6.5){metal=.26;rough=.40;}
 }
 ALBEDO=rgb;METALLIC=metal;ROUGHNESS=rough;SPECULAR=.31;
}

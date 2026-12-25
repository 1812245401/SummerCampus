shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D mineral:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 world;
varying vec3 side;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 side=normalize(mat3(MODEL_MATRIX)*NORMAL);
}
void fragment(){
 float kind=UV.x;
 float inset=smoothstep(245.41,247.175,world.x);
 vec2 tri=abs(side.x)>.7?world.zy:(abs(side.y)>.7?world.zx:world.xy);
 float raw=texture(mineral,tri*.73+vec2(.211,.32)).g;
 float grain=OUTPUT_IS_SRGB?raw:sqrt(max(raw,.0));
 vec3 paint=pow(max(COLOR.rgb,vec3(.000001)),vec3(1./2.2));
 float matte=.9;
 float rough=.84;
 if(kind<.5){
  // Hand firing variation is baked in each clay rib; geometric depth and
  // not a texture grid gives the voids the dark red-brown finish.
  paint=mix(paint,vec3(.66,.459,.34),.1*smoothstep(.27,.77,grain));
  matte=1.-.216*inset;
  rough=.846;
 }else if(kind<1.5){
  float under=smoothstep(.03,.76,-side.y);
  matte=1.-.27*under-.13*inset;
  rough=.714;
 }else if(kind<2.5){
  matte=.74-.29*inset;
  rough=.921;
 }else{
  matte=.86-.19*inset;
  rough=.898;
 }
 paint*=matte*(.932+.122*grain);
 ALBEDO=OUTPUT_IS_SRGB?paint:pow(paint,vec3(2.2));
 ROUGHNESS=rough-.035*grain;
 SPECULAR=.287;
}

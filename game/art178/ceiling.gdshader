shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform bool blade_animation=false;
uniform float spin_phase=0.;
uniform float lamp_power=1.;
void vertex(){
 if(blade_animation){
  float a=cos(spin_phase), b=sin(spin_phase);
  mat2 turn=mat2(vec2(a,b),vec2(-b,a));
  VERTEX.xz=turn*VERTEX.xz;
  NORMAL.xz=turn*NORMAL.xz;
 }
}
void fragment(){
 float kind=UV.x;
 vec3 tone=COLOR.rgb;
 if(OUTPUT_IS_SRGB)tone=pow(max(tone,vec3(.000001)),vec3(1./2.2));
 ROUGHNESS=.65;
 float metal=0.0;
 if(kind>.5 && kind<1.5){metal=.28;ROUGHNESS=.46;}
 else if(kind>1.5&&kind<2.5){
  tone*=.55+.275*lamp_power;
  EMISSION=(OUTPUT_IS_SRGB?vec3(.51,.565,.57):vec3(.22,.267,.273))*lamp_power;
  ROUGHNESS=.85;
 }else if(kind>2.5&&kind<3.5){tone*=.84+.10*lamp_power;}
 ALBEDO=tone;METALLIC=metal;SPECULAR=.35;
}

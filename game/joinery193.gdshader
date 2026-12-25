shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
varying vec3 vlocal;
varying flat float panel_t;
varying flat float seat;
varying flat float warm;
void vertex(){
 vlocal=VERTEX;
 panel_t=UV2.y;
 seat=INSTANCE_CUSTOM.x;
 warm=INSTANCE_CUSTOM.y;
}
void fragment(){
 vec3 tint=vec3(UV,UV2.x);
 float metal=0.;
 float rough=.63;
 if(panel_t>.72){
  float a=vlocal.x;
  float b=vlocal.z+vlocal.y*.44+.0029*sin(a*6.+warm*15.)+.0015*sin(a*15.);
  float grain=(sin(b*87.+2.*sin(16.*b))*.048+sin(b*392.+sin(a*2.))*.031)*(1.-smoothstep(.002,.021,fwidth(b)));
  tint*=.94+warm*.087+grain;
  if(seat>.5 && seat<1.5){
   tint*=vec3(.95,.891,.82);
   if(warm>.79)tint=vec3(.086,.322,.365)*(.98+grain);
  }
  rough=.48;
 }else if(panel_t>.34){
  rough=.39;
  metal=.33;
 }else if(panel_t<.22 && seat>2.5){
  tint*=1.17;
 }
 float ao=seat<2.5?.57+.43*smoothstep(.0,.84,vlocal.y):1.;
 if(seat<2.5)ao*=1.-.12*smoothstep(.64,.74,vlocal.y)*(1.-step(.745,vlocal.y))*(1.-step(.8,panel_t));
 ALBEDO=tint*ao;
 EMISSION=tint*(seat>2.5?.34:.25)*ao;
 ROUGHNESS=rough;
 METALLIC=metal;
 SPECULAR=.36;
}

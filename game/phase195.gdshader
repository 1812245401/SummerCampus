shader_type spatial;
render_mode blend_mix,unshaded,depth_draw_never,shadows_disabled,cull_back;
varying flat vec4 tint;
varying vec3 direction;
void vertex(){
 tint=INSTANCE_CUSTOM;
 direction=VERTEX;
}
void fragment(){
 float code=tint.a*3.;
 float age=clamp(fract(code),0.,1.);
 float y=direction.y*.5+.5;
 float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
 float edge=pow(rim,2.2);
 float line=0.;
 float strength=.0;
 if(code<1.){
  // Broken shield. Hexagonal seams flare along the retreating rim.
  vec2 uv=vec2(UV.x*14.,UV.y*7.);
  uv.x+=.5*mod(floor(uv.y),2.);
  vec2 q=abs(fract(uv)-.5);
  float border=max(q.x,dot(q,vec2(.5,.867)));
  line=smoothstep(.391,.436,border)-smoothstep(.436,.481,border);
  strength=(edge*.87+.09+line*.34)*(1.-age);
 }else if(code<2.){
  line=1.-smoothstep(0.,.089,abs(age-y));
  strength=(line*.94+edge*.57)*(1.-smoothstep(.33,.96,age));
 }else{
  line=1.-smoothstep(0.,.071,abs(age-y));
  strength=(line*.77+edge*.27+.081)*(1.-smoothstep(.61,1.,age));
 }
 ALBEDO=mix(tint.rgb,vec3(.951,.99,1.),edge*.58+line*.21);
 ALPHA=clamp(strength,.0,.87);
}

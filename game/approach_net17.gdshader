shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled,diffuse_burley,specular_schlick_ggx;
// Original square wire is 5.2 mm wide; centres repeat every 84 mm.
// Approach mesh lies in X, Z along U, Y along V. The second physical
// sheet is 3 mm closer to the corridor. Keep the near parallax.
varying flat float layer_dx17;
void vertex(){
 float x=(MODEL_MATRIX*vec4(VERTEX,1.)).x;
 layer_dx17=x>(x>149.?175.:122.)?-.003:.003;
}
void fragment(){
 vec3 eye=mat3(INV_VIEW_MATRIX)*VIEW;
 float dx=max(abs(eye.x),.045);
 vec2 tilt=eye.zy*(sign(eye.x)/dx);
 vec2 p=(UV-vec2(.036,.0096)+vec2(0.,tilt.y*layer_dx17))/.084;
 vec2 f=max(fwidth(p),vec2(.0001));
 // Projection of a rectangular, not infinitely thin, section. Integrate
 // the periodic pulse through a pixel; remove sub-Nyquist beats at grazing.
 vec2 w=min(vec2(.95),(.0052/.084)*(1.+abs(tilt)));
 vec2 lp=abs(fract(p+.5)-.5);
 vec2 footprint=max(f*1.11,vec2(.001));
 vec2 a=clamp((.5*(w+footprint)-lp)/footprint,vec2(0.),vec2(1.));
 vec2 line=min(a,w/footprint);
 vec2 mask=mix(line,w,smoothstep(vec2(.22),vec2(.59),f));
 ALBEDO=vec3(.027755,.038473,.047776);
 ROUGHNESS=.39;
 METALLIC=.37;
 SPECULAR=.31;
 ALPHA=clamp(mask.x+(1.-mask.x)*mask.y,0.,1.);
}


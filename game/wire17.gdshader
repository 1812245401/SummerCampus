shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_schlick_ggx;
// One 4mm wire per 83 x 84mm cell; average both line families as their
// footprint falls under one pixel. The separate safety rail is full geometry.
void fragment(){
 vec2 p=(UV-vec2(.035,.011))/vec2(.084,.083);
 vec2 lp=abs(fract(p+.5)-.5);
 vec2 f=max(fwidth(p),vec2(.001));
 vec2 w=vec2(.004)/vec2(.084,.083);
 vec2 a=clamp((w*.5+f*.5-lp)/f,vec2(0.),vec2(1.));
 vec2 b=min(vec2(1.),w/f);
 vec2 lines=mix(min(a,b),w,smoothstep(vec2(.47),vec2(.98),f));
 ALBEDO=vec3(.059,.072,.064);
 ROUGHNESS=.59;
 METALLIC=.34;
 SPECULAR=.31;
 ALPHA=clamp(lines.x+lines.y-lines.x*lines.y,0.,1.);
}

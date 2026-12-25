shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 tint:source_color=vec3(.95,.76,.37);
uniform float t=0.;
uniform float contest=0.;
void fragment(){
 float theta=atan(UV.y-.5,UV.x-.5);
 float x=length(UV-.5)*2.;
 float trim=1.-smoothstep(.0,.014,abs(x-.967));
 float glyph=1.-smoothstep(.0,.027,abs(x-.864+.024*sin(theta*6.+t*2.)));
 float d=abs(fract((theta/6.2831853)*24.-t*.74)-.5);
 float ticks=(1.-smoothstep(.06,.095,d))*smoothstep(.903,.915,x)*(1.-smoothstep(.96,.965,x));
 float ripple=1.-smoothstep(0.,.025,abs(x-.3-.61*fract(t*.73)));
 ALBEDO=mix(tint,vec3(.99,.95,.85),contest*(.32+.31*sin(t*6.)));
 ALPHA=clamp(.76*trim+.24*glyph+.71*ticks+.14*ripple+.052*(1.-smoothstep(.8,.97,x)),0.,.86);
}

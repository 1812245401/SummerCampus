shader_type spatial;
render_mode blend_mix, cull_back, depth_prepass_alpha;
uniform float wear=0.;
void fragment(){
 vec2 x=min(UV,1.-UV);
 float rim=1.-smoothstep(.008,.027,min(x.x,x.y));
 vec2 line=abs(fract(UV*vec2(8.,6.))-.5);
 float f=(1.-smoothstep(.002,.015,min(line.x,line.y)));
 float strip=smoothstep(.985,1.,sin(19.*UV.y-TIME*1.63));
 vec3 energy=mix(vec3(.083,.658,.844),vec3(1.,.249,.067),wear);
 ALBEDO=energy*.58;
 EMISSION=energy*(.16+rim*.83+strip*.173+.26*f);
 ROUGHNESS=.18;
 SPECULAR=.42;
 ALPHA=.38+.49*rim+.097*f;
}

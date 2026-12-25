shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float phase=0.;
uniform vec3 hue :source_color=vec3(1.,.77,.23);
void fragment(){
 float rim=pow(1.-clamp(abs(dot(normalize(NORMAL),VIEW)),0.,1.),2.);
 float rings=sin(UV.y*47.+phase*14.);
 float end=pow(1.-clamp(phase,0.,1.),1.68);
 ALBEDO=hue*(1.18+rim*1.74);
 ALPHA=(.14+rim*.715+rings*.064)*end;
}

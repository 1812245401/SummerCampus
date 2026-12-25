shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_schlick_ggx;
// Physical apertures stay intact. There is no screen-space grab, environment
// photograph, painted blue wall, duplicated back sheet, or emissive window.
uniform vec3 tint : source_color = vec3(.54,.65,.66);
uniform float optical_depth : hint_range(0.,1.) = .077;
uniform float surface_roughness : hint_range(0.,1.) = .265;
void fragment(){
 vec3 surface=normalize(NORMAL);
 float cos_eye=abs(dot(surface,VIEW));
 float edge=pow(1.0-clamp(cos_eye,0.,1.),3.);
 ALBEDO=tint;
 vec3 ray=reflect(-VIEW,surface);
 float sheen=smoothstep(-.3,.64,(mat3(INV_VIEW_MATRIX)*ray).y);
 EMISSION=vec3(.08,.131,.183)*sheen*(.35+.65*edge);
 ROUGHNESS=surface_roughness;
 METALLIC=.012;
 SPECULAR=.32;
 ALPHA=clamp(optical_depth+edge*.282,0.,.415);
}

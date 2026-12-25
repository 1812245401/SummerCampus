shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
void vertex(){
    float sw = sin(TIME*1.26+VERTEX.x*.72+VERTEX.z*.86)*.019;
    VERTEX.xz += vec2(sw,sw*.48)*UV.y*UV.y;
}
void fragment(){
    ALBEDO = COLOR.rgb * (0.965+.055*UV.x);
    ROUGHNESS=0.98;
}

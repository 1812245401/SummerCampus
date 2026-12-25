shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform sampler2D atlas17 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool use_instance = true;
uniform vec2 region = vec2(0.0);
uniform float night : hint_range(0.,.4) = 0.;
void vertex(){
    vec2 origin = use_instance ? INSTANCE_CUSTOM.xy : region;
    // Inset a few texels. The nearest ink is another 40 source pixels in.
    UV = origin + mix(vec2(0.0023),vec2(0.9977),UV) / vec2(3.,5.);
}
void fragment(){
    float chalk = texture(atlas17, UV).r;
    // Tint the slate only. The chalk itself is neutral white, never a
    // semantic colour code. Do not draw ghost solutions under the text.
    float pigment = smoothstep(.158,.72,chalk);
    // L8 on the mobile renderer is a linear single-channel sample;
    // restore the dark-green slate without turning faint strokes grey.
    vec3 board = vec3(.025,.060,.027) * (.63+2.68*chalk);
    ALBEDO = mix(board,vec3(chalk),pigment);
    ROUGHNESS=.96;
    SPECULAR=.065;
    EMISSION = ALBEDO * night;
}


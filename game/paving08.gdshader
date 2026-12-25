shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_map : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 site;
varying vec4 tint;
void vertex() {
    site = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    tint = COLOR;
}
void fragment() {
    vec3 texel = texture(base_map, UV).rgb;
    vec3 arm = texture(arm_map, UV).rgb;
    float local_luma = dot(texel, vec3(0.2126, 0.7152, 0.0722));
    float macro = 0.98 + 0.017 * sin(site.x * 0.29 + site.z * 0.19)
             + 0.012 * sin(site.z * 0.39 - site.x * 0.16);
    float chroma_only = smoothstep(0.13, 0.56, local_luma);
    vec3 neutral = vec3(0.34, 0.323, 0.286) * (0.85 + 0.29 * chroma_only);
    ALBEDO = clamp(mix(neutral, texel, 0.81) * macro,0.0,1.0) * tint.rgb;
    NORMAL_MAP = texture(normal_map, UV).rgb;
    NORMAL_MAP_DEPTH = 0.45;
    ROUGHNESS = mix(0.62, 0.94, arm.g);
    METALLIC = 0.0;
    SPECULAR = 0.31;
    AO = mix(1.0, arm.r, 0.27);
}

shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D contact_main : filter_linear_mipmap, repeat_disable;
uniform sampler2D contact_turn : filter_linear_mipmap, repeat_disable;
uniform vec4 bounds_main = vec4(110.5, 28.7, 17.8, 4.0);
uniform vec4 bounds_turn = vec4(112.25, 23.05, 5.6, 2.8);
uniform vec2 contact_height = vec2(11.841, 9.914);
uniform float tile_m = 1.5;
uniform float sheen = 0.42;
uniform float normal_gain = 0.23;
varying vec3 wpos;
varying vec3 wn;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
float contact(sampler2D image, vec4 area, vec2 pos, float y, float anchor) {
	vec2 uv = (pos - area.xy) / area.zw;
	vec2 edge = min(uv, 1.0-uv);
	float inside = smoothstep(0., .027, min(edge.x,edge.y));
	float at_height = 1.0-smoothstep(.019, .095, abs(y-anchor));
	float shade = texture(image, uv).r;
	return mix(1.0, shade, inside*at_height);
}
void fragment() {
	vec2 p = vec2(wpos.x,-wpos.z);
	vec2 st=p/tile_m;
	vec2 alt=mat2(vec2(.866,.5),vec2(-.5,.866))*st*.61+vec2(.27,.63);
	vec3 primary=texture(stone_color,st).rgb;
	vec3 secondary=texture(stone_color,alt).rgb;
	ALBEDO=mix(primary,secondary,.22);
	ROUGHNESS=clamp(.25 + .74*texture(stone_rough,st).r,.66,.94);
	METALLIC=0.0;
	SPECULAR=sheen;
	if (wn.y > .89) {
		vec3 bump=texture(stone_normal,st).rgb*2.-1.;
		vec3 b=normalize(vec3(bump.r*normal_gain, 1.0, -bump.g*normal_gain));
		NORMAL=normalize((VIEW_MATRIX*vec4(b,0.)).xyz);
	}
	AO=min(contact(contact_main,bounds_main,p,wpos.y,contact_height.x),contact(contact_turn,bounds_turn,p,wpos.y,contact_height.y));
	AO_LIGHT_AFFECT=.05;
}

shader_type spatial;
render_mode unshaded,shadows_disabled;
varying flat vec4 tint;
void vertex(){tint=INSTANCE_CUSTOM;}
void fragment(){
 float sheen=.3+.7*abs(dot(NORMAL,VIEW));
 ALBEDO=tint.rgb*(.52+.54*sheen);
 EMISSION=mix(vec3(1.),tint.rgb,.47)*tint.a*(.08+.45*sheen);
}

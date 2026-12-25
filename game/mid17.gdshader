shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform float lamp_level=.62;
uniform bool quiet_hours=false;
varying float room_lamp;
varying float overhead;
void vertex(){
 vec3 world=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
 // The first wing remains in class at night. Other wings retain only
 // the dim spill from the open sky; lights do not float on the glass.
 room_lamp=quiet_hours && world.z>-36.?min(.07,lamp_level):lamp_level;
 overhead=VERTEX.y>3.016 && VERTEX.y<3.091?1.:0.;
}
void fragment(){
 ALBEDO=COLOR.rgb;
 ROUGHNESS=.79;
 vec3 bulb=vec3(1.,.884,.71);
 EMISSION=room_lamp*bulb*(overhead*.85+COLOR.rgb*.053);
}

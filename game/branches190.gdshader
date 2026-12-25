shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
uniform sampler2D leaf:source_color,filter_linear_mipmap,repeat_enable;
varying vec3 world_pt;
void vertex(){
 vec3 q=VERTEX;
 float sprout=smoothstep(.12,.78,COLOR.g-COLOR.r*.31);
 float breeze=sin(TIME*1.1+q.z*.77+q.x*1.3)*.013+.008*cos(TIME*1.7+q.x*2.7+q.y);
 VERTEX.xz+=vec2(breeze,-.64*breeze)*sprout;
 world_pt=q;
}
void fragment(){
 vec2 t=world_pt.xz+world_pt.y*vec2(.352,.64);
 vec3 grain=texture(leaf,t*2.22).rgb;
 float spot=smoothstep(.036,.36,grain.g);
 vec3 tint=pow(COLOR.rgb,vec3(2.2));
 float lit=smoothstep(.01,.49,COLOR.g-COLOR.r*.25);
 ALBEDO=tint*(.61+.66*spot);
 EMISSION=tint*.093*lit;
 ROUGHNESS=.95;
}

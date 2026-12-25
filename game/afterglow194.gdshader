shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never,shadows_disabled;
varying flat vec4 info;
void vertex(){
 info=INSTANCE_CUSTOM;
}
void fragment(){
 float body=1.-smoothstep(.01,.5,abs(UV.x-.5));
 float thread=1.-smoothstep(.0,.14,abs(UV.x-.5));
 float phase=clamp(info.w,0.,1.);
 float center=mix(.83,.15,phase);
 float span=1.-smoothstep(.005,.41,abs(UV.y-center));
 ALBEDO=mix(info.rgb,vec3(1.,.98,.86),thread*.77);
 ALPHA=(body*.23+thread*.69)*(.23+.77*span)*(1.-smoothstep(.054,1.,phase));
}

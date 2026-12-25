shader_type spatial;
render_mode blend_mix,unshaded,cull_disabled,depth_draw_never,shadows_disabled;
varying flat vec4 light;
void vertex(){
 light=INSTANCE_CUSTOM;
}
void fragment(){
 vec2 p=UV*2.-1.;
 float d=length(p);
 float shade=(1.-smoothstep(.0,.98,d))*.58;
 float edge=(1.-smoothstep(.0,.044,abs(d-.48)))*.6;
 float core=.21*exp(-d*d*19.);
 ALBEDO=mix(vec3(.012,.021,.037),light.rgb,(edge+core)*1.37);
 ALPHA=clamp((shade+edge*.23)*light.w,0.,.74);
}

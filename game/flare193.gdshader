shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 hue: source_color = vec3(1.,.55,.13);
uniform float phase=0.;
uniform float twist=0.2;
uniform float power=1.;
void vertex(){
 // A short-lived surface burst; project in world depth so nearby walls still occlude it.
 float scale=length(MODEL_MATRIX[0].xyz);
 vec3 eye=(VIEW_MATRIX*MODEL_MATRIX[3]).xyz;
 float apparent=min(scale,abs(eye.z)*1.83);
 POSITION=PROJECTION_MATRIX*vec4(eye+vec3(VERTEX.xy*apparent,0.),1.);
}
void fragment(){
 vec2 q=UV*2.-1.;
 float r=length(q);
 float angle=atan(q.y,q.x+.000001)+twist;
 float tt=clamp(phase,0.,1.);
 float fade=1.-smoothstep(.16,.93,tt);
 float err=.043*sin(13.*angle-tt*3.)+.034*cos(7.*angle+tt*5.);
 float rim=.18+.65*(1.-pow(1.-tt,2.5))+err;
 float skirt=1.-smoothstep(.0,.047+tt*.05,abs(r-rim));
 float mid=exp(-8.*r*r)*(1.-smoothstep(.0,.68,tt));
 float haze=exp(-4.9*r*r)*.33;
 float dash=smoothstep(.985,1.,sin(angle*19.+sin(angle*7.)))*smoothstep(.26,.35,r)*(1.-smoothstep(.7,1.,r));
 float pop=.21*skirt+.16*dash+mid*.61+haze;
 ALBEDO=mix(hue,vec3(1.,.953,.77),mid*.86);
 ALPHA=power*fade*pop;
}

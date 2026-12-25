shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// The tint is individual to each original prop. Directional light,
// sky and a bounded analytic satin lobe supply the moving highlights.
// No sampled school photo, SSR, ray tracing or screen copy.
uniform vec4 tint : source_color = vec4(0.66,0.64,0.6,1.0);
uniform float polish = 0.5;
uniform float brushing = 0.0;
uniform float grain_scale = 1.0;
varying vec3 offset;
varying vec3 eye_w;
void vertex(){
 offset=VERTEX;
 eye_w=INV_VIEW_MATRIX[3].xyz-(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
float pulse(float x,float centre,float width){
 float k=(x-centre)/width;
 return 1.0/(1.0+k*k);
}
void fragment(){
 vec3 d=normalize(eye_w);
 vec2 edge=min(UV,1.0-UV);
 float seam=smoothstep(0.0015,0.034,min(edge.x,edge.y));
 float ribbon=0.52+0.38*d.y-0.16*d.z+0.28*UV.y;
 float bright=pulse(ribbon,0.57,mix(0.138,0.031,polish));
 float second=pulse(ribbon,0.93,mix(0.072,0.017,polish));
 float band=1.04+polish*(1.10*bright+0.77*second-.16);
 // Fine brushed lines are filtered by screen derivatives at oblique angles.
 float q=(offset.y+offset.z*0.018)*grain_scale;
 float filt=1.0-smoothstep(.002,.018,fwidth(q));
 float line=(.019*sin(q*683.0)+.014*sin(q*1193.0+UV.x*2.0))*filt;
 float grain=.017*sin(21.6*offset.y+4.56*offset.z)+line*brushing;
 float ao=.84+.16*seam;
 float roll=1.-smoothstep(.68,.995,UV.y)*.22;
 vec3 sheen=mix(vec3(1.08,.90,.80),vec3(.87,.99,1.06),smoothstep(.26,.86,UV.y+.07*d.z));
 float fres=pow(1.0-clamp(dot(NORMAL,VIEW),0.,1.),2.);
 ALBEDO=tint.rgb*sheen*((band+grain)*ao*roll+.13*fres);
 METALLIC=.34+.32*polish;
 ROUGHNESS=clamp(.52-.24*polish-.23*grain,.22,.72);
 SPECULAR=.45+.12*polish;
}

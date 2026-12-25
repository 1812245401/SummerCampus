shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec3 v=normalize(CAMERA_POSITION_WORLD-wp);
 vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 float grazing=1.-abs(dot(n,v));
 vec3 r=reflect(-v,n);
 float sky=smoothstep(-.09,.5,r.y);
 float bay=floor((wp.x-124.84)/3.86);
 float level=floor((wp.y-12.5)/3.43);
 float pane=fract((wp.x-124.84)/3.86);
 float variation=fract((bay*1.73+level*2.94)*.72);
 float recess=(1.-smoothstep(.0,.24,min(pane,1.-pane)))*step(12.5,wp.y);
 float roof=1.-smoothstep(.02,.64,clamp(22.4-wp.y,0.,1.));
 vec3 reflected=mix(vec3(.024,.042,.055),vec3(.19,.32,.49),sky);
 vec3 surface=mix(tint*(.45+.21*variation),reflected,.26+grazing*grazing*.54);
 float ao=1.-.35*recess-.27*roof;
 ALBEDO=surface*ao;
 EMISSION=reflected*.24*ao;
 ROUGHNESS=.31;
 SPECULAR=.32;
}


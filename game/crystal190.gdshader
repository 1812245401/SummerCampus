shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_schlick_ggx;
varying flat vec4 sheet;
void vertex(){sheet=INSTANCE_CUSTOM;}
void fragment(){
 vec2 edge=min(UV,1.-UV)*sheet.yz;
 float gap=min(edge.x,edge.y);
 float grazing=pow(1.-clamp(abs(dot(normalize(NORMAL),VIEW)),0.,1.),3.);
 vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
 float sky=smoothstep(-.39,.63,ray.y);
 float sheen=.53+.47*sky;
 if(sheet.x>.5){
  // A sliver, not an intact pane. Opposite edges use different break patterns.
  float x=UV.x*sheet.y;
  float y=UV.y*sheet.z;
  float u=(edge.x<edge.y?y:x)+sheet.w*3.31;
  u+=step(.5,UV.x)*.31+step(.5,UV.y)*.83;
  float cell=floor(u*5.72);
  float h=fract(sin(cell*19.372+sheet.w)*829.54);
  float jitter=fract(sin((cell+1.)*13.72+sheet.w)*311.33);
  float phase=fract(u*5.72);
  float peak=.17+.65*jitter;
  float nick=max(0.,min(phase/peak,(1.-phase)/(1.-peak)));
  float edge_keep=.003+.01*h+(.007+.122*h*h*h)*nick;
  float corner=max(0.,1.-length(edge*vec2(1.5,1.))/.21);
  edge_keep+=.13*corner*corner*(1.+.29*sin(u*70.));
  if(gap>edge_keep)discard;
  float rim=smoothstep(edge_keep-.0055,edge_keep,gap);
  ALBEDO=vec3(.24,.54,.65);
  EMISSION=vec3(.63,.84,.92)*(.18+rim*.86);
  ALPHA=.31+.52*rim;
 }else{
  float rim=1.-smoothstep(.002,.012,gap);
  ALBEDO=vec3(.246,.393,.417);
  EMISSION=vec3(.08,.131,.183)*sheen*(.35+.65*grazing)+.07*rim;
  ALPHA=clamp(.102+grazing*.282+.14*rim,.0,.43);
 }
 ROUGHNESS=.238;
 METALLIC=.015;
 SPECULAR=.32;
}

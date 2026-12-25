shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lawn : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 field_pt;
varying vec3 face;
void vertex(){
 field_pt=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 face=normalize(mat3(MODEL_MATRIX)*NORMAL);
 // Lower suspended paint strips to the original running surface. Keep a
 // small depth offset for grazing angles on mobile, preserving the line widths.
 if (abs(field_pt.x)<47.2 && abs(field_pt.z)<90.1 && COLOR.r>.73 && COLOR.g>.72 && COLOR.b>.55){
  float offset=0.;
  if (field_pt.y>.072 && field_pt.y<.0785)offset=.032;
  if (field_pt.y>.111 && field_pt.y<.128)offset=.031;
  VERTEX-=vec3(MODEL_MATRIX[0].y,MODEL_MATRIX[1].y,MODEL_MATRIX[2].y)*offset;
  field_pt.y-=offset;
 }
}
void fragment(){
 vec3 base=COLOR.rgb;
 vec2 at=field_pt.xz;
 float rough=.82;
 float shine=.36;
 // Four existing opaque surfaces also include pavilion fittings. Restrict this pass
 // to authored upward lanes, field and chalk. No extra deck above the collision.
 if(field_pt.y>.030 && field_pt.y<.103 && face.y>.964 && abs(at.x)<47.2 && abs(at.y)<90.1){
  bool rubber=base.r>base.g*1.49 && base.g>base.b*.94;
  bool grass=base.g>max(base.r,base.b)*1.35;
  bool chalk=base.r>.73 && base.g>.72 && base.b>.55;
  vec2 screen=max(fwidth(at),vec2(.00005));
  if(rubber || chalk){
   float grit=texture(aggregate,at*.66).r;
   float wash=texture(aggregate,at*.084+vec2(.35,.71)).g;
   if(!OUTPUT_IS_SRGB){grit=sqrt(grit);wash=sqrt(wash);}
   vec2 end_arc=vec2(at.x,max(abs(at.y)-42.3,0.));
   float lane=length(end_arc);
   float arc=1.-smoothstep(.0,1.,max(screen.x,screen.y)*.73);
   float lanevar=arc*(.022*sin(floor((46.7-lane)/1.22)*7.37)-.021*abs(sin(lane*2.576)));
   float particle=clamp(.985+1.27*(grit-.41)+.62*(wash-.41)+lanevar,.67,1.27);
   vec3 clay=vec3(.406,.109,.083);
   vec3 paint=vec3(.615,.588,.532);
   base=(chalk?paint:clay)*particle;
   if(!OUTPUT_IS_SRGB)base=pow(base,vec3(2.0))*(chalk?1.38:1.34);
   rough=clamp(.96-.17*grit,.77,.964);
   shine=.22;
  }else if(grass){
   vec3 fine=texture(lawn,at*.224).rgb;
   float broad=texture(lawn,mat2(vec2(.035,.018),vec2(-.018,.035))*at+vec2(.12,.44)).g;
   if(!OUTPUT_IS_SRGB){fine=sqrt(fine);broad=sqrt(broad);}
   float shade=sign(sin((at.y+.04)*.495))*.042*(1.-smoothstep(.76,3.,screen.y));
   float density=clamp(.98+1.31*(fine.g-.44)+.72*(broad-.44)+shade,.67,1.29);
   float gold=clamp(.44+2.5*(fine.r-fine.g)+.83*(broad-.44),.04,.96);
   base=mix(vec3(.087,.214,.107),vec3(.188,.253,.081),gold)*density;
   if(!OUTPUT_IS_SRGB)base=pow(base,vec3(2.0))*1.45;
   rough=.96;
   shine=.13;
  }
 }
 ALBEDO=base;
 ROUGHNESS=rough;
 SPECULAR=shine;
}

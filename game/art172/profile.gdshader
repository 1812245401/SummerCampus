shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D mineral:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 world;
varying vec3 face_axis;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 face_axis=abs(normalize(mat3(MODEL_MATRIX)*NORMAL));
}
float mortar(float x,float width){
 float f=max(fwidth(x),.005);
 return clamp((width+.5*f-abs(fract(x+.5)-.5))/f,0.,min(1.,2.*width/f));
}
void fragment(){
 float role=UV.x;
 vec2 p=face_axis.z>.7?world.xy:(face_axis.x>.7?world.zy:world.xz);
 float raw=texture(mineral,p*.39).g;
 float grain=OUTPUT_IS_SRGB?raw:sqrt(max(raw,.0));
 float broad=.52+.48*sin(p.x*1.33+1.1*sin(.53*p.y))*sin(p.y*1.96+.38*p.x);
 float speck=smoothstep(.29,.81,grain);
 float salt=(.035+.137*broad)*speck;
 float t=p.y/.229;
 float course=mortar(t,.010);
 float perp=mortar(p.x/.73+floor(t)*.5,.008)*.62;
 float joints=max(course,perp);
 vec3 ash=mix(vec3(.169,.184,.193),vec3(.505,.523,.502),salt)*(.91+.14*grain);
 ash=mix(ash,vec3(.126,.142,.142),joints*.76);
 vec3 seam=vec3(.305,.153,.113)*(.93+.15*grain);
 vec3 cover=mix(vec3(.414,.419,.407),vec3(.502,.51,.484),salt)*(.87+.16*grain);
 vec3 shadow=vec3(.130,.145,.145)*(.88+.18*grain);
 vec3 foot=ash*vec3(.86,.88,.866);
 vec3 outcol=ash;
 float rough=.91;
 if(role>.5&&role<1.5){outcol=seam;rough=.83;}
 else if(role>1.5&&role<2.5){outcol=cover;rough=.665;}
 else if(role>2.5&&role<3.5){outcol=shadow;rough=.89;}
 else if(role>3.5){outcol=foot;}
 ALBEDO=OUTPUT_IS_SRGB?outcol:pow(max(outcol,vec3(.00001)),vec3(2.2));
 ROUGHNESS=rough-.037*grain;
 SPECULAR=mix(.29,.39,float(role>1.5&&role<2.5));
}

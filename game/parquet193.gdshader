shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 at;
varying vec3 along;
float line_at(float d,float wide,float aa){
 return 1.-smoothstep(wide-aa,wide+aa,abs(d));
}
float rnd(vec2 v){
 vec3 p=fract(vec3(v.xyx)*vec3(.1031,.1139,.1307));
 p+=dot(p,p.yzx+19.49);
 return fract((p.x+p.y)*p.z);
}
void vertex(){
 at=VERTEX;
 along=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec2 p=at.xz;
 vec2 d=abs(p);
 float aa=clamp(length(fwidth(p))*.48,.001,.105);
 float row=floor(p.y*7.5);
 vec2 uv=vec2(p.x*.62+rnd(vec2(row,.12)),p.y*7.5);
 float board=rnd(floor(uv));
 vec2 q=abs(fract(uv)-.5);
 float seam = 1.-.17*smoothstep(.451,.50,q.y)-.092*smoothstep(.493,.50,q.x);
 float w=p.y+.009*sin(p.x*2.4+row*.7)+.002*sin(p.x*6.94);
 float grain=(.038*sin(w*257.+.5*cos(w*66.))+.027*sin(519.*w+board*18.4))*(1.-smoothstep(.002,.022,aa));
 vec3 maple=mix(vec3(.586,.346,.162),vec3(.715,.468,.231),board);
 maple*=(mix(seam,.98,smoothstep(.012,.066,aa))+grain);
 float border=max(d.x-13.91,d.y-7.41);
 float lane=max(8.19-d.x,d.y-2.43);
 float circle=length(p)-1.81;
 float free=length(vec2(d.x-8.19,d.y))-1.81;
 float arc=length(vec2(d.x-12.34,d.y))-6.71;
 float st=1.-smoothstep(0.,aa,lane);
 vec3 ink=vec3(.073,.253,.286);
 vec3 colour=mix(maple,ink*(.89+board*.17),.77*st);
 colour=mix(colour,vec3(.069,.216,.255),smoothstep(-aa,aa,border)*.8);
 colour=mix(colour,ink*(.91+board*.09),.71*(1.-smoothstep(-aa,aa,circle)));
 float line=max(line_at(border,.033,aa),line_at(d.x,.027,aa));
 line=max(line,line_at(lane,.028,aa));
 line=max(line,line_at(circle,.031,aa));
 line=max(line,line_at(free,.026,aa));
 float three=d.x<12.34?arc:d.y-6.71;
 line=max(line,line_at(three,.026,aa));
 float restricted=length(vec2(d.x-12.34,d.y))-1.27;
 line=max(line,line_at(restricted,.025,aa)*(1.-smoothstep(12.3,12.36,d.x)));
 float marks=line_at(abs(d.y-2.5),.072,aa)*line_at(fract((d.x-8.72)/1.04)-.5,.043,aa)*step(8.65,d.x)*step(d.x,12.96);
 line=max(line,marks);
 colour=mix(colour,vec3(.979,.925,.758),line);
 // Restrained high lights from the glazed ends and actual overhead arrays.
 float frame=.065*pow(max(0.,cos((along.x+1.)*1.72)),8.)+.038*pow(max(.0,cos(along.z*.94)),5.);
 vec3 rd=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
 float glancing=pow(1.-abs(dot(VIEW,NORMAL)),3.);
 float gloss=(.52+frame)*glancing*smoothstep(.12,.81,abs(rd.x));
 ALBEDO=colour*(.99+frame);
 EMISSION=colour*.185+vec3(.116,.159,.18)*gloss;
 ROUGHNESS=.35+.063*board;
 SPECULAR=.38;
}

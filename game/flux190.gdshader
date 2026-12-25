shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, fog_disabled;
varying vec3 at;
varying flat vec4 paint;
uniform float impulse=0.;
uniform float charge=1.;
uniform float swap=0.;
void vertex(){
 at=VERTEX;
 paint=COLOR;
 if(paint.a>.935 && paint.a<.98){
  VERTEX.y-=.226*swap;
  VERTEX.z+=.071*swap;
 }
}
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 r=reflect(-VIEW,n);
 vec3 l=normalize(vec3(-.47,.58,.84));
 float fres=pow(1.-abs(dot(n,VIEW)),3.);
 float strip=smoothstep(.69,.96,r.y)*.69+.42*smoothstep(.83,.92,abs(.9*r.x+.31*r.z));
 float gloss=pow(max(dot(n,normalize(VIEW+l)),0.),16.);
 float grain=sin(at.z*1823.+at.y*534.+sin(at.y*691.));
 vec3 base=paint.rgb;
 float brass=step(.49,paint.a)*(1.-step(.64,paint.a));
 float enamel=step(.32,paint.a)*(1.-step(.48,paint.a));
 float metal=.39+.36*brass+.12*enamel;
 float lit=.43+.5*max(dot(n,l),0.);
 vec3 sky=vec3(.19,.25,.31);
 vec3 studio=(mix(sky,base,.76)*strip+sky*gloss)*.38+vec3(.094,.138,.14)*fres;
 if(paint.a>.71 && paint.a<.89){
  float active=1.;
  if(paint.a>.8)active=step(clamp(-at.z*3.93+.17,.02,1.),charge);
  vec3 indicator=mix(vec3(1.,.27,.046),base,smoothstep(.09,.28,charge));
  ALBEDO=vec3(.025);
  EMISSION=indicator*(.088+active*(1.17+impulse*.68));
  ROUGHNESS=.5;
  METALLIC=0.;
 }else{
  ALBEDO=base*(.74+.035*grain);
  EMISSION=base*lit*.65+studio+impulse*vec3(.266,.143,.048)*max(0.,-at.z-.07);
  ROUGHNESS=.42-.17*enamel-.08*brass;
  METALLIC=metal;
 }
}

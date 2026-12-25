shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D stone:source_color, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D finish:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D normals:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D baked:filter_linear_mipmap,repeat_disable;
uniform sampler2D clear196 : hint_default_black, filter_linear, repeat_disable;
uniform bool clear_room196 = false;
varying vec3 site;
varying flat float room196;
void vertex(){ site=VERTEX; room196=float(INSTANCE_ID); }
void fragment(){
 vec2 p=vec2(site.x,-site.z);
 vec2 st=p*.71;
 vec3 stone_rgb=texture(stone,st).rgb;
 float shade=texture(baked,(p-vec2(118.5,14.6))/vec2(12.4,14.9)).r;
 if(clear_room196){
  vec2 uv=(site.xz-vec2(124.7,-22.0)+vec2(8.0))*.0625;
  float relief=texture(clear196,vec2(uv.x,(room196+uv.y)*.2)).r;
  shade=mix(shade,max(shade,.881),relief);
 }
 float fill=1.-smoothstep(14.65,23.,p.y);
 float grain=dot(stone_rgb,vec3(.25,.6,.15));
 ALBEDO=mix(vec3(.385,.37,.337),stone_rgb,.45)*shade*(.91+.24*fill);
 // Match the exact 620 mm repeat and the asymmetric cut row and edge
 // tolerances of the old master. This is the 5.6 mm finish, not a floor
 // collider. The baked occlusion, local texture space and normals stay.
 vec2 tile=(site.xz-vec2(118.66685,-29.00590))*(1./.620);
 vec2 pitch=max(fwidth(tile),vec2(.001));
 vec2 dist=.5-abs(fract(tile)-.5);
 vec2 breadth=vec2(.00310,.00320)/.620;
 vec2 line=clamp((.5*(pitch+breadth)-dist)/pitch,vec2(0.),min(vec2(1.),breadth/pitch));
 line=mix(line,breadth,smoothstep(vec2(.50),vec2(1.),pitch));
 float seal=line.x+line.y-line.x*line.y;
 ALBEDO*=1.-.365*seal;
 ROUGHNESS=clamp(.27+.36*texture(finish,st).r,.36,.66);
 ROUGHNESS=mix(ROUGHNESS,.89,seal);
 SPECULAR=.43-.19*seal;
 vec3 bump=texture(normals,st).xyz*2.-1.;
 {
  vec3 delta=(VIEW_MATRIX*vec4(bump.x,0.,-bump.y,0.)).xyz;
  NORMAL=normalize(NORMAL+.18*delta);
 }
 EMISSION=vec3(.028,.038,.049)*shade*fill*(.6+grain);
}


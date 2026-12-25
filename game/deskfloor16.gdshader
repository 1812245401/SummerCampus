shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec2 local;
varying vec2 surface;
void vertex(){
 local=VERTEX.xz;
 surface=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
 // Only beneath this room. Stacked floors and gallery retain their own atlas.
 float z=abs(local.y);
 float aisle=clamp(floor((local.x+1.448)*.97847+.5),0.,3.);
 float row=z<2.155?1.53:(z<3.235?2.78:(z<4.325?3.69:(z<5.415?4.96:5.87)));
 vec2 d=vec2(local.x-(-1.637+aisle*1.022),abs(z-row));
 vec2 under=vec2((d.x-.028)*2.9,d.y*2.95);
 float foot=length(vec2(abs(d.x-.002)-.149,d.y-.279));
 float leg=length(vec2(abs(d.x-.422)-.138,d.y-.165));
 float k=1.-.22*(1.-smoothstep(.0,1.51,dot(under,under)));
 k*=.54+.46*smoothstep(.012,.105,min(foot,leg));
 k*=.82+.18*smoothstep(.012,.272,min(foot,leg));
 float margin=min(3.738-abs(local.x),7.27-z);
 k*=.80+.20*smoothstep(.0,.46,margin);
 float cabinet=min(3.285-local.x,local.x+3.70);
 k*=.70+.30*smoothstep(.0,.37,cabinet);
 k*=.88+.12*smoothstep(-5.7,5.7,local.y);
 vec2 grid=abs(fract(surface*1.25)-.5);
 float line=1.-smoothstep(.488,.5,max(grid.x,grid.y));
 vec3 dust=texture(stone,surface*.78).rgb;
 vec3 tile=vec3(.485,.460,.419)*(.55+1.13*dust)*(.76+.24*line);
 ALBEDO=tile*k;
 ROUGHNESS=.63;SPECULAR=.32;
}

shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D brick:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D brick_relief17:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D shadow_map:filter_linear,repeat_disable;
uniform sampler2D clear196 : hint_default_black, filter_linear, repeat_disable;
uniform bool clear_dining196 = false;
varying vec3 projected;
varying vec3 world;
varying vec3 n;
varying flat float category;
varying flat vec3 stair_center189;
void vertex(){
 if(INSTANCE_CUSTOM.x < -23.5){VERTEX=vec3(0.);}
 // Use this pass's eye, not the main camera in a directional shadow pass.
 vec3 ray=mix(-MODELVIEW_MATRIX[3].xyz,vec3(0.,0.,1.),PROJECTION_MATRIX[3][3]);
 vec3 axis=step(vec3(.5),NORMAL);
 float mirror=1.-step(0.,dot(mat3(MODELVIEW_MATRIX)*axis,ray));
 // Match BoxMesh XY/XZ pairing exactly; the packed -Z normal alone has
 // zero residual in the two other components (all other pairs match).
 vec3 reflected=axis*mirror;
 VERTEX*=vec3(1.)-2.*vec3(mirror,reflected.y,mirror-reflected.y);
 NORMAL*=vec3(1.)-2.*reflected;
 NORMAL.xy*=1.-reflected.z;


 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(mat3(MODEL_MATRIX)*NORMAL);
 category=INSTANCE_CUSTOM.x;
 stair_center189=MODEL_MATRIX[3].xyz;
 projected=vec3(INSTANCE_CUSTOM.yz+world.xz*INSTANCE_CUSTOM.w,INSTANCE_CUSTOM.w);
}
void fragment(){
 vec2 p=abs(n.y)>.7?world.xz:(abs(n.z)>.7?vec2(world.x,-world.y):vec2(world.z,-world.y));
 vec3 c=COLOR.rgb;
 float rough=.78;
 float metal=0.;
 float spec=.31;
 if(category< -11.5){
  float micro=texture(paving,p*.48).g;
  float scatter=clamp(micro,.0,.88);
  if(category> -12.5){
   // Fired ceramic screen with real hole geometry and an occluded return.
   float front=abs(n.x);
   float exposure=.48+.51*front+.20*n.y;
   float kiln=sin(stair_center189.z*27.+stair_center189.y*15.);
   vec3 clay=mix(c,vec3(.403,.142,.096),.36);
   c=clay*exposure*(.90+.063*kiln+.27*scatter);
   rough=.7;spec=.19;
  }else if(category> -13.5){
   // Opaque shaded spandrel only. Transparent classroom panes use window17 instead.
   vec3 ray=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
   vec3 r=reflect(-ray,n);
   float v=clamp(1.-abs(dot(ray,n)),0.,1.);
   float horizon=smoothstep(-.27,.53,r.y+.06*sin(3.*r.x+1.3*r.z));
   float step_id=floor(stair_center189.z*1.055+stair_center189.x);
   float variation=.81+.17*sin(step_id*1.513);
   float shade=1.-.56*smoothstep(6.98,8.12,world.y);
   float inside=1.-.39*smoothstep(8.48,9.7,world.y);
   float blinds=.92+.08*cos(14.*p.x+sin(3.*p.x));
   vec3 sky=mix(vec3(.024,.037,.039),vec3(.157,.274,.342),horizon);
   vec3 interior=mix(vec3(.013,.028,.034),c,.34)*blinds*variation;
   c=mix(interior,sky,.21+.43*v*v)*shade*inside;
   EMISSION=sky*(.052+.115*v*v)*shade;
   rough=.225;metal=.17;spec=.51;
  }else if(category> -14.5){
   c*=vec3(.37,.40,.43)*(.88+.3*scatter);
   rough=.96;
  }else if(category> -15.5){
   c=vec3(.101,.071,.043)*(.63+.97*scatter);
   rough=.95;
  }else if(category> -16.5){
   float base=length(world.xz-stair_center189.xz);
   c=vec3(.117,.18,.073)*(.37+.63*smoothstep(.03,1.3,base))*(.56+1.01*scatter);
  }else if(category> -17.5){
   float wall=clamp((world.y-4.42)/3.28,0.,1.);
   float corners=1.-.35*pow(abs(2.*wall-1.),6.);
   c=mix(c,vec3(.62,.58,.48),.15)*(.79+.32*scatter)*corners;
  }else if(category> -18.5){
   float edge=abs(world.x-stair_center189.x);
   float top=clamp(world.y-4.46,0.,.7);
   c=mix(vec3(.135,.013,.015),vec3(.387,.057,.043),.61+.25*top+.14*n.y);
   c*=.85+.39*scatter-.21*smoothstep(.26,.33,edge);
   c+=vec3(.041,.018,.012)*pow(1.-abs(dot(n,normalize(mat3(INV_VIEW_MATRIX)*VIEW))),2.);
   rough=.88;spec=.19;
  }else if(category> -19.5){
   float grain=sin(p.x*141.+2.3*sin(p.y*2.04)+scatter*4.7);
   c*=(.86+.11*grain+.31*scatter)*(.86+.1*n.y);
   rough=.57;spec=.33;
  }else if(category> -20.5){
   float wave=.63+.29*sin(23.56*p.x+.23*sin(p.y*1.74));
   c=vec3(.282,.018,.023)*(.9+.18*scatter)*(.76+.22*n.z)*wave;
   rough=.96;spec=.09;
  }else{
   float walkway=abs(world.x-262.412);
   float carpet=(1.-smoothstep(1.29,1.31,walkway))*smoothstep(-118.5,-117.7,world.z)*(1.-smoothstep(-88.,-87.,world.z));
   float weave=texture(stone,p*1.36).g;
   c=mix(vec3(.092,.067,.05),vec3(.127,.032,.028),carpet)*(.78+.33*weave+.23*scatter);
   c+=vec3(.36,.212,.098)*carpet*(1.-smoothstep(.019,.026,abs(walkway-1.21)));
   rough=.83;
  }
 }else if(category < -5.5){
  // Teaching stair kit only. Single stone treads, charcoal steel, washed plaster.
  vec3 tint;
  if(category < -10.5){
   tint=vec3(.192,.184,.176);
   rough=.64;
  }else if(category < -9.5){
   float rolled=clamp(.5+.55*n.y+.12*n.x,.0,1.);
   tint=mix(vec3(.064,.072,.082),vec3(.164,.178,.196),rolled);
   spec=.39;metal=.22;rough=.37;
  }else if(category < -8.5){
   float fleck=texture(paving,p*.296).g;
   float soak=.90+.045*sin(p.x*.78+p.y*.46)+.025*sin(p.x*6.6+fleck*1.6);
   tint=vec3(.815,.807,.786)*(.93+.12*fleck)*soak;
   if(n.y<-.65)tint*=.83;
   // Attenuate daylight below the flight, leave the exposed side bright.
   float reveal=smoothstep(-2.9,2.9,world.z-stair_center189.z);
   tint*=mix(.77,1.15,reveal);
   rough=.91;
  }else if(category < -7.5){
   float fleck=texture(brick,p*.92).g;
   float bounce=.93+.24*n.y+.22*abs(n.x);
   tint=vec3(.687,.36,.289)*bounce*(.92+.24*fleck);
   rough=.8;
  }else{
   vec2 grain=texture(stone,p*1.68).rg;
   float mineral=OUTPUT_IS_SRGB?grain.g:sqrt(max(0.,grain.g));
   float fade=1.-smoothstep(.003,.023,max(length(dFdx(p)),length(dFdy(p))));
   vec3 bits=fract(floor(p.xyx*239.)*vec3(.1031,.1030,.0973));
   bits+=dot(bits,bits.yzx+33.33);
   float salt=fract((bits.x+bits.y)*bits.z)-.5;
   float matrix=.84+.37*mineral+.177*salt*fade;
   tint=vec3(.499,.501,.487)*matrix;
   if(n.y>.6){
    float polish=pow(1.-clamp(abs(dot(normalize(mat3(INV_VIEW_MATRIX)*VIEW),n)),0.,1.),3.);
    tint+=vec3(.32,.35,.40)*polish;
    // The short return landing has a dark border on its two wall edges.
    if(category < -6.5){
     float edge=abs(world.x-stair_center189.x);
     float strip=smoothstep(1.98,2.01,edge);
     tint=mix(tint,vec3(.135,.137,.149),strip);
    }
    vec2 local_step=world.xz-stair_center189.xz;
    float border=(category < -6.5?2.165:1.05)-abs(local_step.x);
    tint*=mix(.68,1.,smoothstep(0.,.31,border));
    if(category > -6.5){
     float lip=.14-abs(local_step.y);
     tint*=.86+.14*smoothstep(0.,.068,lip);
    }
    rough=.25;spec=.5;
    if(category < -6.5){
     vec2 panel=p*vec2(1.38,1.4);
     vec2 d=abs(fract(panel+.5)-.5)/max(fwidth(panel),vec2(.001));
     tint*=mix(.73,1.,smoothstep(.0,.9,min(d.x,d.y)));
    }
   }else{tint*=.81;rough=.61;}
  }
  c=OUTPUT_IS_SRGB?tint:pow(max(tint,vec3(.001)),vec3(2.2));
 }else if(category < -2.5){
  // Honed treads and riser noses are a native facing on the old stair.
  // Reuse the mip-filtered aggregate texture; no new large bitmap.
  float raw=texture(stone,p*.74+vec2(.11,.31)).g;
  float mineral=OUTPUT_IS_SRGB?raw:sqrt(max(raw,.0));
  vec3 dry=pow(max(c,vec3(.00001)),vec3(1./2.2));
  float ledge=smoothstep(.55,.76,dry.g);
  vec3 granite=mix(dry,vec3(.61,.607,.588),.41);
  granite*=.737+.233*mineral;
  granite*=.95+.05*sin(p.x*.81+1.12*sin(p.y*.90));
  // 184 | Keep each threshold in one piece at distance. Shared across risers and landings.
  float delta=min(abs(world.z+95.42),min(abs(world.z+83.53),abs(world.z+71.38)));
  float px=max(fwidth(world.z),.001);
  float band=clamp((1.50-delta)/px+.5,0.,1.);
  float landing=float(category < -3.45);
  vec3 slate=mix(vec3(.26,.27,.28),granite,.13)*(.72+.42*mineral);
  vec3 trim=vec3(.567,.56,.539)*(.83+.23*mineral);
  granite=mix(slate,trim,band);
  granite=mix(granite,vec3(.562,.557,.53)*(.73+.30*mineral),landing);
  // Broken joints and a small edge highlight in lieu of a single strip of paint.
  float hair=abs(fract((world.z+98.1)*.84+.5)-.5);
  float tx=max(fwidth(world.z)*.84,.001);
  float groove=clamp((.003-hair)/tx+.5,0.,1.)*(1.-smoothstep(.022,.17,tx));
  float lip=abs(world.x-stair_center189.x);
  float rise=n.y>.65?1.:.79;
  float grit=texture(paving,p*.371).g;
  if(landing<.5){
   granite*=rise*(.90+.23*grit)*(1.-.24*groove);
   granite+=vec3(.056)*smoothstep(.161,.199,lip);
  }else{
   float edgeAO=smoothstep(.0,.53,abs(world.x-245.8));
   float tree=max(abs(world.x-240.76)-.68,abs(world.z+82.1)-9.1);
   granite*=.77+.23*edgeAO;
   granite*=.67+.33*smoothstep(-.1,.51,tree);
   granite*=.82+.39*grit;
  }
  c=OUTPUT_IS_SRGB?granite:pow(max(granite,vec3(.00001)),vec3(2.2));
  rough=mix(.75,.62,ledge)-.032*mineral;
  spec=.36;
 }else if(category<-.5){
  // Art facade: dark brick and honed return cap. Existing model joints supply
  // the silhouettes, so do not paint an unrelated second grid over them.
  // The underlying instance color is authored in linear space in both APIs.
  float cap=float(category< -1.5);
  vec3 dry=pow(max(c,vec3(.00001)),vec3(1./2.2));
  // An existing, mip-filtered mineral texture supplies variation across the
  // surface instead of another large texture or a new default shader.
  float stone_sample=texture(stone,p*.19+vec2(.18,.39)).g;
  float mineral=OUTPUT_IS_SRGB?stone_sample:sqrt(max(stone_sample,0.));
  float cloud=sin(1.73*p.x+.83*p.y+1.2*sin(p.y*.63));
  float streak=(.55+.45*sin(p.x*2.57+cloud*.83))*(.61+.39*sin(p.y*1.27+.71*cloud));
  float salt=(.045+.115*streak)*smoothstep(.23,.72,mineral);
  // Pale weathered pockets occupy only part of the ashlar, never global fog.
  vec3 patina=mix(dry,vec3(.60,.615,.57),salt*mix(1.,.47,cap));
  patina*=.914+.161*mineral+.015*cloud;
  // 184 | Narrow charcoal tiles with filtered joints on the upright cheeks.
  if (cap<.5 && abs(n.y)<.35 && world.x>210.5 && world.x<246.1 && world.z< -65.0 && world.z> -105.) {
   vec2 tile=p*vec2(5.5,10.0);
   vec2 footprint=max(fwidth(tile),vec2(.0001));
   vec2 joint=abs(fract(tile+.5)-.5);
   vec2 mask=clamp((vec2(.025,.044)-joint)/footprint+.5,0.,1.)*(1.-smoothstep(vec2(.23),vec2(.86),footprint));
   float dust=sin(p.x*13.3+sin(p.x*4.05)+cloud*.35)*sin(p.x*3.78+sin(p.y*.73));
   float stain=smoothstep(.40,.98,dust)*streak;
   patina=mix(patina,vec3(.214,.21,.22),.55);
   patina*=.902+.078*cloud+.028*dust+.21*stain+.064*mineral;
   patina*=1.-.185*max(mask.x,mask.y);
  }
  c=OUTPUT_IS_SRGB?patina:pow(max(patina,vec3(.00001)),vec3(2.2));
  rough=mix(.89,.65,cap)-.037*mineral;
  spec=mix(.30,.39,cap);
 }else if(category>.5&&category<1.5){
  // The buffer tint is linear, the original 4k wall has a warm bias, and
  // the GL fallback is sRGB. Do not multiply two strong red tints blindly.
  float tile17=.383;
  vec3 al=texture(brick,p*tile17).rgb;
   vec3 tile_color=OUTPUT_IS_SRGB?al:sqrt(max(al,vec3(0.)));
   float grain=dot(tile_color,vec3(.34,.52,.14));
   float lime=(1.-smoothstep(.053,.156,tile_color.r-tile_color.g))*smoothstep(.18,.337,tile_color.g);
   vec3 base=sqrt(max(c,vec3(.0)));
   vec3 fired=(base*.79+vec3(.098,.106,.106))*(.32+.80*grain);
   vec3 joint=vec3(.333,.305,.267)*(.58+1.13*grain);
   vec3 dry=mix(fired,joint,.73*lime);
   dry*=vec3(1.339,1.41,1.4);
   c=OUTPUT_IS_SRGB?dry:dry*dry*1.27;
   rough=.84-.1*lime;
   // Only the legacy arts-hall exterior solid redbrick panels. Thin courses
   // attached by the profile mesh provide actual relief between the colors.
   if(category>1.24 && category<1.46){
    float scale=.58+.42*sin(p.x*.61+.73*sin(p.y*.41))*sin(p.y*.54);
    vec3 kiln=mix(dry,vec3(.552,.295,.22),.105*(1.-lime));
    // Fade texture modulation before the mortar approaches a subpixel
    // interval at an oblique mobile viewpoint. Avoid repeating shimmer.
    float footprint=max(length(dFdx(p)),length(dFdy(p)));
    float resolve=1.-smoothstep(.033,.205,footprint);
    vec3 far_brick=vec3(.535,.313,.25)*(.94+.06*scale);
    kiln=mix(far_brick,kiln,resolve)*(.93+.07*scale);
    c=OUTPUT_IS_SRGB?kiln:kiln*kiln*1.27;
    rough+=.052;
   }
    // Normal map and albedo share their UVs. Right follows increasing
    // projected U; +green opposes V in the authored OpenGL map.
    vec2 bump=texture(brick_relief17,p*tile17).rg*2.-1.;
    vec3 side=abs(n.y)>.7||abs(n.z)>.7?vec3(1.,0.,0.):vec3(0.,0.,1.);
    vec3 up=abs(n.y)>.7?vec3(0.,0.,-1.):vec3(0.,1.,0.);
    float proximity=(1.-smoothstep(6.,15.,length(VERTEX)))*smoothstep(.12,.48,dot(VIEW,NORMAL));
    vec3 tilt=mat3(VIEW_MATRIX)*(bump.x*side+bump.y*up);
    NORMAL=normalize(NORMAL+tilt*(.48*proximity));
 }else if(category>1.5&&category<2.5){
  vec2 t=vec2(p.x*4.6,p.y*14.);
  vec2 footprint=max(fwidth(t),vec2(.04));
  vec2 dist=abs(fract(t)-.5);
  vec2 coverage=clamp((.0455+.5*footprint-dist)/footprint,vec2(0.),min(vec2(1.),.091/footprint));
  coverage=mix(coverage,vec2(.091),smoothstep(vec2(.58),vec2(1.),footprint));
  float line=(1.-coverage.x)*(1.-coverage.y);
  c*=mix(.77,1.04,line)*(.67+texture(paving,p*.55).g);
 }else if(category>2.5&&category<4.5){
  // Pixel coverage of the grout, not a high-contrast binary center test.
  // Axis-aligned periodic stripe widths are in fractions of one tile.
  vec2 tiles=p*1.25;
  vec2 footprint=max(fwidth(tiles),vec2(.006));
  vec2 dist=.5-abs(fract(tiles)-.5);
  vec2 coverage=clamp((.005+.5*footprint-dist)/footprint,vec2(0.),min(vec2(1.),.01/footprint));
  coverage=mix(coverage,vec2(.010),smoothstep(vec2(.58),vec2(1.),footprint));
  float seam=(1.-coverage.x)*(1.-coverage.y);
  float l=category<3.5?texture(stone,p*.78).g:texture(paving,p*.44).g;
  c*=(.54+1.13*l)*mix(.63,1.,seam); rough=.54; spec=.4;
 }else if(category>4.5&&category<5.5){
  c*=.5+.34*smoothstep(-.3,.6,VIEW.y);rough=.19;metal=.39;spec=.69;
 }else if(category>5.5&&category<6.5){
  c*=.94+.055*sin(p.x*154.+3.*sin(p.y*1.37))+.025*sin(p.x*328.); rough=.45;
 }else if(category>6.5&&category<7.5){EMISSION=c*1.24;}
 else if(category>7.5){
  metal=.37;rough=.39;
  if(category>8.29&&category<8.45){
   // Powder-coated black guard belonging only to the local gallery shoulder.
   vec3 tint=vec3(.124,.151,.163);
   c=OUTPUT_IS_SRGB?tint:pow(tint,vec3(2.2));
   metal=.39;rough=.48;spec=.37;
  }
 }
 if(category>8.5 && abs(n.y)<.22){
  // The 21 x 35 mm uprights stay physical. Once side faces overlap in
  // projection, their lit 21-mm edges beat against the pixel grid. Blend
  // just their lighting normals at shallow angles according to projected
  // period; leave the depth, shape, top face, near view and shadow intact.
  vec3 look17=mat3(INV_VIEW_MATRIX)*VIEW;
  vec3 unit17=VIEW_MATRIX[2].xyz;
  float width_px=abs(unit17.x*VERTEX.z-unit17.z*VERTEX.x)*(.5*.144*VIEWPORT_SIZE.x*PROJECTION_MATRIX[0][0])/max(VERTEX.z*VERTEX.z,.0001);
  float ratio=abs(look17.x)/max(.001,abs(look17.z));
  float fade=(1.-smoothstep(1.35,3.42,width_px))*(1.-smoothstep(.21,.42,ratio));
  float fac=.17*sign(look17.x);
  vec3 mean17=normalize(mat3(VIEW_MATRIX)*vec3(fac,0.,look17.z>=0.?1.:-1.));
  NORMAL=normalize(mix(NORMAL,mean17,fade));
  // Integrate the thin, brighter edge as the shaded and lit faces merge.
  // The far view uses the same posts, existing PBR light, and no emission.
  c*=1.+fade*(OUTPUT_IS_SRGB?.319:.80);
 }
 float h=mod(world.y-.28+0.003,3.85);
 if(abs(n.y)<.45 && world.z>-62. && world.x<246.) c*=.78+.22*smoothstep(0.,.42,min(h,3.85-h));
 // Material response is spatially restricted to the existing deck and the undercroft.
 if(world.x>235.38 && world.x<279.02 && world.z< -67.36 && world.z> -128.81 && world.y<3.72){
  float opening=1.-smoothstep(0.,6.3,-67.41-world.z);
  float edge=1.-smoothstep(.0,3.,abs(world.x-245.96));
  float bounce=.46+.44*opening+.09*edge;
  if(world.y>3.32 && n.y<-.6)bounce*=.75;
  if(world.y<.57 && abs(n.y)<.5)bounce*=.64+.36*smoothstep(.0,.5,world.y);
  c*=bounce;
 }
 if(world.x>210.5 && world.x<246.1 && world.z< -65. && world.z> -105. && category> -1.5 && category<-.5 && abs(n.y)<.22){
  float runoff=sin(p.x*13.1+sin(p.y*.74)*.44)+.56*sin(p.x*36.37+.83*sin(p.y*.91));
  float damp=1.-smoothstep(.08,.82,world.y);
  c=mix(c,vec3(.094,.092,.087),smoothstep(1.12,1.66,runoff)*.36);
  c*=.86+.07*runoff-.27*damp;
 }
 if(projected.z>0.00001 && n.y>.9){
  float shade196=max(.19,texture(shadow_map,projected.xy).r);
  if(clear_dining196 && abs(world.y-4.98)<.015){
   vec2 uv196=(world.xz-vec2(66.,-152.))/48.;
   float relief=texture(clear196,uv196).r;
   shade196=mix(shade196,max(shade196,.945),relief);
  }
  c*=shade196;
 }
 ALBEDO=c; ROUGHNESS=rough; METALLIC=metal;SPECULAR=spec;
}

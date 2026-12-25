shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// One small rig, vertex group in COLOR.a, no dynamic bones or animation players.
// INSTANCE_CUSTOM: normalised stride / seated weight / dye seed / visibility.
uniform float breath = 0.0;
uniform float hello = 0.0;
varying flat float keep;
vec3 bend(vec3 v, float a) {
	float c=cos(a), s=sin(a);
	return vec3(v.x, c*v.y+s*v.z, c*v.z-s*v.y);
}
void vertex() {
	vec4 data=INSTANCE_CUSTOM;
	float stride=data.r;
	float meal=step(1.5,data.g);
	float cameo=floor(data.b*.25);
	float guest=float(cameo==1.);
	bool rhythm=cameo==3.;
	data.b-=4.*cameo;
	float reader=step(1.5,data.b);
	float sit=data.g-meal*2.0, seed=data.b-2.0*reader;
	keep=data.a;
	float wave=sin(breath*1.81+seed*42.1);
	float shift=sin(breath*0.72+seed*19.7);
	float tone=fract(seed*7.13);
	float bias=0.010*wave;
	vec3 p=VERTEX;
	vec3 n=NORMAL;
	int tag=int(floor(COLOR.a*255.0+0.5));
	int group=tag;
	if(tag==10 || tag==11){
		group=9;
		float phase=breath*2.2+reader*hello*2.;
		if(tag==10){
			p.x+=.024*sin(phase*2.5+p.x*8.)*smoothstep(1.71,1.81,p.y);
		}else{
			mat2 spin=mat2(vec2(cos(phase),sin(phase)),vec2(-sin(phase),cos(phase)));
			p.xz=spin*p.xz;
			n.xz=spin*n.xz;
			p.y+=.009*sin(phase*1.7);
		}
	}
	vec3 dye=COLOR.rgb;
	if(tag>=12 && tag<24){
		group=tag-12;
		dye*=mix(vec3(0.77,0.73,0.65),vec3(1.13,1.105,1.09),tone);
	}
	if(tag>=24 && tag<36){
		group=tag-24;
		dye*=mix(vec3(0.80,0.78,0.83),vec3(1.27,1.16,1.03),fract(seed*11.7));
	}
	// No permanent markers on the uniforms; just a short nod when greeted.
	if(tag==38){
		group=0;
		dye*=mix(vec3(0.62,0.67,0.72),vec3(1.18,1.13,0.93),tone);
		p=mix(p,vec3(0.,1.14,0.),smoothstep(0.18,0.59,sit));
	}
	if(tag==41){
		group=9;
		if(fract(seed*4.7)<0.65){p=vec3(0.,1.55,0.);}
	}
	if(tag==40){
		group=8;
		p=mix(vec3(0.21,0.70,0.),p,smoothstep(0.75,0.95,sit)*(1.-meal));
	}
	float move=step(0.,stride);
	float swing=sin(6.283185*max(0.,stride))*move;
	float seat_drop=0.397*sit;
	float rise=(0.022-0.019*cos(12.56637*max(0.,stride)))*move;
	float base=rise-seat_drop;
	if(tag>=50 && tag<=55){
		p.y+=.106+base+.104*sit;
		if(tag>50){
			float lane=float(tag-51);
			p.z+=.13*(1.-fract(breath*2.67+lane*.367));
		}
	}else if(tag==42){
		p=mix(vec3(0.,1.1,0.),p,meal);
		p.y/=mix(1.,.942+.108*seed,.37);
	}else if(group>=1 && group<=4){
		float side=group<3 ? -1.0:1.0;
		float thigh=mix(0.346*side*swing,1.59,sit);
		vec3 hip=vec3(0.,0.866,0.);
		if(group==1 || group==3){
			p=hip+bend(p-hip,thigh);
			n=bend(n,thigh);
		}else{
			vec3 knee=vec3(0.,0.465,0.);
			float roll=mix(thigh-max(0.,-side*cos(6.283185*max(0.,stride)))*move*0.38,-0.18+seed*0.14,sit);
			p=hip+bend(knee-hip,thigh)+bend(p-knee,roll);
			n=bend(n,roll);
		}
	}else if(group>=5 && group<=8){
		float side=group<7 ? -1.0:1.0;
		float arm=mix(-0.272*side*swing+0.047+bias,0.39+shift*.034,sit);
		if(rhythm)arm=.418;
		vec3 shoulder=vec3(0.,1.343,0.);
		if(group==5 || group==7){
			p=shoulder+bend(p-shoulder,arm);
			n=bend(n,arm);
		}else{
			vec3 elbow=vec3(0.,1.019,0.);
			float hand=mix(arm+0.154,1.96+wave*0.038+.125*meal,sit);
			if(rhythm)hand=2.12+.10*sin(breath*16.76+side*1.57);
			p=shoulder+bend(elbow-shoulder,arm)+bend(p-elbow,hand);
			n=bend(n,hand);
			p.x-=side*(rhythm?.105:.062*sit)*smoothstep(0.12,0.41,p.z);
		}
		p.z+=rhythm?.044:sit*.047;
		// Lift elbows to the desk plane; taper at the shoulder and wrist.
		if(cameo>.5){
			float elbow_weight=smoothstep(.68,1.014,VERTEX.y);
			p.y+=sit*(1.-smoothstep(1.04,1.356,VERTEX.y))*mix(rhythm?.104:.142,.191,elbow_weight);
			p.z-=sit*.05*elbow_weight*(1.-smoothstep(1.04,1.36,VERTEX.y));
			if(!rhythm)p.x-=side*.048*sit*(1.-elbow_weight);
		}
	}else{
		if(group==9){
			vec3 chin=vec3(0.,1.417,0.);
			float tilt=-0.032+bias-sit*(0.285+0.115*shift-0.32*step(.74,seed));
			tilt-=reader*hello*.226;
			if(rhythm)tilt=-.48+.063*sin(breath*16.76);
			if(guest>.5){
				float puzzled=reader*hello;
				float roll=.064+.036*shift+puzzled*.39;
				mat2 cock=mat2(vec2(cos(roll),sin(roll)),vec2(-sin(roll),cos(roll)));
				p.xy=chin.xy+cock*(p.xy-chin.xy);
				n.xy=cock*n.xy;
				tilt+=puzzled*.43+.036*wave;
			}
			p=chin+bend(p-chin,tilt);
			n=bend(n,tilt);
		}
		float chest=-0.016+bias-(0.098+0.045*seed)*sit;
		p=bend(p-vec3(0.,.87,0.),chest)+vec3(0.,.87,0.);
		n=bend(n,chest);
	}
	if(tag!=42 && tag<50){p.y+=base;}
	VERTEX=p;
	NORMAL=n;
	// Compatibility consumes sRGB inputs; the mesh was baked in linear RGB.
 if(OUTPUT_IS_SRGB){
  dye=mix(12.92*dye,1.055*pow(max(dye,vec3(0.)),vec3(.41666667))-.055,step(vec3(.0031308),dye));
 }
 COLOR=vec4(dye,1.);
}
void fragment() {
	if(keep<0.998 && fract(52.982*fract(dot(FRAGCOORD.xy,vec2(0.06711,0.00584))))>keep){discard;}
	ALBEDO=COLOR.rgb;
	ROUGHNESS=0.88;
}

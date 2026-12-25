extends RefCounted

# Mesh detail and incidental sounds are original procedural material.
# No recording, font, network, loop, mixer changes or extra lights.
const VISUAL:="""
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform bool orange=false;
uniform float echo:hint_range(0.0,1.0)=0.0;
varying vec3 unit;

void vertex(){
	unit = VERTEX;
}

float pair12(vec3 q){
	// Nearest and second-nearest icosahedral vertex, without a texture lookup.
	const float R=1.618034;
	vec3 a=q.yxz;
	vec3 b=R*q.zyx;
	vec3 d=a+b;
	float hi=max(d.x,max(d.y,d.z));
	float mid=max(min(d.x,d.y),min(max(d.x,d.y),d.z));
	vec3 side=abs(a-b);
	return (hi-max(mid,max(side.x,max(side.y,side.z))))*.52573111;
}
float pair20(vec3 q){
	// Dual-face boundaries. A black panel owns its own border.
	vec3 a=q.yxz*1.618034;
	vec3 b=q.zyx*.618034;
	vec3 d=a+b;
	float center=q.x+q.y+q.z;
	float hi=max(d.x,max(d.y,d.z));
	float mid=max(min(d.x,d.y),min(max(d.x,d.y),d.z));
	float near=max(center,hi);
	float runner=max(min(hi,center),max(mid,center-2.0*min(q.x,min(q.y,q.z))));
	vec3 alt=abs(a-b);
	return (near-max(runner,max(alt.x,max(alt.y,alt.z))))*.57735027;
}
void fragment(){
	vec3 p=normalize(unit);
	vec3 q=abs(p);
	vec3 ink=vec3(.013,.019,.023);
	vec3 dye;
	float width=max(.003,length(fwidth(p))*.45);
	float ridge;
	if(orange){
		float curl=abs(q.y-.48-.26*(p.x*p.x-p.z*p.z))*.84;
		ridge=min(curl,min(q.x,q.z));
		float over=smoothstep(.018-width,.018+width,ridge);
		vec3 leather=mix(vec3(.497,.073,.018),vec3(.874,.239,.047),.44+.38*p.y*p.x+.15*p.z);
		dye=mix(ink,leather,over);
	}else{
		float diff=pair12(q)-.205;
		float panel=smoothstep(-width*.5,width*.5,diff);
		float edge=min(abs(diff),diff<0.0?pair20(q):1.0);
		ridge=edge*2.2;
		dye=mix(vec3(.877,.821,.704),vec3(.032,.071,.084),panel);
		dye=mix(ink,dye,smoothstep(.004-width*.39,.004+width*.39,edge));
	}
	// Tiny leather-grain modulation falls away with distance.
	float detail=1.-smoothstep(.012,.078,width);
	float grain=sin(133.*p.y-7.*p.z)*cos(p.z*117.+p.y*4.)*sin(127.*p.x);
	dye*=1.+detail*grain*.078;
	dye*=.76+.24*smoothstep(.001,.043,ridge);
	ALBEDO=mix(dye,dye*vec3(.59,.73,1.),echo);
	ROUGHNESS=mix(.72,.55,smoothstep(.004,.022,ridge))+.033*grain*detail;
	SPECULAR=.33;
	float edge_light=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.5);
	EMISSION=echo*(vec3(.15,.42,.68)*(.18+edge_light)+dye*.35);
}
"""
const CONTACT:="""
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
void fragment(){
	float r=length(UV-.5)*2.;
	ALBEDO=vec3(.017,.024,.022);
	ALPHA=.48*(1.-smoothstep(.035,.986,r));
}
"""
var ball_shader:Shader
var shade_shader:Shader
var sounds:Dictionary={}

func ball(parent:Node3D,kind:int)->MeshInstance3D:
	if not ball_shader:
		ball_shader=Shader.new()
		ball_shader.code=VISUAL
	var mesh:=SphereMesh.new()
	mesh.radial_segments=32
	mesh.rings=16
	mesh.radius=.11 if kind==0 else .12
	mesh.height=2.*mesh.radius
	var mat:=ShaderMaterial.new()
	mat.shader=ball_shader
	mat.set_shader_parameter("orange",kind==1)
	mesh.material=mat
	var m:=MeshInstance3D.new()
	m.name="StitchedFootball" if kind==0 else "PebbledBasketball"
	m.mesh=mesh
	m.visibility_range_end=40.
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func shade(parent:Node3D)->MeshInstance3D:
	if not shade_shader:
		shade_shader=Shader.new()
		shade_shader.code=CONTACT
	var m:=MeshInstance3D.new()
	var quad:=PlaneMesh.new()
	quad.size=Vector2(.49,.49)
	var mat:=ShaderMaterial.new()
	mat.shader=shade_shader
	quad.material=mat
	m.name="SoftContact"
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.mesh=quad
	m.visibility_range_end=22.
	parent.add_child(m)
	return m

func net(parent:Node3D,center:Vector3)->MeshInstance3D:
	# A single, two-sided mesh of short cotton ribbons attached to the existing steel ring.
	var m:=MeshInstance3D.new()
	var mesh:=ImmediateMesh.new()
	var cloth:=StandardMaterial3D.new()
	cloth.albedo_color=Color("c8c7b7")
	cloth.roughness=.93
	cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,cloth)
	for row in 5:
		var r0:=.227-.020*row
		var r1:=r0-.020
		for n in 12:
			var a:=TAU*(n+(row%2)*.5)/12.
			for side in [-1.,1.]:
				var b:float=a+side*PI/12.
				var start:=Vector3(cos(a)*r0,-.008-.081*row,sin(a)*r0)
				var end:=Vector3(cos(b)*r1,-.089-.081*row,sin(b)*r1)
				var normal:=Vector3(cos(a),0.,sin(a))
				var width:Vector3=normal.cross(end-start).normalized()*.0036
				for vertex:Vector3 in [start-width,start+width,end-width,end-width,start+width,end+width]:
					mesh.surface_set_normal(normal)
					mesh.surface_add_vertex(vertex)
	mesh.surface_end()
	m.name="CottonNet"
	m.mesh=mesh
	m.position=center
	m.visibility_range_end=26.
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func patch_posts(parent:Node3D)->StaticBody3D:
	# Existing white paint was culled from the collider proxy, including both white frames.
	var body:=StaticBody3D.new()
	body.name="ExistingGoalFrameCollisions"
	body.collision_layer=1
	body.collision_mask=0
	for z:float in [-50.70,50.70]:
		for x:float in [-3.65,3.65]:
			box(body,Vector3(x,1.22,z),Vector3(.15,2.44,.15))
		box(body,Vector3(0.,2.475,z),Vector3(7.45,.15,.16))
		box(body,Vector3(0.,1.215,z*1.027),Vector3(7.32,2.43,.022))
	parent.add_child(body)
	return body

func box(body:StaticBody3D,center:Vector3,size:Vector3)->void:
	var col:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size
	col.shape=shape
	col.position=center
	body.add_child(col)

func sound(key:String)->AudioStreamWAV:
	if sounds.has(key):return sounds[key]
	# pitch in Hz; length s; body/noise damping; dry noise proportion.
	var table:={
		"boot":[132.,.22,21.,.31],
		"grass":[106.,.17,23.,.18],
		"bounce":[169.,.31,15.,.16],
		"release":[295.,.13,22.,.45],
		"rim":[759.,.38,10.,.12],
		"board":[231.,.31,13.,.32],
		"cloth":[453.,.30,10.,.8],
		"first":[523.25,.42,8.5,.075],
		"beat":[392.,.16,19.,.075],
		"answer":[659.255,.32,11.,.075],
		"echo":[293.66,.58,5.4,.035],
		"left":[246.94,.49,6.8,.035]}
	if not table.has(key):return null
	var spec:Array=table[key]
	var freq:=float(spec[0])
	var length:=float(spec[1])
	var damping:=float(spec[2])
	var rough:=float(spec[3])
	var rng:=RandomNumberGenerator.new()
	rng.seed=3601+int(freq*9.)
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=16000
	stream.stereo=false
	stream.loop_mode=AudioStreamWAV.LOOP_DISABLED
	var n:=ceili(length*stream.mix_rate)
	var raw:=PackedByteArray()
	raw.resize(n*2)
	var drift:=0.
	var pa:=key in ["first","beat","answer"]
	var soft:=key in ["echo","left"]
	var resonant:=key in ["rim","board"]
	for i in n:
		var t:=float(i)/stream.mix_rate
		var white:=rng.randf_range(-1.,1.)
		drift=lerpf(drift,white,.21 if pa else .38)
		var wave:=TAU*freq*t
		if not pa and not soft and not resonant:
			wave+=1.35*(1.-exp(-t*113.))
		var base:=.58*sin(wave)+.24*sin(wave*1.997)+.13*sin(wave*(3.011 if not resonant else 2.535))
		if pa:base+=.082*sin(wave*.495)*smoothstep(.065,.105,t)
		if soft:base=.62*sin(wave)+.22*sin(wave*1.5)
		var noise:float=(.76*drift+.24*white)*exp(-t*(2. if key=="cloth" else 29.))
		var attack:=smoothstep(0.,.042 if soft else .0025,t)
		var level:=attack*exp(-t*damping)*smoothstep(0.,.022,float(n-1-i)/stream.mix_rate)
		var value:float=lerpf(base,noise,rough)*level*.63
		raw.encode_s16(i*2,roundi(clampf(value,-.87,.87)*32767.))
	stream.data=raw
	sounds[key]=stream
	return stream
func footprints(parent:Node3D)->MeshInstance3D:
	# One mesh off lane eight. In the first eight counts the missing class lines up;
	# in the second, pairs disappear, in order. The route stays physically clear.
	var obj:=MeshInstance3D.new()
	var mesh:=ImmediateMesh.new()
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled,shadows_disabled;
uniform float beat=-1.;
void fragment() {
	float pair_id=round(COLOR.r*8.);
	float draw_in=smoothstep(pair_id-.1,pair_id+.35,beat);
	float draw_out=1.-smoothstep(pair_id+7.85,pair_id+8.36,beat);
	float now=1.-smoothstep(.32,1.1,abs(beat-pair_id));
	ALBEDO=mix(vec3(.65,.78,.75),vec3(1.,.82,.50),now)*COLOR.g;
	ALPHA=(.73+now*.22)*draw_in*draw_out;
}
"""
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
	for i in 8:
		var pair:=Vector3(47.61+.059*sin(i*2.2),-.147,-40.02+.731*i)
		for side:float in [-1.,1.]:
			var side_at:=pair+Vector3(.035*sin(i),0.,side*.123)
			for j in 5:
				var x:=float(j)*.061-.127
				var w:float=[.047,.052,.046,.031,.042][j]
				var tilt:=Basis(Vector3.UP,side*.129+.04*sin(i*2.7))
				mesh.surface_set_color(Color(float(i)/8.,.86+.12*sin(j+i),1.,1.))
				for p:Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
					mesh.surface_add_vertex(side_at+tilt*Vector3(x+.026*p.x,0.,p.y*w))
	mesh.surface_end()
	obj.name="EightUnoccupiedPlaces"
	obj.mesh=mesh
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.visibility_range_end=23.
	obj.hide()
	parent.add_child(obj)
	return obj

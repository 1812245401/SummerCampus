extends Node3D
# Local rig. The main site generator owns the static architecture and collision.
# These hand-authored, colour-baked foreground objects use 18 mesh batches instead
# of a node per grain, spoon, bamboo reed or loose ticket.
const PACK="res://assets/lunch16.bin"
const CARTS=[140.54,135.70,130.86,126.02]
const LID_HOME=Vector3(136.143,1.471,-167.034)
const BALL_HOME=Vector3(103.401,10.016,-106.62)
const OPEN=["noodles","wok","steamer","lid","drinks"]
var mesh:Dictionary={}
var lights:Array[OmniLight3D]=[]
var steam:Array[MeshInstance3D]=[]
var morning_lamps:Array[Label3D]=[]
var message:Label3D
var gate_clock:Label3D
var hall_clock:Label3D
var overnight:=false
var phase:="day"
var ticking:=false
var cycle:=0.
var last_fx:=""
var elapsed:=0.
var effect_from:=Vector3.ZERO
var effect_dir:=Vector3.FORWARD
var period_lights:=true
var status16:Dictionary={}
var garment:StandardMaterial3D
var old_stamp:Node3D
var new_stamp:Node3D
var fish_span:=.54
var stall_time:=0.
var breeze:=0.
var is_near:=false
var splash:MeshInstance3D
var sun_lamp:OmniLight3D
var return_caption:Label3D

func load_batch()->bool:
	var f:=FileAccess.open(PACK,FileAccess.READ)
	if f==null or f.get_buffer(4).get_string_from_ascii()!="LM16":return false
	var parts:=f.get_32()
	if parts!=18:return false
	var matte:=StandardMaterial3D.new()
	matte.vertex_color_use_as_albedo=true
	matte.vertex_color_is_srgb=true
	matte.roughness=.635
	matte.cull_mode=BaseMaterial3D.CULL_DISABLED
	var glazed:=matte.duplicate() as StandardMaterial3D
	glazed.roughness=.337
	glazed.metallic=.138
	var silk:=matte.duplicate() as StandardMaterial3D
	silk.emission_enabled=true
	silk.emission=Color("337287")
	silk.emission_energy_multiplier=.72
	for i in parts:
		var size16:=f.get_32()
		if size16>47 or size16<1:return false
		var key:=f.get_buffer(size16).get_string_from_ascii()
		var count:=f.get_32()
		if count<3 or count%3 or count>160000:return false
		var vb:=f.get_buffer(12*count).to_float32_array()
		var nb:=f.get_buffer(12*count).to_float32_array()
		var cb:=f.get_buffer(16*count).to_float32_array()
		if cb.size()!=4*count or nb.size()!=3*count or vb.size()!=3*count:return false
		var v:=PackedVector3Array()
		var n:=PackedVector3Array()
		var c:=PackedColorArray()
		v.resize(count)
		n.resize(count)
		c.resize(count)
		for j in count:
			var a:=j*3
			var b:=j*4
			v[j]=Vector3(vb[a],vb[a+1],vb[a+2])
			n[j]=Vector3(nb[a],nb[a+1],nb[a+2])
			c[j]=Color(cb[b],cb[b+1],cb[b+2],1.)
		var ar:=[]
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX]=v
		ar[Mesh.ARRAY_NORMAL]=n
		ar[Mesh.ARRAY_COLOR]=c
		var geometry:=ArrayMesh.new()
		geometry.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
		var part:=MeshInstance3D.new()
		part.mesh=geometry
		part.name="Lunch16_"+key
		part.material_override=glazed if key in ["noodles","drinks","wok","counter","table_served"] else matte
		if key=="paper_fish":part.material_override=silk
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visibility_range_end=39. if key in ["market","afterhours"] else 21.
		part.visibility_range_end_margin=2.5
		add_child(part)
		mesh[key]=part
	f.close()
	mesh.lid.position=LID_HOME
	mesh.ball.position=BALL_HOME
	mesh.paper_fish.hide()
	return true

func board(location:Vector3,rot:float,text:String,ink:String,size16:float,limit:float=34.)->Label3D:
	var l:=Label3D.new()
	l.font=preload("res://assets/ui_zh.ttf")
	l.text=text
	l.name="Ink16"
	l.font_size=58
	l.outline_size=0
	l.modulate=Color(ink)
	l.pixel_size=size16
	l.position=location
	l.rotation_degrees.y=rot
	l.visibility_range_end=limit
	l.visibility_range_end_margin=3.
	l.double_sided=false
	add_child(l)
	return l

func light_at(location:Vector3,hex:String,r:float,e:float)->OmniLight3D:
	var l:=OmniLight3D.new()
	l.position=location
	l.light_color=Color(hex)
	l.omni_range=r
	l.light_energy=e
	l.set_meta("initial",e)
	l.shadow_enabled=false
	l.omni_attenuation=1.1
	l.distance_fade_enabled=true
	l.distance_fade_begin=10.8
	l.distance_fade_length=8.3
	lights.append(l)
	add_child(l)
	return l

func install(game:Node3D)->void:
	if not load_batch():
		push_error("LUNCH16 malformed prop bundle")
		return
	# Reuse a campus species with its existing material; no new forest sheet.
	var tree:=game.find_child("Tree131_0",true,false) as MeshInstance3D
	if tree:
		var t:=MeshInstance3D.new()
		t.mesh=tree.mesh
		t.material_override=tree.material_override
		t.name="PlaneTree16"
		t.position=Vector3(121.34,.563,-166.758)
		t.scale=Vector3(1.41,1.18,1.37)
		t.visibility_range_end=102.
		add_child(t)
	preload("res://gym184.gd").lettering(self,preload("res://assets/ui_zh.ttf"))
	# This PlaneMesh is the visible grass skin only. The solid bank is in courtyard17.inc.
	var garden:=MeshInstance3D.new()
	var bank:=PlaneMesh.new()
	bank.size=Vector2(22.25,Vector2(13.425,3.826).length())
	var turf:=StandardMaterial3D.new()
	turf.albedo_texture=preload("res://assets/campus07-mobile_grass_ground.jpg")
	turf.uv1_scale=Vector3(5.25,3.42,1.)
	turf.albedo_color=Color("acfc86")
	turf.roughness=.95
	turf.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	garden.mesh=bank
	garden.material_override=turf
	garden.position=Vector3(93.925,2.117,-91.3585)
	garden.rotation.x=atan2(3.826,13.425)
	garden.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	garden.visibility_range_end=122.
	add_child(garden)
	if tree:
		# Reuse the school's existing mesh. No image or external model is bundled.
		for q in [Vector4(87.38,2.9,-94.15,.89),Vector4(94.85,2.9,-94.15,1.06),Vector4(102.43,2.9,-94.15,.86),Vector4(86.,.854,-79.94,.71),Vector4(95.,.854,-79.94,.75),Vector4(102.,.854,-79.94,.69),Vector4(102.,1.596,-76.,.78)]:
			var sapling:=MeshInstance3D.new()
			sapling.mesh=tree.mesh
			sapling.material_override=tree.material_override
			sapling.position=Vector3(q.x,q.y,q.z)
			sapling.rotation.y=q.x*1.417+q.z
			sapling.scale=Vector3(q.w*.81,q.w,q.w*.81)
			sapling.visibility_range_end=96.
			sapling.visibility_range_end_margin=7.
			add_child(sapling)
	# Near foliage, single draw across two irregular garden strips and the
	# low court trough. One authored tuft, not a full tree per instance.
	var shoots:=SurfaceTool.new()
	shoots.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random17:=RandomNumberGenerator.new()
	random17.seed=177092
	for shoot in 59:
		var phi:=float(shoot)*2.39996323
		var r:=sqrt(float(shoot)/59.)
		var outward:=Vector3(cos(phi),0.,sin(phi))
		var side:=Vector3(-sin(phi),0.,cos(phi))
		var tip:=Vector3.UP*(.365-.15*r*r+random17.randf_range(-.037,.039))+outward*(.51*r)
		var foot:=outward*(.31*r)-Vector3.UP*.082
		var middle:=foot.lerp(tip,.70)
		var width:=side*random17.randf_range(.055,.135)
		var norm:=(outward*r+Vector3.UP*.85).normalized()
		var colour:=Color("334824").lerp(Color("89a348"),random17.randf_range(.13,.93))
		shoots.set_normal(norm)
		for q in [foot,middle+width,middle-width,middle-width,middle+width,tip]:
			shoots.set_color(colour.darkened(clampf((.37-q.y)*1.19,.0,.56)))
			shoots.add_vertex(q)
	var spray:=shoots.commit()
	var foliage:=StandardMaterial3D.new()
	foliage.vertex_color_use_as_albedo=true
	foliage.vertex_color_is_srgb=true
	foliage.roughness=.94
	foliage.cull_mode=BaseMaterial3D.CULL_DISABLED
	var hedges:=MultiMesh.new()
	hedges.transform_format=MultiMesh.TRANSFORM_3D
	hedges.mesh=spray
	hedges.instance_count=80
	for shrub in 80:
		var center17:=Vector3.ZERO
		var heading:=random17.randf_range(-.3,.3)
		var size17:=Vector3(.94,random17.randf_range(.69,1.13),.713)
		if shrub<64:
			var line17:=-95.24 if shrub<32 else -91.89
			var cz:=line17+random17.randf_range(-.092,.093)
			center17=Vector3(83.247+float(shrub%32)*.686,.203+(-84.646-cz)*3.826/13.425,cz)
		else:
			heading+=PI*.5
			center17=Vector3(102.164,.637,-71.26+float(shrub-64)*.813)
			size17*=Vector3(1.17,.92,1.24)
		hedges.set_instance_transform(shrub,Transform3D(Basis(Vector3.UP,heading)*Basis.from_scale(size17),center17))
	var bed:=MultiMeshInstance3D.new()
	bed.multimesh=hedges
	bed.material_override=foliage
	bed.visibility_range_end=85.
	bed.visibility_range_end_margin=4.
	bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bed)
	gate_clock=board(Vector3(148,3.276,-156.997),0.,"12 : 17","ffe3a7",.0051,26.)
	hall_clock=board(Vector3(148,3.276,-163.002),180.,"12 : 17","ffe3a7",.0051,26.)
	message=board(Vector3(121.34,1.65,-167.011),180.,"","fcf2ce",.0038,10.)
	return_caption=board(Vector3(91.16,6.864,-114.488),0.,"","efc181",.0032,10.)
	for i in CARTS.size():
		var p:=Vector3(float(CARTS[i]),1.575,-167.536)
		morning_lamps.append(board(p,180.,"明  日  见","ffe4c0",.0052,18.))
		light_at(Vector3(p.x,2.037,-167.87),"ffe8bd",3.3,.93)
	light_at(Vector3(89.,2.67,-144.86),"ffe3af",5.08,1.55)
	light_at(Vector3(90.92,7.46,-113.987),"ffe4bd",4.8,1.286)
	light_at(Vector3(104.7,13.979,-108.96),"c9dfea",7.84,1.683)
	light_at(Vector3(95.3,8.534,-101.98),"fff2d6",6.8,1.26)
	light_at(Vector3(82.,5.93,-101.9),"ffe7bc",7.8,1.03)
	light_at(Vector3(148.,3.743,-162.37),"ffe9bd",6.32,1.47)
	sun_lamp=light_at(Vector3(121.425,2.974,-168.287),"ffe7bd",4.112,.824)
	# Wisps use three translucent tapered, horizontally drifting ribbons, not particles.
	var fog:=StandardMaterial3D.new()
	fog.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	fog.albedo_color=Color(1.,.946,.817,.171)
	fog.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	fog.cull_mode=BaseMaterial3D.CULL_DISABLED
	fog.vertex_color_use_as_albedo=true
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	var v:=PackedVector3Array()
	var c:=PackedColorArray()
	for i in 7:
		for k in [0,1,2,2,1,3]:
			var q:float=(i+int(k>=2))/7.
			var r:float=1. if k%2 else -1.
			v.append(Vector3(.034*sin(q*TAU)+r*.034*(1.-q),q*.51,.033*cos(q*TAU)))
			c.append(Color(1,1,1,(1.-q)*.87))
	arr[Mesh.ARRAY_VERTEX]=v
	arr[Mesh.ARRAY_COLOR]=c
	var w:=ArrayMesh.new()
	w.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	for i in 3:
		var item:=MeshInstance3D.new()
		item.mesh=w
		item.material_override=fog
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.visibility_range_end=8.8
		item.position=LID_HOME+Vector3(-.146+i*.138,.1,0.)
		add_child(item)
		steam.append(item)
	# A very low, spreading circle under a paper fish. It stays on the physical support.
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(.44,.78,.91,.59)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var rip:=TorusMesh.new()
	rip.inner_radius=.479
	rip.outer_radius=.5
	rip.rings=37
	rip.ring_segments=6
	splash=MeshInstance3D.new()
	splash.mesh=rip
	splash.material_override=mat
	splash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(splash)
	splash.hide()

func state(st:Dictionary,time16:String)->void:
	if mesh.size()!=18:return
	status16=st
	phase=time16
	overnight=phase in ["night","dusk"]
	for k in OPEN:mesh[k].visible=not overnight
	for o in morning_lamps:o.visible=overnight
	for o in steam:o.visible=not overnight
	mesh.afterhours.visible=overnight
	mesh.bench_reserved.visible=st.seat==2
	mesh.bench_solo.visible=st.seat==1
	mesh.table_served.visible=st.served
	mesh.table_mail.visible=st.seat!=0
	mesh.jump_rope.visible=st.hung
	var late:bool=st.returned or st.served
	gate_clock.text={"morning":"07 : 08","day":"12 : 17","dusk":"17 : 34","night":"19 : 13"}.get(phase,"12 : 17")
	hall_clock.text="12 : 17" if not late else "12 : 18"
	message.text="" if not st.served else ("来过两个人" if st.seat==2 else "你的那份还热")
	return_caption.text=("" if not st.seat else ("留给同桌" if st.seat==2 else "留给明天的我"))
	for i in lights.size():
		var l:OmniLight3D=lights[i]
		var gain:float=l.get_meta("initial")
		l.light_energy=gain*(1.31 if overnight else 1.) 
		l.visible=i>=4 or not overnight or i==3
	if phase=="night":sun_lamp.light_color=Color("87cad4")
	else:sun_lamp.light_color=Color("ffe7bd")
	reset_fx()

func reset_fx()->void:
	if mesh.size()!=18:return
	mesh.ball.position=BALL_HOME
	mesh.lid.position=LID_HOME
	mesh.lid.rotation=Vector3.ZERO
	mesh.paper_fish.hide()
	splash.hide()
	last_fx=""
	elapsed=0.

func pulse(key:String,where:Vector3)->void:
	reset_fx()
	last_fx=key
	effect_from=where
	if key=="fish":
		mesh.paper_fish.show()
		mesh.paper_fish.position=where
		effect_dir=Vector3(-.72,0.,.22) if where.z>-150. else Vector3(.146,0.,-.409)
		fish_span=.557 if where.z>-150. else .441
		mesh.paper_fish.scale=Vector3.ONE*.252
		splash.position=where-Vector3.UP*.015
		splash.scale=Vector3(.16,.126,.16)
		splash.show()

func tick(dt:float,where:Vector3)->void:
	if mesh.size()!=18:return
	cycle+=dt
	is_near=where.distance_squared_to(LID_HOME)<98.
	if is_near and not overnight:
		for i in steam.size():
			var o:=steam[i]
			o.position.y=LID_HOME.y+.09+.036*sin(cycle*2.+i*1.6)
			o.position.x=LID_HOME.x-.119+i*.119+.042*sin(cycle*1.6+i*1.3)
			o.rotation.y=cycle*.47+i*.9
			o.scale.y=.783+.18*sin(cycle*2.7+i*1.095)
	if last_fx.is_empty():return
	elapsed+=dt
	match last_fx:
		"lid":
			if elapsed>3.2:reset_fx();return
			var lift:=smoothstep(0.,.54,elapsed)*smoothstep(3.2,2.35,elapsed)
			mesh.lid.position=LID_HOME+Vector3(.067,.373,.153)*lift
			mesh.lid.rotation.x=.786*lift
		"bounce":
			if elapsed>2.7:reset_fx();return
			var fall:=0.
			var times:=[.065,.784,1.281,1.622,1.875,2.057,2.17,2.248,2.296]
			for i in times.size()-1:
				if elapsed<times[i] or elapsed>times[i+1]:continue
				var t:float=(elapsed-times[i])/(times[i+1]-times[i])
				fall=4.*t*(1.-t)*.676*pow(.501,i)
				break
			mesh.ball.position=BALL_HOME+Vector3(-.189*absf(sin(elapsed*1.369)),fall,-.111*absf(sin(elapsed*1.369)))
			mesh.ball.rotation.z=elapsed*1.26
		"fish":
			if elapsed>4.43:reset_fx();return
			var t:=clampf(elapsed/4.43,0.,1.)
			var q:=sin(PI*t)
			mesh.paper_fish.position=effect_from+effect_dir*q+Vector3(.17*sin(TAU*t*1.75)*q,.842*q,.082*sin(TAU*t))
			mesh.paper_fish.rotation=Vector3(.19*sin(t*TAU*2.5),TAU*t+sin(t*TAU*3.)*.174,.034-.391*sin(t*TAU))
			mesh.paper_fish.scale=Vector3.ONE*lerpf(.249,fish_span,q)
			var rr:=fmod(elapsed,1.13)/1.13
			splash.scale=Vector3(.172+.185*rr,.101,.172+.185*rr)
			splash.visible=rr<.8 and elapsed<3.21
		_:reset_fx()

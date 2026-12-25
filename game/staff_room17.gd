extends Node3D
# Original quiet staff side room. Optional local details, no tasks, NPCs,
# storage, device effects, new building/room signs or hidden progress.
const FLOOR:=.443
const WALL_Z:=-57.61
const FRIDGE:=Vector3(111.43,FLOOR,-49.699)
const SWITCH:=Vector3(102.177,1.354,-54.615)
const FAR_LIGHT:=Vector3(106.93,3.185,-53.207)
const OPEN_ANGLE:=-1.53
var host:Node3D
var day:Node
var ui:Node
var hinge:AnimatableBody3D
var sealed:OmniLight3D
var lamp:OmniLight3D
var light_fill:OmniLight3D
var lit23:=true
var action23:=false
var suspended23:=false
var phase23:="day"
var materials:Dictionary={}
var clips:Dictionary={}
var state_dot:MeshInstance3D
var shade_node:MeshInstance3D
var glass_nodes:Array[MeshInstance3D]=[]
var shaft:Node3D

func install(game:Node3D)->void:
	if is_instance_valid(hinge):return
	host=game
	day=game.get("day16") as Node
	ui=game.get("dusk") as Node
	shaft=Node3D.new()
	shaft.name="QuietStaffDetails"
	add_child(shaft)
	make_glass()
	build_ambient()
	build_props()
	soft_contacts()
	build_fridge()
	set_physics_process(false)
	set_phase("day")

func mat(hex:String,gloss:float=.78,metal:float=.0,emit:float=.0)->StandardMaterial3D:
	var sig:String="%s%s%s%s"%[hex,gloss,metal,emit]
	if materials.has(sig):return materials[sig]
	var s:=StandardMaterial3D.new()
	s.albedo_color=Color(hex)
	s.roughness=gloss
	s.metallic=metal
	s.metallic_specular=.38
	if emit>.001:
		s.emission_enabled=true
		s.emission=Color(hex)
		s.emission_energy_multiplier=emit
	materials[sig]=s
	return s

func mesh(owner:Node3D,resource:Mesh,where:Vector3,paint:Material,reach:float=54.)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=resource
	part.material_override=paint
	part.position=where
	part.visibility_range_end=reach
	part.visibility_range_end_margin=2.45
	owner.add_child(part)
	return part

func box(owner:Node3D,where:Vector3,size:Vector3,paint:Material,reach:float=53.)->MeshInstance3D:
	var shape:=BoxMesh.new()
	shape.size=size
	return mesh(owner,shape,where,paint,reach)

func lathe(owner:Node3D,where:Vector3,r_top:float,r_bottom:float,height:float,paint:Material,edges:int=18)->MeshInstance3D:
	var base:=CylinderMesh.new()
	base.top_radius=r_top
	base.bottom_radius=r_bottom
	base.height=height
	base.radial_segments=edges
	base.rings=1
	return mesh(owner,base,where,paint,29.)

func ring(owner:Node3D,where:Vector3,inner:float,outer:float,paint:Material)->MeshInstance3D:
	var t:=TorusMesh.new()
	t.inner_radius=inner
	t.outer_radius=outer
	t.rings=20
	t.ring_segments=8
	return mesh(owner,t,where,paint,24.)

func make_glass()->void:
	var glazing:=StandardMaterial3D.new()
	glazing.albedo_color=Color(.63,.78,.73,.195)
	glazing.roughness=.27
	glazing.metallic=.10
	glazing.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glazing.cull_mode=BaseMaterial3D.CULL_DISABLED
	for pair in [Vector2(101.454,104.991),Vector2(109.362,112.165)]:
		var item:=box(shaft,Vector3((pair.x+pair.y)*.5,2.748,WALL_Z),Vector3(pair.y-pair.x,.919,.018),glazing,104.)
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glass_nodes.append(item)
	var rear:=box(shaft,Vector3(106.807,2.748,-48.827),Vector3(10.879,.807,.018),glazing,84.)
	rear.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass_nodes.append(rear)

func light(where:Vector3,ink:String,energy:float,reach:float)->OmniLight3D:
	var o:=OmniLight3D.new()
	o.position=where
	o.light_color=Color(ink)
	o.light_energy=energy
	o.omni_range=reach
	o.omni_attenuation=1.44
	o.shadow_enabled=false
	o.distance_fade_enabled=true
	o.distance_fade_begin=11.
	o.distance_fade_length=8.4
	shaft.add_child(o)
	return o

func build_ambient()->void:
	lamp=light(SWITCH+Vector3(.035,-.063,.013),"ffdeb0",1.,2.67)
	light_fill=light(FAR_LIGHT,"e6f0dd",.58,7.25)
	var side:=light(Vector3(110.783,3.131,-53.602),"dae7df",.54,4.1)
	side.omni_attenuation=1.68
func build_props()->void:
	var green:=mat("adc2a8",.34)
	var cream:=mat("e2d6b4",.39)
	var glaze:=mat("a0a8a2",.5)
	var warm:=mat("dec08f",.53)
	var ash:=mat("686e66",.49)
	var pale:=mat("e9eed9",.58)
	# Ceramic cups, a metal flask and a folded paper stack from original meshes.
	for point in [Vector3(104.323,1.178,-51.764),Vector3(105.03,1.178,-52.521),Vector3(106.427,1.43,-49.41)]:
		var p:=Vector3(point)
		var cup:=lathe(shaft,p+Vector3(0.,.053,0.),.047,.038,.106,cream)
		cup.rotation_degrees.z=.45
		ring(shaft,p+Vector3(0.,.104,0.),.042,.049,glaze)
		lathe(shaft,p+Vector3(.0,.096,.0),.042,.042,.006,ash)
		var handle:=ring(shaft,p+Vector3(.054,.06,0.),.019,.032,cream)
		handle.rotation_degrees.x=90.
		lathe(shaft,p+Vector3(0.,.007,0.),.058,.049,.014,pale)
	var kettle:=Vector3(106.001,1.456,-49.344)
	lathe(shaft,kettle+Vector3(0.,.125,0.),.112,.129,.24,glaze,22)
	lathe(shaft,kettle+Vector3(0.,.257,0.),.09,.112,.031,glaze)
	lathe(shaft,kettle+Vector3(0.,.288,0.),.025,.033,.043,ash,12)
	var spout:=lathe(shaft,kettle+Vector3(.123,.159,-.026),.023,.046,.137,glaze)
	spout.rotation_degrees.z=-36.
	var grip:=ring(shaft,kettle+Vector3(-.119,.16,0.),.059,.078,ash)
	grip.rotation_degrees.x=90.
	var thermos:=Vector3(107.400,1.473,-49.292)
	lathe(shaft,thermos+Vector3(0.,.121,0.),.062,.062,.236,green)
	lathe(shaft,thermos+Vector3(0.,.254,0.),.052,.074,.035,ash)
	lathe(shaft,thermos+Vector3(0.,.276,0.),.052,.052,.014,glaze)
	# Cloth lamp skirt and bulb at the actual notice/armchair area.
	shade_node=lathe(shaft,SWITCH+Vector3(0.,.129,0.),.083,.129,.154,warm,22)
	ring(shaft,SWITCH+Vector3(0.,.047,0.),.119,.13,cream)
	ring(shaft,SWITCH+Vector3(0.,.208,0.),.075,.085,ash)
	lathe(shaft,SWITCH+Vector3(0.,.078,0.),.032,.033,.046,mat("ffeecc",.51,.0,.39),14)
	for j in 6:
		var slip:=box(shaft,Vector3(104.834+.013*j,1.186+.007*j,-51.482-.021*j),Vector3(.25,.008,.23),pale,14.)
		slip.rotation.y=.034*j-.047
	# Plain blue clip and small annotated rectangles without personal data.
	box(shaft,Vector3(104.936,1.235,-51.529),Vector3(.165,.011,.039),green,15.)
	for j in 3:
		var tag:=box(shaft,Vector3(105.033,1.239,-51.609+.032*j),Vector3(.118,.004,.007),ash,9.)
		tag.rotation_degrees.y=7.0
	# Two glass bottles and a paper carton on the mini-fridge shelves.
	for q in [Vector3(110.790,1.005,-49.313),Vector3(111.038,1.005,-49.226)]:
		var b:=Vector3(q)
		lathe(shaft,b+Vector3(0.,.067,0.),.046,.041,.131,green)
		lathe(shaft,b+Vector3(0.,.142,0.),.024,.039,.029,glaze)
		lathe(shaft,b+Vector3(0.,.17,0.),.024,.025,.027,ash)
	box(shaft,Vector3(110.817,1.316,-49.218),Vector3(.152,.19,.107),cream,21.)
	box(shaft,Vector3(110.818,1.421,-49.220),Vector3(.121,.024,.079),green,21.)
	box(shaft,Vector3(110.817,1.305,-49.161),Vector3(.148,.047,.008),pale,10.)
	var bin_step:=Vector3(102.62,.45,-55.22)
	lathe(shaft,bin_step+Vector3(0.,.142,0.),.142,.10,.282,ash)
	ring(shaft,bin_step+Vector3(0.,.281,.0),.131,.146,glaze)
	for j in 3:
		var paper:=box(shaft,bin_step+Vector3(.061*cos(j*2.3),.237+.014*j,.059*sin(j*2.3)),Vector3(.092,.039,.071),pale,12.)
		paper.rotation_degrees.y=47.0*j
func build_fridge()->void:
	hinge=AnimatableBody3D.new()
	hinge.name="FridgeDoor"
	hinge.position=FRIDGE
	hinge.sync_to_physics=false
	hinge.collision_layer=1
	hinge.collision_mask=0
	add_child(hinge)
	var skin:=mat("bec5b6",.46)
	var rim:=mat("a2ad9e",.39)
	var gasket:=mat("565e51",.86)
	box(hinge,Vector3(-.464,.789,-.012),Vector3(.936,1.361,.064),skin)
	box(hinge,Vector3(-.464,.785,.031),Vector3(.894,1.309,.055),gasket)
	box(hinge,Vector3(-.464,.779,.063),Vector3(.812,1.234,.031),rim)
	box(hinge,Vector3(-.463,.126,-.018),Vector3(.914,.061,.061),rim)
	box(hinge,Vector3(-.462,1.437,-.018),Vector3(.914,.06,.073),rim)
	var grasp:=lathe(hinge,Vector3(-.782,.839,-.096),.021,.021,.396,mat("6d7c71",.28,.24),12)
	grasp.rotation_degrees.z=-.34
	for y in [.658,1.015]:box(hinge,Vector3(-.78,y,-.067),Vector3(.058,.028,.065),rim)
	state_dot=box(hinge,Vector3(-.435,.343,-.048),Vector3(.025,.014,.007),mat("b1c59a",.44,.0,.49),13.)
	var hit:=CollisionShape3D.new()
	var panel:=BoxShape3D.new()
	panel.size=Vector3(.941,1.34,.106)
	hit.position=Vector3(-.463,.785,-.005)
	hit.shape=panel
	hinge.add_child(hit)
	sealed=light(Vector3(110.945,1.585,-49.627),"e1edd6",.0,.985)

func set_phase(what:String)->void:
	if what not in ["morning","day","afternoon","dusk","night","after_study"]:return
	phase23=what
	if not is_instance_valid(lamp):return
	var late:=what in ["dusk","night","after_study"]
	light_fill.light_energy=.92 if late else .54
	light_fill.light_color=Color("e8dbb7" if late else "dee9db")
	_refresh_lamp()

func _refresh_lamp()->void:
	var late:=phase23 in ["dusk","night","after_study"]
	lamp.light_energy=(1.53 if late else .98) if lit23 else .0
	lamp.light_color=Color("ffd8ab" if late else "ffe4bd")
	shade_node.material_override=mat("dec08f" if lit23 else "95896d",.52,.0,.106 if lit23 else .0)

func set_suspended(value:bool)->void:suspended23=value

func _zone(p:Vector3)->String:
	# Bounds and height match the new independent room, never the courtyard,
	# dining floors, sports hall or the public terrace above the roof.
	if absf(p.y-FLOOR)>.24 or p.z< -56.4 or p.z> -49.63:return ""
	if p.x>=109.53 and p.x<=111.62 and p.z>=-51.088 and p.z<=-49.869:return "fridge"
	if p.x>=102.48 and p.x<103.45 and absf(p.z+54.613)<.53:return "light"
	return ""

func prompt(p:Vector3)->String:
	if suspended23 or not is_instance_valid(ui) or ui.get("active") or ui.get("modal"):return ""
	var guy:Variant=host.get("player")
	if not is_instance_valid(guy) or guy.flying or guy.locked:return ""
	match _zone(p):
		"fridge":return "合上小冰箱" if action23 else "打开小冰箱"
		"light":return "关掉台灯" if lit23 else "打开台灯"
	return ""

func _safe(p:Vector3)->bool:
	if p.y+1.70<FLOOR+.043 or p.y>FLOOR+1.56:return true
	return p.x<110.221 or p.x>111.82 or p.z< -50.918 or p.z> -49.392

func interact()->void:
	var guy:Variant=host.get("player")
	if not is_instance_valid(guy) or prompt(guy.global_position).is_empty():return
	var place:=_zone(guy.global_position)
	if place=="light":
		lit23=not lit23
		_refresh_lamp()
		_spot_sound("click",SWITCH,"［嗒］台灯亮了。" if lit23 else "［嗒］台灯熄了。",2.9)
	elif place=="fridge":
		if not _safe(guy.global_position):
			if is_instance_valid(day):day.say("门往这边开，先侧身让一步。",3.2)
			return
		action23=not action23
		set_physics_process(true)
		_spot_sound("seal" if action23 else "shut",FRIDGE,"［胶条轻响］里头只剩几瓶凉水。" if action23 else "［冰箱门轻轻合上］",3.55)

func _physics_process(dt:float)->void:
	if suspended23:return
	var guy:Variant=host.get("player")
	if is_instance_valid(guy) and not _safe(guy.global_position):return
	var goal:=OPEN_ANGLE if action23 else 0.
	var angle:=move_toward(hinge.rotation.y,goal,5.72*dt)
	hinge.rotation.y=angle
	sealed.light_energy=.345*smoothstep(.055,1.44,absf(angle))
	if is_equal_approx(angle,goal):
		state_dot.material_override=mat("decea2" if action23 else "b1c59a",.44,.0,.51)
		set_physics_process(false)

func _spot_sound(id:String,where:Vector3,words:String,seconds:float)->void:
	if not is_instance_valid(day):return
	if not clips.has(id):clips[id]=_clip(id)
	day.sound(clips[id],where,words,seconds,-7.)

func _clip(id:String)->AudioStreamWAV:
	# Quiet original synthesis; no microphone, borrowed files or narration.
	var sample:=AudioStreamWAV.new()
	sample.format=AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate=22050
	sample.stereo=false
	var n:=2646 if id=="click" else 6840
	var raw:=PackedByteArray()
	raw.resize(n*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=931672+id.length()*39
	var damp:=0.
	for j in n:
		var t:=float(j)/22050.
		damp=lerpf(damp,rng.randf_range(-1.,1.),.184)
		var v:=.37*damp*exp(-t*(34. if id=="seal" else 51.))
		v+=.22*sin(TAU*t*(159. if id=="seal" else 219.))*exp(-t*32.)
		v+=.06*sin(TAU*t*740.)*exp(-t*65.)
		v*=smoothstep(0.,.012 if id=="seal" else .004,t)*smoothstep(0.,.05,float(n-j)/22050.)
		raw.encode_s16(j*2,int(clampf(v,-.76,.76)*32767.))
	sample.data=raw
	return sample

func soft_contacts()->void:
	# Approximate local ambient grounding, not ray-traced shadows. Planes
	# lie 9 mm above the patterned floor, without changing its collision.
	var shader:=Shader.new()
	shader.code="shader_type spatial;render_mode unshaded,shadows_disabled,blend_mix,depth_draw_never;void fragment(){vec2 v=abs(UV-.5)*2.;float a=1.-smoothstep(.22,1.,length(v));ALBEDO=vec3(.11,.15,.115);ALPHA=a*a*.265;}"
	var paint:=ShaderMaterial.new()
	paint.shader=shader
	for q in [Vector4(104.74,-51.939,1.88,2.12),Vector4(102.049,-52.417,1.43,3.41),Vector4(104.735,-53.400,.86,.85),Vector4(104.735,-50.465,.87,.89),Vector4(102.028,-54.499,1.13,1.47),Vector4(110.964,-49.261,1.14,1.05),Vector4(110.617,-53.567,1.38,2.97),Vector4(106.907,-49.352,3.19,.93)]:
		var plane:=PlaneMesh.new()
		plane.size=Vector2(q.z,q.w)
		mesh(shaft,plane,Vector3(q.x,FLOOR+.009,q.y),paint,25.).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

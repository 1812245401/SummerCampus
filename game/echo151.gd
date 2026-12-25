extends Node3D
const Story=preload("res://chapter151.gd")
const SOUNDS={
	"midday":preload("res://assets/dusk151/midday151.wav"),
	"chalk":preload("res://assets/foley16/chalk16.wav"),
	"clap":preload("res://assets/dusk151/clap151.wav"),
	"buzz":preload("res://assets/dusk151/buzz151.wav"),
	"room":preload("res://assets/dusk151/hall151.wav"),
	"fold":preload("res://assets/dusk151/fold151.wav"),
	"break":preload("res://assets/dusk151/break151.wav"),
	"bell":preload("res://assets/dusk151/bell151.wav"),
	"chair":preload("res://assets/dusk151/chair151.wav"),
	"left":preload("res://assets/dusk151/sole0151.wav"),
	"right":preload("res://assets/dusk151/sole1151.wav")
}
const PAPER=[
	preload("res://assets/dusk151/memory-a.png"),
	preload("res://assets/dusk151/memory-b.png"),
	preload("res://assets/dusk151/memory-c.png")
]
var g:Node3D
var original:Environment
var env:Environment
var sun_state:Dictionary
var original_fills:Dictionary={}
var lamps:Array[OmniLight3D]=[]
var marks:Array[Node3D]=[]
var tape_lights:Array[MeshInstance3D]=[]
var sources:Array[Node]=[]
var music:AudioStreamPlayer
var dry:AudioStreamPlayer
var direct:AudioStreamPlayer3D
var local_cue:AudioStreamPlayer3D
var step:AudioStreamPlayer3D
var hardware:StaticBody3D
var dust:MultiMeshInstance3D
var colour_fade:Tween
var last_feet:=Vector3.ZERO
var walk_m:=.0
var walked:=0
var loudness:=1
var running:=false
var done:=false
var number:=0
var clock_text:Label3D
var details:Node3D
var mix:Node
var shared_font:FontVariation
var board_overlay:Label3D
var rotor:Node3D
var echo_spin:=false
var glass:Node3D
var clock_hands:Array[Node3D]=[]
var tray:Node3D
var claim:Node3D
var books:Node3D
var pocket_pane:Node3D
var reflection:MeshInstance3D
var sticker:Node3D
var daylight_vars:Dictionary={}
var ledger_seconds:=0.
var rolled:=false
var light_cursor:=0.

func mesh(parent:Node3D,item:Mesh,at:Vector3,ink:String,glow:float=0.)->MeshInstance3D:
	var o:=MeshInstance3D.new()
	o.mesh=item
	# Only narrative props, never structural meshes. The visibility band
	# leaves supporting shadows on a table but not its 22 grille slats.
	o.visibility_range_end=27.
	o.visibility_range_end_margin=3.
	if item is BoxMesh and item.size.length()<.31:
		o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.position=at
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(ink)
	m.roughness=.74
	if glow>.0:
		m.emission_enabled=true
		m.emission=Color(ink)
		m.emission_energy_multiplier=glow
		o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.material_override=m
	parent.add_child(o)
	return o

func slab(parent:Node3D,at:Vector3,span:Vector3,c:String,glow:float=0.)->MeshInstance3D:
	var q:=BoxMesh.new()
	q.size=span
	return mesh(parent,q,at,c,glow)

func disc(parent:Node3D,at:Vector3,r:float,thick:float,c:String)->MeshInstance3D:
	var q:=CylinderMesh.new()
	q.top_radius=r
	q.bottom_radius=r
	q.radial_segments=20
	q.height=thick
	var o:=mesh(parent,q,at,c)
	o.rotation_degrees.x=90.
	return o

func print_card(parent:Node3D,at:Vector3,word:String,scale_m:float,ink:String,rot:float=0.)->Label3D:
	var t:=Label3D.new()
	t.position=at
	t.rotation_degrees.y=rot
	t.text=word
	t.font=shared_font
	t.font_size=42
	t.outline_size=0
	t.modulate=Color(ink)
	t.pixel_size=scale_m
	t.visibility_range_end=22
	t.double_sided=false
	parent.add_child(t)
	return t

func bulb(at:Vector3,col:String,r:float,amount:float)->OmniLight3D:
	var l:=OmniLight3D.new()
	l.position=at
	l.omni_range=r
	l.omni_attenuation=.79
	l.light_color=Color(col)
	l.light_energy=amount
	l.distance_fade_enabled=true
	l.distance_fade_begin=10.+r
	l.distance_fade_length=6.
	l.shadow_enabled=false
	add_child(l)
	return l

func loose_page(parent:Node3D,n:int,at:Vector3,w:float)->void:
	var board:=QuadMesh.new()
	board.size=Vector2(w,w*.5)
	var q:=mesh(parent,board,at,"ffffff")
	var ink:=q.material_override as StandardMaterial3D
	ink.albedo_texture=PAPER[n]
	ink.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color=Color("d9cfc1")
	ink.emission_enabled=false
	ink.emission_texture=PAPER[n]
	ink.emission=Color("fff0ca")
	ink.emission_energy_multiplier=.0
	q.rotation_degrees.z=-2.7 if n==0 else 1.5
	slab(parent,at+Vector3(-w*.21,w*.243,.005),Vector3(.107,.044,.009),"c1ac7e").rotation_degrees.z=-6.
	slab(parent,at+Vector3(w*.29,w*.251,.005),Vector3(.091,.033,.009),"c0b083").rotation_degrees.z=4.

func radio(parent:Node3D)->void:
	# Freestanding fictional tape player mounted inside the existing rail.
	slab(parent,Vector3(0,-.23,-.03),Vector3(1.10,.069,.405),"725543")
	for side in [-.38,.38]:
		slab(parent,Vector3(side,-.766,-.122),Vector3(.047,1.02,.044),"343937")
		slab(parent,Vector3(side,-1.194,-.045),Vector3(.094,.035,.336),"343937")
	slab(parent,Vector3(0,0,-.015),Vector3(.902,.384,.248),"303638")
	slab(parent,Vector3(0,.005,.114),Vector3(.86,.332,.023),"aa9b86")
	slab(parent,Vector3(0,.194,-.024),Vector3(.532,.025,.045),"b6aea1")
	for signum in [-1.,1.]:
		slab(parent,Vector3(.252*signum,.248,-.03),Vector3(.026,.126,.03),"3a3936")
		disc(parent,Vector3(.284*signum,.012,.134),.113,.019,"272624")
		for j in range(-5,6):
			slab(parent,Vector3(.284*signum,.011+j*.018,.149),Vector3(.211-.0026*j*j,.006,.007),"635e55")
	slab(parent,Vector3(0,.313,-.028),Vector3(.525,.035,.042),"453d35")
	slab(parent,Vector3(0,-.039,.137),Vector3(.308,.182,.022),"433931")
	slab(parent,Vector3(0,-.042,.153),Vector3(.26,.087,.012),"151919")
	for signum in [-1.,1.]:
		disc(parent,Vector3(.067*signum,-.04,.165),.033,.018,"cfc3a2")
		disc(parent,Vector3(.067*signum,-.04,.176),.017,.009,"33352f")
	slab(parent,Vector3(0,.099,.139),Vector3(.291,.063,.019),"192927",.07)
	clock_text=print_card(parent,Vector3(0,.097,.152),"19 : 13",.00110,"fff5c2")
	for n in 4:
		tape_lights.append(slab(parent,Vector3(-.1+n*.062,.213,.039),Vector3(.048,.036,.07),"ffc36a",1.4))
		slab(parent,Vector3(-.1+n*.062,.211,.037),Vector3(.05,.032,.07),"51453a")
	# Blue umbrella with segmented folds, wrapped band and curled handle.
	var umbrella:=Node3D.new()
	parent.add_child(umbrella)
	umbrella.position=Vector3(-.635,-1.224,.10)
	umbrella.rotation_degrees.z=-7
	for j in 9:
		var rip:=CylinderMesh.new()
		rip.top_radius=.027
		rip.bottom_radius=.009
		rip.radial_segments=6
		rip.height=.792
		var a:=float(j)*TAU/9.
		var o:=mesh(umbrella,rip,Vector3(sin(a)*.036,.50,cos(a)*.036),"385b8c" if j%2 else "4670a2")
		o.rotation=Vector3(cos(a)*.052,0,-sin(a)*.052)
	slab(umbrella,Vector3(0,.514,0),Vector3(.023,1.018,.023),"303738")
	var tie:=CylinderMesh.new()
	tie.top_radius=.066
	tie.bottom_radius=.064
	tie.height=.046
	mesh(umbrella,tie,Vector3(0,.538,0),"1b3965")
	for j in 13:
		var a:=PI*float(j)/12.
		var o:=slab(umbrella,Vector3(.059*cos(a)-.059,1.02+.059*sin(a),0),Vector3(.02,.023,.025),"4d4238")
		o.rotation.z=a
	slab(umbrella,Vector3(0,.54,.061),Vector3(.132,.01,.017),"edead5")
	slab(umbrella,Vector3(.05,.55,.062),Vector3(.014,.046,.02),"edead5")
	claim=Node3D.new()
	parent.add_child(claim)
	loose_page(claim,2,Vector3(-.547,-.445,.213),.336)
	slab(claim,Vector3(-.583,-.324,.197),Vector3(.008,.108,.008),"d7c5a5")
	var ring:=TorusMesh.new()
	ring.inner_radius=.117
	ring.outer_radius=.13
	ring.rings=22
	ring.ring_segments=6
	reflection=mesh(parent,ring,Vector3(-.568,-1.224,.196),"676655")
	reflection.scale=Vector3(1.,.15,.7)
	glass=Node3D.new()
	parent.add_child(glass)
	glass.position=Vector3(0,.638,-.14)
	var pane:=slab(glass,Vector3.ZERO,Vector3(1.025,.53,.019),"253d4f")
	var m:=pane.material_override as StandardMaterial3D
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color=Color("233845b3")
	print_card(glass,Vector3(0,0,.014),"午饭留个座。\n体育课记得带跳绳。\n考完别走，\n蓝伞还在画室。",.00174,"fff6da")
	for side in [-1.,1.]:
		slab(glass,Vector3(side*.487,-.25,-.006),Vector3(.015,.732,.019),"745e4a")
		slab(glass,Vector3(side*.487,-.212,.008),Vector3(.046,.065,.027),"ad997b")
		slab(glass,Vector3(0,side*.264,0),Vector3(1.032,.013,.024),"8e816c")
	glass.hide()
	hardware=StaticBody3D.new()
	var hit:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(1.24,1.57,.436)
	hit.shape=box
	hardware.position=Vector3(-.058,-.449,-.025)
	hardware.add_child(hit)
	parent.add_child(hardware)
	hardware.collision_layer=0

func install(game:Node3D)->void:
	g=game
	shared_font=FontVariation.new()
	shared_font.base_font=preload("res://assets/ui_zh.ttf")
	shared_font.variation_opentype={0x77676874:510}
	name="TapeWorld"
	hide()
	for i in Story.MARKS.size():
		var m:Dictionary=Story.MARKS[i]
		var p:=Node3D.new()
		p.name=String(m.id)
		add_child(p)
		p.position=m.prop
		p.rotation_degrees.y=float(m.yaw)
		marks.append(p)
		if i==2:
			radio(p)
		else:
			if i==1:
				slab(p,Vector3(0.,0.,-.052),Vector3(.818,.493,.085),"644739")
				slab(p,Vector3(0.,0.,-.009),Vector3(.786,.457,.016),"a78560")
				for x in [-.18,.19]:
					slab(p,Vector3(x,.185,.014),Vector3(.092,.053,.028),"5b6260")
				slab(p,Vector3(0,-.254,.037),Vector3(.869,.031,.171),"74523a")
				books=p
			loose_page(p,i,Vector3.ZERO,.451 if i==0 else .69)
	for n in 4:
		var z:=-13.63+n*3.55
		var warm:=bulb(Vector3(137.,18.185,z),"ffba72",4.80,.75)
		lamps.append(warm)
		slab(self,Vector3(137,18.562,z),Vector3(.84,.038,.086),"fff0c5",1.26)
	bulb(Vector3(119.75,17.39,-25.29),"fff1ce",3.6,.36)
	bulb(Vector3(134.93,17.27,-15.90),"ffbd78",4.55,.85)
	bulb(Vector3(138.19,17.46,-1.04),"ffbf89",4.01,.79)
	bulb(Vector3(136,17.56,-29.16),"ffd497",5.22,1.51)
	# Subtle pools of light, not a glowing route line or travel arrows.
	for i in range(4):
		var x:=121.1+4.14*i
		bulb(Vector3(x,18.20,-30.18),"ffd6a2" if i%2==0 else "ffe4c0",3.48,.59)
	build_dust()
	class_props()
	details=preload("res://pocket151.gd").new()
	add_child(details)
	details.install(self)
	details.set_live(false)
	music=AudioStreamPlayer.new()
	add_child(music)
	music.stream=SOUNDS.room
	music.finished.connect(loop_hall)
	dry=AudioStreamPlayer.new()
	add_child(dry)
	dry.max_polyphony=3
	direct=AudioStreamPlayer3D.new()
	add_child(direct)
	direct.unit_size=4.5
	direct.max_distance=55.
	direct.max_polyphony=2
	step=AudioStreamPlayer3D.new()
	add_child(step)
	step.unit_size=1.
	step.max_distance=5.
	step.max_polyphony=2
	local_cue=AudioStreamPlayer3D.new()
	local_cue.name="LocalSound"
	add_child(local_cue)
	local_cue.unit_size=4.5
	local_cue.max_distance=36.
	local_cue.max_polyphony=2
	sources=[music,dry,direct,step,local_cue]
	mix=preload("res://sound151.gd").new()
	mix.name="AcousticZones"
	add_child(mix)
	mix.install(self)
	set_level(1)
	set_process(false)

func build_dust()->void:
	var copies:=MultiMesh.new()
	copies.transform_format=MultiMesh.TRANSFORM_3D
	var q:=SphereMesh.new()
	q.radius=.0045
	q.height=.009
	q.radial_segments=5
	q.rings=2
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=Color("d2b98d")
	q.material=m
	copies.mesh=q
	copies.instance_count=76
	var random:=RandomNumberGenerator.new()
	random.seed=1334
	for n in 76:
		copies.set_instance_transform(n,Transform3D(Basis.IDENTITY,Vector3(random.randf_range(-1.44,1.44),random.randf_range(-1.2,1.1),random.randf_range(-5.5,5.5))))
	dust=MultiMeshInstance3D.new()
	dust.multimesh=copies
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.visibility_range_end=19.
	dust.position=Vector3(137,17.12,-8.2)
	add_child(dust)

func set_level(level:int)->void:
	loudness=level
	if is_instance_valid(mix):mix.set_level(level)
	for j in sources.size():
		sources[j].volume_db=-80. if level==0 else float([-11.,-6.,-2.,-3.,-2.][j])+(-5. if level==1 else .0)
func loop_hall()->void:
	if running:music.play()
func paper()->void:
	dry.pitch_scale=1.0
	dry.stream=preload("res://assets/foley16/page16.wav")
	dry.play()
func play_at(key:String,p:Vector3)->void:
	# A local bell is not behind the receiver's wall. Apply its bus
	# only to the tape deck, not the dry chalk, phone or handclap.
	var player:=direct if key=="bell" else local_cue
	player.position=p
	player.stream=SOUNDS[key]
	player.play()

func enter()->void:
	if not running:
		original=g.env
		sun_state={"light_color":g.sun.light_color,"light_energy":g.sun.light_energy,"rotation_degrees":g.sun.rotation_degrees}
		for l in g.site14.floor_light.get_children():
			if l is Light3D: original_fills[l]=[l.light_color,l.light_energy]
		
		var sky:=Sky.new()
		var mat:=ProceduralSkyMaterial.new()
		mat.sky_top_color=Color("45597d")
		mat.sky_horizon_color=Color("e6a886")
		mat.sky_curve=.32
		mat.ground_bottom_color=Color("343849")
		mat.ground_horizon_color=Color("aa8992")
		mat.sun_angle_max=7.0
		mat.sun_curve=.14
		sky.sky_material=mat
		env=original.duplicate(false)
		env.sky=sky
		g.env=env
		for obj in g.get_children():
			if obj is WorldEnvironment:obj.environment=env
		g.sun.rotation_degrees=Vector3(-12.1,-39.,0)
	running=true
	hardware.collision_layer=1
	details.set_live(true)
	show()
	set_process(true)
	last_feet=g.player.global_position
	walk_m=0.
	walked=0
	direct.stop()
	local_cue.stop()
	step.stop()
	dry.stop()
	mix.enter()
	play_at("break",Vector3(121.2,18,-25.6))

func shift(bits:int,finished:bool,immediate:bool=false)->void:
	done=finished
	number=int((bits&1)!=0)+int((bits&2)!=0)+int((bits&4)!=0)
	var night:=number>=2
	var cold:=number==1
	var s:=env.sky.sky_material as ProceduralSkyMaterial
	s.sky_top_color=Color("0f1835") if night else (Color("293759") if cold else Color("495481"))
	s.sky_horizon_color=Color("7c8199") if night else (Color("d98975") if cold else Color("f0bc86"))
	s.ground_horizon_color=s.sky_horizon_color.darkened(.05)
	env.fog_enabled=true
	env.fog_sky_affect=.63
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=7.2
	env.fog_depth_end=112. if night else 158.
	env.fog_depth_curve=1.23
	env.fog_density=.86 if night else .81
	env.fog_light_energy=.37 if night else .69
	env.fog_light_color=Color("677796") if night else (Color("9389a0") if cold else Color("d6b4a4"))
	env.ambient_light_color=Color("aac2ef") if night else Color("bdc2ea")
	for l in original_fills:
		l.light_color=Color("ffe6b4") if l is SpotLight3D else Color("8dacf1")
		l.light_energy=original_fills[l][1]*(.67 if night else .92)
	if colour_fade and colour_fade.is_valid():colour_fade.kill()
	colour_fade=create_tween().set_parallel(true)
	colour_fade.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var sec:=.01 if immediate else 2.25
	colour_fade.tween_property(env,"ambient_light_energy",.265 if night else (.331 if cold else .38),sec)
	colour_fade.tween_property(env,"tonemap_exposure",1.13 if night else 1.08,sec)
	colour_fade.tween_property(env,"background_energy_multiplier",.51 if night else .93,sec)
	colour_fade.tween_property(g.sun,"light_color",Color("8bade0") if night else Color("ffa474"),sec)
	colour_fade.tween_property(g.sun,"light_energy",.34 if night else (.73 if cold else 1.15),sec)
	for i in lamps.size():
		lamps[i].light_color=Color("ffbf79") if done or i<=number else Color("aac2de")
		colour_fade.tween_property(lamps[i],"light_energy",1.95 if done else (1.07 if i<=number else .27),sec+i*.13)
		tape_lights[i].visible=done or i<number
	clock_text.text="19 : 34" if done else "19 : 13"
	for i in 2:marks[i].visible=(bits & (1<<i))==0
	claim.visible=(bits&4)==0
	glass.visible=done
	tune_board(true)

func leave()->void:
	if not running:return
	if colour_fade and colour_fade.is_valid():colour_fade.kill()
	for obj in g.get_children():
		if obj is WorldEnvironment:obj.environment=original
	for key in sun_state:g.sun.set(key,sun_state[key])
	for l in original_fills:
		l.light_color=original_fills[l][0]
		l.light_energy=original_fills[l][1]
	original_fills.clear()
	g.env=original
	env=null
	tune_board(false)
	running=false
	mix.leave()
	details.set_live(false)
	hardware.collision_layer=0
	for src in sources:src.stop()
	set_process(false)
	hide()

func _process(delta:float)->void:
	if not running:return
	light_cursor+=delta
	if echo_spin:rotor.rotation.z=wrapf(rotor.rotation.z-delta*2.13,-PI,PI)
	if is_instance_valid(reflection):
		reflection.scale.x=.83+.20*sin(light_cursor*1.34)
		reflection.scale.z=.68+.15*sin(light_cursor*1.34)
	dust.position.y=17.12+.094*sin(light_cursor*.52)
	dust.position.x=137+.125*sin(light_cursor*.31)
	var feet:Vector3=g.player.global_position
	var distance:=Vector2(feet.x-last_feet.x,feet.z-last_feet.z).length()
	last_feet=feet
	if g.player.locked or g.player.flying or not g.player.is_on_floor():return
	if distance>.8:return
	walk_m+=distance
	if walk_m>(1.34 if g.player.run_latched_13 else .98):
		walk_m=0
		walked+=1
		step.position=feet+Vector3(0,.11,0)
		mix.footfall(walked,g.player.run_latched_13)

func _physics_process(dt:float)->void:
	if running:mix.update_mixer(dt,g.player.global_position)

func _exit_tree()->void:
	if running and is_instance_valid(mix) and is_instance_valid(music):mix.leave()

func tune_board(on:bool)->void:
	for key in ["ChalkA15","ChalkB15","Notes15"]:
		var mark:=g.get_node(key) as MultiMeshInstance3D
		if mark.multimesh.mesh.material is ShaderMaterial:
			mark.multimesh.mesh.material.set_shader_parameter("night",.242 if on else 0.)
			continue
		var mat:=mark.multimesh.mesh.material as StandardMaterial3D
		mat.emission_enabled=on
		mat.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat.emission_texture=mat.albedo_texture
		mat.emission=Color("f2f5fa")
		mat.emission_energy_multiplier=(.24 if key!="Notes15" else .05) if on else 0.

func class_props()->void:
	board_overlay=print_card(self,Vector3(118.829,17.326,-20.8),"",.00264,"e8f1c4",90.)
	rotor=Node3D.new()
	add_child(rotor)
	rotor.position=Vector3(121.35,17.048,-14.82)
	rotor.rotation.y=PI
	slab(self,Vector3(121.35,16.835,-14.785),Vector3(.013,.432,.016),"825936")
	var colour:=["bd916b","d8c09f","6a9991","758a9f"]
	for n in 4:
		var blade:=PrismMesh.new()
		blade.size=Vector3(.086,.125,.016)
		var a:=n*TAU*.25
		var q:=mesh(rotor,blade,Vector3(-sin(a)*.081,cos(a)*.081,0),colour[n])
		q.rotation=Vector3(.15,.28,a+.53)
	disc(rotor,Vector3(0,0,.011),.017,.02,"ebbd82")

func lecture(formula:String,spin:bool)->void:
	board_overlay.text=""
	board_overlay.visible=false
	echo_spin=spin

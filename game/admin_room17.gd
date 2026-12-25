extends Node3D
## Original interior storytelling. No archives, real names/images, save keys
## or quests. Optional one-tap inward door and a close look at the show case.
const FLOOR:=4.40
const ENTRY:=Vector3(150.500,FLOOR,-110.254)
const HINGE:=Vector3(150.563,FLOOR+.030,-109.562)
const OPEN_ANGLE:=-1.510
const SHUT_ANGLE:=-.046
var game:Node3D
var ui:Node
var clock:Node
var face:Font
var hinge:AnimatableBody3D
var dome:OmniLight3D
var wash:OmniLight3D
var case_spot:SpotLight3D
var door_click:AudioStreamWAV
var wood:StandardMaterial3D
var stage_glow:StandardMaterial3D
var held:=false
var did_open:=false
var swing:=0.0
var phase:="day"
var parts:Array[Transform3D]=[]
var colors:Array[Color]=[]
var pack_no:=0

func install(host:Node3D)->void:
	game=host
	ui=host.get("dusk")
	clock=host.get("day16")
	if is_instance_valid(ui):
		face=ui.get("text_font") as Font
	if not is_instance_valid(face):
		face=ThemeDB.fallback_font
	wood=grain_material()
	door_click=make_latch()
	build_door()
	build_desk()
	build_showcase()
	build_panels()
	build_lights()
	set_phase("day")
	set_physics_process(false)

func mat(c:Color,r:=.71,metal:=0.0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c
	m.roughness=r
	m.metallic=metal
	return m

func grain_material()->StandardMaterial3D:
	var image:=Image.create_empty(352,192,false,Image.FORMAT_RGB8)
	var noise:=FastNoiseLite.new()
	noise.seed=607
	noise.frequency=.069
	noise.fractal_octaves=2
	for y in 192:
		for x in 352:
			var fx:=float(x)*.59
			var fy:=float(y)*.59
			var waves:=noise.get_noise_2d(fx*.14,fy*2.08)
			var g:=sin(fy*1.08+waves*6.1+sin(fx*.047)*.61)*.049
			var pores:=noise.get_noise_2d(fx*.53+789.,fy*3.67)*.065
			var fine:=noise.get_noise_2d(fx*1.71,fy*7.96)*.023
			var base:=.61+waves*.138+g+pores+fine
			image.set_pixel(x,y,Color(base,base*.741,base*.516))
	image.generate_mipmaps()
	var m:=mat(Color("e6c1a0"),.46)
	m.albedo_texture=ImageTexture.create_from_image(image)
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

func mbox(parent:Node3D,label_text:String,c:Vector3,d:Vector3,m:Material)->MeshInstance3D:
	var inst:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=d
	inst.mesh=mesh
	inst.name=label_text
	inst.position=c
	inst.material_override=m
	parent.add_child(inst)
	return inst

func track_panel(parent:Node3D,label_text:String,c:Vector3,d:Vector2,m:Material,yaw:=0.0)->MeshInstance3D:
	var inst:=MeshInstance3D.new()
	var mesh:=PlaneMesh.new()
	mesh.size=d
	inst.mesh=mesh
	inst.name=label_text
	inst.position=c
	inst.rotation.y=yaw
	inst.material_override=m
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)
	return inst

func block(c:Vector3,d:Vector3,s:String,yaw:=0.0)->void:
	parts.append(Transform3D(Basis(Vector3.UP,yaw).scaled_local(d),c))
	colors.append(Color(s))

func pack(label_text:String,dist:=16.0,shaded:=true)->void:
	if parts.is_empty():return
	var mesh:=BoxMesh.new()
	mesh.size=Vector3.ONE
	var m:=mat(Color.WHITE,.72)
	m.vertex_color_use_as_albedo=true
	mesh.material=m
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=parts.size()
	for i in parts.size():
		mm.set_instance_transform(i,parts[i])
		mm.set_instance_color(i,colors[i])
	var inst:=MultiMeshInstance3D.new()
	inst.name=label_text
	inst.multimesh=mm
	inst.visibility_range_end=dist
	inst.visibility_range_end_margin=2.0
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shaded else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	pack_no+=1
	parts.clear()
	colors.clear()

func title(text:String,c:Vector3,sz:float,color:=Color("453c2e"),angle:=Vector3(0,-90,0))->Label3D:
	var v:=Label3D.new()
	v.name="StudioInscriptions"
	v.text=text
	v.position=c
	v.rotation_degrees=angle
	v.font=face
	v.font_size=41
	v.pixel_size=sz
	v.outline_size=0
	v.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	v.modulate=color
	v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.visibility_range_end=10.
	v.visibility_range_end_margin=2.
	add_child(v)
	return v

func tube(p:Vector3,d:float,top:float,base:float,m:Material)->MeshInstance3D:
	var i:=MeshInstance3D.new()
	var shape:=CylinderMesh.new()
	shape.height=d
	shape.top_radius=top
	shape.bottom_radius=base
	shape.rings=0
	shape.radial_segments=18
	i.mesh=shape
	i.position=p
	i.material_override=m
	i.visibility_range_end=15.0
	i.visibility_range_end_margin=2.0
	add_child(i)
	return i

func build_door()->void:
	hinge=AnimatableBody3D.new()
	hinge.name="Principal17InwardLeaf"
	hinge.position=HINGE
	hinge.rotation.y=SHUT_ANGLE
	hinge.collision_layer=1
	hinge.collision_mask=0
	# No body-velocity transfer across the common hall, and no auto-closing.
	hinge.sync_to_physics=true
	add_child(hinge)
	var dark:=mat(Color("526154"),.51)
	var green:=mat(Color("657461"),.58)
	var metal:=mat(Color("a28e68"),.38,.50)
	mbox(hinge,"LeafLowerSolid",Vector3(0,.538,-.680),Vector3(.061,1.056,1.364),dark)
	mbox(hinge,"LeafUpperRail",Vector3(0,1.996,-.680),Vector3(.061,.318,1.364),dark)
	for post_z in [-1.283,-.085]:
		mbox(hinge,"LeafWoodFrame",Vector3(0,1.440,post_z),Vector3(.061,.814,.169),dark)
	for side in [-1.,1.]:
		for z in [-1.257,-.129]:
			mbox(hinge,"Stiles",Vector3(side*.035,1.068,z),Vector3(.015,2.067,.178),green)
		for y in [.111,.864,1.936]:
			mbox(hinge,"Rails",Vector3(side*.041,y,-.697),Vector3(.025,.15,1.03),green)
		mbox(hinge,"FingerPlate",Vector3(side*.046,.971,-1.169),Vector3(.024,.341,.132),metal)
		mbox(hinge,"Handle",Vector3(side*.076,1.047,-1.142),Vector3(.059,.033,.184),metal)
		mbox(hinge,"FingerShadow",Vector3(side*.05,.983,-1.159),Vector3(.011,.043,.031),dark)
	var wire:=mat(Color("a2ab8b"),.42)
	wire.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	wire.albedo_color=Color(.65,.70,.54,.69)
	mbox(hinge,"OldGlassNoView",Vector3(0,1.446,-.689),Vector3(.073,.782,1.033),wire)
	for side in [-1.,1.]:
		for y in [1.061,1.835]:
			mbox(hinge,"GlassStop",Vector3(.047*side,y,-.696),Vector3(.019,.04,1.055),metal)
		for z in [-1.217,-.175]:
			mbox(hinge,"GlassStop",Vector3(.047*side,1.444,z),Vector3(.019,.786,.031),metal)
	for y in [.214,1.760]:
		mbox(hinge,"HingeStrap",Vector3(.016,y,-.015),Vector3(.086,.117,.043),metal)
	var shape:=BoxShape3D.new()
	shape.size=Vector3(.070,2.151,1.355)
	var hit:=CollisionShape3D.new()
	hit.name="SolidLeafForWalking"
	hit.position=Vector3(0,1.080,-.683)
	hit.shape=shape
	hinge.add_child(hit)

func build_desk()->void:
	var grain:=track_panel(self,"OiledWoodGrain",Vector3(155.963,FLOOR+.821,-111.984),Vector2(1.051,2.689),wood)
	grain.visibility_range_end=18.0
	var blotter:=mat(Color("787e6b"),.88)
	var metal:=mat(Color("998053"),.32,.70)
	var brass_dark:=mat(Color("705a3f"),.47,.55)
	var glazed:=mat(Color("a9b8a0"),.32)
	var shadow:=mat(Color("515249"),.92)
	track_panel(self,"PaperOnHandBlotter",Vector3(155.901,FLOOR+.823,-111.339),Vector2(.658,.776),blotter)
	for x in [155.590,156.214]:
		for j in 15:
			block(Vector3(x,FLOOR+.825,-111.685+j*.046),Vector3(.008,.0017,.020),"a6a288")
	var p:=tube(Vector3(156.197,FLOOR+.857,-112.992),.058,.143,.154,metal)
	p.name="GreenDeskLampBase"
	tube(Vector3(156.211,FLOOR+.988,-112.998),.236,.012,.021,brass_dark)
	tube(Vector3(156.242,FLOOR+1.157,-112.998),.132,.018,.014,metal).rotation_degrees.z=-26.
	var lamp_cap:=mat(Color("506556"),.43)
	var i:=tube(Vector3(156.103,FLOOR+1.239,-112.980),.120,.104,.184,lamp_cap)
	i.rotation_degrees.z=17.
	tube(Vector3(156.088,FLOOR+1.190,-112.980),.015,.177,.181,metal).rotation_degrees.z=17.
	var porcelain:=tube(Vector3(155.747,FLOOR+.879,-111.771),.105,.069,.059,glazed)
	porcelain.name="ForgottenTeaCup"
	tube(Vector3(155.747,FLOOR+.93,-111.771),.008,.058,.058,shadow)
	block(Vector3(155.670,FLOOR+.873,-111.771),Vector3(.027,.035,.062),"a4b7a1",.05)
	block(Vector3(155.748,FLOOR+.827,-111.771),Vector3(.167,.013,.166),"b3b797",.17)
	# Bent corners and a dry red stamp on an invented programme card.
	var q:=Vector3(155.900,FLOOR+.827,-111.274)
	block(q,Vector3(.423,.003,.296),"cfc29b",.027)
	block(q+Vector3(.024,.004,-.020),Vector3(.361,.004,.251),"dfcfad",-.07)
	block(q+Vector3(.111,.006,.126),Vector3(.094,.003,.012),"aa7758",-.06)
	for j in 7:
		block(q+Vector3(-.091+j*.025,.009,-.014),Vector3(.004,.0008,.172-float((j*5)%4)*.012),"81775b",-.067)
	title("礼堂节目单",q+Vector3(.138,.006,-.027),.00061,Color("63462f"),Vector3(-90,0,-90))
	var p2:=Vector3(155.711,FLOOR+.851,-112.440)
	for h in range(3):
		block(p2+Vector3(0,h*.019,0),Vector3(.217,.019,.317),["687b69","9b7753","8c9077"][h],(.08-.07*float(h)))
		block(p2+Vector3(-.108,h*.019,0),Vector3(.008,.014,.288),"d5c4a0")
	block(Vector3(156.146,FLOOR+.840,-111.123),Vector3(.130,.032,.196),"ac9670",.11)
	block(Vector3(156.169,FLOOR+.866,-111.117),Vector3(.085,.038,.092),"985040",.12)
	block(Vector3(156.169,FLOOR+.891,-111.110),Vector3(.060,.016,.047),"aa7655",.12)
	pack("OiledDeskFineProps",17.0,true)

func mini_desk(p:Vector3,k:int)->void:
	var hue:=[ "cbb492","b9ad8c","d4b993","d0bea1" ]
	block(p+Vector3(0,.107,0),Vector3(.139,.019,.176),hue[k%4])
	block(p+Vector3(0,.087,0),Vector3(.123,.015,.156),"a79579")
	for dx in [-.059,.059]:
		for dz in [-.067,.068]:
			block(p+Vector3(dx,.044,dz),Vector3(.013,.087,.012),"85806c")
	var distance:=.138 if k!=9 else .245
	var lean:=.026*float(k%5-2) if k!=9 else .19
	var z_offset:=0. if k!=9 else -.040
	block(p+Vector3(distance,.061,z_offset),Vector3(.089,.014,.104),"b9a683",lean)
	block(p+Vector3(distance+.043,.103,z_offset),Vector3(.014,.088,.090),"a48c6a",lean)
	for dx in [-.033,.032]:
		for dz in [-.041,.038]:
			block(p+Vector3(distance+dx,.026,dz+z_offset),Vector3(.010,.051,.011),"756d5b",lean)
	if k%4==0:
		block(p+Vector3(-.012,.120,.026),Vector3(.065,.006,.064),"e7d6ae",.081)

func build_showcase()->void:
	var brass:=mat(Color("b7985f"),.34,.65)
	var dark:=mat(Color("7e6246"),.44,.43)
	var moss:=mat(Color("829587"),.73)
	var metal:=mat(Color("9e9580"),.52,.57)
	var glass:=mat(Color(.86,.92,.87,.095),.25)
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	var front:=mbox(self,"BarelyVisibleCaseGlazing",Vector3(158.528,FLOOR+1.604,-109.162),Vector3(.012,1.294,2.465),glass)
	front.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	front.visibility_range_end=18.0
	front.visibility_range_end_margin=3.0
	# Paper diorama below the medals: the last chair is visibly pulled out.
	# This is not a challenge or inventory item.
	var base_y:=FLOOR+1.012
	for row in range(2):
		for col in range(6):
			var k:=row*6+col
			mini_desk(Vector3(158.675+row*.325,base_y,-110.005+col*.320),k)
	for j in 11:
		block(Vector3(158.861,base_y+.0035,-110.188+.209*j),Vector3(.610,.004,.007),"988268")
	block(Vector3(158.803,base_y+.022,-110.255),Vector3(.246,.045,.101),"927854")
	block(Vector3(158.803,base_y+.061,-110.263),Vector3(.212,.039,.084),"bba47c")
	# Three deliberately different undated honours. No actual awards claimed.
	for j in range(3):
		var z:=-109.929+.775*j
		var x:=158.941+(j-1)*.052
		var y:=FLOOR+1.65
		tube(Vector3(x,y+.022,z),.043,.121,.134,dark)
		tube(Vector3(x,y+.066,z),.057,.075,.090,brass)
		tube(Vector3(x,y+.132,z),.076,.033,.048,brass)
		var med:=tube(Vector3(x-.021,y+.239,z),.036,.105,.105,brass if j!=1 else metal)
		med.rotation_degrees.z=90.
		var inset:=tube(Vector3(x-.043,y+.239,z),.009,.076,.076,moss if j!=1 else dark)
		inset.rotation_degrees.z=90.
		title(["校刊","春日","合唱"][j],Vector3(x-.051,y+.239,z),.00098,Color("e4d8a1"))
		block(Vector3(x+.062,y+.116,z),Vector3(.068,.025,.157),"6e6250",-.18*(j-1))
	block(Vector3(158.704,FLOOR+1.756,-108.295),Vector3(.410,.073,.064),"877b61",.16)
	block(Vector3(158.691,FLOOR+1.797,-108.295),Vector3(.268,.004,.043),"d5cca5",.16)
	var frosted:=mat(Color("b49a73"),.46)
	mbox(self,"LetterHolder",Vector3(158.719,FLOOR+2.223,-109.162),Vector3(.05,.021,2.280),frosted)
	stage_glow=mat(Color("c4a672"),.69)
	stage_glow.emission_enabled=true
	stage_glow.emission=Color("f2cc8d")
	stage_glow.emission_energy_multiplier=.26
	mbox(self,"CabinetLightStrip",Vector3(158.926,FLOOR+2.253,-109.162),Vector3(.086,.016,2.387),stage_glow)
	# Engraved label with actual text snug to the glass; looks intentional at a
	# conversational distance without bright 3D labels throughout the room.
	title("还有一把椅子没推回去",Vector3(158.512,FLOOR+1.423,-109.162),.00162,Color("f0e6c9"))
	pack("DisplayMiniatureIndependentDetails",14.0,true)

func build_panels()->void:
	# A narrow hanging still-life instead of a real portrait: little chalked
	# lines of court paint have irregular edges and no identifying image.
	var x:=151.562
	var y:=FLOOR+1.737
	var z:=-107.777
	for j in range(9):
		block(Vector3(x-.356+.089*j,y+.059+float((j*3)%4)*.037,z-.010),Vector3(.062,.217+float((j*7)%5)*.042,.005),["76876b","a6ad85","c2ba95","a6a884"][j%4])
	for i in range(5):
		block(Vector3(x,y-.174+i*.029,z-.016),Vector3(.673-i*.035,.003,.005),"d7cbb1")
	for j in range(4):
		block(Vector3(x+.064-.027*j,y+.296+j*.016,z-.012),Vector3(.377-j*.051,.005,.007),"d3b978")
	# Flat cloth-woven blotter on the north bench and separate archive batch.
	for j in range(31):
		block(Vector3(152.661+.033*j,FLOOR+.517,-112.946),Vector3(.004,.002,.211),["8a8069","a29579","807a65"][j%3])
	pack("OriginalWallAndClothDetails",10.0,false)

func build_lights()->void:
	dome=OmniLight3D.new()
	dome.name="TableLampWarmPoolNoShadow"
	dome.position=Vector3(156.180,FLOOR+1.157,-112.978)
	dome.omni_range=3.44
	dome.omni_attenuation=1.77
	dome.shadow_enabled=false
	dome.distance_fade_enabled=true
	dome.distance_fade_begin=10.0
	dome.distance_fade_length=4.0
	add_child(dome)
	wash=OmniLight3D.new()
	wash.name="SidePanelReflectedLight"
	wash.position=Vector3(154.208,FLOOR+2.572,-108.552)
	wash.omni_range=3.68
	wash.omni_attenuation=1.15
	wash.shadow_enabled=false
	wash.distance_fade_enabled=true
	wash.distance_fade_begin=10.0
	wash.distance_fade_length=4.0
	add_child(wash)
	case_spot=SpotLight3D.new()
	case_spot.name="DisplayCabinetPool"
	case_spot.position=Vector3(158.648,FLOOR+2.228,-109.154)
	case_spot.rotation_degrees.x=-89.0
	case_spot.spot_range=2.20
	case_spot.spot_angle=50.
	case_spot.spot_angle_attenuation=.74
	case_spot.shadow_enabled=false
	case_spot.distance_fade_enabled=true
	case_spot.distance_fade_begin=10.
	case_spot.distance_fade_length=4.
	add_child(case_spot)

func set_phase(value:String)->void:
	phase=value
	if not is_instance_valid(dome):return
	var late:=phase in ["dusk","night","after_study"]
	wash.light_color=Color("a6bdca" if late else "e4efdc")
	wash.light_energy=.660 if late else 1.285
	dome.light_color=Color("f8d194" if late else "fff1ce")
	dome.light_energy=1.53 if late else .79
	case_spot.light_color=Color("ffe4b2" if late else "fff6de")
	case_spot.light_energy=1.34 if late else .71
	stage_glow.emission_energy_multiplier=.405 if late else .151

func set_suspended(value:bool)->void:
	held=value

func allow_walk_interaction()->bool:
	if held or not is_instance_valid(game) or not is_instance_valid(ui):
		return false
	if ui.get("active")==true or ui.get("modal")==true:return false
	var walker:Node=game.get("player")
	if not is_instance_valid(walker):return false
	return walker.get("flying")!=true and walker.get("locked")!=true

func prompt(at:Vector3)->String:
	if not allow_walk_interaction() or absf(at.y-(FLOOR+.026))>.277:return ""
	var near_outer_side:=at.x>ENTRY.x-1.24 and at.x<ENTRY.x-.16
	var clear_inner_side:=at.x>ENTRY.x+1.75 and at.x<ENTRY.x+2.51
	if not did_open and (near_outer_side or clear_inner_side) and absf(at.z-ENTRY.z)<.975:
		return "推开门"
	if at.x>157.39 and at.x<159.05 and at.z>-110.33 and at.z<-108.10:
		return "看看奖牌柜"
	return ""

func interact()->void:
	if not allow_walk_interaction():return
	var walker:Node3D=game.get("player")
	var key:=prompt(walker.global_position)
	if key=="推开门":
		did_open=true
		swing=0.
		set_physics_process(true)
		if is_instance_valid(clock) and clock.has_method("sound"):
			clock.sound(door_click,ENTRY+Vector3(0,1.02,0),"",1.2,-12.)
	elif key=="看看奖牌柜" and is_instance_valid(clock) and clock.has_method("say"):
		var evening:=phase in ["dusk","night","after_study"]
		var line:="柜里的课桌是用旧试卷折的。最后那把椅子离桌子有点远。"
		if evening:
			line="灯把纸桌的影子投在玻璃上。最后那把椅子，还是没人推回去。"
		clock.say(line,4.6)

# A cold restore can occur inside a room whose door started closed.
# Reconstruct a stable passage from the saved position alone, never store
# another progression flag. Before assigning the avatar position, leave
# two physics ticks for AnimatableBody3D to synchronise with the server.
func prepare_arrival(point:Vector3)->Vector3:
	if absf(point.y-(FLOOR+.026))>.235 or point.z < -114.894 or point.z > -107.605 or point.x > 159.496:return point
	if point.x<150.56:
		if point.x>150.078 and absf(point.z-ENTRY.z)<.82:return Vector3(149.84,FLOOR+.032,ENTRY.z)
		return point
	set_physics_process(false)
	did_open=true
	swing=1.
	hinge.rotation.y=OPEN_ANGLE
	if point.x<152.25 and (point.x<150.918 or absf(point.z-HINGE.z)<.421) and absf(point.z-ENTRY.z)<1.04:
		return Vector3(152.48,FLOOR+.048,ENTRY.z)
	return point

func _physics_process(delta:float)->void:
	if held or (is_instance_valid(ui) and bool(ui.get("modal"))):return
	swing=clampf(swing+delta/0.73,0.,1.)
	var ease_t:=swing*swing*(3.-2.*swing)
	hinge.rotation.y=lerpf(SHUT_ANGLE,OPEN_ANGLE,ease_t)
	if swing>=1.:
		set_physics_process(false)

func make_latch()->AudioStreamWAV:
	var sample:=AudioStreamWAV.new()
	sample.format=AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate=22050
	var data:=PackedByteArray()
	data.resize(2*8158)
	var r:=RandomNumberGenerator.new()
	r.seed=510273
	var last:=0.0
	for i in range(8158):
		var t:=float(i)/22050.
		var n:=r.randf_range(-1.,1.)
		last=lerpf(last,n,.33)
		var a:=(sin(TAU*573.*t)*.46+last*.48)*exp(-104.*t)
		var dt:=maxf(0.,t-.041)
		var b:=sin(TAU*183.*dt)*exp(-62.*dt)*.33 if dt>0. else 0.
		var grit:=last*sin(TAU*(108.*t+32.*t*t))*.09*maxf(0.,sin(PI*t/.373))
		var out:=clampi(roundi((a+b+grit)*21100.),-32768,32767)
		data.encode_s16(i*2,out)
	sample.data=data
	return sample

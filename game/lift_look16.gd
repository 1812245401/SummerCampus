extends RefCounted
# 16.1 / The photos supply the landing finish only. The cab, chimes, lamp
# positions and signage are original game art. World coordinates use +X down
# the gallery, +Z to the right when facing the lift.
var materials:Dictionary={}
var shapes:Dictionary={}
var digits:Font

func paint(h:String,metal:float=.0,rough:float=.79,glow:float=.0)->Material:
	var key:=h+"/"+str(metal)+"/"+str(rough)+"/"+str(glow)
	if materials.has(key):return materials[key]
	if h in ["a7a8a3","9fa4a3","dfd9bf","d6c0a7","ded1ad"]:
		var satin:=ShaderMaterial.new()
		satin.shader=preload("res://metal16.gdshader")
		satin.set_shader_parameter("tint",Color({"a7a8a3":"b9afa4","9fa4a3":"a8aaa7","dfd9bf":"d8d3be","d6c0a7":"d2b9a2","ded1ad":"c6b6a2"}[h]))
		satin.set_shader_parameter("polish",.93 if h=="d6c0a7" else (.26 if h=="a7a8a3" else .53))
		satin.set_shader_parameter("brushing",.92)
		materials[key]=satin
		return satin
	var surface:=StandardMaterial3D.new()
	surface.albedo_color=Color(h)
	surface.metallic=metal
	surface.roughness=rough
	surface.metallic_specular=.29
	if glow>0.:
		surface.emission_enabled=true
		surface.emission=Color(h)
		surface.emission_energy_multiplier=glow
	materials[key]=surface
	return surface

func cuboid(root:Node3D,centre:Vector3,size:Vector3,material:Material,near:float=22.)->MeshInstance3D:
	var key:=str(size)+"/"+str(material.get_instance_id())
	if not shapes.has(key):
		var unit:=BoxMesh.new()
		unit.size=size
		unit.material=material
		shapes[key]=unit
	var node:=MeshInstance3D.new()
	node.mesh=shapes[key]
	node.position=centre
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if near>0.:
		node.visibility_range_end=near
		node.visibility_range_end_margin=1.4
	root.add_child(node)
	return node

func collider(root:CollisionObject3D,centre:Vector3,size:Vector3)->CollisionShape3D:
	var shape:=BoxShape3D.new()
	shape.size=size
	var item:=CollisionShape3D.new()
	item.shape=shape
	item.position=centre
	root.add_child(item)
	return item

func lettering(root:Node3D,at:Vector3,angle:float,text:String,colour:String,scale:float=0.0016)->Label3D:
	var line:=Label3D.new()
	line.font=digits
	line.font_size=40
	line.outline_size=0
	line.pixel_size=scale
	line.text=text
	line.modulate=Color(colour)
	line.position=at
	line.rotation_degrees.y=angle
	line.visibility_range_end=12.5
	line.visibility_range_end_margin=.9
	line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(line)
	return line

func button(root:Node3D,at:Vector3,r:float,depth:float,material:Material)->MeshInstance3D:
	var key:="switch/"+str(r)+"/"+str(material.get_instance_id())
	if not shapes.has(key):
		var drum:=CylinderMesh.new()
		drum.top_radius=r
		drum.bottom_radius=r
		drum.height=depth
		drum.radial_segments=16
		drum.rings=1
		drum.material=material
		shapes[key]=drum
	var item:=MeshInstance3D.new()
	item.mesh=shapes[key]
	item.rotation.z=PI/2.
	item.position=at
	item.visibility_range_end=8.
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(item)
	return item

func landing(root:Node3D,y:float,seat:int)->Dictionary:
	var floor_root:=Node3D.new()
	floor_root.name="Landing"+str(seat+1)
	floor_root.position.y=y
	root.add_child(floor_root)
	var leaves:Array=[]
	var pads:Array=[]
	var satin:=paint("d6c0a7")
	cuboid(floor_root,Vector3(-.062,2.313,0.),Vector3(.009,.145,1.584),satin,18.)
	for s in [-1.,1.]:
		cuboid(floor_root,Vector3(-.062,1.119,float(s)*.718),Vector3(.009,2.231,.149),satin,18.)
		cuboid(floor_root,Vector3(-.067,1.121,float(s)*.648),Vector3(.006,2.222,.006),paint("514338",.28),8.)
		var leaf:=cuboid(floor_root,Vector3(.079,1.121,float(s)*.32),Vector3(.068,2.234,.636),paint("a7a8a3",.44,.47),0.)
		leaves.append(leaf)
		cuboid(leaf,Vector3(-.036,.0,-float(s)*.315),Vector3(.004,2.225,.006),paint("37393b"),11.)
		cuboid(leaf,Vector3(-.035,-1.065,0.),Vector3(.004,.079,.621),paint("8a8e88",.42,.58),9.)
	for dy in [1.131,1.214]:
		button(floor_root,Vector3(-.036,dy,.937),.026,.015,paint("343c3d",.41))
		pads.append(button(floor_root,Vector3(-.046,dy,.937),.019,.009,paint("bbc5bc",.4)))
		var symbol:=lettering(floor_root,Vector3(-.053,dy,.937),-90,"▲" if dy>1.18 else "▼","202322",.00059)
		symbol.visibility_range_end=4.3
	var screen:=lettering(floor_root,Vector3(-.047,1.34,.937),-90,"1","ff8c5c",.00162)
	return {"root":floor_root,"leaves":leaves,"display":screen,"pads":pads}

func cabin(root:Node3D)->Dictionary:
	# One moving car with real floor, roof, handrails and walls, not an
	# edited camera position between otherwise disconnected rooms.
	var car:=AnimatableBody3D.new()
	car.name="Car"
	car.sync_to_physics=false
	car.collision_layer=1
	car.collision_mask=0
	root.add_child(car)
	var bright:=paint("9fa4a3",.37,.54)
	var dark:=paint("4c5452",.48,.44)
	var desk:=paint("dfd9bf",.19,.51)
	var trim:=paint("ded1ad",.42,.36)
	var grip:=paint("4a3c38",.21,.65)
	var line:=paint("313736",.05,.85)
	for rect in [
	 [Vector3(1.309,-.087,0.),Vector3(2.19,.181,2.376),paint("8a908c",.11,.64)],
	 [Vector3(1.32,2.482,0.),Vector3(2.20,.131,2.383),desk],
	 [Vector3(2.338,1.216,0.),Vector3(.112,2.456,2.372),bright],
	 [Vector3(1.29,1.216,1.147),Vector3(2.16,2.46,.106),bright],
	 [Vector3(1.29,1.216,-1.147),Vector3(2.16,2.46,.106),bright],
	 [Vector3(.294,2.329,0.),Vector3(.147,.236,2.178),desk]]:
		collider(car,rect[0],rect[1])
		cuboid(car,rect[0],rect[1],rect[2])
	var doors:Array=[]
	var levels:Array=[]
	for signum:float in [-1.,1.]:
		var end:=Vector3(.268,1.11,signum*.869)
		var size:=Vector3(.093,2.222,.45)
		collider(car,end,size)
		cuboid(car,end,size,dark)
		doors.append(cuboid(car,Vector3(.27,1.126,signum*.32),Vector3(.055,2.247,.636),bright))
		for cx in [.68,1.435,2.16]:
			cuboid(car,Vector3(cx,1.187,signum*1.09),Vector3(.012,2.317,.016),dark,9.)
		cuboid(car,Vector3(1.345,.124,signum*1.084),Vector3(1.954,.238,.016),dark,11.)
		cuboid(car,Vector3(1.36,.954,signum*1.015),Vector3(1.602,.061,.066),grip,9.)
		for tx in [.59,2.127]:
			cuboid(car,Vector3(tx,.94,signum*1.058),Vector3(.051,.094,.092),trim,9.)
		cuboid(car,Vector3(1.336,2.405,signum*.633),Vector3(1.586,.045,.27),paint("fff2d0",.0,.7,.83),8.)
		cuboid(car,Vector3(2.268,1.228,signum*.73),Vector3(.012,2.339,.016),line,10.)
		cuboid(car,Vector3(1.337,.006,signum*.93),Vector3(1.829,.004,.046),dark,8.)
		cuboid(car,Vector3(1.336+signum*.9,.006,0.),Vector3(.044,.004,1.849),dark,8.)
	# A readable landing number and labels. These are file-local props,
	# unrelated to any real building manufacturer's control system.
	cuboid(car,Vector3(2.245,1.555,0.),Vector3(.062,.461,.882),line,10.)
	var front:=lettering(car,Vector3(2.208,1.565,.0),-90,"1 F","efbb77",.0044)
	cuboid(car,Vector3(.369,2.324,0.),Vector3(.023,.159,.49),line,8.)
	var above:=lettering(car,Vector3(.388,2.318,0.),90,"1 F","ffbc63",.0024)
	cuboid(car,Vector3(.322,1.34,-.838),Vector3(.033,.62,.273),trim,6.)
	for k in 6:
		var cz:float=-.842+(.056 if k%2==0 else -.056)
		var cy:=1.171+floorf(k*.5)*.124
		levels.append(button(car,Vector3(.347,cy,cz),.044,.022,dark))
		lettering(car,Vector3(.364,cy,cz),90,str(k+1),"fff3d1",.0011)
	lettering(car,Vector3(2.236,1.10,.0),-90,"教学楼   ·   慢行","f3e8cf",.0014)
	# A single softly shaded ceiling wash follows only the occupied car.
	var glow:=OmniLight3D.new()
	glow.position=Vector3(1.309,2.039,0.)
	glow.omni_range=2.19
	glow.light_color=Color("ffe5bc")
	glow.light_energy=.58
	glow.light_specular=.135
	glow.light_cull_mask=1<<11
	for part in car.find_children("*","GeometryInstance3D",true,false):
		part.set_layer_mask_value(12,true)
	glow.shadow_enabled=false
	glow.visible=false
	car.add_child(glow)
	return {"body":car,"doors":doors,"front":front,"above":above,"lamp":glow,"levels":levels}

static func signal_tone(mode:int)->AudioStreamWAV:
	# Soft, independently synthesised relays and the two-note arrival cue.
	const RATE:=24000
	var duration:float=[.23,.58,.84,.69][mode]
	var frames:=int(duration*RATE)
	var bytes:=PackedByteArray()
	bytes.resize(frames*2)
	var seed:=RandomNumberGenerator.new()
	seed.seed=7421+mode
	var smooth:=0.
	for n in frames:
		var t:=float(n)/RATE
		var progress:=t/duration
		smooth=smooth*.84+seed.randf_range(-.16,.16)
		var value:=0.
		if mode==0:
			value=(.15*sin(TAU*394.*t)+.29*smooth)*exp(-35.*t)
		elif mode==1:
			value=(.04*sin(TAU*(116.*t+24.*t*t))+.49*smooth)*sin(PI*progress)
		elif mode==2:
			var u:=maxf(t-.246,0.)
			value=.19*sin(TAU*698.45*t)*exp(-6.2*t)+.16*sin(TAU*523.25*u)*exp(-5.3*u)
		else:
			value=(.081*sin(TAU*77.*t)+.028*sin(TAU*154.*t)+.1*smooth)*sin(PI*progress)
		value*=minf(1.,minf(t*420.,(duration-t)*180.))
		bytes.encode_s16(n*2,clampi(int(value*32767.),-32767,32767))
	var audio:=AudioStreamWAV.new()
	audio.mix_rate=RATE
	audio.stereo=false
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.data=bytes
	return audio


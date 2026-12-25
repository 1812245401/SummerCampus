extends Node

# All of these tracks are original. Listening zones use stage coordinates
# only; no live microphones, networking, system volume or real PA interfaces.
const STEPS={
	"tile":[preload("res://assets/foley16/tile016.wav"),preload("res://assets/foley16/tile116.wav"),preload("res://assets/dusk151/tile0151.wav"),preload("res://assets/dusk151/tile1151.wav")],
	"deck":[preload("res://assets/dusk151/bridge0151.wav"),preload("res://assets/dusk151/bridge1151.wav")],
	"stone":[preload("res://assets/foley16/sole016.wav"),preload("res://assets/foley16/sole116.wav"),preload("res://assets/dusk151/sole0151.wav"),preload("res://assets/dusk151/sole1151.wav")],
	"ground":[preload("res://assets/dusk151/ground0151.wav"),preload("res://assets/dusk151/ground1151.wav")]
}
var wind:AudioStreamPlayer
var rain:AudioStreamPlayer
var coil:AudioStreamPlayer3D
var filter:AudioEffectLowPassFilter
var tail:AudioEffectDelay
var bus_pa:StringName
var bus_step:StringName
var zone:="quiet"
var surface:="ground"
var target:=Vector4.ZERO
var fade:=Vector4.ZERO
var running:=false
var sfx:Node3D
var level:=1
var clock:=0.
var occluded:=false
var last_air_tick:=0.
var master_db:=-5.
var low_pass:=9200.
var max_peak:=-80.
var switched:=0

func install(parent:Node3D)->void:
	sfx=parent
	wind=AudioStreamPlayer.new()
	wind.name="OutdoorWind"
	sfx.add_child(wind)
	wind.stream=preload("res://assets/foley16/breeze16.wav")
	configure_bed(wind.stream as AudioStreamWAV,552000)
	rain=AudioStreamPlayer.new()
	rain.name="RainOnBridge"
	sfx.add_child(rain)
	rain.stream=preload("res://assets/foley16/rain16.wav")
	configure_bed(rain.stream as AudioStreamWAV,440000)
	coil=AudioStreamPlayer3D.new()
	coil.name="CassetteHum"
	sfx.add_child(coil)
	coil.position=Vector3(138.68,16.93,-1.24)
	coil.unit_size=3.37
	coil.max_distance=24.
	coil.attenuation_filter_cutoff_hz=5800.
	coil.attenuation_filter_db=-13.
	coil.stream=preload("res://assets/dusk151/receiver151.wav")
	coil.finished.connect(func():
		if running:coil.play())
	filter=AudioEffectLowPassFilter.new()
	filter.resonance=.53
	filter.cutoff_hz=9200.
	tail=AudioEffectDelay.new()
	tail.tap1_delay_ms=53.
	tail.tap1_level_db=-19.
	tail.tap2_delay_ms=95.
	tail.tap2_level_db=-26.
	tail.feedback_active=false
	bus_pa=StringName("TapePA"+str(get_instance_id()))
	bus_step=StringName("TapeSteps"+str(get_instance_id()))

func configure_bed(clip:AudioStreamWAV,end:int)->void:
	clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
	clip.loop_begin=0
	clip.loop_end=end

func make_bus(id:StringName,fx:AudioEffect)->void:
	if AudioServer.get_bus_index(id)>=0:return
	AudioServer.add_bus()
	var slot:=AudioServer.bus_count-1
	AudioServer.set_bus_name(slot,id)
	AudioServer.set_bus_send(slot,&"Master")
	AudioServer.add_bus_effect(slot,fx)

func enter()->void:
	if not running:
		make_bus(bus_pa,filter)
		make_bus(bus_step,tail)
		sfx.step.bus=bus_step
		sfx.direct.bus=bus_pa
		coil.bus=bus_pa
	running=true
	zone="quiet"
	target=Vector4.ZERO
	fade=Vector4.ZERO
	clock=.0
	last_air_tick=-1.
	occluded=false
	switched=0
	for player in [wind,rain,coil,sfx.music]:
		player.volume_db=-80.
		player.play()

func set_level(value:int)->void:
	level=value
	master_db=[-80.,-5.,0.][value]
	if value==0:
		for p in [wind,rain,coil,sfx.music]:p.volume_db=-80.

func leave()->void:
	running=false
	for p in [wind,rain,coil,sfx.music]:p.stop()
	if is_instance_valid(sfx.step):sfx.step.bus=&"Master"
	if is_instance_valid(sfx.direct):sfx.direct.bus=&"Master"
	coil.bus=&"Master"
	for item in [bus_pa,bus_step]:
		var id:=AudioServer.get_bus_index(item)
		if id>0:AudioServer.remove_bus(id)
	fade=Vector4.ZERO
	zone="quiet"
	occluded=false

# A09 volumes use the very same signed lip/depth and finished levels as
# room generation. An atrium gets air/bounce, not an imaginary third floor.
# Legacy two-argument readers retain the envelope fallback.
static func admin_zone17(p:Vector3,rooms:Array=[])->String:
	if p.x<120.25 or p.x>175.77 or p.z< -125.551 or p.z> -106.545 or p.y>22.38 or p.y< -.26:return "open"
	if p.y<4.254:
		return "lobby" if p.z> -125.24 and p.z< -106.76 else "open"
	if p.x<120.51 or p.x>175.49:return "open"
	var ix:=4 if p.y>=19.36 else (3 if p.y>=15.50 else (2 if p.y>=12.05 else (1 if p.y>=7.68 else 0)))
	if ix==1 and p.x>135.78 and p.x<160.32:return "atrium"
	if ix==0:
		if p.z>= -115.371 and p.z<= -107.255 and p.x>=136.382 and p.x<=145.69:return "room"
		if p.z>= -114.90 and p.z<= -107.60 and p.x>=150.50 and p.x<=159.50:return "room"
	if rooms.size()==32:
		var start:=0 if ix==0 else (4 if ix==1 else 8+(ix-2)*8)
		for j in range(start,start+(4 if ix<2 else 8)):
			var item:Dictionary=rooms[j]
			var bounds:Array=item.zone
			var from_door:float=(p.z-float(bounds[2]))*float(bounds[3])
			if from_door>=0.0 and from_door<=float(bounds[4]) and p.x>=float(bounds[0]) and p.x<=float(bounds[1]) and p.y<=float(item.datum[1])+float(bounds[5]):return "room"
	else:
		if p.x>=120.81 and p.x<=175.19:
			if p.z<= -120.11 and p.z>= -125.37 and (ix>=2 or p.x<=135.58 or p.x>=160.58):return "room"
			if p.z>= -116.36 and p.z<= -106.82 and (ix>=2 or p.x<=126.51 or p.x>=169.51):return "room"
	if ix==0 and p.x>=135.78 and p.x<=160.32:return "lobby"
	return "passage"

static func zone_at(pos:Vector3,bridges:Array,upper:Array=[])->String:
	var result:="open"
	if pos.y>24.15:
		result="air"
	else:
		for bridge in bridges:
			if absf(pos.y-float(bridge.floor_y))<2.14 and absf(pos.x-float(bridge.x))<1.98 and pos.z>=bridge.z0 and pos.z<=bridge.z1:
				result="bridge"
				break
		if result=="open":
			for wing:Vector2 in [Vector2(204,-51),Vector2(151,-22),Vector2(99,8)]:
				var x:=pos.x-wing.x
				var z:=pos.z-wing.y
				if x< -56.1 or x>40.55 or z< -10.25 or z>7.59:continue
				if z< -7.525 or x< -49.1:result="corridor"
				elif x> -33.65 and x< -24.337:result="corridor" if z< -6.217 else "open"
				else:result="room"
				break
		if result=="open" and pos.x>68 and pos.x<110 and pos.z> -151 and pos.z< -106:result="hall"
	if result=="open":result=admin_zone17(pos,upper)
	if result=="open" and pos.x> -18. and pos.x<51.5 and pos.z> -148. and pos.z< -133.5:result="room"
	return result

func select_zone(pos:Vector3)->void:
	var result:=zone_at(pos,sfx.g.site14.scene_data.bridges,sfx.g.site14.scene_data.get("upper17",[]))
	if result!=zone:switched+=1
	zone=result
	surface="deck" if zone=="bridge" else ("tile" if zone=="room" else ("ground" if zone in ["open","air"] else "stone"))
	# Indoor fluorescent hum recedes before the wind takes over. Keep
	# the rain close to the roof and leave silence between outdoor gusts.
	match zone:
		"room":
			target=Vector4(.24,.010,0.,0.)
		"passage":
			target=Vector4(.12,.019,.0,.18)
		"atrium":
			target=Vector4(.068,.078,.0,.51)
		"lobby":
			target=Vector4(.097,.137,.049,.66)
		"hall":
			target=Vector4(.112,.005,.0,.0)
		"corridor":
			target=Vector4(.046,.165,.036,.78)
		"bridge":
			target=Vector4(.0,.172,.228,1.)
		"air":
			target=Vector4(.0,.051,.0,.0)
		_:
			target=Vector4(.0,.057,.0,.115)
	# At 4 Hz, check only the one diegetic receiver, and only within
	# rollout. Ordinary closed walls attenuate radio hiss; never the UI.
	var ear:Vector3=sfx.g.player.cam.global_position
	if ear.distance_to(coil.global_position)<24.0:
		var req:=PhysicsRayQueryParameters3D.create(ear,coil.global_position,1,[sfx.g.player.get_rid(),sfx.hardware.get_rid()])
		occluded=not sfx.get_world_3d().direct_space_state.intersect_ray(req).is_empty()
	else:occluded=zone=="room"
	if occluded:target.w*=.18

func db(power:float)->float:
	return -80. if level==0 or power<.0001 else clampf(linear_to_db(power)+master_db,-80.,.0)

func update_mixer(delta:float,at:Vector3)->void:
	if not running:return
	clock+=delta
	if clock-last_air_tick>.146:
		last_air_tick=clock
		select_zone(at)
	var speed:=1.-exp(-delta*4.38)
	fade=fade.lerp(target,speed)
	var pause:=.71 if sfx.g.player.locked else 1.
	var gust:=smoothstep(-1.,.15,sin(clock*.46+.61)+.35*cos(clock*1.07))
	sfx.music.volume_db=db(fade.x*pause)
	wind.volume_db=db(fade.y*pause*gust)
	rain.volume_db=db(fade.z*pause*(.67+.33*gust))
	coil.volume_db=db(fade.w*(.11 if sfx.done else .37)*pause)
	# Dynamic PA low-pass is on a separate short-lived bus. Walls have a
	# different effect on the distant tape motor than on the player's steps.
	var cutoff:=1480. if occluded else (6800. if zone=="room" else 11200.)
	low_pass=lerpf(low_pass,cutoff,speed)
	filter.cutoff_hz=low_pass
	var live:float={"room":-23.,"corridor":-14.4,"lobby":-13.5,"passage":-13.8,"atrium":-12.0,"bridge":-29.,"hall":-13.}.get(zone,-45.)
	tail.tap1_level_db=lerpf(tail.tap1_level_db,live,speed)
	tail.tap2_level_db=lerpf(tail.tap2_level_db,live-6.1,speed)
	max_peak=maxf(max_peak,maxf(coil.volume_db,maxf(wind.volume_db,rain.volume_db)))

func footfall(index:int,run:bool)->void:
	if level==0:return
	sfx.step.stream=STEPS[surface][index%STEPS[surface].size()]
	sfx.step.pitch_scale=(1.09 if run else 1.)*[.956,1.023,.979,1.042][index%4]
	sfx.step.volume_db=master_db+(-1. if run else -2.7)
	sfx.step.play()

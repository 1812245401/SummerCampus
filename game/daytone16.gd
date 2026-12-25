extends Node
# The world is mostly quiet. No live device sound, no persistent global bus.
# We render footsteps in physics time, long fades just once per tenth second.
const Ac=preload("res://sound151.gd")
const ROOM=preload("res://assets/dusk151/hall151.wav")
const WIND=preload("res://assets/foley16/breeze16.wav")
const WET=preload("res://assets/foley16/rain16.wav")
const PROFILES={
	"passage":Vector3(.119,.021,0.),"atrium":Vector3(.071,.061,0.),
	"room":Vector3(.185,.018,.0),"lobby":Vector3(.101,.072,.0),
	"corridor":Vector3(.045,.146,.0),"hall":Vector3(.104,.009,.0),
	"bridge":Vector3(.0,.217,.18),"open":Vector3(.0,.117,.0),
	"air":Vector3(.0,.158,.0)}
const REVERB={"room":-25.,"corridor":-15.,"lobby":-12.6,"bridge":-28.,"hall":-14.,"passage":-14.5,"atrium":-12.0}
var day:Node
var g:Node3D
var last:Vector3
var travelled:=0.
var n:=0
var zone:="quiet"
var surface:="stone"
var sampler:=.0
var time:=.0
var current:=Vector3.ZERO
var goal:=Vector3.ZERO
var foot:AudioStreamPlayer3D
var beds:Array[AudioStreamPlayer]=[]
var paused:=true
var front:=true
var bounce:AudioStreamPlayer3D
var bounce_delay:=-1.
var return_gain:=-80.
var step_location:Vector3
var volume_idx:=-1

func install(host:Node)->void:
	day=host
	g=day.g
	for track in [ROOM,WIND,WET]:
		var s:=AudioStreamPlayer.new()
		s.stream=track
		s.volume_db=-80.
		add_child(s)
		beds.append(s)
	# Do not modify ROOM's loop settings: the same imported source is
	# privately controlled by the dusk player's cross-fade.
	beds[0].finished.connect(repeat_room)
	foot=AudioStreamPlayer3D.new()
	bounce=AudioStreamPlayer3D.new()
	for r:AudioStreamPlayer3D in [foot,bounce]:
		r.unit_size=1.38
		r.max_distance=6.2
		r.max_polyphony=2
		g.add_child(r)
	foot.name="DayFloor"
	bounce.name="ShortReflection"
	bounce.attenuation_filter_cutoff_hz=3600.
	bounce.attenuation_filter_db=-13.
	relocate()

func repeat_room()->void:
	if not paused and current.x>.001:beds[0].play()

func relocate()->void:
	last=g.player.global_position
	travelled=0.
	bounce_delay=-1.
	sampler=.0
	current=Vector3.ZERO
	for s in beds:s.volume_db=-80.
	foot.stop()
	bounce.stop()

func stop()->void:
	paused=true
	for s in beds:s.stop()
	relocate()

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		front=false
		if is_instance_valid(g):stop()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:front=true

func _physics_process(delta:float)->void:
	if not is_instance_valid(g):return
	var p:Vector3=g.player.global_position
	var level:int=day.ui.volume
	if level==0 or day.ui.active or not front:
		if not paused:stop()
		return
	if paused:
		paused=false
		relocate()
	var flat:=Vector2(p.x-last.x,p.z-last.z).length()
	last=p
	time+=delta
	sampler-=delta
	if sampler<=0. or volume_idx!=level:
		volume_idx=level
		sampler=.083
		zone=Ac.zone_at(p,g.site14.scene_data.bridges,g.site14.scene_data.get("upper17",[]))
		surface="deck" if zone=="bridge" else ("tile" if zone in ["room","hall"] else ("ground" if zone in ["open","air"] else "stone"))
		goal=PROFILES.get(zone,Vector3.ZERO)
		# The metal roof drips only on a late walk. Clear midday is dry.
		if day.phase in ["morning","day","afternoon"] or day.day_index%3==1:goal.z=0.
		if day.phase=="night":goal.y*=.62
		if day.phase=="after_study":goal*=.49
		var gust:=smoothstep(-.62,.43,sin(.49*time)+.44*cos(.71*time+.4))
		goal.y*=.055+.945*gust
		if day.ui.modal:goal*=.47
		current=current.lerp(goal,.305)
		for i in 3:
			var s:AudioStreamPlayer=beds[i]
			if current[i]<.00064:
				if s.playing:s.stop()
				continue
			s.volume_db=clampf(linear_to_db(current[i])-(5. if level==1 else 0.),-80.,0.)
			if not s.playing:s.play(fmod(time,s.stream.get_length()))
	if bounce_delay>0.:
		bounce_delay-=delta
		if bounce_delay<=0. and not day.ui.modal:
			bounce.position=step_location
			bounce.stream=foot.stream
			bounce.pitch_scale=foot.pitch_scale*.97
			bounce.volume_db=return_gain
			bounce.play()
	if day.ui.modal or g.player.flying or g.player.locked or not g.player.is_on_floor() or flat>.27:
		travelled=0.
		return
	travelled+=flat
	var run:bool=g.player.run_latched_13
	var stride:=1.186 if run else .952
	if travelled<stride:return
	travelled-=stride
	var clips:Array=Ac.STEPS[surface]
	step_location=p+Vector3(0.,.135,0.)
	foot.position=step_location
	foot.stream=clips[n%clips.size()]
	foot.pitch_scale=(1.072 if run else 1.)*[1.016,.966,1.04,.987,.962,1.004][n%6]
	foot.volume_db=(-1.6 if run else -3.8)-(5. if level==1 else 0.)
	foot.play()
	if REVERB.has(zone):
		bounce_delay=.084 if zone in ["hall","atrium"] else (.062 if zone=="passage" else .05)
		return_gain=foot.volume_db+REVERB[zone]
	n+=1

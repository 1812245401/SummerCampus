extends Node3D

# One roaming action button. No camera capture, story gates, extra input grabs,
# transport on proximity or writes to the main story's save file.
const Ball=preload("res://court_ball16.gd")
const Kit=preload("res://court_kit16.gd")
const FOOT:=Ball.FOOT
const BASKET:=Ball.BASKET
const SAVE:="user://sports16.cfg"
const TRACK:=Vector3(50.2,-.16,-40.)
const PA:=Vector3(48.7,2.95,-41.2)
const START:=[Vector3(.8,.14,-37.57),Vector3(37.,.16,-103.24)]
const LOOK:=[Vector3(0.,-2.73,-50.7),Vector3(37.,2.88,-97.125)]
const INK:=Color("f8ecd8")
const IDLE:=0
const DRIBBLE:=1
const FLIGHT:=2
const SETTLE:=3
const EXERCISE:=4
const ECHO:=5
const COUNT:=["一","二","三","四","五","六","七","八"]
const STRETCH:=["左脚开立","双手平举","慢慢上伸","放松还原","右脚开立","手臂向外","抬头看云","放松还原"]
const TURN:=["两手叉腰","向左转体","回到正中","双臂放下","两手叉腰","向右转体","回到正中","立正"]
signal world_event(key:String)

var g:Node3D
var day:Node
var ui:Node
var kit:=Kit.new()
var shot:=Ball.new()
var balls:Array[MeshInstance3D]=[]
var shades:Array[MeshInstance3D]=[]
var net:MeshInstance3D
var footprints:MeshInstance3D
var stored_attempt:=false
var stored_point:=false
var note:Label
var trail:MeshInstance3D
var status_time:=0.
var phase:="day"
var paused:=false
var festival:=false
var state:=IDLE
var kind:=FOOT
var clock:=0.
var spin:=0.
var net_time:=0.
var last_bounce:=0.
var exercise_beat:=-1
var exercise_total:=0
var attempts:=[0,0]
var hits:=[0,0]
var remembered:=-1
var remembered_goal:=false
var history:=PackedVector3Array()
var night_seen:=false
var echo_total:=0
var echo_delay:=0.
# A deliberate journal visit offers an unobstructed side-on view of long
# kicks, which may be more than 9 m from the start. It is a local second
# listening point, not an exemption for the rest of the school.
var observer:=Vector3.ZERO
var observer_active:=false
var echo_duration:=0.
var handoff_delay:=0.
var elapsed_lod:=0.
var anchor:=Vector3.ZERO
var status:= ""
var wrote_save:=false

func install(host:Node3D)->void:
	if is_instance_valid(g):return
	g=host
	day=g.day16
	ui=g.dusk
	kit.patch_posts(self)
	for k in 2:
		balls.append(kit.ball(self,k))
		shades.append(kit.shade(self))
	net=kit.net(self,Ball.RIM)
	footprints=kit.footprints(self)
	trail=MeshInstance3D.new()
	trail.name="BallEchoThread"
	trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.hide()
	add_child(trail)
	var layer:=CanvasLayer.new()
	layer.layer=29
	layer.name="SportsCueLayer"
	add_child(layer)
	note=g.small("",22,INK)
	note.name="CourtGuide"
	note.add_theme_font_override("font",ui.text_font)
	note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	note.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_stylebox_override("normal",g.style(Color("13262cd9"),Color("efcca25e"),11))
	note.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(note)
	note.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	ui.root_ui.resized.connect(arrange)
	arrange()
	arrange.call_deferred()
	restore_state()
	reset()
	print("SPORT16 READY goals=",hits[0]," hoops=",hits[1]," exercise=",exercise_total)

func arrange()->void:
	if not is_instance_valid(note):return
	var width:float=ui.root_ui.size.x
	var narrow:=width<1190.
	note.offset_left=24. if narrow else 28.
	note.offset_right=note.offset_left+minf(394.,width-52.)
	note.offset_top=285. if width<690. else (194. if width<950. else 174.)
	if g.perf_visible:note.offset_top+=112.
	note.offset_bottom=note.offset_top+60.

func set_phase(next:String)->void:
	if next==phase or next not in ["morning","day","dusk","night"]:return
	phase=next
	night_seen=false
	echo_delay=.9
	reset()

func before_travel()->void:
	observer_active=false
	# Choosing another activity or the bookmark must not leave a ball
	# under the table, or a "return equipment" hint across the new HUD.
	if state!=IDLE or status_time>0.:reset()

func set_suspended(value:bool)->void:
	paused=value
	if value:
		note.hide()
		if ui.active:reset()
	elif not status.is_empty() and status_time>0.:
		note.show()

func set_festival(value:bool)->void:
	if festival==value:return
	festival=value
	reset()

func locked()->bool:
	return paused or festival or ui.active or ui.modal or g.player.locked or g.player.flying or g.player.landing

func put(k:int,p:Vector3)->void:
	var obj:=balls[k]
	var delta:=p-obj.position
	if delta.length_squared()<.27 and Ball.flat(delta).length_squared()>.000001:
		var axis:=Vector3.UP.cross(Ball.flat(delta)).normalized()
		obj.basis=(Basis(axis,Ball.flat(delta).length()/float(Ball.RAD[k]))*obj.basis).orthonormalized()
	obj.position=p
	var shadow:=shades[k]
	var floor_y:=Ball.height_at(k,p)
	var h:=p.y-floor_y-float(Ball.RAD[k])
	shadow.position=Vector3(p.x,floor_y+.004,p.z)
	shadow.visible=obj.visible and h<1.32
	shadow.scale=Vector3.ONE*clampf(1.-h*.47,.14,1.)

func reset(keep_note:bool=false)->void:
	observer_active=false
	if state==FLIGHT and shot.scored and shot.path.size()>1:archive()
	state=IDLE
	clock=0.
	spin=0.
	last_bounce=0.
	exercise_beat=-1
	shot.active=false
	handoff_delay=0.
	net_time=0.
	net.scale=Vector3.ONE
	footprints.hide()
	trail.hide()
	trail.mesh=null
	for k in 2:
		balls[k].visible=phase!="night" and not festival
		balls[k].mesh.material.set_shader_parameter("echo",0.)
		put(k,Ball.PICKUP[k])
	if not keep_note:guide("",0.)

func guide(text:String,duration:float=2.6)->void:
	status_time=duration
	if status!=text:
		arrange()
		status=text
		note.text=text
	note.visible=not text.is_empty() and not locked()

func sound(key:String,from:Vector3,words:String="",sec:float=2.5,db:float=-4.5)->void:
	if locked():return
	if ui.volume>0:day.sound(kit.sound(key),from,words,sec,db)
	elif not words.is_empty():day.say(words,sec)

func prompt(at:Vector3)->String:
	if locked() or phase=="night":return ""
	if state==EXERCISE:return "结束晨操"
	if state==DRIBBLE and Ball.in_zone(kind,at):
		return "射门" if kind==FOOT else "投篮"
	if state==FLIGHT and clock>=.8:return "收回球"
	if state==SETTLE:return "再来一球"
	if state!=IDLE:return ""
	if phase=="morning" and absf(at.y-TRACK.y)<.55 and Ball.distance(at,TRACK)<3.85:return "跟广播做操"
	if Ball.can_catch(FOOT,at):return "带球"
	if Ball.can_catch(BASKET,at):return "运球"
	return ""

func interact()->void:
	var feet:Vector3=g.player.global_position
	if prompt(feet).is_empty():return
	match state:
		IDLE:
			if phase=="morning" and Ball.distance(feet,TRACK)<3.85:
				state=EXERCISE
				footprints.get_active_material(0).set_shader_parameter("beat",-1.)
				footprints.show()
				clock=0.
				exercise_beat=-1
				sound("answer",PA,"[广播短响]  第一节，伸展运动。",1.85)
				guide("广播操    /    两个八拍    ·    预备",1.7)
				return
			kind=FOOT if Ball.can_catch(FOOT,feet) else BASKET
			acquire(feet)
		DRIBBLE:
			if handoff_delay>0.:return
			kick(feet)
		FLIGHT:
			# A manual recall is a real cancel, never an automatic point.
			if shot.scored:archive()
			if Ball.in_zone(kind,feet):acquire(feet)
			else:reset()
		SETTLE:
			if Ball.in_zone(kind,feet):acquire(feet)
			else:reset()
		EXERCISE:
			reset()
			guide("收操    ·    下次从第一拍开始",1.7)

func acquire(feet:Vector3)->void:
	var first:=state==IDLE
	state=DRIBBLE
	shot.active=false
	clock=0.
	handoff_delay=.16
	last_bounce=0.
	spin=0.
	anchor=feet
	if first:day.say("左右转身，瞄准后射门。" if kind==FOOT else "左右转身，瞄准后出手。",2.25)
	hold(.0,feet)
	world_event.emit("dribble" if kind==FOOT else "handle")

func facing()->Vector3:
	return Ball.flat(-g.player.cam.global_basis.z).normalized()

func hold(delta:float,feet:Vector3)->void:
	var dir:=facing()
	var side:=dir.cross(Vector3.UP)
	var moved:=Ball.distance(anchor,feet)
	anchor=feet
	handoff_delay=maxf(0.,handoff_delay-delta)
	var p:Vector3
	if kind==FOOT:
		spin+=moved
		var footbeat:=fmod(spin,1.56)/1.56
		var tap:=sin(footbeat*PI)
		p=feet+dir*(2.19+.26*tap)+side*(.68+.048*sin(spin*4.))
		p.z=maxf(p.z,-50.32)
		p.y=Ball.TURF+.11+.024*tap
		if footbeat<last_bounce:sound("grass",p,"",.4,-10.)
		last_bounce=footbeat
	else:
		var t:=fmod(clock+.16,.72)/.72
		p=feet+dir*1.08+side*.47
		p.y=Ball.height_at(BASKET,p)+.12+1.46*4.*t*(1.-t)
		if t<last_bounce:sound("bounce",p,"",.44,-10.)
		last_bounce=t
	put(kind,p)
	var angle:=Ball.degrees_off(kind,feet,dir)
	var fixed:=absf(angle)<=Ball.AIM_LIMIT
	var target:Vector3=Ball.GOAL if kind==FOOT else Ball.RIM
	var dist:=Ball.distance(feet,target)
	var caption:="对准了" if fixed else ("向左转" if angle>0. else "向右转")
	guide(("%s   ·   %.1f 米    /    %s" % ["球门" if kind==FOOT else "篮筐",dist,caption]),.35)

func kick(feet:Vector3)->void:
	var p:=balls[kind].position
	var dir:=facing()
	# Re-check the current aim rather than a cached UI prompt.
	if kind==BASKET:p.y=maxf(1.84,p.y)
	stored_attempt=false
	stored_point=false
	shot.launch(kind,feet,p,dir)
	put(kind,p)
	state=FLIGHT
	clock=0.
	guide("看球的落点",1.)
	sound("boot" if kind==FOOT else "release",p,"",.45,-2.)
	world_event.emit("kick" if kind==FOOT else "shoot")

func archive()->void:
	if not Ball.valid_path(kind,shot.path):return
	history=shot.path.duplicate()
	remembered=kind
	remembered_goal=shot.scored
	if not stored_attempt:
		attempts[kind]=mini(999999,attempts[kind]+1)
		stored_attempt=true
	if shot.scored and not stored_point:
		hits[kind]=mini(999999,hits[kind]+1)
		stored_point=true
	night_seen=false
	save_state()

func flight(delta:float)->void:
	shot.advance(delta)
	put(kind,shot.p)
	for evt in shot.contacts:
		match evt:
			"goal":
				archive()
				guide("进球！    /    第 %d 个"%int(hits[0]),2.0)
				sound("answer",shot.p,"[越过白线，空看台回了一声短哨]",2.0,-1.4)
				world_event.emit("goal")
			"hoop":
				net_time=.52
				archive()
				guide("投中了！    /    第 %d 球"%int(hits[1]),2.0)
				sound("cloth",shot.p,"[球网轻响，球落在红漆地上]",2.0,-2.)
				world_event.emit("hoop")
			"post","crossbar":
				guide("碰到横梁了" if evt=="crossbar" else "打在门柱上",1.7)
				sound("board",shot.p,"[球门轻震]",1.5)
			"board","support","rim":
				guide("擦到篮圈" if evt=="rim" else "打在篮板上",1.5)
				sound("rim" if evt=="rim" else "board",shot.p,"",1.,-4.)
			"net":
				sound("cloth",shot.p,"",.38,-3.5)
			"bounce":
				if shot.bounces<=2:sound("bounce" if kind==BASKET else "grass",shot.p,"",.5,-7.)
			"done":
				archive()
				if not shot.scored:
					var msg:="差一点" if shot.frame_hits else "偏了"
					guide(msg+"    /    再试一次",2.25)
				state=SETTLE
				clock=0.

func morning(feet:Vector3)->void:
	if Ball.distance(feet,TRACK)>8. or absf(feet.y-TRACK.y)>1.5:
		reset()
		return
	var beat_time:float=(clock-1.18)/.57
	footprints.get_active_material(0).set_shader_parameter("beat",beat_time)
	var beat:=floori(beat_time)
	if beat<0 or beat==exercise_beat:return
	exercise_beat=beat
	if beat>=16:
		exercise_total=mini(999999,exercise_total+1)
		save_state()
		reset()
		guide("晨操结束    /    今天的第八拍没有缺席",3.8)
		sound("answer",PA,"[广播安静了，跑道外只剩风声]",3.1)
		world_event.emit("exercise")
		return
	var i:=beat%8
	var heading:="伸展" if beat<8 else "转体"
	var move:String=STRETCH[i] if beat<8 else TURN[i]
	var tick:="first" if i==0 else ("answer" if i==7 else "beat")
	guide("%s   ·   %s    %s    /    %d/8"%[heading,COUNT[i],move,i+1],.72)
	sound(tick,PA,"[跑道边，多了一双脚印]" if beat==0 else ("[一排脚印正慢慢消失]" if beat==8 else ""),1.6,-5.5 if i%4 else -2.4)

func make_thread()->void:
	if history.size()<2:return
	var wire:=ImmediateMesh.new()
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.albedo_color=Color(.59,.83,.98,.42)
	wire.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,mat)
	for i in history.size():
		var tangent:=history[mini(i+1,history.size()-1)]-history[maxi(0,i-1)]
		var unit:=Vector3.UP.cross(tangent).normalized()
		if unit.is_zero_approx():unit=Vector3.RIGHT
		wire.surface_add_vertex(history[i]-unit*.011)
		wire.surface_add_vertex(history[i]+unit*.011)
	wire.surface_end()
	trail.mesh=wire
	trail.show()

func night(delta:float,feet:Vector3)->void:
	if remembered<0 or night_seen or history.size()<2:return
	if observer_active and (Ball.distance(feet,observer)>2.0 or absf(feet.y)>.84):
		observer_active=false
	if (not observer_active and Ball.distance(feet,history[0])>9.) or absf(feet.y)>.84:
		if state==ECHO:reset()
		echo_delay=.9
		return
	if state!=ECHO:
		echo_delay-=delta
		if echo_delay>0.:return
		state=ECHO
		clock=0.
		kind=remembered
		echo_duration=clampf(float(history.size())/Ball.PATH_HZ*1.35,2.7,4.1)
		balls[kind].mesh.material.set_shader_parameter("echo",1.)
		balls[kind].show()
		put(kind,history[-1])
		make_thread()
		guide("球场上没有人。",1.42)
		sound("left",history[-1],"[远处传来一声反向的落球声]",1.7,-2.2)
		world_event.emit("echo_begin")
		return
	var u:=clampf((clock-.52)/echo_duration,0.,1.)
	if u>0. and u<1.:
		put(kind,Ball.reverse_point(history,u))
		guide("那一球，正沿原路回来。",.5)
	elif u>=1.:
		put(kind,history[0])
		if trail.visible:
			trail.hide()
			sound("echo",history[0],"[球停在你上次出手的地方]",2.8)
			guide("连进球的那一刻，也倒回去了。" if remembered_goal else "没投进的那一球，也有人还。" if kind==BASKET else "踢偏的那一脚，也有人还。",3.4)
		if clock>echo_duration+1.85:
			night_seen=true
			echo_total=mini(999999,echo_total+1)
			save_state()
			reset(true)
			world_event.emit("echo_done")

func _physics_process(delta:float)->void:
	if not is_instance_valid(g) or not is_instance_valid(g.player):return
	if paused or ui.active or ui.modal or festival:return
	if g.player.flying or g.player.landing or g.player.locked:
		observer_active=false
		if state!=IDLE or status_time>0.:reset()
		return
	if state==IDLE and status_time<=0. and phase!="night":return
	if state==IDLE and phase=="night" and status_time<=0.:
		if remembered<0 or night_seen:return
		elapsed_lod+=delta
		if elapsed_lod<.12:return
		delta=elapsed_lod
		elapsed_lod=0.
	clock+=delta
	if status_time>0.:
		status_time-=delta
		if status_time<=0.:guide("",0.)
	var feet:Vector3=g.player.global_position
	if phase=="night":
		night(delta,feet)
		return
	if net_time>0.:
		net_time=maxf(0.,net_time-delta)
		net.scale.y=1.+.18*(net_time/.52)*sin((.52-net_time)*21.)
	if state==EXERCISE:
		morning(feet)
		return
	if state==IDLE:return
	if not Ball.in_zone(kind,feet):
		# Walking away never blocks the public route or traps a player.
		reset()
		guide("球已放回原处",1.8)
		return
	if state==DRIBBLE:hold(delta,feet)
	elif state==FLIGHT:flight(delta)
	elif state==SETTLE and clock>.90:
		if Ball.in_zone(kind,feet):acquire(feet)
		else:reset()

func agenda()->void:
	if ui.active:return
	ui.page("sports16","体育委员的借球册    /    操场","还差一个回球",860.)
	ui.words("器材室的账上只有一条规定：最后借球的人，要等到球自己回来。",24,INK)
	ui.words("草地上的白门框和跑道外的绿篮架，各留了一只球。靠近后点带球或运球，左右转身瞄准，再点一次出手。走出练习区就会还球。",22,ui.QUIET)
	ui.words("射门 %d / %d    ·    投中 %d / %d    ·    晨操 %d 次"%[hits[0],attempts[0],hits[1],attempts[1],exercise_total],22,ui.GOLD)
	ui.hr()
	var destinations:HBoxContainer=ui.row()
	ui.btn(destinations,"SportsFoot","去草地射门",visit.bind(FOOT),228.,true)
	ui.btn(destinations,"SportsHoop","去外场投篮",visit.bind(BASKET),228.)
	ui.btn(destinations,"SportsPA","去跑道做晨操",visit.bind(2),242.)
	if remembered>=0:
		ui.words("上一次的%s还留在夜里。"%("射门" if remembered==FOOT else "投篮"),22,ui.GOLD)
	else:
		ui.words("白天试一球，再回来翻这一页。得不得分都算数。",22,ui.GOLD)
	var action:HBoxContainer=ui.row()
	if remembered>=0:ui.btn(action,"SportsNight","夜里看回球",visit.bind(3),194.,true)
	if state!=IDLE:ui.btn(action,"SportsReset","收好器材",pack,170.)
	ui.btn(action,"SportsBack","返回手记",day.journal,168.)
	ui.btn(action,"SportsClose","合上",ui.close,142.)

func visit(which:int)->void:
	if ui.active or festival:return
	if which<0 or which>3:return
	if which==3 and (remembered<0 or history.size()<2):return
	reset()
	if which==2:
		day.set_phase("morning",false)
		day.travel(Vector3(52.6,.08,-40.),Vector3(0.,-4.5,-14.))
		day.say("跑道边的喇叭还在。点「跟广播做操」，可以随时停。",3.6)
	elif which==3:
		day.set_phase("night",false)
		night_seen=false
		echo_delay=1.25
		var far:=history[0]
		var high:=history[0].y
		var low:=history[0].y
		for sample in history:
			high=maxf(high,sample.y)
			low=minf(low,sample.y)
			if Ball.distance(sample,history[0])>Ball.distance(far,history[0]):far=sample
		var mid:Vector3=history[0].lerp(far,.5)
		mid.y=lerpf(low,high,.47)
		var v:=Ball.flat(far-history[0]).normalized()
		if v.is_zero_approx():v=Vector3.FORWARD if remembered==FOOT else Vector3.BACK
		var lateral:=v.cross(Vector3.UP)
		if lateral.x<0.:lateral=-lateral
		var offset:=clampf(Ball.distance(far,history[0])*.84+2.,5.5,16.)
		var at:=mid+lateral*offset-v*offset*.17
		if remembered==FOOT:
			at.x=clampf(at.x,-13.,13.)
			at.z=clampf(at.z,-48.8,-30.5)
		else:
			if at.x>43.5 and mid.x>37.:at=mid-lateral*offset-v*offset*.17
			at.x=clampf(at.x,31.,43.)
			at.z=clampf(at.z,-108.,-98.5)
		at.y=.19
		day.travel(at,mid)
		observer=at
		observer_active=true
	else:
		if phase=="night":day.set_phase("day",false)
		day.travel(START[which],LOOK[which])
		day.say("白门框前，点「带球」起步。" if which==FOOT else "篮球在脚边，点「运球」接球。",2.75)

func pack()->void:
	reset()
	ui.close()
	day.say("器材放回了原处。",2.15)

func save_state()->void:
	wrote_save=false
	if OS.get_name()!="Android" and OS.get_environment("DUSK151_SAVE_TEST")!="yes":return
	var f:=ConfigFile.new()
	f.set_value("court","v",1)
	f.set_value("court","exercise",exercise_total)
	f.set_value("court","visits",echo_total)
	for k in 2:
		f.set_value("court","hits"+str(k),hits[k])
		f.set_value("court","turns"+str(k),attempts[k])
	if Ball.valid_path(remembered,history):
		f.set_value("echo","type",remembered)
		f.set_value("echo","made",remembered_goal)
		f.set_value("echo","flight",history)
	wrote_save=f.save(SAVE)==OK

func safe_number(f:ConfigFile,k:String)->int:
	var v:Variant=f.get_value("court",k,0)
	return clampi(v,0,999999) if v is int else 0

func restore_state()->void:
	if OS.get_name()!="Android" and OS.get_environment("DUSK151_SAVE_TEST")!="yes":return
	var f:=ConfigFile.new()
	if f.load(SAVE)!=OK or f.get_value("court","v",0)!=1:return
	exercise_total=safe_number(f,"exercise")
	echo_total=safe_number(f,"visits")
	for k in 2:
		attempts[k]=safe_number(f,"turns"+str(k))
		hits[k]=mini(attempts[k],safe_number(f,"hits"+str(k)))
	var k:Variant=f.get_value("echo","type",-1)
	var seq:Variant=f.get_value("echo","flight",null)
	if k is int and seq is PackedVector3Array and Ball.valid_path(k,seq):
		remembered=k
		history=seq
		var made:Variant=f.get_value("echo","made",false)
		remembered_goal=made if made is bool else false

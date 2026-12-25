extends Node3D

# After the bell / 铃响以后. Free exploration with repeating fictional school days.
# This module owns no physics bodies, save data or mandatory tasks. Cameos are playful fictional roles.
const Pupil=preload("res://people17/pupil.gd")
const UNIFORM=preload("res://people17/uniform.gdshader")
const MESHES=[preload("res://people17/fringe.res"),preload("res://people17/ribbon.res"),preload("res://people17/distance.res"),preload("res://people17/fringe.res"),preload("res://people17/ribbon.res"),preload("res://people17/distance.res")]
const Flock=preload("res://people17/flock.gd")
var birds:Flock
var quip:=0
var oracle:=0
const FEATURED_B:=[
 "笔记同学：吾乃神。你们地球的满分，怎么还有上限？",
 "笔记同学：吾乃神。老师说我跳步了，可我真的只走了一步。",
 "笔记同学：我在母星也排第一。我们星球就我一个考生。",
 "笔记同学：神也要交作业。借我一支黑笔。"]
const FEATURED_A:=[
 "值日同学：老师说这题送分。我等了半节课，还没送来。",
 "值日同学：你也听见咯咯声了？我以为是我肚子。",
 "值日同学：我把答案写在草稿纸上，草稿写在答题卡上了。",
 "值日同学：刚刚那只鸡跑得太快，我喊了声同学，它居然回头了。",
 "值日同学：我没发呆。我在等脑子加载。"]
const TIMES:=[420.,690.,780.,1050.,1140.,1300.,1860.]
const PHASES:=["morning","day","afternoon","dusk","night","after_study"]
const SPAN:=[240.,300.,420.,240.,300.,180.]
const QUOTA:=[1,12,18,24]
const HELLO:=[
	"早啊。风把最后一排的窗帘吹成了一面帆。",
	"今天太阳好大，书翻着翻着就有点困。",
	"一会儿去操场吗？刚才有只猫趴在球门底下。",
	"今天的粉笔特别脆，我刚写了个横就断了。",
	"我带了两个橘子，整个书包都是橘子味。",
	"你闻到了吗？楼下那棵树又开花了。",
	"别笑，我也没睡醒。早上差点走错教室。"]
const MEAL:=[
	"今天的汤里有番茄，酸酸的，正好。",
	"楼上球一落地，我碗里的汤就动一下。",
	"食堂靠窗那排最凉快。",
	"我还以为要排半天，今天出乎意料地快。",
	"听，勺子碰碗的声音跟下课铃有点像。"]
const STREET:=[
	"油锅一响，隔着校门都闻得到。",
	"这碗冷粉拌得刚好，不算太辣。",
	"杯子里的冰块还在响呢。",
	"我刚来，你也来买吃的啊？"]
const NIGHT:=[
	"嘘，风把隔壁班的门吹响了。",
	"楼下只剩我们那辆自行车了。",
	"窗玻璃里有两间教室。看久了还挺怪的。",
	"我刚写完最后一行，再坐一会儿。"]
const GOING:=[
	"我先走啦，明天见。",
	"等我系一下鞋带，你先走。",
	"刚才下楼，书包拉链响了一路。",
	"今天的云有点像操场那边的看台。"]
var greet_wait:=0.
var greet_id:=-1
var g:Node3D
var day:Node
var phase:="morning"
var slot:=0
var density:=1
var day_index:=1
var minute_of_day:=420.
var suspended:=false
var roster:Array=[]
var batches:Array[MultiMesh]=[]
var material:ShaderMaterial
var focus:Pupil
var live_clock:=false
var observed_day:=-1
var observed_minute:=-1.
var prev_at:=Vector3(9999.,9999.,9999.)
var timer:=0.
var revision:=0
var active_count:=0
var shown_count:=0
var redraws:=0
var total_visible:=0
var _near_moving:=false
var _loaded:=false
var _suppress:=false

func install(host:Node3D)->void:
	if _loaded:return
	_loaded=true
	g=host
	day=host.get("day16")
	live_clock=is_instance_valid(day) and ("day_index" in day) and ("minute_of_day" in day)
	material=ShaderMaterial.new()
	material.shader=UNIFORM
	for i in MESHES.size():
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		# Keep the separate vertex colour stream, including rig labels in alpha.
		mm.use_colors=RenderingServer.get_current_rendering_method()=="gl_compatibility"
		mm.mesh=MESHES[i]
		mm.instance_count=1 if i>=3 else 72
		if mm.use_colors:
			for _white17 in mm.instance_count:mm.set_instance_color(_white17,Color.WHITE)
		mm.visible_instance_count=0
		batches.append(mm)
		var node:=MultiMeshInstance3D.new()
		node.name=["Fringe","Ribbon","AcrossTheYard","FeaturedA","FeaturedB","FeaturedC"][i]
		node.multimesh=mm
		node.material_override=material
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin=.7
		add_child(node)
	for w in 3:
		for i in 24:roster.append(Pupil.new(w,i))
	# The existing first seat has one unique actor at every density.
	for k in [0,24,48]:roster[k].arrival_until=0.
	birds=Flock.new()
	add_child(birds)
	birds.spawn(1,Vector3(205.3485,7.98,-60.18))
	_refresh(true)
	set_process(true)

func set_suspended(value:bool)->void:
	suspended=value
	focus=null
	if not _loaded:return
	# The pause menu keeps a frozen scene behind it. Hide the entire cast
	# in the legacy story rather than leaking day pupils into another scene.
	_suppress=value and ("dusk" in g) and is_instance_valid(g.dusk) and g.dusk.active
	visible=not _suppress and slot<5
	set_process(not value and slot<5)
	if not value:_refresh(true)

func set_density(index:int)->void:
	var prev:=density
	density=clampi(index,0,3)
	if not _loaded:return
	if density>prev:
		for p:Pupil in roster:
			if p.ordinal>=QUOTA[prev] and p.ordinal<QUOTA[density]:p.guard_new=true
	focus=null
	_refresh(true)

func set_phase(next:String)->void:
	var idx:=PHASES.find(next)
	if idx<0:return
	focus=null
	phase=next
	slot=idx
	if not _loaded:return
	var real_minute:=float(day.minute_of_day) if live_clock else -1.
	# A phase-only fixture may omit the calendar. Give it a representative
	# scene; a host clock always wins when its labels match.
	if real_minute>=0. and _period(real_minute)==idx:
		set_clock(int(day.day_index),real_minute,true)
	else:
		set_clock(day_index,(TIMES[idx]+TIMES[idx+1])*.5,true)

func _period(minute:float)->int:
	for i in 5:
		if minute>=TIMES[i] and minute<TIMES[i+1]:return i
	return 5

func set_clock(index:int,minute:float,forced:bool=false)->void:
	if not is_finite(minute):return
	var prev:=slot
	var old:=day_index
	day_index=maxi(1,index)
	minute_of_day=fposmod(minute,1440.)
	slot=_period(minute_of_day)
	phase=PHASES[slot]
	if not _loaded:return
	if forced or prev!=slot or old!=day_index:
		focus=null
		greet_wait=0.
		greet_id=-1
		material.set_shader_parameter("hello",0.)
		revision+=1
		set_process(not suspended and slot<5)
		visible=slot<5 and not _suppress
		_refresh(true)
	elif not suspended and not live_clock:_refresh(false)

func _sec()->float:
	var at:=minute_of_day
	if at<420.:at+=1440.
	return clampf((at-TIMES[slot])/(TIMES[slot+1]-TIMES[slot]),0.,1.)*float(SPAN[slot])

func _clear()->void:
	for mm in batches:mm.visible_instance_count=0
	for p:Pupil in roster:
		p.eligible=false
		p.opacity=0.
		p.place=Pupil.LEFT
	active_count=0
	shown_count=0
	total_visible=0
	focus=null

func _position()->Vector3:
	if is_instance_valid(g) and ("player" in g) and is_instance_valid(g.player):
		return g.player.global_position
	return Vector3(205.3485,8.065,-60.18)

func _refresh(force:bool)->void:
	if not _loaded:return
	if slot==5:
		_clear()
		return
	var at:=_position()
	var secs:=_sec()
	var limit:int=QUOTA[density]
	var count:=[0,0,0,0,0,0]
	active_count=0
	total_visible=0
	_near_moving=false
	var changed_clock:=force or observed_day!=day_index or absf(observed_minute-minute_of_day)>.0000001
	observed_day=day_index
	observed_minute=minute_of_day
	prev_at=at
	redraws+=1
	if changed_clock:material.set_shader_parameter("breath",secs)
	for p:Pupil in roster:
		var include:=p.ordinal<limit
		if not include:
			p.eligible=false
			continue
		if changed_clock or not p.eligible:
			# Off-screen walkers are deterministic; defer their resample by at
			# most 0.23 simulated seconds. A warp or crossing always refreshes.
			if force or not p.eligible or p.position.distance_squared_to(at)<116.*116. or absf(p.clock_span-secs)>=.23:
				p.sample(day_index,slot,secs)
		p.eligible=true
		if p.place==Pupil.LEFT:continue
		active_count+=1
		var delta:=p.position-at
		var reach:=delta.length_squared()
		if p.guard_new:
			if reach<2.45*2.45:continue
			p.guard_new=false
		if reach>=112.*112. or p.opacity<=.002:continue
		var keep:=p.opacity*(1.-smoothstep(91.*91.,112.*112.,reach))
		# No collision bodies: mobile controls always pass. Limit close
		# intersections with the player in a narrow lane by local dithering.
		if absf(delta.y)<1.62:
			var gap:=Vector2(delta.x,delta.z).length()
			if gap<.70:
				keep*=smoothstep(.24,.67,gap)
				_near_moving=true
		if keep<=.002:continue
		var group:=3+p.wing if p.ordinal==0 else (p.pose if reach<17.5*17.5 else 2)
		if p.stride>=0. and reach<34.*34.:_near_moving=true
		var mm:=batches[group]
		var nth:int=count[group]
		var scale_y:=lerpf(p.height,1.,p.seated*.63)
		var basis:=Basis(Vector3.UP,p.yaw).scaled_local(Vector3(.94+p.seed*.08,scale_y,.97+p.seed*.07))
		mm.set_instance_transform(nth,Transform3D(basis,p.position))
		mm.set_instance_custom_data(nth,Color(p.stride,p.seated+(2. if p.place==Pupil.DINING else 0.),p.seed+(4.*(1+p.wing) if p.ordinal==0 else 0.)+(2. if p.identity==greet_id and greet_wait>1.4 else 0.),keep))
		count[group]+=1
		total_visible+=1
	for j in MESHES.size():batches[j].visible_instance_count=count[j]
	shown_count=total_visible

func _process(dt:float)->void:
	if suspended or not _loaded or slot>=5:return
	birds.update_flock(minf(.066,dt),_position())
	if greet_wait>0.:
		greet_wait=maxf(0.,greet_wait-dt)
		material.set_shader_parameter("hello",sin(PI*clampf((2.35-greet_wait)/.95,0.,1.)))
		if greet_id>=0 and greet_wait<=1.4:
			greet_id=-1
			_refresh(false)
	if live_clock:
		var m:=float(day.minute_of_day)
		if int(day.day_index)!=day_index or _period(m)!=slot:
			set_clock(int(day.day_index),m,true)
			return
		minute_of_day=m
	timer-=dt
	var moved:=prev_at.distance_squared_to(_position())
	if timer>0. and moved<.25:return
	if moved<.001 and observed_minute==minute_of_day and observed_day==day_index:return
	timer=0. if _near_moving else .087
	_refresh(false)

func _clear_view(at:Vector3,target:Vector3)->bool:
	if not is_inside_tree() or not is_instance_valid(get_world_3d()):return true
	var q:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.51,target)
	if g.player is CollisionObject3D:q.exclude=[g.player.get_rid()]
	var state:=get_world_3d().direct_space_state
	return state.intersect_ray(q).is_empty()

func prompt(at:Vector3)->String:
	focus=null
	if suspended or slot>=5 or not _loaded or not visible:return ""
	birds.focus_id=-1
	if birds.near_id>=0 and birds.near_id<birds.flock.size():
		var bird:Vector3=birds.flock[birds.near_id].pos+Vector3.UP*.32
		var cam:Camera3D=g.player.cam if "cam" in g.player else null
		if (cam==null or (bird-cam.global_position).normalized().dot(-cam.global_basis.z)>.68) and _clear_view(at,bird):
			birds.focus_id=birds.near_id
			return "喊小公鸡"
	var closest:=2.05*2.05
	var featured:=false
	var camera:Camera3D=null
	if is_instance_valid(g.player) and "cam" in g.player:camera=g.player.cam
	for p:Pupil in roster:
		if not p.eligible or p.guard_new or p.place==Pupil.LEFT or p.opacity<.8:continue
		var delta:=p.position-at
		var d:=delta.length_squared()
		if d<.245 or d>=2.05*2.05 or absf(delta.y)>1.0:continue
		if featured and p.ordinal!=0:continue
		if (featured or p.ordinal!=0) and d>=closest:continue
		var face:=p.position+Vector3.UP*(1.51-p.seated*.40)
		if is_instance_valid(camera):
			var ray:=face-camera.global_position
			if ray.normalized().dot(-camera.global_basis.z)<.19:continue
		if not _clear_view(at,face):continue
		focus=p
		featured=p.ordinal==0
		closest=d
	if not is_instance_valid(focus):return ""
	if focus.ordinal==0:return ["喊值日同学","问笔记同学","请竞赛同学讲题"][focus.wing]
	return "打个招呼"

func _sentence(p:Pupil)->String:
	# Pure flavour only. No cards, tracked choices, inventory or modal state.
	if p.identity==24:
		var line:String=FEATURED_B[oracle%FEATURED_B.size()]
		oracle+=1
		return line
	if p.identity==0:
		if p.place==Pupil.DINING:return "值日同学：我就盛了一碗。上面这碗是分母。"
		if p.place==Pupil.MARKET:return "值日同学：我说微辣，老板说相信我。我现在不信了。"
		if p.place==Pupil.PASSING:return "值日同学：我在追小公鸡。等会儿，我追的是哪一只？"
		var line:String=FEATURED_A[quip%FEATURED_A.size()]
		quip+=1
		return line
	var k:=(day_index-1)%7
	var who:=p.identity*5+p.wing*2
	if p.place==Pupil.MARKET:return STREET[(k+who)%STREET.size()]
	if p.place==Pupil.DINING:
		if slot==3:return "晚上这顿，我喜欢坐在亮着灯的那一边。"
		return MEAL[(k+who+p.ordinal)%MEAL.size()]
	if p.place==Pupil.PASSING or p.place==Pupil.GATE:
		if slot==0:return "早啊。今天赶得上第一遍铃。"
		if slot==1:return "去后门吗？我也往那边走。" if (p.ordinal+k+1+p.wing)%2==0 else "食堂那边都飘出饭香了。"
		if slot==3 and p.wing==0:return "我还得回来上晚自习呢。"
		return GOING[(k+who)%GOING.size()]
	if slot==4:return NIGHT[(k+who)%NIGHT.size()]
	if slot!=0 and (k+who+slot)%HELLO.size()==0:return "风把最后一排的窗帘吹成了一面帆。"
	return HELLO[(k+who+slot)%HELLO.size()]

func interact()->void:
	if suspended or slot>=5:return
	if is_instance_valid(birds) and birds.focus_id>=0:
		if prompt(_position())=="喊小公鸡":
			var msg:=birds.shout()
			if is_instance_valid(day):day.sound(birds.voice(),birds.flock[birds.focus_id].pos+Vector3.UP*.34,msg,3.25,-5.)
		return
	if not is_instance_valid(focus):return
	var chosen:=focus
	if prompt(_position()).is_empty() or chosen!=focus:return
	if focus.identity==48 and is_instance_valid(day):
		day.math17()
		return
	if greet_wait>0.:return
	greet_wait=2.35
	greet_id=focus.identity
	_refresh(false)
	var words:=_sentence(focus)
	if is_instance_valid(day) and day.has_method("say"):
		day.say(words,3.55)
	elif g.has_method("show_tip"):
		g.show_tip(words,3550)

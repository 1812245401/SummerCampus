extends Node
# A small common shell for independent, opt-in day events. It uses the same
# touch dispatch, blocking, font and safe-area panel as the frozen prologue.
# A module receives no PA bus, device settings, internet or real-world data.
const SLOTS=[
	{"id":"week","script":"res://week17.gd","label":"门边留言","origin":Vector2(182,-37),"radius":121.},
	{"id":"paper","script":"res://books17.gd","label":"班刊","origin":Vector2(156,-22),"radius":105.},
	{"id":"lift","script":"res://lift16.gd","label":"电梯","origin":Vector2(192,-30),"radius":70.},
	{"id":"wishes","script":"res://wall17.gd","label":"愿望墙","origin":Vector2(101,-22),"radius":78.},
	{"id":"lunch","script":"res://stalls17.gd","label":"食堂","origin":Vector2(109,-142),"radius":99.},
	{"id":"sports","script":"res://play17.gd","label":"操场","origin":Vector2(-4,-21),"radius":116.},
	{"id":"computer","script":"res://computer_visit17.gd","label":"信息教室","origin":Vector2(143,-111),"radius":36.},
	{"id":"terrace","script":"res://terrace17.gd","label":"羽毛球","origin":Vector2(122,-17),"radius":18.},
	{"id":"principal","script":"res://admin_room17.gd","label":"校长室","origin":Vector2(154.4,-110.25),"radius":13.},
	{"id":"staff_side","script":"res://staff_room17.gd","label":"侧院","origin":Vector2(107,-55),"radius":25.},
	{"id":"listening","script":"res://visit_audio17.gd","label":"教具","origin":Vector2(137,-119),"radius":17.5},
	{"id":"class_switch","script":"res://art178/room_switch.gd","label":"教室开关","origin":Vector2(130,-70),"radius":255.},
	{"id":"people","script":"res://people17.gd","label":"校园","origin":Vector2(130,-70),"radius":255.},

]
const PERIOD=["morning","day","afternoon","dusk","night","after_study"]
const MOMENT=["早晨","中午","下午","傍晚","夜间","晚自习后"]
const GREETING=["走廊里有一块格外亮的晨光。","从球场那边飘来饭香。","窗外有细小的风声。","窗沿变成橙色，走廊的灯提前亮了。","一教楼还亮着灯。","人都走了。只听得见桥上的风。"]
const SUN=[
	["ffd5ab",.88,Vector3(-18,54,0),"beccde",.47,"f2ceac","90a7c8",.95,172.],
	["fff4e0",1.13,Vector3.ZERO,"d4dde2",.44,"ccd4de","83a6cc",1.,212.],
	["ffe2bc",1.04,Vector3(-35,-26,0),"d9d7d1",.415,"d5d9dd","7798c0",1.,195.],
	["ffb684",.87,Vector3(-11,-49,0),"c9b9cc",.37,"f6ae87","676794",.82,148.],
	["adc9ef",.325,Vector3(-56,-57,0),"a7bee1",.36,"757d9c","11203e",.53,108.],
	["9baeda",.204,Vector3(-48,-63,0),"9aa7ce",.315,"667088","080f22",.36,92.]]
var g:Node3D
var ui:Node
var books:Button
var use:Button
var subtitles:Label
var modules:Dictionary={}
var held:Dictionary={}
var actors:Array[AudioStreamPlayer3D]=[]
var channel:=0
var phase:="morning"
var day_index:=1
var minute_of_day:=420.
var phase_progress:=0.
var calendar:Node
var vanilla:Environment
var sunshine:Dictionary={}
var near_light:Dictionary={}
var current_layer:Environment
var candidates:Array=[]
var selected:=""
var ticker:=0.
var active_guard:=false
var time_left:=0.
var phase_revision:=0
var hot_look:=false
var paused_hint:=false
var has_return:=false
var bookmark:Dictionary={}
var diary_row:HBoxContainer
var tone:Node
var atmos:Node
var dining:Node3D

func install(host:Node3D)->void:
	g=host
	ui=g.dusk
	vanilla=g.env
	sunshine={"light_color":g.sun.light_color,"light_energy":g.sun.light_energy,"rotation_degrees":g.sun.rotation_degrees}
	for obj in g.site14.floor_light.get_children():
		if obj is Light3D:near_light[obj]=[obj.light_color,obj.light_energy]
	books=ui.btn(ui.hud,"DayBook","菜单",journal,145.,false)
	books.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	use=ui.btn(ui.hud,"DayUse","查看",interact,192.,true)
	use.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	use.hide()
	subtitles=g.small("",24,ui.INK)
	subtitles.name="DayLine"
	subtitles.mouse_filter=Control.MOUSE_FILTER_IGNORE
	subtitles.add_theme_font_override("font",ui.heading_font)
	subtitles.add_theme_stylebox_override("normal",g.style(Color("111920e6"),Color("b58f6644"),10))
	subtitles.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	subtitles.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	subtitles.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	ui.hud.add_child(subtitles)
	subtitles.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	subtitles.hide()
	ui.root_ui.resized.connect(arrange)
	arrange()
	arrange.call_deferred()
	for i in 3:
		var s:=AudioStreamPlayer3D.new()
		s.name="DayFoley"+str(i)
		s.unit_size=3.55
		s.max_distance=24.
		s.attenuation_filter_cutoff_hz=6700.
		s.attenuation_filter_db=-12.
		g.add_child(s)
		actors.append(s)
	for d:Dictionary in SLOTS:
		if not ResourceLoader.exists(d.script):continue
		var script:=load(d.script) as GDScript
		if script==null or not script.can_instantiate():
			push_error("Cannot load "+str(d.id))
			continue
		var part=script.new()
		if not part is Node or not part.has_method("install") or not part.has_method("prompt") or not part.has_method("interact"):
			push_error("Day interface "+str(d.id))
			if part is Node:part.free()
			continue
		modules[d.id]=part
		part.name="AtSchool_"+str(d.id)
		g.add_child(part)
		part.install(g)
		if g.has_method("record_boot16"):g.record_boot16("place_"+d.id)
		if part.has_method("set_density"):part.set_density(ui.density)
		if part.has_method("set_phase"):part.set_phase(phase)
		if part.has_method("set_suspended"):part.set_suspended(false)
		held[d.id]=false
	tone=preload("res://daytone16.gd").new()
	tone.name="AirAndFootsteps"
	add_child(tone)
	tone.install(self)
	atmos=preload("res://interval17.gd").new()
	add_child(atmos)
	atmos.install(self)
	if ResourceLoader.exists("res://dining_hours17.gd"):
		dining=load("res://dining_hours17.gd").new()
		g.add_child(dining)
		dining.install(g)
		dining.set_phase(phase)
	calendar=preload("res://calendar17.gd").new()
	add_child(calendar)
	calendar.install(self)
	print("DAY16 READY ",modules.keys()," time=",phase)

func arrange()->void:
	if not is_instance_valid(books):return
	var w:float=ui.root_ui.size.x
	books.offset_right=-24.
	books.offset_top=22.
	books.offset_left=-172.
	books.offset_bottom=books.offset_top+67.
	use.offset_top=-312. if w<900. else -273.
	use.offset_bottom=use.offset_top+72.
	use.offset_left=-121.
	use.offset_right=121.
	var span:=clampf((w-432.)*.5,166.,466.)
	subtitles.offset_left=-span
	subtitles.offset_right=span
	subtitles.offset_top=-421. if w<900. else -185.
	subtitles.offset_bottom=subtitles.offset_top+86.

func say(text:String,duration:float=3.6)->void:
	if ui.active or text.is_empty():return
	time_left=duration
	subtitles.text=text
	subtitles.visible=ui.captions and not ui.modal
	if ui.captions:g.tips.hide()

func cue(key:String,p:Vector3,subtitle:String,duration:float=3.6,db:float=-2.)->void:
	if not ui.world.SOUNDS.has(key):return
	sound(ui.world.SOUNDS[key],p,subtitle,duration,db)

func sound(stream:AudioStream,p:Vector3,subtitle:String,duration:float=3.6,db:float=-2.)->void:
	if ui.active:return
	if not subtitle.is_empty():say(subtitle,duration)
	if ui.volume==0 or not stream:return
	var s:AudioStreamPlayer3D=actors[channel]
	channel=(channel+1)%actors.size()
	s.stop()
	s.stream=stream
	s.position=p
	s.volume_db=clampf(db+(-5. if ui.volume==1 else 0.),-65.,.0)
	s.play()

func zone_time(part:String,t:String)->String:
	if part in ["listening","people","computer","terrace","staff_side","principal"]:return t
	if part=="lunch":return "day" if t in ["day","dusk"] else ("morning" if t=="morning" else ("dusk" if t=="afternoon" else "night"))
	if t=="afternoon":return "day"
	if t=="after_study":return "night"
	return t
func set_phase(next:String,caption:bool=true,jump_time:bool=true)->void:
	if ui.active or not next in PERIOD:return
	if jump_time and is_instance_valid(calendar):calendar.jump(next)
	var idx:=PERIOD.find(next)
	var sky:Environment=vanilla
	for key in sunshine:g.sun.set(key,sunshine[key])
	for o in near_light:
		var ol=o as Light3D
		ol.light_color=near_light[o][0]
		ol.light_energy=near_light[o][1]
	if next!="day":
		var p:Array=SUN[idx]
		sky=vanilla.duplicate(false)
		var a:=Sky.new()
		var m:=ProceduralSkyMaterial.new()
		m.sky_top_color=Color(p[6])
		m.sky_horizon_color=Color(p[5])
		m.ground_horizon_color=Color(p[5]).darkened(.048)
		m.ground_bottom_color=Color("444a61")
		m.sun_angle_max=6.
		m.sun_curve=.11
		m.sky_curve=.31
		a.sky_material=m
		sky.sky=a
		sky.fog_enabled=true
		sky.fog_mode=Environment.FOG_MODE_DEPTH
		sky.fog_sky_affect=.62
		sky.fog_depth_begin=8.
		sky.fog_depth_curve=1.19
		sky.fog_depth_end=p[8]
		sky.fog_density=.82
		sky.fog_light_color=Color(p[5]).lerp(Color(p[6]),.37)
		sky.fog_light_energy=.38 if idx>=4 else .71
		sky.ambient_light_color=Color(p[3])
		sky.ambient_light_energy=p[4]
		sky.background_energy_multiplier=p[7]
		sky.tonemap_exposure=1.115 if idx>=4 else 1.055
		g.sun.light_color=Color(p[0])
		g.sun.light_energy=p[1]
		g.sun.rotation_degrees=p[2]
		for o in near_light:
			var ol=o as Light3D
			ol.light_energy=near_light[o][1]*(.72 if idx>=4 else .91)
			ol.light_color=Color("ffe2af") if ol is SpotLight3D else Color("94afda")
	current_layer=sky
	g.env=sky
	for item in g.get_children():
		if item is WorldEnvironment:item.environment=sky
	if phase!=next:phase_revision+=1
	phase=next
	if is_instance_valid(g.site14.distant17):g.site14.distant17.set_phase(phase)
	for name17 in modules:
		var part:Node=modules[name17]
		var mapped:=zone_time(name17,phase)
		if part.has_method("set_phase"):part.set_phase(mapped)
	if is_instance_valid(atmos):atmos.changed()
	if is_instance_valid(dining):dining.set_phase(phase)
	if is_instance_valid(calendar):
		calendar.sync(jump_time)
		if jump_time:calendar.checkpoint()
	books.text="菜单"
	if caption:say(GREETING[idx],3.75)
	ticker=0.

func choose_period(which:int)->void:
	if ui.active or which<0 or which>=PERIOD.size():return
	ui.close()
	set_phase(PERIOD[which])

const STOPS:=[
	["一教楼",Vector3(165.6,8.065,-59.56),Vector3(181.,9.51,-58.47)],
	["二教楼",Vector3(127.7885,11.91,-31.12),Vector3(127.7885,13.45,-23.90)],
	["三教楼",Vector3(75.7885,4.217,-.72),Vector3(75.7885,5.68,3.1)],
	["连桥",Vector3(175,15.76,-38),Vector3(175,17.3,-28)],
	["校门",Vector3(255.5,.19,-32.2),Vector3(255.583,3.288,-25.471)],
	["后门",Vector3(148.,.14,-148.4),Vector3(148.,4.256,-160.)],
	["食堂",Vector3(105.04,1.61,-73.42),Vector3(103.80,9.48,-98.30)],
	["艺术中心",Vector3(205.5,.15,-70.45),Vector3(223.4,3.45,-78.1)],
	["运动场",Vector3(.8,.14,-37.57),Vector3(0.,-.35,-50.70)],
	["篮球场",Vector3(37.,.16,-103.24),Vector3(37.,2.88,-97.125)],
	["宿舍楼",Vector3(16.,.063,-125.7),Vector3(16.,4.09,-130.05)],
	["实验楼",Vector3(207.,.196,-118.47),Vector3(207.,4.35,-128.16)],
	["综合楼",Vector3(148.,.062,-138.6),Vector3(148.,10.3,-126.)],
	["我的教室",Vector3(205.3485,8.065,-60.18),Vector3(205.3485,10.35,-56.8)],
	["信息教室",Vector3(147.63,4.456,-110.254),Vector3(142.4,5.86,-110.254)],
	["活动平台",Vector3(122.,8.055,-28.68),Vector3(122.,9.412,-18.91)]]
const QUALITY:=["流畅","均衡","高清","自动"]
const CROWD:=["只留必要角色","偏少","适中","较多"]

func place(i:int)->void:
	if not ui.modal or ui.screen!="places17" or i<0 or i>=STOPS.size():return
	var spot:Array=STOPS[i]
	travel(spot[1],spot[2])

func to_places()->void:
	ui.page("places17","自由探索   /   校园地图","想去哪里？",831.)
	ui.words("点地点直接过去。飞行可穿墙，落地时自动找站得稳的位置。",23,ui.QUIET)
	var line:HBoxContainer
	for i in STOPS.size():
		if i%4==0:line=ui.row()
		ui.btn(line,"MapPlace"+str(i),STOPS[i][0],place.bind(i),185.)
	ui.hr()
	var nav:HBoxContainer=ui.row()
	ui.btn(nav,"MapBack","返回菜单",journal,179.)
	if has_return:ui.btn(nav,"DayReturn","回原处",go_back,172.)
	ui.btn(nav,"MapClose","继续走",ui.close,172.,true)

func choose_quality(q:int)->void:
	if q<0 or q>=QUALITY.size():return
	g.apply_quality(q)
	ui.quality_setting=q
	ui.save()
	settings()

func choose_people(q:int)->void:
	if q<0 or q>=CROWD.size():return
	ui.density=q
	if modules.has("people"):modules.people.set_density(q)
	ui.save()
	settings()

func settings()->void:
	ui.page("settings17","自由探索","探索设置",861.)
	ui.words("画质",23,ui.GOLD)
	var line:HBoxContainer=ui.row()
	for i in QUALITY.size():
		var selected_q:bool=g.preset_quality==i
		ui.btn(line,"Quality"+str(i),QUALITY[i],choose_quality.bind(i),188.,selected_q)
	if modules.has("people") and modules.people.has_method("set_density"):
		ui.words("校园人数    ·    当班人员保留到下班",23,ui.GOLD)
		line=ui.row()
		for i in CROWD.size():
			ui.btn(line,"Density"+str(i),CROWD[i],choose_people.bind(i),188.,i==ui.density)
	ui.hr()
	line=ui.row()
	ui.btn(line,"DayVolume",["声音：关","声音：轻","声音：正常"][ui.volume],cycle_audio,217.)
	ui.btn(line,"DayCaption","字幕：开" if ui.captions else "字幕：关",cycle_text,188.)
	ui.btn(line,"Monitor17","帧率信息：开" if g.perf_visible else "帧率信息：关",toggle_perf,240.)
	line=ui.row()
	ui.btn(line,"Save17","手动存档",manual,196.,true)
	ui.btn(line,"Tempo17","时间："+calendar.RATES[calendar.speed],cycle_tempo,220.)
	ui.btn(line,"About17","关于",about,150.)
	line=ui.row()
	ui.btn(line,"Cap17","帧率上限："+str(g.ceiling17),flip_cap17,224.)
	ui.btn(line,"SettingBack","返回菜单",journal,197.)
	ui.btn(line,"SettingClose","继续走",ui.close,185.,true)
	line=ui.row()
	ui.btn(line,"ReturnTitle183","保存并返回标题",want_title183,300.)


func want_title183()->void:
	ui.page("exit_game183","自由探索","返回标题？",720.)
	ui.words("先保存此刻的探索进度，再回到标题。",24,ui.QUIET)
	var line:HBoxContainer=ui.row()
	ui.btn(line,"TitleCommit183","保存并返回",leave_title183,239.,true)
	ui.btn(line,"TitleCancel183","返回设置",settings,205.)

func leave_title183()->void:
	if not calendar.checkpoint(true):
		ui.words("暂未能保存，仍保留当前探索。",23,ui.GOLD)
		return
	var result:=get_tree().change_scene_to_file("res://title183.tscn")
	if result!=OK:ui.words("未能打开标题，存档已保留。",23,ui.GOLD)

func flip_cap17()->void:
	g.set_ceiling17(60 if g.ceiling17==30 else 30)
	calendar.checkpoint()
	settings()
func manual()->void:
	var okay:bool=calendar.checkpoint(true)
	var b:=ui.journal_panel.find_child("Save17",true,false) as Button
	if b:b.text="已存档" if okay else "未能保存"
func cycle_tempo()->void:
	calendar.speed=(calendar.speed+1)%4
	calendar.checkpoint()
	settings()
func about()->void:
	ui.page("about17","晴川校园    /    自由探索","关于这座校园",847.)
	ui.words("参考校园的影像与回忆创作。空间比例、教室陈设、纸上笔迹和人物有设计成分，不是实测地图。",25)
	ui.words("这里的作息是游戏设定。正常速度约 28 分钟走过一天，关闭后时间不会前进。飞行时存档，重开在上次安全站立处。",22,ui.QUIET)
	ui.words("地理参考 © OpenStreetMap contributors\nopenstreetmap.org/copyright    ·    ODbL",22,ui.QUIET)
	ui.words("Godot Engine    ·    godotengine.org/license",22,ui.QUIET)
	var row:HBoxContainer=ui.row()
	ui.btn(row,"Licence17","引擎许可",licence,200.)
	ui.btn(row,"AboutBack","返回设置",settings,190.)
	ui.btn(row,"AboutClose","继续走",ui.close,190.,true)

func licence()->void:
	ui.page("licence17","Godot Engine","",986.)
	ui.words(Engine.get_license_text(),18,ui.QUIET)
	var nav:HBoxContainer=ui.row()
	ui.btn(nav,"LicenceBack","返回关于",about,198.)
	ui.btn(nav,"LicenceClose","继续走",ui.close,180.,true)

func toggle_perf()->void:
	g.motion_action_13("perf")
	settings()

func journal()->void:
	if ui.active or ui.screen=="lift16_ride":return
	ui.page("day16","晴川校园   0.18.3 测试   ·   "+calendar.stamp()+"  /  "+MOMENT[PERIOD.find(phase)],calendar.label(),846.)
	ui.words("选一个时段留在原地，或休息到第二天。打开菜单时，时间暂停。",22,ui.QUIET)
	var clock:HBoxContainer=ui.row()
	for i in PERIOD.size():
		var b:Button=ui.btn(clock,"DayPhase"+str(i),MOMENT[i],choose_period.bind(i),124.,PERIOD[i]==phase)
		b.disabled=PERIOD[i]==phase
	ui.hr()
	var line:HBoxContainer=ui.row()
	ui.btn(line,"Places17","校园地图",to_places,234.,true)
	ui.btn(line,"Audio17","设置与存档",settings,224.)
	if has_return:ui.btn(line,"DayReturn","回原处",go_back,185.)
	ui.words("左边移动，右边滑动转头。靠近可看的东西时，屏幕下方会出现按钮。",22,ui.QUIET)
	line=ui.row()
	ui.btn(line,"DayClose","继续探索",ui.close,224.,true)
	ui.btn(line,"NextDay17","休息到明早",calendar.rest,216.)
	if modules.has("people"):ui.btn(line,"Fun17","校园彩蛋",fun17,216.)

func fun17()->void:
	if not modules.has("people"):return
	var cast=modules.people
	var flock=cast.birds
	ui.page("fun17","自由探索   /   趣味角色","校园彩蛋",846.)
	ui.words("角色    ·    上课时去找他们，其他时段会离开座位",23,ui.GOLD)
	var line:HBoxContainer=ui.row()
	ui.btn(line,"FindDuty183","去找值日同学",visit17.bind(0),226.,true).disabled=cast.roster[0].place!=0
	ui.btn(line,"Rank17","学校排名",ranking17,208.)
	ui.btn(line,"FindMath183","去找竞赛同学",visit17.bind(2),226.).disabled=cast.roster[48].place!=0
	ui.hr()
	ui.words("小公鸡小公鸡    ·    "+str(flock.flock.size())+" / "+str(flock.CAP),24,ui.GOLD)
	line=ui.row()
	var awake:bool=cast.slot!=5
	for choice in [[1,"来一只"],[8,"再来一群  +8"],[0,"收回鸡群"]]:
		var b:Button=ui.btn(line,"Birds"+str(choice[0]),choice[1],change_birds17.bind(choice[0]),218.,choice[0]==8)
		b.disabled=(choice[0]>0 and (not awake or flock.flock.size()>=flock.CAP)) or (choice[0]==0 and flock.flock.is_empty())
	ui.words("鸡群沿附近的路跑。靠近低头看，喊一声试试。散场后休息。" if awake else "鸡群睡着了，休息到明早再叫它们吧。",21,ui.QUIET)
	line=ui.row()
	ui.btn(line,"FunBack","返回菜单",journal,215.)
	ui.btn(line,"FunClose","继续探索",ui.close,215.,true)

func change_birds17(n:int)->void:
	if ui.screen!="fun17":return
	var flock=modules.people.birds
	if n==0:flock.clear_all()
	elif modules.people.slot<5:flock.spawn(n,g.player.global_position)
	fun17()

func ranking17()->void:
	ui.page("rank17","校园彩蛋   /   虚构榜单","学校排名",812.)
	ui.words("全校第一    笔记同学",38,ui.GOLD)
	ui.words("星际交换生   ·   来自地球以外",24)
	ui.words("“吾乃神。最后一道题我口算的，过程写在另一颗星球上了。”",24,ui.QUIET)
	ui.hr()
	var line:HBoxContainer=ui.row()
	var here:bool=modules.people.roster[24].place==0
	ui.btn(line,"FindNotes183","去找榜首" if here else "已离座",visit17.bind(1),224.,true).disabled=not here
	ui.btn(line,"RankBack","返回彩蛋",fun17,205.)
	ui.btn(line,"RankClose","继续探索",ui.close,205.)

func visit17(which:int)->void:
	if not ui.screen in ["fun17","rank17"] or which<0 or which>2:return
	var who=modules.people.roster[which*24]
	if who.place!=0:return
	var feet:Vector3=[Vector3(208.07,8.03,-50.875),Vector3(143.94,.33,-19.282),Vector3(94.19,.33,10.718)][which]
	travel(feet,who.position+Vector3.UP*1.15)

var tutor:=preload("res://people17/tutor.gd").new()
func math17()->void:
	tutor.open(self)

func cycle_audio()->void:
	ui.volume=(int(ui.volume)+1)%3
	ui.world.set_level(ui.volume)
	if ui.volume==0:
		for s in actors:s.stop()
	ui.save()
	settings()
func cycle_text()->void:
	ui.captions=not ui.captions
	ui.save()
	settings()

func clear_travel_hints()->void:
	for m in modules.values():
		if m.has_method("before_travel"):m.before_travel()
	g.tip_until=0
	g.tips.hide()
	time_left=0.
	if is_instance_valid(tone):tone.relocate()
	if is_instance_valid(atmos):atmos.relocated()
	subtitles.hide()
	selected=""
	use.hide()
	for s in actors:s.stop()
func travel(to:Vector3,look:Vector3)->void:
	# Travel only by directly selecting a destination in the map menu.
	# Preserve one exact position and flight settings until returning.
	if ui.active:return
	if not has_return:
		bookmark={"pos":g.player.global_position,"yaw":g.player.yaw,"pitch":g.player.pitch,"flight":g.player.flying,"land":g.player.landing,"run":g.player.run_latched_13,"safe":g.player.last_safe}
		has_return=true
	ui.close()
	clear_travel_hints()
	g.player.seek(to,look)
	calendar.checkpoint()
	g.site14.refresh(g,g.player.global_position)
	g.mode_labels()
	ticker=0.
func go_back()->void:
	if ui.active or not has_return:return
	var p:Vector3=bookmark.pos
	ui.close()
	clear_travel_hints()
	if modules.has("lift"):modules.lift.restore_bookmark(p)
	g.player.seek(p,p+Vector3(0,1.6,-1.),bookmark.flight)
	g.player.yaw=bookmark.yaw
	g.player.pitch=bookmark.pitch
	g.player.last_safe=bookmark.safe
	g.player.landing=bookmark.land
	g.player.run_latched_13=bookmark.run
	g.player.apply_look()
	g.site14.refresh(g,p)
	g.mode_labels()
	has_return=false
	bookmark.clear()
	calendar.checkpoint()
	ticker=0.

func interact()->void:
	if ui.active or ui.modal or g.player.flying or not modules.has(selected):return
	var part=modules[selected]
	var key:String=part.prompt(g.player.global_position)
	if key.is_empty() or key!=use.text:
		use.hide()
		ticker=0.
		return
	part.interact()
	ticker=0.

func _process(delta:float)->void:
	var hidden:bool=ui.active
	books.visible=not hidden
	if hidden and not active_guard:
		time_left=0.
		for s in actors:s.stop()
	# Going directly from the introduction modal into the story leaves
	# "blocked" true in both. Send the reason transition once as well.
	var reason_changed:=active_guard!=hidden
	active_guard=hidden
	var blocked:bool=hidden or ui.modal
	if blocked!=paused_hint or reason_changed:
		paused_hint=blocked
		for key in modules:
			if held[key]==blocked and not reason_changed:continue
			held[key]=blocked
			if modules[key].has_method("set_suspended"):modules[key].set_suspended(blocked)
		ticker=0.
	if blocked:
		use.hide()
		subtitles.hide()
		return
	time_left=maxf(0.,time_left-delta)
	subtitles.visible=bool(ui.captions) and time_left>0.
	if subtitles.visible and g.tips.visible:g.tips.hide()
	if g.player.flying or g.player.locked:
		use.hide()
		return
	ticker-=delta
	if ticker>0.:return
	ticker=.079
	var p:Vector3=g.player.global_position
	var player_xz:=Vector2(p.x,p.z)
	selected=""
	for slot:Dictionary in SLOTS:
		if not modules.has(slot.id) or player_xz.distance_squared_to(slot.origin)>slot.radius*slot.radius:continue
		var part=modules[slot.id]
		var text:String=part.prompt(p)
		if text.is_empty():continue
		selected=slot.id
		use.text=text
		break
	use.visible=not selected.is_empty()

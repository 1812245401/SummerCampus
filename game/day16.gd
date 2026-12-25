extends Node
# A small common shell for independent, opt-in day events. It uses the same
# touch dispatch, blocking, font and safe-area panel as the frozen prologue.
# A module receives no PA bus, device settings, internet or real-world data.
const SLOTS=[
	{"id":"paper","script":"res://paper16.gd","label":"班刊","origin":Vector2(156,-22),"radius":105.},
	{"id":"lift","script":"res://lift16.gd","label":"电梯","origin":Vector2(192,-30),"radius":70.},
	{"id":"wishes","script":"res://wishes16.gd","label":"给明天留句话","origin":Vector2(101,-22),"radius":78.},
	{"id":"lunch","script":"res://lunch16.gd","label":"午饭去哪里","origin":Vector2(109,-142),"radius":99.},
	{"id":"sports","script":"res://sports16.gd","label":"操场上的约定","origin":Vector2(-4,-21),"radius":116.},
	{"id":"lab","script":"res://lab16.gd","label":"空教室的光","origin":Vector2(207,-135),"radius":49.},
	{"id":"computer","script":"res://computer16.gd","label":"机房最后一排","origin":Vector2(16,-141),"radius":57.},
]
const PERIOD=["morning","day","dusk","night"]
const MOMENT=["清晨","午后","黄昏","夜晚"]
const GREETING=["走廊里有一块格外亮的晨光。","窗外有细小的风声。","窗沿变成橙色，走廊的灯提前亮了。","夜色从操场那边漫过来。"]
const SUN=[
	["ffd5ab",.88,Vector3(-18,54,0),"beccde",.47,"f2ceac","90a7c8",.95,172.],
	["fff4e0",1.13,Vector3.ZERO,"d4dde2",.44,"ccd4de","83a6cc",1.,212.],
	["ffb684",.87,Vector3(-11,-49,0),"c9b9cc",.37,"f6ae87","676794",.82,148.],
	["adc9ef",.325,Vector3(-56,-57,0),"a7bee1",.36,"757d9c","11203e",.53,108.]]
var g:Node3D
var ui:Node
var books:Button
var use:Button
var subtitles:Label
var modules:Dictionary={}
var held:Dictionary={}
var actors:Array[AudioStreamPlayer3D]=[]
var channel:=0
var phase:="day"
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

func install(host:Node3D)->void:
	g=host
	ui=g.dusk
	vanilla=g.env
	sunshine={"light_color":g.sun.light_color,"light_energy":g.sun.light_energy,"rotation_degrees":g.sun.rotation_degrees}
	for obj in g.site14.floor_light.get_children():
		if obj is Light3D:near_light[obj]=[obj.light_color,obj.light_energy]
	books=ui.btn(ui.hud,"DayBook","手记",journal,123.,false)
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
		if part.has_method("set_phase"):part.set_phase(phase)
		if part.has_method("set_suspended"):part.set_suspended(false)
		held[d.id]=false
	tone=preload("res://daytone16.gd").new()
	tone.name="AirAndFootsteps"
	add_child(tone)
	tone.install(self)
	print("DAY16 READY ",modules.keys()," time=",phase)

func arrange()->void:
	if not is_instance_valid(books):return
	var w:float=ui.root_ui.size.x
	if w>=1190.:
		books.offset_right=-649.
		books.offset_top=23.
	elif w>=950.:
		books.offset_right=-25.
		books.offset_top=104.
	else:
		books.offset_right=-211.
		books.offset_top=198. if w<690. else 105.
	books.offset_left=books.offset_right-135.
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

func set_phase(next:String,caption:bool=true)->void:
	if ui.active or not next in PERIOD:return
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
		sky.fog_light_energy=.38 if idx==3 else .71
		sky.ambient_light_color=Color(p[3])
		sky.ambient_light_energy=p[4]
		sky.background_energy_multiplier=p[7]
		sky.tonemap_exposure=1.115 if idx==3 else 1.055
		g.sun.light_color=Color(p[0])
		g.sun.light_energy=p[1]
		g.sun.rotation_degrees=p[2]
		for o in near_light:
			var ol=o as Light3D
			ol.light_energy=near_light[o][1]*(.72 if idx==3 else .91)
			ol.light_color=Color("ffe2af") if ol is SpotLight3D else Color("94afda")
	current_layer=sky
	g.env=sky
	for item in g.get_children():
		if item is WorldEnvironment:item.environment=sky
	if phase!=next:phase_revision+=1
	phase=next
	for part in modules.values():
		if part.has_method("set_phase"):part.set_phase(phase)
	books.text="手记" if phase=="day" else "手记·"+str(MOMENT[idx])
	if caption:say(GREETING[idx],3.75)
	ticker=0.

func choose_period(which:int)->void:
	if ui.active or which<0 or which>=PERIOD.size():return
	ui.close()
	set_phase(PERIOD[which])

func journal()->void:
	if ui.active:return
	ui.page("day16","校园手记    /    "+MOMENT[PERIOD.find(phase)],"今天想去哪儿？",882)
	ui.words("翻页只改变光线和正在发生的小事。你仍留在原地，随时可以翻回来。",23,ui.QUIET)
	var clock:HBoxContainer=ui.row()
	for i in PERIOD.size():
		var b:Button=ui.btn(clock,"DayPhase"+str(i),MOMENT[i],choose_period.bind(i),171.,PERIOD[i]==phase)
		b.disabled=PERIOD[i]==phase
	if modules.has("wishes") and modules.wishes.has_method("diary_hint"):
		var clue:String=modules.wishes.diary_hint()
		if not clue.is_empty():ui.words(clue,22,ui.GOLD)
	ui.hr()
	var count:=0
	for slot:Dictionary in SLOTS:
		if not modules.has(slot.id) or not modules[slot.id].has_method("agenda"):continue
		if count%3==0:diary_row=ui.row()
		ui.btn(diary_row,"DayAgenda_"+str(slot.id),slot.label,modules[slot.id].agenda,260.)
		count+=1
	ui.words("学校里的笔迹、人物和发生过的事，都是这场梦的原创片段。",21,ui.QUIET)
	var row:HBoxContainer=ui.row()
	ui.btn(row,"DayVolume",["声音 · 关","声音 · 轻","声音 · 常"][ui.volume],cycle_audio,173.)
	ui.btn(row,"DayCaption","字幕 · 开" if ui.captions else "字幕 · 关",cycle_text,163.)
	if has_return:ui.btn(row,"DayReturn","回上次位置",go_back,180.)
	ui.btn(row,"DayClose","合上手记",ui.close,180.,true)

func cycle_audio()->void:
	ui.volume=(int(ui.volume)+1)%3
	ui.world.set_level(ui.volume)
	if ui.volume==0:
		for s in actors:s.stop()
	ui.save()
	journal()
func cycle_text()->void:
	ui.captions=not ui.captions
	ui.save()
	journal()

func clear_travel_hints()->void:
	for m in modules.values():
		if m.has_method("before_travel"):m.before_travel()
	g.tip_until=0
	g.tips.hide()
	time_left=0.
	if is_instance_valid(tone):tone.relocate()
	subtitles.hide()
	selected=""
	use.hide()
	for s in actors:s.stop()
func travel(to:Vector3,look:Vector3)->void:
	# A chapter may only call after the player selects its explicit start
	# option. Remember one exact position until the player returns.
	if ui.active:return
	if not has_return:
		bookmark={"pos":g.player.global_position,"yaw":g.player.yaw,"pitch":g.player.pitch,"flight":g.player.flying,"land":g.player.landing,"run":g.player.run_latched_13,"safe":g.player.last_safe}
		has_return=true
	ui.close()
	clear_travel_hints()
	g.player.seek(to,look)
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

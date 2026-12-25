extends Node

const Lesson=preload("res://class151.gd")
const Story=preload("res://chapter151.gd")
const Echo=preload("res://echo151.gd")
const INK=Color("f4ecdc")
const QUIET=Color("c6c6b8")
const GOLD=Color("edbf86")
const DARK=Color("161f2b")
const SAVE="user://last-study-151.cfg"
var g:Node3D
var world:Node3D
var active:=false
var modal:=false
var bits:=0
var finished:=false
var math_done:=false
var hint:=0
var screen:="roam"
var volume:=1
var captions:=true
var chosen:Array=[]
var hint_at:=-1
var anchor:=-1
var opened:=-1
var seen_brief:=false
var spoiled:=false
var journal_panel:PanelContainer
var layer:CanvasLayer
var root_ui:Control
var hud:Control
var entry:Button
var use:Button
var backplate:ColorRect
var line:Label
var line_left:=0.
var aside:=""
var aside_sec:=0.
var idle:=0.
var game_before:Dictionary={}
var previous_vis:Dictionary={}
var locks:Dictionary={}
var taps:Dictionary={}
var wide:float=850.
var body:VBoxContainer
var whisper:Label
var angle_time:=0.
var listen_after:=-1.
var tape_attempts:=0
var raised:=false
var heard:=false
var answered:=false
var lesson_step:=0
var echo_answered:=false
var lesson_msg:=""
var lesson_wrong:=false
var echo_lesson:=false
var echo_heard:=false
var attempts:=0
var phone_near:=false
var traded:=false
var read_sms:=false
var lunch_heard:=false
var heading_font:FontVariation
var text_font:FontVariation
var latest_word:=""

func install(game:Node3D)->void:
	g=game
	world=Echo.new()
	g.add_child(world)
	world.install(g)
	restore()
	world.set_level(volume)
	layer=CanvasLayer.new()
	layer.name="StoryLayer"
	layer.layer=31
	add_child(layer)
	root_ui=Control.new()
	root_ui.name="DuskUi"
	root_ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	text_font=FontVariation.new()
	text_font.base_font=preload("res://assets/ui_zh.ttf")
	text_font.variation_opentype={0x77676874:405}
	heading_font=FontVariation.new()
	heading_font.base_font=text_font.base_font
	heading_font.variation_opentype={0x77676874:560}
	var story_theme:=Theme.new()
	story_theme.default_font=text_font
	root_ui.theme=story_theme
	g.controls.theme=story_theme
	layer.add_child(root_ui)
	full(root_ui)
	hud=Control.new()
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root_ui.add_child(hud)
	full(hud)
	entry=btn(hud,"DuskEntry","晚自习",open_menu,150.,true)
	entry.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	use=btn(hud,"DuskUse","拾起",interact,194.,true)
	use.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	use.offset_top=-225.
	use.offset_bottom=-153.
	use.offset_left=-110.
	use.offset_right=110.
	use.hide()
	line=g.small("",24,INK)
	line.name="DuskLine"
	line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_stylebox_override("normal",g.style(Color("111920d1"),Color("80736338"),8))
	line.add_theme_color_override("font_shadow_color",Color("13111b"))
	line.add_theme_constant_override("shadow_offset_y",1)
	hud.add_child(line)
	line.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	line.offset_top=-135.
	line.offset_bottom=-61.
	line.hide()
	backplate=ColorRect.new()
	backplate.mouse_filter=Control.MOUSE_FILTER_STOP
	backplate.color=Color("07101e9a")
	root_ui.add_child(backplate)
	full(backplate)
	backplate.hide()
	root_ui.resized.connect(arrange)
	arrange()
	arrange.call_deferred()
	print("DUSK151 installed prologue=",Story.PROLOGUE_ONLY," rooms=",Story.MARKS.size()," memories=",Story.DISTRICTS.size()," played=",finished)

func full(v:Control)->void:
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func arrange()->void:
	if not is_instance_valid(root_ui) or not is_instance_valid(entry):return
	var w:=root_ui.size.x
	var narrow:=w<950.
	var x:= -25. if active or narrow else -465.
	var y:= (198. if w<690. else 105.) if narrow and not active else 23.
	entry.offset_top=y
	entry.offset_bottom=y+63.
	entry.offset_left=x-172.
	entry.offset_right=x
	var span:=clampf((w-500.)*.48,165.,477.)
	line.offset_left=-span
	line.offset_right=span
	if w<900.:
		line.offset_top=-397.
		line.offset_bottom=-320.
		use.offset_top=-309.
		use.offset_bottom=-241.
	else:
		line.offset_top=-143.
		line.offset_bottom=-58.
		use.offset_top=-225.
		use.offset_bottom=-153.
	if is_instance_valid(journal_panel):reflow()

func reflow()->void:
	# The full sheet fits phones and small landscape tablets without requiring
	# a side scroll or shrinking the actual 3D rendering surface.
	var avail:Vector2=root_ui.size-Vector2(46,34)
	if avail.x<10. or avail.y<10.:return
	journal_panel.reset_size()
	var box:Vector2=journal_panel.get_combined_minimum_size()
	journal_panel.size=box
	var sc:=minf(1.,minf(avail.x/box.x,avail.y/box.y))
	journal_panel.scale=Vector2.ONE*sc
	journal_panel.position=(root_ui.size-box*sc)*.5

func btn(parent:Control,id:String,text:String,action:Callable,w:float=160.,hot:bool=false)->Button:
	var b:Button=g.button(text,w,67.)
	b.name=id
	b.add_theme_font_size_override("font_size",24)
	b.add_theme_font_override("font",heading_font if hot else text_font)
	var ink:=DARK if hot else INK
	var fill:=GOLD if hot else Color("243444f0")
	b.add_theme_color_override("font_color",ink)
	b.add_theme_color_override("font_hover_color",ink)
	b.add_theme_color_override("font_pressed_color",DARK)
	b.add_theme_stylebox_override("normal",g.style(fill,Color("efcc9c66"),9))
	b.add_theme_stylebox_override("hover",g.style(fill.lightened(.1),Color("efcc9cdd"),9))
	b.add_theme_stylebox_override("pressed",g.style(Color("fff0cc"),GOLD,9))
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func row()->HBoxContainer:
	var r:=HBoxContainer.new()
	r.alignment=BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation",13)
	body.add_child(r)
	return r

func words(text:String,size:int=25,color:Color=INK,align:int=HORIZONTAL_ALIGNMENT_LEFT)->Label:
	var t:Label=g.small(text,size,color)
	t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x=wide
	t.add_theme_font_override("font",heading_font if size>=30 else text_font)
	t.horizontal_alignment=align
	t.add_theme_constant_override("line_spacing",5)
	body.add_child(t)
	return t

func hr()->void:
	var line2:=ColorRect.new()
	line2.custom_minimum_size=Vector2(wide,1)
	line2.color=Color("f2d2a24a")
	body.add_child(line2)

func centre_image(texture:Texture2D,width:float,height:float)->TextureRect:
	var holder:=CenterContainer.new()
	body.add_child(holder)
	var img:=TextureRect.new()
	img.texture=texture
	img.custom_minimum_size=Vector2(width,height)
	img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	holder.add_child(img)
	return img

func page(id:String,eyebrow:String,title:String,width:float=850.)->void:
	screen=id
	if not modal:
		modal=true
		locks={"lock":g.player.locked,"controls":g.controls.visible}
		g.player.locked=true
		reset_input()
		g.controls.hide()
	hud.hide()
	backplate.show()
	taps.clear()
	if is_instance_valid(journal_panel):
		journal_panel.get_parent().remove_child(journal_panel)
		journal_panel.queue_free()
	journal_panel=PanelContainer.new()
	journal_panel.name="DreamNotebook"
	var m:StyleBoxFlat=g.style(Color("131d27fb"),Color("977e60aa"),19)
	m.content_margin_left=37
	m.content_margin_right=37
	m.content_margin_top=25
	m.content_margin_bottom=31
	m.shadow_size=12
	m.shadow_color=Color("0b111a88")
	journal_panel.add_theme_stylebox_override("panel",m)
	backplate.add_child(journal_panel)
	body=VBoxContainer.new()
	body.add_theme_constant_override("separation",14)
	journal_panel.add_child(body)
	wide=width
	if not eyebrow.is_empty():words(eyebrow,19,GOLD)
	if not title.is_empty():words(title,37)
	if not eyebrow.is_empty() or not title.is_empty():hr()
	reflow.call_deferred()

func reset_input()->void:
	g.motion_fingers_13.clear()
	g.joystick_id=-1
	g.look_id=-1
	g.mouse_look=false
	g.player.clear_transient_input_13()
	g.left_joy.queue_redraw()

func close()->void:
	if screen=="lift16_ride":return
	if not modal:return
	modal=false
	taps.clear()
	g.player.locked=bool(locks.get("lock",false))
	reset_input()
	g.controls.visible=bool(locks.get("controls",true))
	backplate.hide()
	hud.show()
	screen="play" if active else "roam"
	refresh_hud()

func under(node:Node,xy:Vector2)->Button:
	for i in range(node.get_child_count()-1,-1,-1):
		var c:=node.get_child(i) as Control
		if c==null or not c.is_visible_in_tree():continue
		var p:=c.get_global_transform_with_canvas().affine_inverse()*xy
		if c is Button and not c.disabled and Rect2(Vector2.ZERO,c.size).has_point(p):return c
		var found:=under(c,xy)
		if found:return found
	return null

func route_input(e:InputEvent)->bool:
	if not is_instance_valid(root_ui):return false
	var viewport:=g.get_viewport() as Viewport
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_ESCAPE,KEY_TAB] and (active or modal):
			if modal:close()
			else:open_menu()
			viewport.set_input_as_handled()
			return true
		if e.keycode==KEY_E and active and not modal and use.visible and not g.player.flying:
			interact()
			viewport.set_input_as_handled()
			return true
		if e.keycode==KEY_M and not modal:
			open_menu()
			viewport.set_input_as_handled()
			return true
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			var hit:=under(root_ui,e.position)
			if hit:
				taps[e.index]=hit
				hit.modulate=Color("f5d2a7")
				viewport.set_input_as_handled()
				return true
		elif taps.has(e.index):
			var hit:Button=taps[e.index]
			taps.erase(e.index)
			if is_instance_valid(hit):
				hit.modulate=Color.WHITE
				if not e.canceled and hit==under(root_ui,e.position):
					hit.pressed.emit()
			viewport.set_input_as_handled()
			return true
		if modal:
			viewport.set_input_as_handled()
			return true
	if e is InputEventScreenDrag and (taps.has(e.index) or modal):
		viewport.set_input_as_handled()
		return true
	# Native buttons process desktop mouse input; allow GUI dispatch but
	# withhold gameplay if a page is open.
	return modal

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		for b in taps.values():
			if is_instance_valid(b):b.modulate=Color.WHITE
		taps.clear()

func open_menu()->void:
	hint_at=Story.first_missing(bits)
	if not active:
		page("intro","校园录音   /   序章     ·     19 : 13","最后一节自习",786)
		words("铃声只响了一半。\n老师没有回来，靠窗那本作业却自己翻了一页。",28)
		words("从二教五楼教室门口开始。找回三张纸，沿连桥去听一盘旧磁带。\n这是虚构的梦。随时可以回到现在的位置，不需要做完黑板题。",23,QUIET)
		if bits>0:words("已收好 %d / 3 张纸。"%count_bits()+("  序章已结束，可重听。" if finished else "  进度保留。"),21,GOLD)
		hr()
		var action:=row()
		btn(action,"DuskClose","留在原处",close,186)
		btn(action,"DuskBegin","进入晚自习" if not bits else "继续这场梦",begin,268,true)
	else:
		page("menu","晚自习   /   已收好 %d  张纸"%count_bits(),"口袋里的东西",830)
		var listing:=row()
		for i in 3:
			var m:Dictionary=Story.MARKS[i]
			if bits & (1<<i):btn(listing,"DuskMemory"+str(i),str(m.label),browse.bind(i),236)
			else:
				var b:=btn(listing,"NotYet"+str(i),"未找到",func():pass,236)
				b.disabled=true
		if finished:
			words("这一盘磁带已经走到头。蓝伞还留在三教桥头。",24,QUIET)
		else:
			words(Story.ROUTE_TIPS[hint_at][hint-1] if hint else "先听风往哪儿吹。需要帮忙时，再翻一张提示。",24,QUIET)
		var actions:=row()
		if not finished:btn(actions,"DuskHint","提示  %d / 3"%hint,advance_hint,192)
		btn(actions,"DuskMath","背面草稿 · 可选",math_page,243)
		if bits==7:btn(actions,"DuskSeal","看合章",seal,167)
		if traded:btn(actions,"DuskLunch","午间录音",hear_lunch,167)
		hr()
	audio_row()
	if active:
		var base:=row()
		btn(base,"DuskExit","回到原处",leave,192)
		btn(base,"DuskRestart","从头再听",restart,192)
		btn(base,"DuskClose","收起",close,206,true)

func audio_row()->void:
	var audio:=row()
	btn(audio,"DuskAudio",["声音 · 关","声音 · 轻","声音 · 常"][volume],volume_change,208)
	btn(audio,"DuskCaptions","字幕 · 开" if captions else "字幕 · 关",toggle_text,207)

func volume_change()->void:
	volume=(volume+1)%3
	world.set_level(volume)
	save()
	open_menu()
func toggle_text()->void:
	captions=not captions
	save()
	open_menu()
func advance_hint()->void:
	hint=mini(3,hint+1)
	open_menu()

func count_bits()->int:
	return int((bits&1)!=0)+int((bits&2)!=0)+int((bits&4)!=0)

func begin()->void:
	if not active:
		game_before={"pos":g.player.global_position,"yaw":g.player.yaw,"pitch":g.player.pitch,"flight":g.player.flying,"land":g.player.landing,"run":g.player.run_latched_13,"safe":g.player.last_safe,"perf":g.perf_visible}
		previous_vis.clear()
		for c in [g.controls.get_child(0),g.motion_header_13,g.motion_info_13,g.perf_label]:
			previous_vis[c]=c.visible
			c.hide()
		g.perf_visible=false
		g.tips.hide()
	active=true
	close()
	g.player.seek(Story.START,Story.FACE)
	g.site14.refresh(g,g.player.global_position)
	world.enter()
	world.details.exchange(traded)
	world.shift(bits,finished,true)
	if echo_heard:world.lecture(Lesson.RESPONSE.screen,true)
	elif heard:world.lecture(Lesson.DISCUSSION[2].screen,false)
	elif lesson_step>0:world.lecture(Lesson.DISCUSSION[mini(2,lesson_step-1)].screen,false)
	else:world.lecture("",false)
	listen_after=-1.
	say("［断掉的半声铃］   讲台旁，压着一张折纸。" if bits==0 else "［磁带倒转］   口袋里还有 %d 张纸。"%count_bits(),5.)
	refresh_hud()

func restart()->void:
	page("restart","倒带   /   仅重置这段录音","从铃响前再来一次？",695)
	words("纸张放回原处，从二教五楼门口重新开始。换到的纪念品会保留。",24,QUIET)
	var r:=row()
	btn(r,"DuskCancel","保留进度",open_menu,215)
	btn(r,"DuskConfirm","确定倒带",rewind,220,true)

func rewind()->void:
	bits=0
	finished=false
	math_done=false
	hint=0
	tape_attempts=0
	chosen.clear()
	lesson_step=0
	raised=false
	heard=false
	answered=false
	echo_heard=false
	echo_answered=false
	save()
	begin()

func leave()->void:
	if not active:return
	save()
	active=false
	close()
	world.leave()
	g.perf_visible=game_before.perf
	for c in previous_vis:c.visible=previous_vis[c]
	g.player.seek(game_before.pos,game_before.pos+Vector3(0.,1.60,-1.),game_before.flight)
	g.player.last_safe=game_before.safe
	g.player.yaw=game_before.yaw
	g.player.pitch=game_before.pitch
	g.player.landing=game_before.land
	g.player.run_latched_13=game_before.run
	g.player.apply_look()
	g.mode_labels()
	g.site14.refresh(g,g.player.global_position)
	line_left=.0
	aside=""
	line.hide()
	refresh_hud()

func save()->void:
	if OS.get_name()!="Android" and OS.get_environment("DUSK151_SAVE_TEST")!="yes":return
	var cfg:=ConfigFile.new()
	cfg.set_value("tape","version",1)
	cfg.set_value("tape","parts",bits)
	cfg.set_value("phone","sms",read_sms)
	cfg.set_value("phone","tape",traded)
	cfg.set_value("phone","listened",lunch_heard)
	cfg.set_value("tape","epilogue",finished)
	cfg.set_value("tape","bonus",math_done)
	for field in ["raised","heard","answered","echo_answered","echo_heard"]:
		cfg.set_value("class",field,get(field))
	cfg.set_value("class","step",lesson_step)
	cfg.set_value("sound","volume",volume)
	cfg.set_value("sound","subtitles",captions)
	if cfg.save(SAVE)!=OK:push_warning("Dusk story can only continue in the current session.")

func restore()->void:
	if OS.get_name()!="Android" and OS.get_environment("DUSK151_SAVE_TEST")!="yes":return
	var cfg:=ConfigFile.new()
	if cfg.load(SAVE)!=OK or cfg.get_value("tape","version",0)!=1:return
	bits=clampi(int(cfg.get_value("tape","parts",0)),0,7)
	read_sms=bool(cfg.get_value("phone","sms",false))
	traded=bool(cfg.get_value("phone","tape",false))
	lunch_heard=bool(cfg.get_value("phone","listened",false))
	finished=bits==7 and bool(cfg.get_value("tape","epilogue",false))
	math_done=bool(cfg.get_value("tape","bonus",false))
	for field in ["raised","heard","answered","echo_answered","echo_heard"]:
		set(field,bool(cfg.get_value("class",field,false)))
	lesson_step=clampi(int(cfg.get_value("class","step",0)),0,3)
	if lesson_step==3 and not answered:lesson_step=0
	volume=clampi(int(cfg.get_value("sound","volume",1)),0,2)
	captions=bool(cfg.get_value("sound","subtitles",true))

func refresh_hud()->void:
	if not is_instance_valid(entry):return
	entry.text="口袋   %d / 3"%count_bits() if active else "晚自习"
	if active and finished:entry.text="晚自习  ·  尾声"
	use.visible=active and not modal and (anchor>=0 or phone_near)
	if use.visible and phone_near:
		use.text="旧手机 · 失物架"
	elif use.visible:
		var new_item:bool=(bits & (1<<anchor))==0
		use.text=Story.MARKS[anchor].action if new_item else ["回看纸条","回看作业","回看回执"][anchor]
		if anchor==2 and bits==7:use.text="重听磁带" if finished else "放入磁带"
	line.visible=captions and line_left>0. and active
	arrange()

func side_line(what:String,sec:float=3.)->void:
	# Optional objects cannot replace the player's main direction.
	# A simultaneously blinking screen still cues anyone playing muted.
	if line_left>0.:
		aside=what
		aside_sec=sec
	else:say(what,sec)

func say(what:String,sec:float=4.4)->void:
	aside=""
	line.text=what
	line_left=sec
	line.visible=active and captions

func _process(dt:float)->void:
	if not active or not is_instance_valid(g) or not g.player:return
	if modal:return
	var spot:=Story.close_to(g.player.global_position)
	var extra:bool=world.details.near_phone(g.player.global_position)
	if spot!=anchor or extra!=phone_near:
		phone_near=extra
		anchor=spot
		refresh_hud()
	if anchor>=0 and (bits & (1<<anchor))!=0 and (anchor!=2 or finished):
		var gaze:Vector3=-g.player.cam.global_transform.basis.z
		var direction:Vector3=Story.MARKS[anchor].prop-g.player.cam.global_position
		use.visible=gaze.dot(direction.normalized())>.21
	if line_left>0.:
		line_left-=dt
		if line_left<=0.:
			line.hide()
			if not aside.is_empty() and world.details.saw_phone and world.details.PHONE.distance_to(g.player.global_position)<5.4:say(aside,aside_sec)
			else:aside=""
	if listen_after>=0.:
		listen_after-=dt
		if listen_after<=0.:
			listen_after=-1.
			world.play_at("chair",Vector3(137,17.,-11.5))
			say("［椅脚擦过地面］   这一次，铃终于响完了。",4.8)

func interact()->void:
	if not active or modal:return
	if world.details.near_phone(g.player.global_position):
		phone()
		return
	var here:=Story.close_to(g.player.global_position)
	if here<0:return
	anchor=here
	if anchor==2 and bits==7:
		if finished:play_end()
		else:tape()
		return
	var mask:=1<<anchor
	var fresh:bool=(bits&mask)==0
	bits|=mask
	if fresh:
		hint=0
		world.shift(bits,false)
		save()
	world.paper()
	browse(anchor)

func browse(i:int)->void:
	opened=i
	var m:Dictionary=Story.MARKS[i]
	page("paper","口袋   /   %d  ·  %s"%[i+1,m.where],str(m.label),936.)
	centre_image(Echo.PAPER[i],936.,468.)
	words(str(m.stem),23,QUIET)
	var r:=row()
	btn(r,"DuskTranscript","看清字迹",read_note,167)
	if i==0:btn(r,"DuskBoards","看黑板",board.bind(0),163)
	if bits==7:
		if Story.close_to(g.player.global_position)==2:btn(r,"DuskTapeMenu","叠起印章",tape,174,true)
		else:btn(r,"DuskSeal","叠起印章",seal,174,true)
	btn(r,"DuskClose","收进口袋",pocketed,205,bits!=7)
	if i==0 and Story.close_to(g.player.global_position)==0:
		var subrow:=row()
		btn(subrow,"DuskRaise","举手  ·  竞赛讨论",raise_hand,298)
		btn(subrow,"DuskEcho","听回声  ·  课堂演示",hear_echo,297)

func pocketed()->void:
	var target:=Story.first_missing(bits)
	close()
	if finished:return
	if target==1 and opened==0:
		say("［纸页翻动］   出门右转，再向右穿过亮灯的大厅。",6.)
	elif target==2 and opened==1:
		say("［远处有电流声］   桥的另一头，有一把蓝伞。",5.5)
	elif target==3:
		say("三张纸，刚好合成一枚章。去桥那头的录音机。",5.5)
	else:say(Story.ROUTE_TIPS[target][0],5.)

func read_note()->void:
	var m:Dictionary=Story.MARKS[opened]
	page("copy","纸页   /   放大阅读",str(m.label),820)
	words(str(m.word),32)
	words("红章     " + str(m.ink),31,GOLD)
	words(str(m.trail),23,QUIET)
	btn(row(),"DuskClose","收进口袋",pocketed,224,true)

func board(which:int)->void:
	page("chalk","","",862.)
	var t:Texture2D=g.site14.style16.chalk.detail("T2-501",which)
	centre_image(t,840,525)
	var nav:=row()
	btn(nav,"DuskOtherBoard","另一块黑板",board.bind(1-which),185)
	btn(nav,"DuskMath","草稿背面",math_page,177)
	btn(nav,"DuskClose","收起",pocketed,184,true)

func stamp()->void:
	var seals:=row()
	seals.add_theme_constant_override("separation",0)
	for i in 2:
		var sliver:=AtlasTexture.new()
		sliver.atlas=Echo.PAPER[i]
		sliver.region=Rect2(1012,238,118,218) if i==0 else Rect2(700,415,118,218)
		sliver.filter_clip=true
		var piece:=TextureRect.new()
		piece.texture=sliver
		piece.custom_minimum_size=Vector2(118,218)
		piece.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		piece.stretch_mode=TextureRect.STRETCH_SCALE
		seals.add_child(piece)

func seal()->void:
	if bits!=7:return
	page("seal","错题本    /    失物招领处","两页纸刚好拼成一个圆。",748.)
	stamp()
	words("三教五楼，在连桥尽头的旧录音机里试试。",24,QUIET,HORIZONTAL_ALIGNMENT_CENTER)
	btn(row(),"DuskClose","记下了",close,213,true)

func tape()->void:
	if bits!=7 or Story.close_to(g.player.global_position)!=2:return
	page("tape","三教连桥   /   磁带回执","哪一盘，才是昨天的铃声？",847.)
	stamp()
	words("先读轨，再读拍。挑一盘和合章相同的磁带。",24,QUIET,HORIZONTAL_ALIGNMENT_CENTER)
	var tracks:=row()
	for i in 3:
		btn(tracks,"DuskTape"+str(i),Story.TRACKS[i],tune.bind(i),219,tape_attempts>0 and i==1)
	words("磁带倒了回来。试试 13 轨、34 拍。" if tape_attempts>0 else "看不清可以点提示。",21,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	var opt:=row()
	btn(opt,"DuskReveal","提示",reveal,176)
	btn(opt,"DuskMath","翻到背面",math_page,174)
	btn(opt,"DuskClose","先收好",close,174)

func reveal()->void:
	tape_attempts+=1
	tape()

func tune(index:int)->void:
	if bits!=7 or Story.close_to(g.player.global_position)!=2:return
	if index!=1:
		world.paper()
		tape_attempts+=1
		tape()
		return
	play_end()

func play_end()->void:
	if bits!=7 or Story.close_to(g.player.global_position)!=2:return
	finished=true
	world.shift(bits,true)
	world.play_at("bell",Vector3(138.62,16.96,-1.2))
	save()
	page("epilogue","第十三轨   /   第三十四拍     ·     序章结束","下课。",832.)
	words("最后一声铃慢慢停了。录音机背后的玻璃上，浮出四行白字。",25)
	words("午饭留个座。体育课记得带跳绳。\n考完别走，蓝伞还在画室。",31,GOLD)
	words("这是第一段找回的录音。桥那边，还是一间空教室。",23,QUIET)
	var options:=row()
	btn(options,"DuskExit","回到原处",leave,191)
	btn(options,"DuskRestart","重新听",restart,179)
	btn(options,"DuskClose","留在夜里",into_night,213,true)

func into_night()->void:
	close()
	listen_after=2.7
	say("［广播室的旧铃］   第十三轨，第三十四拍。下课。",3.6)

func math_page()->void:
	page("math","草稿反面   /   自选，不影响序章","七个音签",867.)
	words("草稿上圈着「严格递增，不要求连续」。从左往右选出四个越来越大的音签，可以跳过。",24,QUIET)
	var tags:=row()
	tags.add_theme_constant_override("separation",8)
	for j in Story.NOTES.size():
		var c:=btn(tags,"DuskTag"+str(j),str(Story.NOTES[j]),pick.bind(j),104,chosen.has(j))
	var code:=Story.code_from(chosen)
	if math_done and not code.is_empty():
		words("1  →  2  →  5  →  13    /    下一项是 34。",27,GOLD)
		words("草稿写着 a²+b²+1=3ab。固定 a 时，b 的两根之和为 3a。\n先把 (5,13) 交换为 (13,5)，再换第二项，得 (13, 3×13−5) = (13,34)。",23)
		words("磁带背面有一行字：\n「要是铃响之前就能再见一次，明天的作业我自己写。」",25,QUIET)
	elif chosen.size()==4:
		words("有一声走低了。试着从 1 开始，跳过 18。",24,GOLD)
	else:
		words("已选   " + "   ".join(chosen.map(func(n):return str(Story.NOTES[n]))),25,GOLD)
		words("这是草稿背面留的小游戏。教室里的题可以慢慢想，不用交卷。",21,QUIET)
	var r:=row()
	btn(r,"DuskResetTags","擦掉",clear_notes,127)
	btn(r,"DuskBoards","看黑板",board.bind(1),148)
	if bits==7 and Story.close_to(g.player.global_position)==2:btn(r,"DuskTapeMenu","看磁带",tape,153)
	btn(r,"DuskClose","收起草稿",close,172,true)

func pick(j:int)->void:
	if chosen.size()>=4:chosen.clear()
	if not chosen.is_empty() and j<=int(chosen[-1]):return
	chosen.append(j)
	world.dry.stream=Echo.SOUNDS["fold"]
	world.dry.pitch_scale=.91+.089*chosen.size()
	world.dry.play()
	if Story.code_from(chosen)=="13 | 34":
		math_done=true
		save()
	math_page()
func clear_notes()->void:
	chosen.clear()
	math_page()

func raise_hand()->void:
	if not active or Story.close_to(g.player.global_position)!=0:return
	raised=true
	echo_lesson=false
	if lesson_step>=3:lesson_step=0
	lesson_msg=""
	lesson_wrong=false
	attempts=0
	save()
	lesson()

func hear_echo()->void:
	if not active or Story.close_to(g.player.global_position)!=0:return
	echo_lesson=true
	lesson_msg=""
	lesson_wrong=false
	attempts=0
	world.play_at("clap",g.player.cam.global_position-g.player.cam.global_transform.basis.z*.65)
	lesson()

func lesson()->void:
	var data:Dictionary=Lesson.RESPONSE if echo_lesson else Lesson.DISCUSSION[lesson_step]
	page("lesson","选修   /   "+("窗边的回声" if echo_lesson else "竞赛角     %d / 3"%(lesson_step+1)),("站在讲台上，你离墙多远？" if echo_lesson else "举手   ·   "+str(data.tag)),938.)
	words(data.question,26)
	for j in 3:
		btn(row(),"DuskReply"+str(j),str(data.options[j]),answer.bind(j),778,false)
	if lesson_msg.is_empty():
		words("［一声拍手，又一声回音］     这堂课是演示，不是学校的实际距离。" if echo_lesson else "不急，合上练习本前可以再试一次。",22,QUIET)
	else:
		words(lesson_msg,23,Color("ffca8b") if lesson_wrong else Color("b6e2c6"))
	var n:=row()
	btn(n,"DuskLessonHint","听提示",lesson_tip,172)
	btn(n,"DuskListen","只听讲",listen_only,164)
	if echo_lesson:btn(n,"DuskReplayClap","再听一遍",replay_clap,164)
	btn(n,"DuskClose","离开座位",pocketed,175)

func replay_clap()->void:
	world.play_at("clap",g.player.cam.global_position-g.player.cam.global_transform.basis.z*.65)

func lesson_tip()->void:
	var data:Dictionary=Lesson.RESPONSE if echo_lesson else Lesson.DISCUSSION[lesson_step]
	lesson_msg=data.hint
	lesson_wrong=false
	lesson()

func answer(n:int)->void:
	var data:Dictionary=Lesson.RESPONSE if echo_lesson else Lesson.DISCUSSION[lesson_step]
	if n<0 or n>=3:return
	if n!=int(data.answer):
		lesson_wrong=true
		lesson_msg=data.miss[n]
		attempts+=1
		if attempts>=2:lesson_msg+="  "+str(data.hint)
		world.paper()
		lesson()
		return
	lesson_wrong=false
	lesson_msg=data.reply
	world.play_at("chalk",Vector3(118.83,17.41,-20.83))
	world.lecture(data.screen,echo_lesson)
	attempts=0
	if echo_lesson:
		echo_answered=true
		echo_heard=true
	else:
		lesson_step+=1
		if lesson_step>=3:
			answered=true
			heard=true
	save()
	if echo_lesson or lesson_step>=3:lesson_end(true)
	else:lesson()

func listen_only()->void:
	if echo_lesson:echo_heard=true
	else:heard=true
	world.lecture(Lesson.RESPONSE.screen if echo_lesson else Lesson.DISCUSSION[2].screen,echo_lesson)
	save()
	lesson_end(false)

func lesson_end(success:bool)->void:
	page("lecture","放学以后   /   "+("答对了" if success else "听完了"),"为什么又是 34？" if echo_lesson else "粉笔在最后一行停了下来。",865.)
	if echo_lesson:
		words("你   →   墙     34 米      /      墙   →   你     34 米",29,GOLD)
		words("0.20 秒内，声音一共走了 68 米。你没有移动，去的路和回的路一样长，所以每一程都是 34 米。",24)
		words("窗台的纸风车转了起来。",22,QUIET)
	else:
		words("先用对称性令 a ≤ b。当 a ≥ 2，另一根 c = 3a − b 是整数。f(0) > 0，f(a) < 0，故 0 < c < a。",24)
		words("换成 (c, a)，较小项严格下降，最终只能到 (1, 1) 或 (1, 2)。倒过来按 (x, y) → (y, 3y − x) 反推，连同交换次序，就是全部解。",24)
		words("(1, 1) → (1, 2) → (2, 5) → (5, 13) → (13, 34) …",25,GOLD)
	var r:=row()
	btn(r,"DuskAgain","再试一次",hear_echo if echo_lesson else raise_hand,182)
	btn(r,"DuskClose","去看看黑板",pocketed,213,true)

func phone()->void:
	if not world.details.near_phone(g.player.global_position):return
	aside=""
	page("phone","失物架   /   一部没插卡的旧手机","星期三    12 : 17",746.)
	words("未发送    ·    收件人：明天",20,GOLD)
	words("“你午休是不是又没下楼？我把最后一格饭票留在手机壳里了。你先去，靠窗的位子就替我占着。”",26)
	words("最下面一条草稿的日期，恰好是明天。" if read_sms else "屏幕边缘贴着一只用红笔画的纸船。",22,QUIET)
	hr()
	words("午间录音带已在口袋，贴纸留在架上。" if traded else "交换盒    /    一张纸船贴纸，换一盘褪色的录音带。",23,QUIET)
	var r:=row()
	btn(r,"DuskTrade","换回贴纸" if traded else "用贴纸换带",swap,199)
	if traded:btn(r,"DuskLunch","听午间录音",hear_lunch,188,true)
	btn(r,"DuskClose","放回原处",close,175)
	read_sms=true
	save()

func swap()->void:
	if not world.details.near_phone(g.player.global_position):return
	traded=not traded
	world.details.exchange(traded)
	world.paper()
	save()
	phone()

func hear_lunch()->void:
	if not traded:return
	lunch_heard=true
	save()
	close()
	world.dry.pitch_scale=1.
	world.dry.stream=Echo.SOUNDS.midday
	world.dry.play()
	say("［两下餐盘声］   磁带后半截，接上了跳绳落地的声音。",5.3)

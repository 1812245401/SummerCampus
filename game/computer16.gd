extends Node3D
# 开机不必等 · an optional lesson for the campus day journal.
# All "programs" and "files" are authored screens, not an OS interface.
const Room=preload("res://computer_room16.gd")
const Strip=preload("res://computer_strip16.gd")
const Foley=preload("res://computer_sound16.gd")
const SAVED:="user://computer16.cfg"
const BLANK:="0000000000000000000000000000000000000000000000000000000000000000"
const LEAF:="00111100"+"01011010"+"10011001"+"10100101"+"01011010"+"00111100"+"00010000"+"00100000"
const SOUNDS:=["留白","勺响","甩绳","翻页","雨滴"]
const LINES:=["课间总得留一点，什么也不做。","饭盒边沿轻轻碰了一下。那天的汤很烫。","体育老师还在数，绳子已经停了。","声音翻过去了。你还夹在那一页里。","下雨的那天，大家都在窗口等。"]
const FILES:=["周三的叶子.格","没交的作业.纸","最后一次广播.声"]
const DESC:=["银杏只印了半片叶脉。可以在原稿上添一笔。","两份作业摞在一起，最后一行的墨迹透了过来。","时长三拍，第三拍没有录到。"]
const PHASES:=["morning","day","dusk","night"]
const TIMETABLE:=["早读前","第七节","放学后","晚自习"]
const PENS:=["纸白","松青","橘黄","胭脂"]
const SEAT:=Vector3(24.28,.266,-132.79)
const LOOK:=Vector3(23.6078,1.388,-134.208)
const EYE:=Vector3(23.6078,1.451,-133.374)
const TEAL:=Color("96ddca")
var g:Node3D
var ui:Node
var day:Node
var room:Room
var speaker:Foley
var stage:="day"
var held:=false
var seated:=false
var at_printer:=false
var original_eye:=Transform3D.IDENTITY
var current:=""
var previous:=""
var last_app:="desk"
var folder_index:=0
var found:=false
var pen:=1
var last_pen:=1
var grid:=BLANK
var sequence:="130"
var printed:=""
var recorded:=""
var posted:=""
var kept:=false
var slot:=0
var paper_undo:Array[String]=[]
var music_undo:Array[String]=[]
var cells:Array[Button]=[]
var swatches:Array=[]
var board:GridContainer
var stroke:=-1
var stroke_ink:=0
var stroke_before:=""
var stroke_last:=-1
var status:Label
var strip:Strip
var song:=""
var beat:=-1
var beat_time:=0.
var resume_clip:=""
var stamp_unavailable:=false

func install(host:Node3D)->void:
	g=host
	ui=g.dusk
	day=g.day16
	_restore()
	room=Room.new()
	room.name="ComputerClass"
	add_child(room)
	room.build(ui.text_font)
	speaker=Foley.new()
	speaker.position=LOOK
	speaker.name="ClassSpeaker"
	add_child(speaker)
	ui.backplate.visibility_changed.connect(_watch_close)
	_sync()
	set_process(false)
	set_process_input(false)

func _late()->bool:
	return stage=="dusk" or stage=="night"
func _paper()->bool:
	return not printed.is_empty() or not recorded.is_empty()
func _echo()->bool:
	return _late() and _paper() and not posted.is_empty() and posted!=stage
func get_bell_pattern()->String:
	return recorded
func get_bell_sample(code:int)->AudioStreamWAV:
	# Optional, read-only sound source for the later broadcast room.
	if code<1 or code>4:return null
	return Foley.synthesize(code)
func get_print_grid()->String:
	return printed
func _sync()->void:
	room.sync(printed if not printed.is_empty() else LEAF,recorded,_paper(),_late(),_echo(),kept,found)
func set_phase(value:String)->void:
	if value not in PHASES:return
	stage=value
	_sync()

func _own()->bool:
	return (seated or at_printer) and ui.modal and not ui.active and str(ui.screen).begins_with("computer")
func set_suspended(value:bool)->void:
	# The host suspends all modules when any modal (including ours) opens.
	held=value
	if (seated or at_printer) and not _own():_release()

func region(at:Vector3)->String:
	if absf(at.y-.18)>.285:return ""
	# The chair backs isolate the rear row. No interaction from the far side of a desk.
	if at.x>=23.02 and at.x<24.86 and at.z>=-133.75 and at.z< -132.05:
		if Vector2(at.x-23.608,at.z+133.18).length_squared()<1.82:return "seat"
	if at.x>=24.86 and at.x<25.93 and at.z>=-134.54 and at.z< -132.91:return "paper"
	return ""

func prompt(at:Vector3)->String:
	if held or ui.active or ui.modal or g.player.flying or g.player.locked:return ""
	match region(at):
		"seat":return "坐下 · 24 号机"
		"paper":return "多印的一份" if _echo() else ("取下印样" if _paper() else "看打印机")
	return ""

func agenda()->void:
	if ui.active:return
	ui.page("computerAgenda","综合楼一层   /   信息教室","机房最后一排",838.)
	var hint:="活动室门边有块青色小牌。顺着中间的过道走到最后一排，找打印机旁的橙色椅背。"
	if _paper():hint="桌上的纸还没收。换到黄昏或夜晚，再回来看看这台打印机。"
	if _echo():hint="明明只按了一次，打印队列却显示「2 / 1」。"
	ui.words(hint,25)
	ui.words("一堂不用交卷的信息课。画点阵、编三拍铃声，随时都能离开。",23,TEAL)
	ui.words("选「从机房开始」会移到 24 号机旁，手记里可回到原处。",22,ui.QUIET)
	var r:HBoxContainer=ui.row()
	ui.btn(r,"ComputerBack","回手记",day.journal,155.)
	ui.btn(r,"ComputerWalk","自己走过去",ui.close,188.)
	ui.btn(r,"ComputerStart","从机房开始",go,211.,true)

func go()->void:
	if ui.active:return
	day.travel(SEAT,LOOK)

func interact()->void:
	var p:Vector3=g.player.global_position
	if prompt(p).is_empty():return
	if region(p)=="paper":
		at_printer=true
		_receipt()
		set_process(true)
		return
	seated=true
	original_eye=g.player.cam.transform
	_desktop()
	# Only the camera moves. No teleport into a solid seat or collision exemptions.
	g.player.cam.global_transform=Transform3D(Basis.IDENTITY,EYE).looking_at(LOOK,Vector3.UP)
	set_process(true)
	set_process_input(true)
	speaker.strike(5,ui.volume)

func _watch_close()->void:
	if not ui.backplate.visible and (seated or at_printer):_release()

func _release()->void:
	_cancel_stroke()
	_silence()
	if seated and is_instance_valid(g.player.cam):g.player.cam.transform=original_eye
	seated=false
	at_printer=false
	resume_clip=""
	current=""
	cells.clear()
	board=null
	status=null
	strip=null
	set_process(false)
	set_process_input(false)
	_save()
func leave()->void:
	if not _own():return
	_release()
	ui.close()

func _enabled()->bool:
	return OS.get_name()=="Android" or OS.get_environment("DUSK151_SAVE_TEST")=="yes"

func _save()->void:
	if not _enabled():return
	# The ONLY persisted data are a tiny bounded game record. No imported paths,
	# typed text, account or platform data. The host story has its own save.
	var state:={"v":1,"grid":grid,"sequence":sequence,"printed":printed,"recorded":recorded,"posted":posted,"last":last_app,"found":found,"kept":kept,"pen":last_pen,"file":folder_index,"slot":slot}
	var out:=FileAccess.open(SAVED,FileAccess.WRITE)
	if out==null:
		stamp_unavailable=true
		return
	out.store_string(JSON.stringify(state))
	out.flush()
	stamp_unavailable=out.get_error()!=OK
	out.close()

func _valid(v:Variant,count:int,choices:String)->bool:
	if typeof(v)!=TYPE_STRING or v.length()!=count:return false
	for c in v:
		if not c in choices:return false
	return true
func _restore()->void:
	if not _enabled() or not FileAccess.file_exists(SAVED):return
	var f:=FileAccess.open(SAVED,FileAccess.READ)
	if f==null:return
	if f.get_length()>1024:
		f.close()
		return
	var parser:=JSON.new()
	var ok:=parser.parse(f.get_as_text())
	f.close()
	if ok!=OK or typeof(parser.data)!=TYPE_DICTIONARY:return
	var d:Dictionary=parser.data
	if typeof(d.get("v")) not in [TYPE_FLOAT,TYPE_INT] or d.v!=1:return
	if _valid(d.get("grid"),64,"0123"):grid=d.grid
	if _valid(d.get("sequence"),3,"01234"):sequence=d.sequence
	if _valid(d.get("printed"),64,"0123"):printed=d.printed
	if _valid(d.get("recorded"),3,"01234"):recorded=d.recorded
	if d.get("posted") in PHASES and _paper():posted=d.posted
	if d.get("last") in ["desk","files","paint","sound"]:last_app=d.last
	if typeof(d.get("found"))==TYPE_BOOL:found=d.found
	if typeof(d.get("kept"))==TYPE_BOOL:kept=d.kept
	if d.get("pen") in [1,2,3]:pen=int(d.pen);last_pen=pen
	if d.get("file") in [0,1,2]:folder_index=int(d.file)
	if d.get("slot") in [0,1,2]:slot=int(d.slot)

func _window(app:String,title:String,width:float=834.)->void:
	_cancel_stroke()
	_silence()
	cells.clear()
	board=null
	strip=null
	status=null
	current=app
	if app in ["files","paint","sound"]:last_app=app
	var bar:="信息技术   /   24 号机             周三  ·  "+str(TIMETABLE[PHASES.find(stage)])
	if at_printer:bar="信息技术   /   打印队列"
	ui.page("computer_"+app,bar,title,width)
	# Restyle only this page. Never change the shared journal theme.
	var shell:StyleBoxFlat=ui.journal_panel.get_theme_stylebox("panel").duplicate()
	shell.bg_color=Color("132b34fc" if _late() else "123638fc")
	shell.border_color=Color("b5aa90" if _late() else "c9c6ac")
	shell.set_border_width_all(6)
	shell.set_corner_radius_all(13)
	ui.journal_panel.add_theme_stylebox_override("panel",shell)
	ui.body.add_theme_constant_override("separation",12)

func _banner(what:String,height:float,line:String="",dots:String="")->void:
	strip=Strip.new()
	strip.name="PhosphorArtwork"
	strip.configure(what,ui.wide,height,ui.heading_font,line,grid if dots.is_empty() else dots,_late(),_echo())
	ui.body.add_child(strip)

func _button(r:Control,id:String,title:String,cb:Callable,w:float,hot:bool=false)->Button:
	var b:Button=ui.btn(r,"Computer"+id,title,cb,w,hot)
	if not hot:
		b.add_theme_stylebox_override("normal",g.style(Color("20454c"),Color("86b3ab"),6))
		b.add_theme_stylebox_override("hover",g.style(Color("315961"),Color("d9e2c0"),6))
		b.add_theme_color_override("font_color",Color("eff4df"))
	return b

func _nav()->void:
	var r:HBoxContainer=ui.row()
	if current!="desk" and current!="pause" and seated:_button(r,"Desktop","回桌面",_desktop,158.)
	if seated and current!="pause":_button(r,"Pause","暂停",pause_lesson,141.)
	if current=="pause":_button(r,"Resume","继续上机",resume_lesson,182.,true)
	_button(r,"Leave","离席" if seated else "放回去",leave,141.)

func _desktop()->void:
	_window("desk","下课前，请先保存")
	_banner("desk",175.,sequence,printed if not printed.is_empty() else grid)
	var tip:="“今天不用照着书做。把你最想留下来的十分钟，另存一份。”"
	if found:tip="边框上的铅笔字露了出来：“夏天不用交回去。”"
	if _paper():tip="打印机吐出半张纸。有人在边上写：放学后，记得回来。"
	if _echo():tip="打印机多走了一次纸。屏幕上写着「已打印 2 / 1」。"
	ui.words(tip,24,TEAL)
	var r:HBoxContainer=ui.row()
	_button(r,"Files","课件夹",_files,211.)
	_button(r,"Paint","点阵画",_paint,211.)
	_button(r,"Music","铃声练习",_sounds,211.)
	if last_app!="desk" or _paper():
		r=ui.row()
		if last_app!="desk":
			var tag:String={"files":"课件夹","paint":"点阵画","sound":"铃声练习"}[last_app]
			_button(r,"Continue","接着上次 · "+tag,_open.bind(last_app),315.)
		if _paper():_button(r,"Receipt","多印的一份" if _echo() else "我的印样",_receipt,239.,_echo())
	_nav()

func _open(which:String)->void:
	match which:
		"files":_files()
		"file":_file()
		"paint":_paint()
		"sound":_sounds()
		"receipt":_receipt()
		_ :_desktop()

func pause_lesson()->void:
	if not seated or not _own() or current=="pause":return
	previous=current
	resume_clip=song
	_window("pause","屏幕暗了下去。",640.)
	_save()
	ui.words("画布和音轨都原样留着。风扇停下，玻璃里只剩最后一排的椅子。",24,TEAL)
	if not resume_clip.is_empty():ui.words("继续时，会从第一拍重新播。",22,ui.QUIET)
	_nav()

func resume_lesson()->void:
	if not seated or not _own() or current!="pause":return
	var pending:=resume_clip
	resume_clip=""
	_open(previous)
	if not pending.is_empty():_play(pending)

func _notification(event:int)->void:
	if event==NOTIFICATION_APPLICATION_FOCUS_OUT or event==NOTIFICATION_APPLICATION_PAUSED:
		if seated and _own():pause_lesson()
		elif at_printer and _own():_silence()

func _files()->void:
	_window("files","课件夹    /    只读原稿")
	for k in 3:
		var r:HBoxContainer=ui.row()
		_button(r,"File"+str(k),("%02d    "%[k+1])+str(FILES[k]),select_file.bind(k),704.,k==folder_index)
	ui.words(DESC[folder_index],23,TEAL)
	_button(ui.row(),"Open","打开选中的课件",_file,311.,true)
	_nav()

func select_file(k:int)->void:
	if k<0 or k>2:return
	folder_index=k
	_files()

func _file()->void:
	_window("file",FILES[folder_index])
	match folder_index:
		0:
			_banner("desk",155.,"",LEAF)
			ui.words("上机练习 01  /  取窗台上的一片叶子，临摹成八行八列。",24)
			ui.words("带到画布会替换草稿，可按「撤销」退回来。",22,ui.QUIET)
			_button(ui.row(),"Trace","带到画布",_take_leaf,218.,true)
		1:
			ui.words("上机练习 02  /  找找两本作业的区别。",24,TEAL)
			ui.words("甲卷    下课后，请把耳机交回去。",27)
			ui.words("乙卷    下课后，请把夏天交回去。",27)
			if found:
				ui.words("有道红线把「夏天」圈了起来。批语：这个不用交。",24,ui.GOLD)
			else:
				status=ui.words("哪两个字像是有人偷偷改过？",22,ui.QUIET)
				var corrections:HBoxContainer=ui.row()
				_button(corrections,"Earphones","圈出「耳机」",_headset,239.)
				_button(corrections,"Circle","圈出「夏天」",_circle,239.)
		2:
			_banner("sound",101.,"130")
			status=ui.words("练习 03  /  勺响、翻页，广播在这里断了。",23,TEAL)
			var r:HBoxContainer=ui.row()
			_button(r,"Demo","听原稿",_play.bind("130"),174.)
			_button(r,"LoadDemo","接着编三拍",_take_demo,227.,true)
	_button(ui.row(),"Folder","回课件夹",_files,162.)
	_nav()

func _headset()->void:
	status.text="耳机线还绕在桌腿上。看看第二本作业里，什么东西交不回去？"
	speaker.strike(5,ui.volume)

func _circle()->void:
	found=true
	_sync()
	_file()
	_save()
	speaker.strike(3,ui.volume)

func _take_leaf()->void:
	_replace_grid(LEAF)
	_paint()
func _take_demo()->void:
	_replace_song("130")
	slot=2
	_sounds()

func _receipt()->void:
	_window("receipt","打印队列   /   2 份" if _echo() else "打印队列")
	if not _paper():
		ui.words("出纸口留着一排整齐的圆孔。坐上旁边的橙色椅子，画点什么，或给下课铃换个结尾。",24,TEAL)
		_nav()
		return
	_banner("paper",200.,recorded,printed if not printed.is_empty() else LEAF)
	if _echo():
		ui.words("反过来看，两张纸的边缘正好接上。背后有一行字：",23,ui.QUIET)
		var note:=str(LINES[int(recorded[-1])]) if not recorded.is_empty() else "原来你画的，是我们两张桌子拼在一起的样子。"
		if not printed.is_empty() and printed.count("0")==63:note="一个点是种子。两个点，就认得回去的路了。"
		ui.words("“"+note+"”",26,ui.GOLD)
	elif printed==BLANK:
		ui.words("白纸也有用。课间还没有结束。",24,TEAL)
	else:ui.words("纸还是热的。放学以后，再来看看。",24,TEAL)
	status=ui.words("第二份留在了同桌的键盘上。" if kept and _echo() else "印样只留在这场梦里。",22,ui.QUIET)
	var r:HBoxContainer=ui.row()
	if not recorded.is_empty():_button(r,"Listen","听我的课间",_play.bind(recorded),201.)
	if _echo() and not kept:_button(r,"Keep","给同桌留一份",_keep,236.,true)
	if _echo() and kept and not recorded.is_empty():
		var reversed_line:=recorded[2]+recorded[1]+recorded[0]
		_button(r,"OtherSide","听复写那一面",_play.bind(reversed_line),247.)
	_nav()

func _keep()->void:
	if not _echo():return
	kept=true
	_sync()
	_save()
	_receipt()
	speaker.strike(3,ui.volume)

func _history(stack:Array[String],old:String)->void:
	if stack.size()>=16:stack.pop_front()
	stack.push_back(old)
func _edit(s:String,i:int,value:int)->String:
	return s.left(i)+str(value)+s.substr(i+1)
func _replace_grid(new:String)->void:
	if grid!=new:_history(paper_undo,grid)
	grid=new

func _paint()->void:
	_window("paint","点阵画   /   八行八列",850.)
	var area:HBoxContainer=ui.row()
	area.add_theme_constant_override("separation",22)
	board=GridContainer.new()
	board.name="DrawPad"
	board.columns=8
	board.add_theme_constant_override("h_separation",2)
	board.add_theme_constant_override("v_separation",2)
	area.add_child(board)
	for k in 64:
		var cell:=Button.new()
		cell.name="Dot"+str(k)
		cell.focus_mode=Control.FOCUS_NONE
		cell.pressed.connect(_dot.bind(k))
		board.add_child(cell)
		cell.custom_minimum_size=Vector2(59,56)
		cells.append(cell)
		_cell(k)
	var tools:=VBoxContainer.new()
	tools.alignment=BoxContainer.ALIGNMENT_CENTER
	tools.add_theme_constant_override("separation",10)
	area.add_child(tools)
	_button(tools,"Ink","换墨 · "+str(PENS[pen]),_ink,248.)
	_button(tools,"Rubber","回到画笔" if pen==0 else "橡皮擦",_rubber,248.)
	_button(tools,"Undo","撤销",_undo_paper,248.)
	_button(tools,"Outline","套用银杏",_take_leaf,248.)
	_button(tools,"Clean","清纸",_clean,248.)
	_button(tools,"Print","保存并打印",_print_grid,248.,true)
	status=ui.words("轻点或拖动涂画。点同色格可擦掉，撤销按整笔算。",22,TEAL)
	_nav()

func _cell(k:int)->void:
	if swatches.is_empty():
		for c in Strip.INK:
			var tone:=Color(c)
			swatches.append([g.style(tone,tone.darkened(.07),2),g.style(tone.lightened(.09),Color("f1b45e"),2),g.style(tone.darkened(.07),Color("ffdd91"),2)])
	var tones:Array=swatches[int(grid[k])]
	for j in 3:cells[k].add_theme_stylebox_override(["normal","hover","pressed"][j],tones[j])
func _refresh_grid()->void:
	for i in cells.size():_cell(i)

func _dot(k:int)->void:
	if current!="paint" or stroke>=0:return
	_replace_grid(_edit(grid,k,0 if int(grid[k])==pen else pen))
	_cell(k)
	status.text="画布上有 %d 个色点。"%[64-grid.count("0")]

func _rubber()->void:
	pen=last_pen if pen==0 else 0
	_paint()
func _ink()->void:
	pen=(last_pen%3)+1
	last_pen=pen
	_paint()
func _clean()->void:
	_replace_grid(BLANK)
	_refresh_grid()
	status.text="纸清好了。刚才的画可以撤销回来。"
func _undo_paper()->void:
	if paper_undo.is_empty():
		status.text="已经是最早的一笔了。"
		return
	grid=paper_undo.pop_back()
	_refresh_grid()
	status.text="上一步已撤销。"

func _print_grid()->void:
	if stroke>=0:return
	printed=grid
	_post()
func _save_song()->void:
	recorded=sequence
	_post()
func _post()->void:
	posted=stage
	kept=false
	_save()
	_sync()
	_receipt()
	speaker.strike(6,ui.volume)
	status.text="仅本次上机保留，存档没有写入。" if stamp_unavailable else "［走纸］  针头走了一行。打印机安静了。"

# The journal handles all ordinary buttons. Paint is the only freehand gesture:
# one owner, one undo entry, no action outside the grid, rollback on cancel.
func _at_cell(p:Vector2)->int:
	if not is_instance_valid(board):return -1
	if cells.size()!=64 or cells[1].position.x<=.1 or cells[8].position.y<=.1:return -1
	var q:=board.get_global_transform_with_canvas().affine_inverse()*p
	if not Rect2(Vector2.ZERO,board.size).has_point(q):return -1
	var col:=clampi(floori((q.x+1.)/(cells[1].position.x-cells[0].position.x)),0,7)
	var row:=clampi(floori((q.y+1.)/(cells[8].position.y-cells[0].position.y)),0,7)
	return row*8+col

func _dab(k:int)->void:
	if k<0 or k>63 or int(grid[k])==stroke_ink:return
	grid=_edit(grid,k,stroke_ink)
	_cell(k)

func _stroke_to(k:int)->void:
	if k>=0 and stroke_last>=0 and k!=stroke_last:
		var a:=Vector2(stroke_last%8,int(stroke_last/8))
		var b:=Vector2(k%8,int(k/8))
		var n:=int(maxf(absf(a.x-b.x),absf(a.y-b.y)))
		for i in range(1,n+1):
			var c:=a.lerp(b,float(i)/n)
			_dab(roundi(c.x)+8*roundi(c.y))
	elif k>=0:_dab(k)
	stroke_last=k

func _cancel_stroke()->void:
	if stroke<0:return
	grid=stroke_before
	stroke=-1
	stroke_last=-1
	_refresh_grid()

func _input(e:InputEvent)->void:
	if not seated or not _own():return
	if current=="paint":
		if e is InputEventScreenTouch:
			if stroke>=0:
				if e.index==stroke and not e.pressed:
					if e.canceled:_cancel_stroke()
					else:
						_stroke_to(_at_cell(e.position))
						if stroke_before!=grid:_history(paper_undo,stroke_before)
						stroke=-1
						stroke_last=-1
						status.text="画布上有 %d 个色点。"%[64-grid.count("0")]
				get_viewport().set_input_as_handled()
				return
			if e.pressed and not e.canceled and ui.taps.is_empty():
				var id:=_at_cell(e.position)
				if id<0:return
				stroke=e.index
				stroke_before=grid
				stroke_ink=0 if int(grid[id])==pen else pen
				_stroke_to(id)
				get_viewport().set_input_as_handled()
				return
		if e is InputEventScreenDrag and stroke>=0:
			if e.index==stroke:_stroke_to(_at_cell(e.position))
			get_viewport().set_input_as_handled()
			return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_P:
			if current=="pause":resume_lesson()
			else:pause_lesson()
		elif e.keycode==KEY_Z and e.ctrl_pressed and current=="paint" and stroke<0:_undo_paper()
		elif e.keycode==KEY_Z and e.ctrl_pressed and current=="sound":_undo_song()
		elif e.keycode==KEY_SPACE and current=="sound":_preview()
		else:return
		get_viewport().set_input_as_handled()

func _sounds()->void:
	_window("sound","铃声练习   /   另存为课间",858.)
	_banner("sound",106.,sequence)
	var r:HBoxContainer=ui.row()
	for i in 3:
		_button(r,"Slot"+str(i),"第%d拍  ·  %s"%[i+1,SOUNDS[int(sequence[i])]],_choose_slot.bind(i),241.,i==slot)
	status=ui.words("点一拍，再选下面的声音。空拍也算，可以试听或交换。",23,TEAL)
	r=ui.row()
	for n in [1,2,3,4,0]:_button(r,"Note"+str(n),SOUNDS[n],_note.bind(n),145.)
	r=ui.row()
	_button(r,"Swap","和下拍交换",_swap,215.)
	_button(r,"UndoSound","撤销",_undo_song,143.)
	_button(r,"Reset","恢复原稿",_reset_song,175.)
	r=ui.row()
	_button(r,"Preview","试听",_preview,159.)
	_button(r,"SaveMusic","另存为课间",_save_song,243.,true)
	_nav()

func _replace_song(new:String)->void:
	if new!=sequence:_history(music_undo,sequence+str(slot))
	sequence=new
func _choose_slot(k:int)->void:
	slot=k
	_sounds()
func _note(n:int)->void:
	_replace_song(_edit(sequence,slot,n))
	slot=(slot+1)%3
	_sounds()
	status.text="［"+str(SOUNDS[n])+"］  接着编第 %d 拍。"%[slot+1]
	speaker.strike(n,ui.volume)
func _swap()->void:
	var b:=(slot+1)%3
	var q:=_edit(sequence,b,int(sequence[slot]))
	_replace_song(_edit(q,slot,int(sequence[b])))
	slot=b
	_sounds()
	status.text="已交换。想听听顺序有什么变化吗？"
func _undo_song()->void:
	if music_undo.is_empty():
		status.text="已经是最早的一版了。"
		return
	var s:String=music_undo.pop_back()
	sequence=s.left(3)
	slot=int(s[3])
	_sounds()
	status.text="撤销了上一处改动。"
func _reset_song()->void:
	_replace_song("130")
	slot=0
	_sounds()
func _preview()->void:_play(sequence)
func _play(line:String)->void:
	if not _valid(line,3,"01234") or not _own():return
	_silence()
	song=line
	beat=0
	_step()
func _step()->void:
	var key:=int(song[beat])
	speaker.strike(key,ui.volume)
	if is_instance_valid(strip) and strip.sheet=="sound":
		strip.index=beat
		strip.queue_redraw()
	if is_instance_valid(status):
		status.text=("静音   /   " if ui.volume==0 else "")+"第 %d 拍   ·   %s"%[beat+1,SOUNDS[key]]
func _silence()->void:
	if is_instance_valid(speaker):speaker.stop()
	song=""
	beat=-1
	beat_time=0.
	if is_instance_valid(strip) and strip.index>=0:
		strip.index=-1
		strip.queue_redraw()
func _process(dt:float)->void:
	if not _own():
		_release()
		return
	if ui.volume==0 and speaker.playing:speaker.stop()
	if beat<0:return
	beat_time+=dt
	if beat_time<.63:return
	beat_time-=.63
	beat+=1
	if beat<3:_step()
	else:
		var words:=PackedStringArray()
		for n in song:words.append(SOUNDS[int(n)])
		_silence()
		if is_instance_valid(status):status.text="三拍结束    /    "+"  ·  ".join(words)

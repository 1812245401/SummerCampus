extends Node3D

# A world object, not a checklist. Read the actual papers by tapping their
# rectangular marks. Fold one anonymously, launch while facing out over the
# playing field, and come back when the light is different.
const DIR:="res://assets/day16/"
const SAVE:="user://after-school16.cfg"
const WALL:=Vector3(101.84,13.525,-22.67)
const BOOK:=Vector3(101.586,12.659,-20.37)
const CENTRES=[Vector2(204,-51),Vector2(151,-22),Vector2(99,8)]
const WALL_INKS=[
	["ink-time.png",1,3,-4.71,1.47],
	["ink-confession.png",1,3,3.83,1.65],
	["ink-rain.png",1,4,-4.14,1.49],
	["ink-soccer.png",2,0,-4.61,1.63],
	["ink-basket.png",0,1,-4.41,1.45],
	["ink-game.png",2,4,2.96,1.76]]
const LETTERS=[
	["把雨借给今天。","周五，白线上全是太阳。鞋底又响了一下午。","青绿色"],
	["给纸船画条河。","晨读前，操场结了一层浅水。一只小船停在内道边。","浅蓝色"],
	["把第二只饭团留给我。","抽屉里有一张油纸，边角还沾着芝麻。","麦芽色"],
	["我替你听着铃。","最后一个和弦落下去，教室才开始安静。","杏红色"],
	["我跟你一起举手。","这次没数到三。有两只手同时举了起来。","米白色"],
	["把画纸往左接一张。","右下角多了个操场。树影一直落到跑道外边。","青绿色"],
	["我在楼下等你。","还伞的那天没下雨。我们还是撑着它走了一段。","浅蓝色"],
	["一起等窑冷下来。","杯口都不太圆。放在窗台上，刚好挨得住。","麦芽色"],
	["我把秒表按停了。","最后一圈用了整整一个夏天。","杏红色"],
	["把我旁边的位置空出来。","风吹得厉害。靠近一点，照片里终于没有缝。","米白色"],
	["把最后一个音藏起来。","铃声短了一拍。那一拍正好够你把话说完。","青绿色"],
	["替你把云夹进书里。","多年以后，纸页发黄了。里面那朵云还是白的。","浅蓝色"]]
const COLOURS=["81b69d","88b2d9","e1bd74","db8470","e6dfc6"]

var g:Node3D
var ui:Node
var day:Node
var art:Dictionary={}
var paper:Texture2D
var book:Texture2D
var marks:Array=[]
var writings:Array=[]
var board_mark:MeshInstance3D
var pin:MeshInstance3D
var letter:MeshInstance3D
var glider:MeshInstance3D
var pool:OmniLight3D
var stage:="day"
var frozen:=false
var fav:=-1
var sent:=-1
var posted:=""
var replies:int=0
var seen:int=0
var ready_note:=false
var pages_seen:=0
var ink_seen:=0
var flight_sec:=-1.
var launch_at:=Vector3.ZERO
var launch_dir:=Vector3.ZERO
var reading:=-1
var paper_tier:="flat"
var invite:Node3D
var intro_kept:=false
var intro_at:=Vector3(119.5685,11.83,-31.12)

func install(host:Node3D)->void:
	g=host
	ui=g.dusk
	day=g.day16
	var schema:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(DIR+"pages.json"))
	for a:Dictionary in schema.art:art[a.file]=a
	for data:Dictionary in art["wishes.png"].regions:
		if data.id!="heading":marks.append(data)
	paper=load(DIR+"wishes.png")
	book=load(DIR+"notebook.png")
	board_mark=quad("WishBoard",WALL,Vector2(2.54,1.27),paper)
	board_mark.rotation_degrees.y=-90.
	var back:MeshInstance3D=ui.world.slab(self,WALL+Vector3(.025,0,0),Vector3(.039,1.334,2.601),"705443")
	back.name="CorkEdge"
	var chalk=quad("ChalkResidue",WALL+Vector3(.047,0,0),Vector2(4.20,2.1),load(DIR+"chalk-trace.png"),true)
	chalk.rotation_degrees.y=-90.
	var cover:MeshInstance3D=ui.world.slab(self,BOOK-Vector3(0,.009,0),Vector3(.249,.017,.489),"836648")
	cover.name="ExerciseBook"
	var leaf=quad("OpenBook",BOOK,Vector2(.48,.24),book)
	leaf.basis=Basis(Vector3.UP,-PI*.5)*Basis(Vector3.RIGHT,-PI*.5)
	for x in [-.115,.116]:
		ui.world.slab(self,BOOK+Vector3(x,.008,.014),Vector3(.008,.008,.174),"305776" if x<0 else "b9634a")
	for d:Array in WALL_INKS:
		var point:Vector2=CENTRES[d[1]]
		var at:=Vector3(point.x-49.142,.28+3.85*d[2]+d[4],point.y+d[3])
		var texture:Texture2D=load(DIR+str(d[0]))
		var data:Dictionary=art[d[0]]
		var w:=float(data.display_m[0])
		var h:=float(data.display_m[1])
		var pad=quad("Paint"+str(writings.size()),at+Vector3(.018,0,0),Vector2(w+.30,h+.094),load(DIR+"old-paint.png"),true)
		pad.rotation_degrees.y=-90.
		var ink=quad("Pen"+str(writings.size()),at,Vector2(w,h),texture,true)
		ink.rotation_degrees.y=-90.
		writings.append({"centre":at,"height":.28+3.85*d[2],"data":data,"image":texture})
	sign_band(1,Vector3(177.7,7.42,-58.608),2.05,180.)
	sign_band(6,Vector3(104.8,14.832,-29.604),1.37,180.)
	letter=ui.world.slab(self,Vector3.ZERO,Vector3(.015,.103,.165),"f3dfae")
	for s in [-1.,1.]:
		var stripe:MeshInstance3D=ui.world.slab(letter,Vector3(-.01,.015,s*.04),Vector3(.002,.004,.093),"956e53")
		stripe.rotation.x=s*.47
	letter.name="FoldedReply"
	pin=ui.world.slab(self,Vector3.ZERO,Vector3(.012,.032,.055),"bf6249")
	pin.name="Thumbtack"
	glider=paper_plane()
	pool=ui.world.bulb(Vector3(100.82,14.148,-22.37),"ffda9e",3.34,0.)
	pool.reparent(self)
	pool.name="WarmWallPad"
	load_state()
	build_invite()
	refresh_physical()
	set_process(false)

func quad(title:String,p:Vector3,extent:Vector2,tex:Texture2D,cutout:bool=false)->MeshInstance3D:
	var q:=QuadMesh.new()
	q.size=extent
	var v:=MeshInstance3D.new()
	v.name=title
	v.mesh=q
	v.position=p
	var ink:=StandardMaterial3D.new()
	ink.albedo_texture=tex
	ink.roughness=.91
	ink.metallic_specular=.11
	ink.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ink.emission_enabled=true
	ink.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
	ink.emission_texture=tex
	ink.emission=Color("fff4e4")
	ink.emission_energy_multiplier=.185
	if cutout:
		ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		ink.alpha_scissor_threshold=.25
	v.material_override=ink
	v.visibility_range_end=19.
	v.visibility_range_end_margin=2.
	v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(v)
	return v

func sign_band(index:int,at:Vector3,width:float,yaw:float)->void:
	var sign:Texture2D=load(DIR+"signs.png")
	var v=quad("Panel"+str(index),at,Vector2(width,width/6.),sign)
	v.rotation_degrees.y=yaw
	var mat:=v.material_override as StandardMaterial3D
	mat.uv1_scale=Vector3(.997,.122,1.)
	mat.uv1_offset=Vector3(.0015,float(index)/8.+.0015,0.)

func paper_plane()->MeshInstance3D:
	var a:=Vector3(0,.008,-.186)
	var b:=Vector3(-.143,.052,.117)
	var c:=Vector3(-.02,0,.083)
	var d:=Vector3(.02,0,.083)
	var e:=Vector3(.143,.052,.117)
	var f:=Vector3(0,-.054,.095)
	var mesh:=ArrayMesh.new()
	var arr:Array=[]
	arr.resize(Mesh.ARRAY_MAX)
	var vertices:=PackedVector3Array([a,b,c,a,c,f,a,f,d,a,d,e])
	arr[Mesh.ARRAY_VERTEX]=vertices
	var cols:=PackedColorArray()
	for j in 12:
		cols.append(Color("eef0fe") if j<=2 else (Color("405b7c") if j<9 else Color("afc9e7")))
	arr[Mesh.ARRAY_COLOR]=cols
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	var ink:=StandardMaterial3D.new()
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo=true
	ink.cull_mode=BaseMaterial3D.CULL_DISABLED
	var v:=MeshInstance3D.new()
	v.material_override=ink
	v.mesh=mesh
	v.name="MarginGlider"
	add_child(v)
	v.hide()
	return v

func save()->void:
	if OS.get_name()!="Android" and OS.get_environment("DUSK151_SAVE_TEST")!="yes":return
	var c:=ConfigFile.new()
	for k in ["fav","sent","posted","replies","seen","ready_note","pages_seen","ink_seen","intro_kept"]:c.set_value("desk",k,get(k))
	c.set_value("desk","version",1)
	if c.save(SAVE)!=OK:push_warning("The after-school journal could not be stored")
func load_state()->void:
	if OS.get_name()!="Android" and OS.get_environment("DUSK151_SAVE_TEST")!="yes":return
	var c:=ConfigFile.new()
	if c.load(SAVE)!=OK or c.get_value("desk","version",0)!=1:return
	fav=clampi(int(c.get_value("desk","fav",-1)),-1,11)
	sent=clampi(int(c.get_value("desk","sent",-1)),-1,11)
	posted=str(c.get_value("desk","posted",""))
	replies=clampi(int(c.get_value("desk","replies",0)),0,4095)
	seen=clampi(int(c.get_value("desk","seen",0)),0,4095)
	ready_note=bool(c.get_value("desk","ready_note",false))
	pages_seen=clampi(int(c.get_value("desk","pages_seen",0)),0,3)
	ink_seen=clampi(int(c.get_value("desk","ink_seen",0)),0,63)
	intro_kept=bool(c.get_value("desk","intro_kept",false)) or replies>0 or sent>=0 or fav>=0
	if sent>=0:fav=-1
	else:ready_note=false
func refresh_physical()->void:
	letter.visible=sent>=0 and ready_note
	pin.visible=letter.visible or fav>=0 or sent>=0
	if fav>=0 or sent>=0 or replies:
		intro_kept=true
		invite.hide()
	var which:=sent if sent>=0 else fav
	if which<0:return
	var q:Array=marks[which].uv
	var px:=.25*float(q[0])+.75*float(q[2])
	var py:=.16*float(q[1])+.84*float(q[3])
	letter.position=WALL+Vector3(-.014,(.5-py)*1.27,(px-.5)*2.54)
	pin.position=letter.position+Vector3(-.013,.043,.003)
	(pin.material_override as StandardMaterial3D).albedo_color=Color(COLOURS[which%5])
	(glider.material_override as StandardMaterial3D).albedo_color=Color(COLOURS[which%5])
func set_phase(value:String)->void:
	stage=value
	pool.light_energy=.51 if value=="night" else (.289 if value=="dusk" else .0)
	if sent>=0 and not posted.is_empty() and posted!=value and not ready_note:
		ready_note=true
		refresh_physical()
		save()
func set_suspended(value:bool)->void:
	frozen=value
	glider.visible=flight_sec>=0. and not ui.active
	set_process(not frozen and flight_sec>=0.)
func region(p:Vector3)->String:
	if not intro_kept and replies==0 and fav<0 and sent<0 and absf(p.y-11.83)<.39 and p.z< -29.61 and p.distance_to(intro_at)<2.048:return "start"
	if absf(p.y-11.83)<.415 and p.x>95.25 and p.x<101.91:
		if p.x>99.24 and absf(p.z-BOOK.z)<.96:return "book"
		if p.x>99.24 and absf(p.z-WALL.z)<1.83:return "wall"
	for j in writings.size():
		var w:Dictionary=writings[j]
		var dx:float=w.centre.x-p.x
		if dx>0. and dx<2.15 and absf(p.y-w.height)<.45 and absf(p.z-w.centre.z)<.79:return "ink:"+str(j)
	if absf(p.y-11.83)<.415 and p.x>95.39 and p.x<99.24 and p.z>-28.84 and p.z< -15.16:
		if fav>=0:return "wind"
		if ready_note:return "return"
		if sent>=0 and flight_sec<0.:return "tomorrow"
	return ""
func prompt(at:Vector3)->String:
	var key:=region(at)
	if key.begins_with("ink:"):
		var where:Vector3=writings[int(key.get_slice(":",1))].centre
		var gaze:Vector3=-g.player.cam.global_transform.basis.z
		if gaze.dot((where-g.player.cam.global_position).normalized())<.115:return ""
	match key:
		"start":return "第一封信 · 纸飞机"
		"tomorrow":return "翻到另一个时刻"
		"return":return "转身看愿望墙"
		"wall":return "一封回信" if ready_note else "看愿望墙"
		"book":return "翻开错题本"
		"wind":return "借风放飞" if looking_out() else "朝操场转身"
		"":return ""
		_:return "墙上的笔迹"
func looking_out()->bool:
	var gaze:Vector3=-g.player.cam.global_transform.basis.z
	return gaze.x< -.39 and absf(gaze.y)<.83
func interact()->void:
	if ui.active:return
	var place:=region(g.player.global_position)
	if place=="start":invitation()
	elif place=="tomorrow":day.journal()
	elif place=="return":
		g.player.face(WALL)
		day.say("［信纸沙沙响］   走近愿望墙，打开那封信。",4.8)
	elif place=="wall":
		if ready_note and sent>=0:reply()
		else:show_board()
	elif place=="book":read_page(0)
	elif place.begins_with("ink:"):ink_page(int(place.get_slice(":",1)))
	elif place=="wind":
		if looking_out():launch()
		else:
			ui.page("wind","空平台   /   风是从背后来的","风把纸角掀了起来。",764)
			ui.words("用右手转动视角，面向栏杆外的操场。也可以点下方按钮，让视角自动对准操场再放飞。",25)
			var r:=ui.row() as HBoxContainer
			ui.btn(r,"WishTurn","我自己转身",ui.close,196.)
			ui.btn(r,"WishAutoWind","转身后放飞",auto_wind,205.,true)

func build_invite()->void:
	invite=Node3D.new()
	invite.name="LetterAtClassDoor"
	add_child(invite)
	invite.position=Vector3(118.458,13.406,-29.584)
	invite.rotation.y=PI
	invite.rotation.z=.043
	ui.world.slab(invite,Vector3.ZERO,Vector3(.48,.334,.013),"eee1ba")
	ui.world.slab(invite,Vector3(-.117,.165,.011),Vector3(.083,.037,.005),"ae986e")
	ui.world.slab(invite,Vector3(.143,.168,.011),Vector3(.093,.035,.005),"ae986e")
	ui.world.print_card(invite,Vector3(0,.082,.013),"给下一个路过的人",.000987,"50342b")
	ui.world.print_card(invite,Vector3(.008,-.004,.012),"四楼   ·   窗外有风",.000797,"325d6b")
	var fold_mark:=paper_plane()
	fold_mark.reparent(invite)
	fold_mark.position=Vector3(.018,-.103,.047)
	fold_mark.rotation=Vector3(PI*.46,.58,.87)
	fold_mark.scale=Vector3.ONE*.47
	fold_mark.show()
	var m:=fold_mark.material_override as StandardMaterial3D
	m.albedo_color=Color("357496")
	invite.visible=not intro_kept
	var stair_tip:=Node3D.new()
	stair_tip.name="ChalkArrow"
	add_child(stair_tip)
	stair_tip.position=Vector3(111.97,13.05,-29.593)
	stair_tip.rotation.y=PI
	ui.world.slab(stair_tip,Vector3.ZERO,Vector3(.484,.166,.007),"dbc8a7")
	ui.world.print_card(stair_tip,Vector3(0,0,.006),"四楼平台    →",.00117,"423436")

func diary_hint()->String:
	if ready_note:return "有封回信送到了二教四楼。"
	if sent>=0:return "纸飞机已飞走。选另一个时刻，再去找寄信的那面墙。"
	if fav>=0:return "你手里还握着一架纸飞机。到四楼平台，转身望向操场。"
	if replies==0:return "第一次来？试试「给明天留句话」，让风带走一架纸飞机。"
	if day.modules.has("lunch") and day.modules.has("sports"):return "纸条里提到的事，可以去午市和操场亲手试一试。"
	return ""
func invitation()->void:
	ui.world.paper()
	ui.page("wishInvite","没有署名的信    /    二教四楼","把今天的愿望，折成一架纸飞机。",843)
	ui.words("点一张纸条，给它回句话。去栏杆前转向操场，借风把纸飞机送出去。",25)
	ui.words("打开「手记」换个时刻，再回到墙前。",23,ui.GOLD)
	ui.words("愿望墙在走廊右边尽头。「从平台开始」会把你带到墙前，可从手记回到这里。",22,ui.QUIET)
	var r:HBoxContainer=ui.row()
	ui.btn(r,"WishSkip","先逛一逛",skip,176.)
	ui.btn(r,"WishWalk","我走过去",walk_there,174.)
	ui.btn(r,"WishStart","从平台开始",go,218.,true)
func skip()->void:
	intro_kept=true
	invite.hide()
	ui.close()
func walk_there()->void:
	skip()
	day.say("面向教室往右走，到走廊尽头左转，看平台左侧的愿望墙。",8.)

func agenda()->void:
	ui.page("wishAgenda","楼梯尽头   /   二教四楼","给明天留句话",809)
	var tip:="朝着教室门时向右走。经过楼梯、两间卫生间和办公室，走到采光很好的大平台。"
	if fav>=0:tip="纸飞机还在你手心里。站到大平台靠栏杆的一半，转向操场，就能把它送出去。"
	if sent>=0:tip="过一会儿，到手记里换个时刻再去看。风会替你把回信送到那面愿望墙。"
	if ready_note:tip="二教四楼，原来那张纸条的位置多了一封信。"
	ui.words(tip,25)
	ui.words("翻过 %d 张纸   ·   收到 %d 封回信   ·   只留在这台设备上"%[pop(seen),pop(replies)],21,ui.GOLD)
	ui.words("选择「从平台开始」会移动到墙前，可在手记里回到之前的位置。",22,ui.QUIET)
	var r:=ui.row() as HBoxContainer
	ui.btn(r,"WishBack","回手记",day.journal,171.)
	ui.btn(r,"WishWalk","我走过去",ui.close,163.)
	ui.btn(r,"WishStart","从平台开始",go,216.,true)
func go()->void:
	intro_kept=true
	invite.hide()
	day.travel(Vector3(99.74,11.917,-22.68),WALL)

func pop(mask:int)->int:
	var n:=0
	for i in 12:n+=int((mask&(1<<i))!=0)
	return n
func show_board()->void:
	ui.page("wall","放学以后   /   轻点一张便利贴","有十二个人，在这里许过愿。",986)
	var panel:TextureRect=ui.centre_image(paper,976.,488.)
	for j in marks.size():
		var b:=Button.new()
		b.name="Wish"+str(j+1)
		b.focus_mode=Control.FOCUS_NONE
		b.mouse_filter=Control.MOUSE_FILTER_STOP
		var q:Array=marks[j].uv
		for key in ["normal","hover","pressed","focus"]:
			var stroke:=StyleBoxFlat.new()
			stroke.bg_color=Color(1,1,1,.098 if key!="normal" else .0)
			stroke.border_color=Color("ddd09d") if key!="normal" else Color("778e82")
			stroke.set_border_width_all(3 if key!="normal" else (2 if (replies&(1<<j))!=0 else 0))
			b.add_theme_stylebox_override(key,stroke)
		b.pressed.connect(read_wish.bind(j))
		panel.add_child(b)
		b.position=Vector2(float(q[0])*976.,float(q[1])*488.)
		b.size=Vector2(float(q[2])-float(q[0]),float(q[3])-float(q[1]))*Vector2(976.,488.)
	var row:HBoxContainer=ui.row()
	ui.btn(row,"WishPrint","读大字",text_only.bind(0),177.)
	if fav>=0:ui.btn(row,"WishPeek","手里的飞机",read_wish.bind(fav),196.)
	ui.btn(row,"DayClose","离开",ui.close,161.,true)
func text_only(start:int)->void:
	ui.page("wallList","放学以后   /   大字版","墙上的纸条",899.)
	for j in range(start,mini(12,start+4)):
		ui.btn(ui.row(),"WishRead"+str(j+1),str(j+1).pad_zeros(2)+"    "+marks[j].text,read_wish.bind(j),858.)
	var r:HBoxContainer=ui.row()
	ui.btn(r,"WishWall","看整面墙",show_board,170.)
	ui.btn(r,"WishNext","下一页" if start<8 else "第一页",text_only.bind((start+4)%12),170.)
	ui.btn(r,"DayClose","离开",ui.close,160.,true)
func crop(tex:Texture2D,region_data:Dictionary,w:float)->void:
	var im:=AtlasTexture.new()
	im.atlas=tex
	var t:Array=region_data.px
	im.region=Rect2(t[0],t[1],t[2]-t[0],t[3]-t[1])
	im.filter_clip=true
	ui.centre_image(im,w,w*im.region.size.y/im.region.size.x)
func read_wish(index:int)->void:
	reading=index
	seen|=1<<index
	save()
	ui.world.paper()
	ui.page("wishLeaf","纸页   /   %02d"%[index+1],marks[index].text,883.)
	crop(paper,marks[index],424.)
	var r:HBoxContainer
	if (replies&(1<<index))!=0:ui.words("那次的回信    “"+LETTERS[index][1]+"”",24,ui.GOLD)
	else:ui.words("背面空着。要回一句“"+LETTERS[index][0]+"”吗？",25)
	if sent>=0:ui.words("先前那封信还在路上。换一个时刻，回墙前看看。",22,ui.QUIET)
	elif fav>=0 and fav!=index:ui.words("只带得走一架。换一张，上一张会留在墙上。",22,ui.QUIET)
	r=ui.row()
	ui.btn(r,"WishWall","看别的",show_board,155.)
	ui.btn(r,"DayClose","放回墙上",ui.close,167.)
	if sent<0:ui.btn(r,"WishFold","带走纸飞机" if fav==index else ("换张纸折" if fav>=0 else "折好回信"),fold.bind(index),214.,true)
func fold(index:int)->void:
	if sent>=0 or index<0 or index>=marks.size():return
	fav=index
	save()
	refresh_physical()
	ui.close()
	day.cue("fold",WALL,"［折纸］   用左手向后退几步，再转向操场，点「借风放飞」。",6.)
func auto_wind()->void:
	if fav<0 or region(g.player.global_position)!="wind":return
	var pos:Vector3=g.player.global_position
	g.player.face(pos+Vector3(-26.,.34,-1.4))
	launch()
func launch()->void:
	var at:Vector3=g.player.global_position
	if region(at)!="wind" or fav<0:return
	ui.close()
	sent=fav
	posted=stage
	ready_note=false
	fav=-1
	save()
	refresh_physical()
	var gaze:Vector3=-g.player.cam.global_transform.basis.z
	launch_dir=Vector3(-1.,0.,clampf(gaze.z,-.44,.44)).normalized()
	launch_at=g.player.cam.global_position+Vector3(0,-.20,0)+launch_dir*.19
	glider.show()
	glider.position=launch_at
	flight_sec=.0
	set_process(true)
	day.cue("fold",launch_at,"［风翻动纸页］   点「手记」换个时刻，再到墙前收信。",5.)
func _process(dt:float)->void:
	if frozen or flight_sec<0.:return
	flight_sec+=dt
	var t:=minf(1.,flight_sec/4.3)
	var side:=Vector3(-launch_dir.z,0,launch_dir.x)
	var d:Vector3=launch_dir*(.35+19.6*t)+side*2.05*sin(3.9*t)*sin(t*PI)+Vector3.UP*(sin(3.75*t)*1.63-t*t*2.48)
	glider.position=launch_at+d
	glider.look_at(glider.position+launch_dir+Vector3.UP*(.26-.52*t))
	glider.rotate_object_local(Vector3.FORWARD,.47*sin(t*6.28))
	glider.scale=Vector3.ONE*maxf(.01,1.-smoothstep(.85,1.,t))
	if t>=1.:
		flight_sec=-1.
		glider.hide()
		glider.scale=Vector3.ONE
		set_process(false)
func reply()->void:
	if sent<0 or not ready_note:return
	var which:=sent
	replies|=1<<which
	sent=-1
	posted=""
	ready_note=false
	refresh_physical()
	save()
	ui.world.paper()
	day.time_left=0.
	day.subtitles.hide()
	ui.page("wishReply","一张新纸条   /   没有署名","“"+LETTERS[which][1]+"”",806.)
	ui.words("纸角还留着你的字。",22,ui.QUIET)
	ui.words(LETTERS[which][0],27,ui.GOLD)
	ui.words("折起的痕迹，正好是一架小飞机。",23)
	var r:HBoxContainer=ui.row()
	ui.btn(r,"WishWall","再看看墙",show_board,171.)
	ui.btn(r,"DayClose","收好回信",ui.close,194.,true)
	if day.modules.has("lunch") or day.modules.has("sports"):ui.btn(r,"WishContinue","再去别处看看",day.journal,208.)
func read_page(side:int)->void:
	pages_seen|=1<<side
	save()
	ui.world.paper()
	var data:Dictionary=art["notebook.png"].regions[side]
	ui.page("exercise","一张夹页   /   "+("左页" if side==0 else "右页"),"被划掉的那一步" if side==0 else "来回的声音",865.)
	var row:=ui.row() as HBoxContainer
	var r:=TextureRect.new()
	r.texture=book
	r.custom_minimum_size=Vector2(800,400)
	r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(r)
	var nav:HBoxContainer=ui.row()
	ui.btn(nav,"BookOther","翻到另一页",read_page.bind(1-side),185.)
	ui.btn(nav,"BookZoom","看清这页",plain_book.bind(side),180.)
	ui.btn(nav,"DayClose","合上",ui.close,160.,true)
func plain_book(side:int)->void:
	var data:Dictionary=art["notebook.png"].regions[side]
	ui.page("exerciseText","涂改处   /   大字版","边上的批注",724)
	ui.words(data.text,24)
	var nav:HBoxContainer=ui.row()
	ui.btn(nav,"BookOther","另一页",plain_book.bind(1-side),160.)
	ui.btn(nav,"BookBack","原稿",read_page.bind(side),164.)
	ui.btn(nav,"DayClose","合上",ui.close,160.,true)
func ink_page(which:int)->void:
	ink_seen|=1<<which
	save()
	var d:Dictionary=writings[which]
	ui.page("ink","墙面   /   有人来过","笔迹压在旧漆上。",829)
	var layered:=CenterContainer.new()
	ui.body.add_child(layered)
	var view:=ColorRect.new()
	layered.add_child(view)
	view.color=Color("e5dfce")
	view.custom_minimum_size=Vector2(758,237)
	var fragment:=TextureRect.new()
	fragment.texture=d.image
	fragment.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	fragment.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.add_child(fragment)
	ui.full(fragment)
	ui.words(d.data.regions[0].text,24,ui.QUIET)
	ui.btn(ui.row(),"DayClose","接着走",ui.close,185.,true)

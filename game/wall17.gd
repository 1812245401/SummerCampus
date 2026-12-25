extends Node3D
# The ink is scenery. Reading it requires no progress, reply or unlock.
const DIR:="res://assets/day16/"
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
var g:Node3D
var ui:Node
var day:Node
var art:Dictionary={}
var paper:Texture2D
var book:Texture2D
var marks:Array=[]
var writings:Array=[]
var board_mark:MeshInstance3D
var pool:OmniLight3D
var frozen:=false
var extra:Dictionary={}
const HAND=["离高考还有 31 天    /    30  天啦！", "6.9  考完在这等我    /    好，别又跑错楼", "谁把我伞拿走了    /    在你柜子上面！！", "高三最后一场  3:2    /    明明是 3:3", "下课占场！    /    我带球  你带水", "明早还吃冷粉吗    /    吃，帮我多放点辣"]
func place_ink17()->void:
	if art.is_empty():
		var schema:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(DIR+"pages.json"))
		for a:Dictionary in schema.art:art[a.file]=a
	for d:Array in WALL_INKS:
		var point:Vector2=CENTRES[d[1]]
		var at:=Vector3(point.x-49.142,.28+3.85*d[2]+d[4],point.y+d[3])
		var texture:Texture2D=preload("res://chalk17.gd").surface_image("ink17-"+str(writings.size()))
		var data:Dictionary=art[d[0]].duplicate(true)
		data.regions[0].text=HAND[writings.size()]
		data.regions[0].id="ink17-"+str(writings.size())
		var w:=float(data.display_m[0])
		var h:=float(data.display_m[1])
		var ink=quad("Pen"+str(writings.size()),at,Vector2(w,h),texture,true)
		ink.rotation_degrees.y=-90.
		writings.append({"centre":at,"height":.28+3.85*d[2],"data":data,"image":texture})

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
	place_ink17()
	sign_band(1,Vector3(177.7,7.42,-58.608),2.05,180.)
	sign_band(6,Vector3(104.8,14.832,-29.604),1.37,180.)
	pool=ui.world.bulb(Vector3(100.82,14.148,-22.37),"ffda9e",3.34,0.)
	pool.reparent(self)
	var path:="res://assets/voices17.json"
	if FileAccess.file_exists(path):
		var parser:=JSON.new()
		if parser.parse(FileAccess.get_file_as_string(path))==OK and parser.data is Dictionary:
			extra=parser.data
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

func set_phase(st:String)->void:
	pool.light_energy=.52 if st=="night" else (.34 if st=="dusk" else 0.)
	pool.visible=pool.light_energy>0.
func set_suspended(v:bool)->void:
	frozen=v

func region(p:Vector3)->String:
	if frozen or ui.modal or g.player.flying:return ""
	var gaze:Vector3=-g.player.cam.global_transform.basis.z
	if gaze.x<.04:return ""
	if absf(p.y-11.83)<.415 and p.x>95.25 and p.x<101.91:
		if p.x>99.24 and absf(p.z-BOOK.z)<.96:return "book"
		if p.x>99.24 and absf(p.z-WALL.z)<1.83:return "wall"
	for j in writings.size():
		var w:Dictionary=writings[j]
		var dx:float=w.centre.x-p.x
		if dx>0. and dx<2.15 and absf(p.y-w.height)<.45 and absf(p.z-w.centre.z)<.79:return "ink:"+str(j)
	return ""
func prompt(at:Vector3)->String:
	var key:=region(at)
	if key.begins_with("ink:"):
		var where:Vector3=writings[int(key.get_slice(":",1))].centre
		var gaze:Vector3=-g.player.cam.global_transform.basis.z
		if gaze.dot((where-g.player.cam.global_position).normalized())<.115:return ""
	match key:
		"wall":return "看愿望墙"
		"book":return "翻开错题本"
		"":return ""
		_:return "看墙上的字"
func interact()->void:
	if ui.modal or ui.active:return
	var here:Vector3=g.player.global_position
	if prompt(here).is_empty():return
	var where:=region(here)
	ui.world.paper()
	if where=="wall":show_board()
	elif where=="book":read_page(0)
	elif where.begins_with("ink:"):ink_page(int(where.get_slice(":",1)))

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
			stroke.set_border_width_all(3 if key!="normal" else 0)
			b.add_theme_stylebox_override(key,stroke)
		b.pressed.connect(read_wish.bind(j))
		panel.add_child(b)
		b.position=Vector2(float(q[0])*976.,float(q[1])*488.)
		b.size=Vector2(float(q[2])-float(q[0]),float(q[3])-float(q[1]))*Vector2(976.,488.)
	var row:HBoxContainer=ui.row()
	ui.btn(row,"WishPrint","读大字",text_only.bind(0),177.)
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
	ui.world.paper()
	ui.page("wishLeaf","愿望墙",marks[index].text,865.)
	crop(paper,marks[index],417.)
	for mark:Dictionary in extra.get("wishes",[]):
		if mark.get("id","")==marks[index].id:
			ui.words("纸角的小字    "+str(mark.get("back","")),23,ui.QUIET)
			break
	var nav:HBoxContainer=ui.row()
	ui.btn(nav,"WishWall","看整面墙",show_board,194.)
	ui.btn(nav,"DayClose","放回墙上",ui.close,184.,true)
func read_page(side:int)->void:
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
	var d:Dictionary=writings[which]
	ui.page("ink","墙面   /   有人来过","墙上的粉笔字",829)
	var layered:=CenterContainer.new()
	ui.body.add_child(layered)
	var view:=ColorRect.new()
	layered.add_child(view)
	view.color=Color("613f34")
	view.custom_minimum_size=Vector2(758,237)
	var fragment:=TextureRect.new()
	fragment.texture=d.image
	fragment.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	fragment.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.add_child(fragment)
	ui.full(fragment)
	ui.words(d.data.regions[0].text,24,ui.QUIET)
	ui.btn(ui.row(),"DayClose","接着走",ui.close,185.,true)

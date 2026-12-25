extends Node3D
# All props in this strip are original. Their purpose is station recognition,
# not replication of real furnishings or private notices.
var world:Node3D
var screen:MeshInstance3D
var sticker:Node3D
var cassette:Node3D
var buzz_light:OmniLight3D
var bubble:Label3D
var ledger:Array[StaticBody3D]=[]
var groups:Dictionary={}
var clock:=0.
var traded:=false
var focus:=false
var saw_phone:=false
var had_footprints:=false
var dry_panel:Node3D
var old_ink:Node3D
const PHONE=Vector3(124.76,15.68,-30.23)

func add_box(at:Vector3,dims:Vector3,colour:String,turn:Vector3=Vector3.ZERO)->void:
	if not groups.has(colour):groups[colour]=[]
	groups[colour].append(Transform3D(Basis.from_euler(turn*PI/180.).scaled_local(dims),at))

func flush()->void:
	for colour:String in groups:
		var set:Array=groups[colour]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		var q:=BoxMesh.new()
		var ink:=StandardMaterial3D.new()
		ink.albedo_color=Color(colour)
		ink.roughness=.82
		q.material=ink
		mm.mesh=q
		mm.instance_count=set.size()
		for ix in set.size():mm.set_instance_transform(ix,set[ix])
		var view:=MultiMeshInstance3D.new()
		add_child(view)
		view.multimesh=mm
		view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.visibility_range_end=29.
		view.visibility_range_end_margin=3.
	groups.clear()

func solid(at:Vector3,size:Vector3)->void:
	var boundary:=StaticBody3D.new()
	boundary.position=at
	boundary.collision_layer=0
	var shape:=BoxShape3D.new()
	shape.size=size
	var hit:=CollisionShape3D.new()
	hit.shape=shape
	boundary.add_child(hit)
	add_child(boundary)
	ledger.append(boundary)

func mark(at:Vector3,text:String,sz:float,colour:String="424640",turn:float=0.)->Label3D:
	var t:Label3D=world.print_card(self,at,text,sz,colour,180.)
	t.rotation_degrees.z=turn
	t.visibility_range_end=13.
	t.visibility_range_end_margin=2.
	return t

func install(game_world:Node3D)->void:
	world=game_world
	name="AfterClass"
	# Tape, thumbtacks and a pasted-up class duty roster, all clear of doors.
	add_box(Vector3(121.47,17.02,-29.555),Vector3(1.24,.688,.045),"687566")
	for edge in [-1.,1.]:
		add_box(Vector3(121.47+edge*.64,17.02,-29.566),Vector3(.039,.748,.055),"b18c61")
		add_box(Vector3(121.47,17.02+edge*.354,-29.566),Vector3(1.306,.034,.055),"b18c61")
	for i in 3:
		var at:=Vector3(121.877-i*.4,17.04+.022*sin(float(i)),-29.585)
		add_box(at,Vector3(.337,.493,.005),"e8dabd" if i!=1 else "d8d7ba",Vector3(0,0,2.3-i*2.5))
		add_box(at+Vector3(0,.217,-.007),Vector3(.071,.031,.004),"a88764")
		mark(at+Vector3(0,.118,-.009),["今日值日","身边小事","午休提醒"][i],.00118,"814737")
		mark(at+Vector3(0,-.046,-.009),["第一组  擦黑板\n第二组  拖地\n第三组  倒垃圾","最后离开的人\n别忘了关灯。\n窗台放晴再收伞。","放好餐盘。\n饭票别塞进\n校服袖子里。"][i],.00079)
	for j in range(12):
		add_box(Vector3(120.59+.285*j,16.174+.032*sin(j*1.548),-29.535),Vector3(.066+.029*cos(j),.009,.004),"adae9c",Vector3(0,0,6*sin(j*1.2)))
	# A small cream and blue broom rack sits against the wall, away from the walking line.
	add_box(Vector3(122.62,15.768,-29.727),Vector3(.539,.15,.317),"6a8894")
	add_box(Vector3(122.62,15.849,-29.727),Vector3(.558,.022,.341),"96acaf")
	for i in 2:
		add_box(Vector3(122.52+i*.207,16.33,-29.708),Vector3(.027,1.29,.027),"b18c61",Vector3(0,0,-7+15*i))
		add_box(Vector3(122.46+i*.299,15.95,-29.70),Vector3(.194,.118,.117),"6a8894")
		for n in 11:
			add_box(Vector3(122.37+i*.299+n*.016,15.87+.011*sin(n),-29.71),Vector3(.013,.083,.074),"adb499")
	solid(Vector3(122.62,16.304,-29.72),Vector3(.556,1.24,.325))
	# Return shelf, forgotten workbooks and an old offline prop phone.
	add_box(Vector3(124.76,16.526,-29.738),Vector3(1.63,.052,.394),"b18c61")
	add_box(Vector3(124.76,16.071,-29.59),Vector3(1.574,.825,.056),"687566")
	for dx in [-.719,.719]:
		add_box(Vector3(124.76+dx,16.095,-29.722),Vector3(.041,.822,.37),"b18c61")
	add_box(Vector3(124.76,15.816,-29.737),Vector3(1.48,.039,.36),"b18c61")
	solid(Vector3(124.76,16.136,-29.739),Vector3(1.628,.899,.403))
	for j in 7:
		add_box(Vector3(124.17+.064*j,16.0,-29.70),Vector3(.055,.249+.038*cos(j),.216),["8b5b4e","687566","6a8894","b18c61"][j%4],Vector3(0,0,1.1*j))
	for j in 6:
		add_box(Vector3(125.187+.013*cos(j),16.572+j*.042,-29.735),Vector3(.249,.036,.32),"e8dabd",Vector3(0,3.+j*1.6,0))
		add_box(Vector3(125.186+.013*cos(j),16.592+j*.042,-29.736),Vector3(.259,.007,.33),["8b5b4e","687566","6a8894"][j%3],Vector3(0,3.+j*1.6,0))
	add_box(Vector3(124.76,17.009,-29.545),Vector3(.644,.223,.019),"e8dabd")
	mark(Vector3(124.76,17.015,-29.558),"失物自取",.00213,"864336")
	add_box(Vector3(124.76,16.636,-29.789),Vector3(.087,.156,.014),"253037",Vector3(-9,0,-5))
	screen=world.slab(self,Vector3(124.76,16.643,-29.80),Vector3(.073,.12,.005),"76aebb",.45)
	screen.rotation_degrees=Vector3(-9,0,-5)
	add_box(Vector3(124.759,16.563,-29.817),Vector3(.017,.006,.005),"b18c61")
	sticker=Node3D.new()
	add_child(sticker)
	sticker.name="PaperBoatOnShelf"
	sticker.position=Vector3(124.485,16.558,-29.797)
	sticker.rotation.y=.18
	world.slab(sticker,Vector3.ZERO,Vector3(.14,.005,.099),"cc8951")
	world.slab(sticker,Vector3(0,.004,0),Vector3(.13,.003,.088),"f4dec0")
	# Ink of a small folded boat on the sticker; +Z points up on
	# the card when the player looks down from the corridor.
	for edge in [-1.,1.]:
		world.slab(sticker,Vector3(.042*edge,.0068,-.012),Vector3(.033,.0015,.004),"a84333").rotation.y=-edge*.68
		world.slab(sticker,Vector3(.014*edge,.0068,.015),Vector3(.043,.0015,.004),"a84333").rotation.y=edge*.90
	world.slab(sticker,Vector3(0,.0068,-.022),Vector3(.062,.0014,.004),"a84333")
	world.slab(sticker,Vector3(0,.0068,-.002),Vector3(.112,.0014,.004),"a84333")
	world.slab(sticker,Vector3(-.002,.0068,.016),Vector3(.004,.0015,.037),"a84333")
	cassette=Node3D.new()
	add_child(cassette)
	cassette.name="LunchTapeOnShelf"
	cassette.position=Vector3(124.485,16.563,-29.797)
	cassette.rotation.y=-.123
	world.slab(cassette,Vector3.ZERO,Vector3(.149,.021,.096),"303337")
	world.slab(cassette,Vector3(0,.0118,.003),Vector3(.135,.0028,.062),"c8b284")
	world.slab(cassette,Vector3(0,.014,.002),Vector3(.099,.002,.025),"3b3738")
	world.slab(cassette,Vector3(0,.014,.026),Vector3(.125,.0015,.005),"923939")
	for x in [-.032,.032]:
		var reel:MeshInstance3D=world.disc(cassette,Vector3(x,.015,.002),.011,.002,"efe8d1")
		reel.rotation.x=0
		var spool:MeshInstance3D=world.disc(cassette,Vector3(x,.0165,.002),.005,.002,"2c3134")
		spool.rotation.x=0
	sticker.hide()
	buzz_light=world.bulb(Vector3(124.72,16.72,-29.931),"87d8fc",.92,.0)
	bubble=mark(Vector3(124.77,16.806,-29.708),"·  ·  ·",.00187,"b3ecf0")
	bubble.hide()
	# Two loose papers and a chalk trace near the non-obstructing turn.
	for j in 2:
		var p:=Vector3(133.65+j*.306,15.687,-29.86-j*.343)
		add_box(p,Vector3(.214,.005,.295),"e8dabd",Vector3(0,17+j*46,0))
		for n in range(6):
			var a:=deg_to_rad(float(17+j*46))
			add_box(p+Vector3(sin(a),0,cos(a))*(.028*n-.066)+Vector3.UP*.0038,Vector3(.151-.015*(n%3),.0017,.0024),"687566",Vector3(0,17+j*46,0))
	# Ballast hooks and slender class motto above the far jamb.
	var rail:=Vector3(129.155,17.076,-29.558)
	add_box(rail,Vector3(.416,.437,.023),"687566")
	mark(rail+Vector3(0,0,-.023),"轻 声\n慢 行",.00195,"ede4c6")
	flush()

func set_live(playing:bool)->void:
	for x in ledger:x.collision_layer=1 if playing else 0
	buzz_light.light_energy=.0
	saw_phone=false
	focus=false
	bubble.hide()
	visible=playing
	set_process(playing)

func exchange(value:bool)->void:
	traded=value
	sticker.visible=value
	cassette.visible=not value
	(screen.material_override as StandardMaterial3D).emission=Color("ffbd73") if traded else Color("7eceec")

func near_phone(pos:Vector3)->bool:
	if absf(pos.y-PHONE.y)>.464:return false
	return pos.z< -29.691 and Vector2(pos.x-PHONE.x,pos.z-PHONE.z).length()<1.34

func _process(dt:float)->void:
	clock+=dt
	var p:Vector3=world.g.player.global_position
	var d:=p.distance_to(PHONE)
	focus=near_phone(p)
	if d<2.62 and not saw_phone:
		saw_phone=true
		clock=0.
		world.play_at("buzz",Vector3(124.76,16.60,-29.81))
		if is_instance_valid(world.g.dusk):world.g.dusk.side_line("［两声短振］   失物架上，有什么亮了一下。",3.1)
	if d>4.6 and saw_phone:
		bubble.hide()
		buzz_light.light_energy=.0
		return
	bubble.visible=saw_phone and clock<3.3
	var pulse:=.06+(.335 if saw_phone and clock<1. else .095)*(.5+.5*cos(clock*(17. if clock<1. else 1.7)))
	buzz_light.light_energy=pulse
	(screen.material_override as StandardMaterial3D).emission_energy_multiplier=pulse*2.85

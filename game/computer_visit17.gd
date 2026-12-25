extends "res://computer_room16.gd"
# Quiet reuse of the original CRT modelling helpers, not its puzzle/save/UI.
# Coordinates are for a fictional room inside the existing A through-gallery.
const ROW17:=[-114.625,-112.544,-110.463,-108.382]
const BANK17:=[138.185,143.138]
const HEIGHT17:=5.213
const LAST17:=Vector3(143.968,HEIGHT17,-108.382)
const TROLLEY17:=Vector3(141.089,HEIGHT17,-108.311)
const LEAF17:="0011110001011010100110011010010101011010001111000001000000100000"
var host17:Node3D
var ui17:Node
var day17:Node
var held17:=false
var late17:=false
var phase17:=""
var quiet_line17:Label3D
var draw17:Label3D

func install(game:Node3D)->void:
	host17=game
	ui17=game.get("dusk")
	day17=game.get("day16")
	if not is_instance_valid(ui17):return
	build(ui17.get("text_font") as Font)
	set_phase("day")

func build(face:Font)->void:
	font=face
	blocks=StaticBody3D.new()
	blocks.name="PhysicalMachinesInAdminA"
	blocks.collision_layer=1
	blocks.collision_mask=0
	add_child(blocks)
	for row in ROW17.size():
		for side in BANK17.size():
			for col in 3:
				var p:=Vector3(float(BANK17[side])+.83*(col-1),HEIGHT17,float(ROW17[row]))
				station(p,row*6+side*3+col)
				terminal_count+=1
			batch("KeycapsA"+str(terminal_count),keys,BoxMesh.new(),5.65,false)
			generated_boxes+=keys.size()
			keys.clear()
	display17()
	var oval:=SphereMesh.new()
	oval.radius=.5
	oval.height=1.
	oval.radial_segments=12
	oval.rings=5
	batch("AdminAWorkstations",parts,BoxMesh.new(),34.,true)
	batch("AdminATaperedCases",tubes,housing(),34.,true)
	batch("AdminAPrinter",keys,BoxMesh.new(),9.5,false)
	batch("AdminAMice",mice,oval,19.,false)
	generated_boxes+=parts.size()+keys.size()
	parts.clear()
	tubes.clear()
	keys.clear()
	mice.clear()

func display17()->void:
	var p:=LAST17
	screen=plate("DisplayQuiet",p+Vector3(0.,.277,.043),Vector2(.329,.239))
	led=plate("LEDQuiet",p+Vector3(.089,.132,.041),Vector2(.013,.010))
	var mat:=screen.material_override as StandardMaterial3D
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	glooms17(p)
	caption("Number24","24   学生机",p+Vector3(.01,.132,.043),.000375,0.,"d6cfb0",3.8)
	box(p+Vector3(-.357,.008,.077),Vector3(.214,.013,.148),"d6d0ba")
	caption("TealNote","请关机，再关灯。",p+Vector3(-.357,.025,.087),.00059,0.,"4e6054",6.).rotation_degrees.x=-90.
	caption("Air","先等屏幕暗下去。",Vector3(144.204,5.607,-108.094),.00108,0.,"c9d8c7",5.)
	var q:=TROLLEY17
	box(q+Vector3(0,-.046,0),Vector3(.741,.095,.684),"8a8468")
	box(q+Vector3(0,-.556,0),Vector3(.735,.064,.634),"8a8468")
	for dx in [-.307,.307]:
		for dz in [-.269,.269]:
			box(q+Vector3(dx,-.442,dz),Vector3(.046,.70,.045),"626c63")
			box(q+Vector3(dx,-.754,dz),Vector3(.076,.075,.077),"4a5650",true)
	block(q+Vector3(0,-.408,0),Vector3(.721,.792,.638))
	box(q+Vector3(0,.089,-.077),Vector3(.556,.181,.421),"d4ceb1")
	box(q+Vector3(0,.184,-.097),Vector3(.536,.06,.405),"919887")
	box(q+Vector3(0,.141,.14),Vector3(.475,.049,.027),"46554e")
	for k in 8:box(q+Vector3(-.163+k*.046,.128,.159),Vector3(.024,.019,.009),"c7c8a9",true)
	box(q+Vector3(.021,.061,.194),Vector3(.395,.019,.28),"a39a7e")
	box(q+Vector3(0,.076,.218),Vector3(.247,.016,.265),"ded5b8")
	print_page=plate("PrinterTray17",q+Vector3(.015,.091,.226),Vector2(.243,.262))
	print_page.rotation_degrees.x=-89.
	block(q+Vector3(0,.096,-.071),Vector3(.565,.198,.437))
	caption("PrinterShelf","打印样纸",q+Vector3(0,.215,.119),.00076,0.,"d6d3b9",5.)
	for j in 4:box(q+Vector3(-.173,-.51+j*.058,-.038),Vector3(.234,.055,.31),"c4c4ae" if j%2==0 else "8d9b92",true)
	quiet_line17=caption("CRTIdle","空白稿仍开着",p+Vector3(0,.406,.046),.00079,0.,"d6edd0",5.)
	draw17=caption("ReadOnlyIndicator","只读  /  课件示例",p+Vector3(-.01,.178,.046),.00053,0.,"c7dfb7",4.)

func glooms17(p:Vector3)->void:
	glow=OmniLight3D.new()
	glow.position=p+Vector3(0.,.283,.24)
	glow.omni_range=.88
	glow.omni_attenuation=1.67
	glow.shadow_enabled=false
	glow.light_energy=.50
	glow.distance_fade_enabled=true
	glow.distance_fade_begin=4.
	glow.distance_fade_length=3.
	add_child(glow)
	lamp=SpotLight3D.new()
	lamp.position=Vector3(143.3,7.516,-108.381)
	lamp.rotation_degrees.x=-90.
	lamp.spot_range=4.66
	lamp.spot_angle=43.
	lamp.light_color=Color("fff4cf")
	lamp.shadow_enabled=false
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=7.
	lamp.distance_fade_length=4.
	add_child(lamp)

func set_phase(value:String)->void:
	if value not in ["morning","day","afternoon","dusk","night","after_study"] or not is_instance_valid(screen):return
	if phase17==value:return
	phase17=value
	late17=value in ["dusk","night","after_study"]
	(screen.material_override as StandardMaterial3D).albedo_texture=picture(LEAF17,"",0,late17)
	(led.material_override as StandardMaterial3D).albedo_color=Color("efc885" if late17 else "a0d8b1")
	(print_page.material_override as StandardMaterial3D).albedo_texture=picture(LEAF17,"",1,late17)
	quiet_line17.text="屏幕的影子还没关" if late17 else "空白稿仍开着"
	lamp.light_energy=1.12 if late17 else .48
	glow.light_energy=.56 if late17 else .31
	glow.light_color=Color("8eaccd" if late17 else "a3dfc3")

func set_suspended(value:bool)->void:held17=value

func prompt(at:Vector3)->String:
	if held17 or not is_instance_valid(ui17) or ui17.active or ui17.modal:return ""
	var walker:Variant=host17.get("player")
	if not is_instance_valid(walker) or walker.flying or walker.locked:return ""
	if absf(at.y-4.426)>.28:return ""
	if at.x<144.51 or at.x>145.48 or at.z< -109.047 or at.z> -107.595:return ""
	return "看看旧显示器"

func interact()->void:
	var walker:Node3D=host17.get("player")
	if not is_instance_valid(walker) or prompt(walker.global_position).is_empty():return
	if is_instance_valid(day17) and day17.has_method("say"):
		day17.say("最后一排。屏幕暗下去，玻璃里还剩半片叶子。" if late17 else "最后一排。银杏印样压在键盘旁，纸上有一圈凉透的水印。",4.8)

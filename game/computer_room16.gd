extends Node3D
# One invented computer lab inside the existing activity room. The host already
# owns the floor, chairs, benchtops and their collision. Local coordinates are
# metres, and the play/display surfaces point along +Z.
const DESK:=Vector3(23.6078,1.11,-134.25)
const PRINTER:=DESK+Vector3(.929,0,0)
const COLOURS:=["cee1c8","2a786c","c88538","bd5354"]
var parts:Array=[]
var keys:Array=[]
var tubes:Array=[]
var mice:Array=[]
var blocks:StaticBody3D
var font:Font
var screen:MeshInstance3D
var print_page:MeshInstance3D
var carbon:MeshInstance3D
var led:MeshInstance3D
var glow:OmniLight3D
var lamp:SpotLight3D
var pencil:Label3D
var terminal_count:=0
var generated_boxes:=0
var state_key:=""
var shadowless:=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build(face:Font)->void:
	font=face
	blocks=StaticBody3D.new()
	blocks.name="PhysicalMachines"
	add_child(blocks)
	for row in 4:
		for side in [-1.,1.]:
			for col in 3:
				var p:=Vector3(27.2375+side*17.975*.252+.90*(col-1),1.11,-145.80+row*3.85)
				station(p,row*6+col+(0 if side==1. else 3))
				terminal_count+=1
			# Godot measures distance to a MultiMesh's centre, not individual keys.
			# Keep each bench local so the last row remains sharp right up close.
			batch("Keycaps"+str(terminal_count),keys,BoxMesh.new(),5.1,false)
			generated_boxes+=keys.size()
			keys.clear()
	peripherals()
	var ball:=SphereMesh.new()
	ball.radius=.5
	ball.height=1.
	ball.radial_segments=12
	ball.rings=5
	batch("Workstations",parts,BoxMesh.new(),26.,true)
	batch("MouldedCases",tubes,housing(),26.,true)
	batch("DeskNotes",keys,BoxMesh.new(),4.75,false)
	batch("Mice",mice,ball,14.,false)
	generated_boxes+=parts.size()+keys.size()
	parts.clear()
	tubes.clear()
	keys.clear()
	mice.clear()

func batch(title:String,rows:Array,surface:Mesh,dist:float,shadow:bool)->void:
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_colors=true
	m.mesh=surface
	m.instance_count=rows.size()
	for i in rows.size():
		m.set_instance_transform(i,rows[i][0])
		m.set_instance_color(i,rows[i][1])
	var paint:=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.roughness=.68
	paint.metallic_specular=.24
	var item:=MultiMeshInstance3D.new()
	item.name=title
	item.multimesh=m
	item.material_override=paint
	if not shadow:item.cast_shadow=shadowless
	item.visibility_range_end=dist
	item.visibility_range_end_margin=.65
	add_child(item)

func housing()->ArrayMesh:
	# Four octagonal rings give the fronts a chamfer and the backs a real taper.
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var rings:Array=[]
	for q in [[.130,.113,-.436,.023],[.204,.164,-.124,.014],[.204,.164,.017,.014],[.195,.155,.030,.013]]:
		var w:float=q[0];var h:float=q[1];var z:float=q[2];var c:float=q[3]
		rings.append([Vector3(-w+c,-h,z),Vector3(w-c,-h,z),Vector3(w,-h+c,z),Vector3(w,h-c,z),Vector3(w-c,h,z),Vector3(-w+c,h,z),Vector3(-w,h-c,z),Vector3(-w,-h+c,z)])
	for j in 3:
		for i in 8:
			var a:Vector3=rings[j][i]
			var b:Vector3=rings[j][(i+1)%8]
			var c:Vector3=rings[j+1][(i+1)%8]
			var d:Vector3=rings[j+1][i]
			var n:Vector3=(b-a).cross(d-a).normalized()
			for v in [a,c,b,a,d,c]:vertices.append(v);normals.append(n)
	for i in range(1,7):
		for v in [rings[3][0],rings[3][i+1],rings[3][i]]:vertices.append(v);normals.append(Vector3.BACK)
		for v in [rings[0][0],rings[0][i],rings[0][i+1]]:vertices.append(v);normals.append(Vector3.FORWARD)
	var a:Array=[];a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_NORMAL]=normals
	var out:=ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return out

func box(pos:Vector3,s:Vector3,ink:String,small:bool=false,turn:float=0.)->void:
	var data:=[Transform3D(Basis(Vector3.UP,turn)*Basis.from_scale(s),pos),Color(ink).srgb_to_linear()]
	if small:keys.append(data)
	else:parts.append(data)

func block(p:Vector3,size:Vector3)->void:
	var collider:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size
	collider.shape=shape
	collider.position=p
	blocks.add_child(collider)

func station(p:Vector3,index:int)->void:
	var shell:String=["e0d4b6","d9d1b8","dfdcca","c8c7b1","d0cdbb"][index%5]
	# The original sheet is left under the stand.
	box(p+Vector3(0,.055,-.052),Vector3(.322,.03,.31),"8c8c78")
	box(p+Vector3(0,.086,-.063),Vector3(.24,.035,.18),shell)
	tubes.append([Transform3D(Basis.IDENTITY,p+Vector3(0,.266,0)),Color(shell).srgb_to_linear()])
	box(p+Vector3(0,.277,.031),Vector3(.356,.266,.009),"79796f")
	box(p+Vector3(0,.277,.036),Vector3(.339,.249,.009),"253638" if index%3 else "334346")
	box(p+Vector3(.125,.132,.033),Vector3(.038,.012,.009),"7f8175",true)
	box(p+Vector3(.088,.132,.034),Vector3(.009,.007,.009),"88ad81" if index==23 else "656a58",true)
	for k in 5:
		box(p+Vector3(-.14+k*.017,.131,.032),Vector3(.011,.005,.006),"8b8977",true)
		box(p+Vector3(0,.4302,-.086+k*.015),Vector3(.179,.001,.006),"686962",true)
	block(p+Vector3(0,.226,-.182),Vector3(.404,.418,.438))
	# Beige tower, disk drive, two reset dots, label and a short cable arch.
	box(p+Vector3(.308,.201,-.209),Vector3(.167,.40,.399),shell)
	block(p+Vector3(.308,.201,-.209),Vector3(.165,.398,.395))
	box(p+Vector3(.308,.341,-.005),Vector3(.141,.052,.014),"aea891")
	box(p+Vector3(.308,.344,.003),Vector3(.097,.006,.006),"313439")
	box(p+Vector3(.308,.256,-.006),Vector3(.108,.015,.014),"575c5a",true)
	box(p+Vector3(.273,.177,.002),Vector3(.028,.027,.008),"50686a",true)
	box(p+Vector3(.302,.177,.002),Vector3(.008,.009,.008),"e4ac5b",true)
	box(p+Vector3(.306,.068,.001),Vector3(.12,.046,.008),"b4af97",true)
	for j in 4:box(p+Vector3(.306,.051+.011*j,.006),Vector3(.099,.004,.002),"565a58",true)
	box(p+Vector3(.175,.011,.172),Vector3(.009,.007,.158),"474b47",true,.06)
	box(p+Vector3(.236,.011,.106),Vector3(.127,.009,.009),"474b47",true,-.04)
	# Scuffed keys. Keep individual small edges only within the desk's near LOD.
	var q:=p+Vector3(-.017,.015,.333)
	box(q,Vector3(.443,.03,.166),"a19e86")
	box(q+Vector3(0,.015,0),Vector3(.409,.006,.145),"666659",true)
	for r in 5:
		for k in 14:
			if r==4 and k>=4 and k<=9 and k!=4:continue
			var space:=r==4 and k==4
			var worn:=(r==3 and k in [0,12]) or space
			var x:=.0 if space else (k-6.5)*.029
			box(q+Vector3(x,.022,(r-2)*.028),Vector3(.170 if space else .026,.012,.024),"f0e7c9" if worn else ("bbb39c" if k>10 else shell),true)
	box(p+Vector3(.314,.004,.324),Vector3(.182,.008,.207),"304b55" if index%4 else "657665")
	mice.append([Transform3D(Basis.IDENTITY.scaled(Vector3(.071,.044,.11)),p+Vector3(.313,.022,.349)),Color(shell).srgb_to_linear()])
	box(p+Vector3(.314,.012,.194),Vector3(.006,.006,.215),"444d44",true,.055)
	# The borrowed room has stools. A back fixes their orientation without sealing the aisle.
	for dx in [-.158,.158]:box(p+Vector3(dx,-.255,1.132),Vector3(.022,.36,.022),"677171")
	box(p+Vector3(0,-.052,1.132),Vector3(.39,.167,.045),"456571" if index!=23 else "ad633e")
	block(p+Vector3(0,-.213,1.132),Vector3(.38,.484,.044))

func caption(id:String,t:String,p:Vector3,scale_px:float,yaw:float,ink:String,range_m:=10.)->Label3D:
	var v:=Label3D.new()
	v.name=id
	v.font=font
	v.text=t
	v.font_size=42
	v.pixel_size=scale_px
	v.outline_size=0
	v.position=p
	v.rotation_degrees.y=yaw
	v.modulate=Color(ink)
	v.visibility_range_end=range_m
	v.cast_shadow=shadowless
	add_child(v)
	return v

func plate(id:String,p:Vector3,extent:Vector2,yaw:float=0.)->MeshInstance3D:
	var q:=QuadMesh.new()
	q.size=extent
	var v:=MeshInstance3D.new()
	v.mesh=q
	v.name=id
	v.position=p
	v.rotation_degrees.y=yaw
	v.visibility_range_end=14.
	v.cast_shadow=shadowless
	var m:=StandardMaterial3D.new()
	m.roughness=.72
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	v.material_override=m
	add_child(v)
	return v

func peripherals()->void:
	# Clip the existing sixth strip from the school sign atlas, never a fetched image.
	var reminder:=plate("SaveCard",Vector3(27.24,2.77,-130.34),Vector2(2.72,.453),180.)
	var ink:=reminder.material_override as StandardMaterial3D
	ink.albedo_texture=preload("res://assets/day16/signs.png")
	ink.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ink.uv1_scale=Vector3(.997,.122,1.)
	ink.uv1_offset=Vector3(.0015,.6265,0.)
	caption("Board","信息技术    /    第八课\n把课间录成三拍。最后一拍，可以留空。",Vector3(27.24,1.908,-130.314),.00555,180.,"e6e5cc",19.)
	box(Vector3(28.80,1.81,-148.557),Vector3(1.32,.45,.044),"28545a")
	caption("Door","信息教室   01\n上机请对号入座",Vector3(28.8,1.814,-148.583),.00336,180.,"f5e6c8",14.)
	box(Vector3(27.22,2.54,-148.316),Vector3(2.47,.382,.044),"694c3e")
	caption("Wall","下课铃响，请把椅子推回原处。",Vector3(27.22,2.54,-148.285),.00365,0.,"f7edda",18.)
	screen=plate("Terminal24",DESK+Vector3(0,.277,.042),Vector2(.329,.239))
	led=plate("Power",DESK+Vector3(.088,.132,.040),Vector2(.012,.009))
	caption("TerminalLabel","24   学生机",DESK+Vector3(-.002,.13,.041),.000354,0.,"423d34",3.4)
	for k in 3:
		var a:=DESK+Vector3(-.206+k*.034,.048,.34)
		box(a,Vector3(.022,.006,.006),"827a65",true)
	glow=OmniLight3D.new()
	glow.name="Phosphor"
	glow.omni_range=.99
	glow.position=DESK+Vector3(0,.269,.212)
	glow.distance_fade_enabled=true
	glow.distance_fade_begin=4.
	glow.distance_fade_length=2.
	add_child(glow)
	lamp=SpotLight3D.new()
	lamp.name="LastRow"
	lamp.position=Vector3(24.02,3.34,-133.75)
	lamp.rotation_degrees.x=-90
	lamp.spot_range=5.
	lamp.spot_angle=54.
	lamp.light_color=Color("ffe9bd")
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=8.
	lamp.distance_fade_length=3.
	add_child(lamp)
	box(Vector3(24.02,3.456,-133.75),Vector3(1.16,.038,.193),"f0ebdc")
	# A separate printer trolley next to machine 24. It does not close the centre aisle.
	var p:=PRINTER
	box(p+Vector3(0,-.045,0),Vector3(.761,.09,.79),"976f48")
	box(p+Vector3(0,-.64,0),Vector3(.716,.042,.725),"936e4a")
	for x in [-.336,.336]:
		for z in [-.333,.333]:
			box(p+Vector3(x,-.498,z),Vector3(.035,.858,.035),"6d7772")
			box(p+Vector3(x,-.886,z),Vector3(.071,.088,.067),"424747")
			block(p+Vector3(x,-.511,z),Vector3(.052,.88,.052))
	block(p+Vector3(0,-.045,0),Vector3(.761,.09,.79))
	block(p+Vector3(0,-.629,0),Vector3(.716,.067,.725))
	for k in 4:
		box(p+Vector3(-.124,-.589+k*.067,.046),Vector3(.301,.065,.353),"eeead0" if k%2 else "90afb0",false,.031*k)
	block(p+Vector3(-.124,-.49,.046),Vector3(.301,.268,.353))
	box(p+Vector3(0,.095,-.091),Vector3(.562,.19,.37),"cecab0")
	box(p+Vector3(0,.213,-.158),Vector3(.542,.051,.189),"8f947f")
	box(p+Vector3(0,.17,.016),Vector3(.545,.063,.026),"45493f")
	box(p+Vector3(0,.128,.106),Vector3(.39,.025,.024),"323638")
	box(p+Vector3(0,.083,.218),Vector3(.358,.014,.248),"8f8874")
	box(p+Vector3(.222,.123,.106),Vector3(.045,.043,.016),"286965")
	block(p+Vector3(0,.119,-.04),Vector3(.563,.239,.467))
	caption("PrinterLabel","针式打印机",p+Vector3(0,.052,.097),.00065,0.,"464e4b",3.6)
	print_page=plate("PerforatedPage",p+Vector3(.014,.111,.245),Vector2(.248,.278))
	print_page.rotation_degrees.x=-87.
	carbon=plate("SecondCopy",p+Vector3(-.039,.096,.226),Vector2(.248,.28))
	carbon.rotation_degrees.x=-91.
	carbon.rotation_degrees.y=12.
	var arrow:=Vector3(24.507,.952,-133.842)
	box(arrow,Vector3(.63,.156,.027),"744733")
	caption("WarmSeat","24 号机   /   留给你",arrow+Vector3(0,0,.015),.00124,0.,"ffedcc",6.)
	box(DESK+Vector3(-.311,.008,.101),Vector3(.203,.009,.126),"e7cd8a",true)
	box(DESK+Vector3(-.312,.014,.043),Vector3(.092,.002,.028),"d5bc93",true,-.06)
	pencil=caption("Summer","夏天不用\n交回去。",DESK+Vector3(-.311,.015,.106),.00069,0.,"543d37",3.)
	pencil.rotation_degrees.x=-90.
	# The same sign seen from the room entrance points players toward a specific seat.
	box(p+Vector3(0,.163,-.292),Vector3(.485,.149,.022),"315854")
	caption("AisleLabel","24 号机",p+Vector3(0,.165,-.308),.00171,180.,"f0dfb2",16.)

func picture(grid:String,pattern:String,kind:int,late:bool)->ImageTexture:
	var paper:=kind!=0
	var img:=Image.create(72 if paper else 88,80 if paper else 64,false,Image.FORMAT_RGB8)
	img.fill(Color(("e6dfbe" if kind==1 else "c7cba9") if paper else ("243e50" if late else "21595b")))
	if paper:
		for row in 13:
			for x in [1,68]:img.fill_rect(Rect2i(x,2+row*6,3,3),Color("666858"))
		img.fill_rect(Rect2i(9,6,54,2),Color("709691"))
		img.fill_rect(Rect2i(9,10,31,1),Color("b49f7b"))
	else:
		img.fill_rect(Rect2i(0,0,88,6),Color("94b4a9"))
		img.fill_rect(Rect2i(3,2,37,2),Color("1f5252"))
		for row in 3:
			img.fill_rect(Rect2i(5,11+row*15,8,7),Color("eebe79"))
			img.fill_rect(Rect2i(4,19+row*15,11,1),Color("daebd7"))
	for i in 64:
		var glyph:=int(grid[i])
		if glyph==0:continue
		var col:=i%8 if kind!=2 else 7-i%8
		var v:=Color(COLOURS[glyph])
		if not paper:v=v.lightened(.43)
		img.fill_rect(Rect2i((16 if paper else 32)+5*col,(17 if paper else 10)+5*int(i/8),5,5),v)
	if not pattern.is_empty():
		for k in 3:
			var h:=1+int(pattern[k])*2
			img.fill_rect(Rect2i((18 if paper else 32)+13*k,(71 if paper else 61)-h,10,h),Color("57756e" if paper else "e9c984"))
	return ImageTexture.create_from_image(img)

func sync(grid:String,pattern:String,has_page:bool,late:bool,echo:bool,shared:bool,found:bool)->void:
	var key:=grid+"|"+pattern+str([late,echo,has_page,shared,found])
	if state_key==key:return
	state_key=key
	print_page.visible=has_page
	carbon.visible=has_page and echo
	pencil.visible=found
	if shared:
		carbon.position=DESK+Vector3(-.884,.065,.329)
		carbon.rotation_degrees=Vector3(-89.,-7.,0.)
	else:
		carbon.position=PRINTER+Vector3(-.039,.096,.226)
		carbon.rotation_degrees=Vector3(-91.,12.,0.)
	(screen.material_override as StandardMaterial3D).albedo_texture=picture(grid,pattern,0,late)
	if has_page:(print_page.material_override as StandardMaterial3D).albedo_texture=picture(grid,pattern,1,late)
	if carbon.visible:(carbon.material_override as StandardMaterial3D).albedo_texture=picture(grid,pattern,2,late)
	(led.material_override as StandardMaterial3D).albedo_color=Color("ffc075" if echo else "a4eed0")
	glow.light_color=Color("8cddc7" if not late else "95cfea")
	glow.light_energy=.58 if not late else .81
	lamp.light_energy=.78 if not late else 1.48

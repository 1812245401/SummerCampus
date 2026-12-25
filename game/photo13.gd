extends RefCounted

static func batch(game:Node3D, label:String, color:String, bars:Array[Transform3D], metal:float)->void:
	var mesh:=BoxMesh.new()
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.metallic=metal
	mat.roughness=.53 if metal>0 else .84
	mesh.material=mat
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=bars.size()
	for i in bars.size(): mm.set_instance_transform(i,bars[i])
	var item:=MultiMeshInstance3D.new()
	item.name=label
	item.multimesh=mm
	game.add_child(item)

static func block(x:float,y:float,z:float,w:float,h:float,d:float)->Transform3D:
	return Transform3D(Basis.from_scale(Vector3(w,h,d)),Vector3(x,y,z))

static func install(game:Node3D)->void:
	var count:=0
	for n in game.get_node("EvidenceRefinements08").find_children("COR08*","MeshInstance3D",true,false):
		var bounds:AABB=n.get_aabb()
		if absf(bounds.position.x-119)<.02 and absf(bounds.size.x-56.2)<.02:
			n.hide()
			count+=1
	print("PHOTO13 parapet parts retired=",count)
	if count!=4:
		push_error("Unexpected C4 rail geometry")
		return
	var metal:Array[Transform3D]=[]
	for y in [11.96,12.68,12.91]:
		metal.append(block(147.10,y,-31.993,56.2,.052 if y>12.8 else .028,.080 if y>12.8 else .033))
	for i in 401:
		var post:=i%16==0
		metal.append(block(119+56.2*i/400.0,12.393,-31.993,.064 if post else .022,1.01,.066 if post else .028))
	batch(game,"Rail13","373a3c",metal,.48)
	var curb:Array[Transform3D]=[block(147.1,11.816,-31.993,56.2,.17,.19)]
	batch(game,"Sill13","565452",curb,0)
	for key in ["Glass_StairSide","Frame_Anodized"]:
		game.find_child("T10_Landing__"+key,true,false).hide()
	var lattice:Array[Transform3D]=[]
	for i in 5:
		lattice.append(block(110.59,10.25+i*.266,-23.947,.20,.046,2.31))
	for i in 7:
		lattice.append(block(110.59,10.782,-25.064+i*.372,.20,1.103,.052))
	batch(game,"StairScreen13","ab5e49",lattice,0)
	for key in ["Wall_Lime","Parapet_Cap","Boundary_DripGap"]:
		game.find_child("T10_Corridor__"+key,true,false).hide()
	var braces:Array[Transform3D]=[]
	for x in [119.12,124.27,129.1,134.2,139.3,144.4,149.5,154.6,159.7,164.8,169.9,175.08]:
		var a:=Vector3(x,11.84,-31.39)
		var b:=Vector3(x,12.70,-31.985)
		braces.append(Transform3D(Basis(Vector3.RIGHT,-.605)*Basis.from_scale(Vector3(.024,a.distance_to(b),.031)),(a+b)*.5))
	batch(game,"Braces13","394044",braces,.48)
	for x in [121.5,127.8]:
		for z in [-18.2,-25.6]:
			var lamp:=SpotLight3D.new()
			lamp.position=Vector3(x,14.73,z)
			lamp.light_color=Color("fff8f1")
			lamp.rotation_degrees.x=-90
			lamp.spot_range=7.8
			lamp.spot_angle=71.0
			lamp.spot_angle_attenuation=.72
			lamp.spot_attenuation=.86
			lamp.light_energy=2.3
			lamp.distance_fade_enabled=true
			lamp.distance_fade_begin=22
			lamp.distance_fade_length=12
			game.add_child(lamp)

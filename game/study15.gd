extends RefCounted

# Use the underlying classroom's full precision node transforms. These cards
# join the existing near-room batch, so a board never floats in an empty room
# and the phone renders only the three occupied-neighbour details.
static func mount(game:Node3D, key:String, texture:Texture2D, centre:Vector3, size:Vector2, cutout:bool=false)->void:
	var surface:=StandardMaterial3D.new()
	surface.albedo_texture=texture
	surface.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	surface.roughness=.91
	surface.metallic_specular=.19
	if cutout:
		surface.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		surface.alpha_scissor_threshold=.46
	var plane:=QuadMesh.new()
	plane.material=surface if cutout or key=="Mural17" else game.site14.style16.chalk.surface(true)
	plane.size=size
	var copies:=MultiMesh.new()
	copies.transform_format=MultiMesh.TRANSFORM_3D
	copies.mesh=plane
	copies.use_custom_data=not cutout
	copies.instance_count=3
	copies.visible_instance_count=0
	var item:=MultiMeshInstance3D.new()
	item.name=key
	item.multimesh=copies
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(item)
	game.site14.near_batches.append([copies,Transform3D(Basis(Vector3.UP,-PI*.5 if key=="Mural17" else PI*.5),centre),key])

static func install(game:Node3D)->void:
	mount(game,"ChalkA15",game.site14.style16.chalk.atlas,Vector3(118.821,13.4895,-18.2525),Vector2(1.883,1.195))
	mount(game,"ChalkB15",game.site14.style16.chalk.atlas,Vector3(118.821,13.4895,-23.3475),Vector2(1.883,1.195))
	mount(game,"Notes15",preload("res://assets/study15/notices.png"),Vector3(118.754,13.793,-24.73),Vector2(.607,.246),true)
	mount(game,"Mural17",game.site14.style16.chalk.mural,Vector3(130.614,13.66,-20.825),Vector2(6.997,1.404))
	game.site14.prior.clear()
	game.site14.refresh(game,Vector3(205.3485,8.065,-60.18))
	print("STUDY15 boards=2 notices=3 nearest_rooms=",game.site14.prior.size())

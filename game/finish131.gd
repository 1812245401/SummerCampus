extends RefCounted
static func install(game:Node3D)->void:
	var floor_mat:=ShaderMaterial.new()
	floor_mat.shader=preload("res://stone131.gdshader")
	floor_mat.set_shader_parameter("stone",preload("res://assets/revision111/maps/terrazzo10-albedo.jpg"))
	floor_mat.set_shader_parameter("normals",preload("res://assets/revision111/maps/terrazzo10-normal.png"))
	floor_mat.set_shader_parameter("finish",preload("res://assets/revision111/maps/terrazzo10-roughness.png"))
	floor_mat.set_shader_parameter("baked",preload("res://assets/revision111/baked131.png"))
	var ao:=0
	var tile:=0
	for obj:MeshInstance3D in game.get_node("C13_DirectClassroom").find_children("*","MeshInstance3D",true,false):
		var key:=String(obj.name)
		if key=="J11_Room__Floor":
			obj.material_override=floor_mat
			tile+=1
			continue
		for i in obj.mesh.get_surface_count():
			var m:=obj.get_active_material(i) as BaseMaterial3D
			if not m: continue
			if obj.mesh.surface_get_format(i)&Mesh.ARRAY_FORMAT_COLOR:
				m.vertex_color_use_as_albedo=true
				ao+=1
			if "Diffuser" in key:
				m.emission_enabled=true
				m.emission=Color("fffbef")
				m.emission_energy_multiplier=1.45
			if "MachinedTube" in key or "Handle" in key:
				m.metallic=.49
				m.roughness=.34
			if "WoodVeneer" in key:
				m.roughness=.48
			if "Curtain" in key:
				m.roughness=.95
	if ao<100 or tile!=1: push_error("HD131 missing baked shading")
	print("HD131 room vertex surfaces=",ao," stone=",tile)
	for x in [121.45,127.65]:
		var daylight:=OmniLight3D.new()
		daylight.position=Vector3(x,13.94,-15.56)
		daylight.omni_range=6.3
		daylight.omni_attenuation=.87
		daylight.light_energy=1.39
		daylight.light_color=Color("d7eaff")
		daylight.distance_fade_enabled=true
		daylight.distance_fade_begin=22
		daylight.distance_fade_length=12
		game.add_child(daylight)
	for obj:MeshInstance3D in game.model_world.find_children("*","MeshInstance3D",true,false):
		for i in obj.mesh.get_surface_count():
			var m:=obj.get_active_material(i) as BaseMaterial3D
			if m and "blue glazing" in m.resource_name:
				m.metallic=.27
				m.roughness=.19
				m.metallic_specular=.66
				m.clearcoat_enabled=true
				m.clearcoat=.45
				m.clearcoat_roughness=.18
	var trees:Node3D=preload("res://assets/canopy131.glb").instantiate()
	game.add_child(trees)
	var count:=0
	for obj:MeshInstance3D in trees.find_children("*","MeshInstance3D",true,false):
		obj.visibility_range_end=168
		obj.visibility_range_end_margin=10
		count+=1
	print("HD131 garden=",count)
	if count!=18:push_error("Missing canopy")

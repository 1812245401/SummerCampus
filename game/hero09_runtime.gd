extends RefCounted

var hero_meshes := 0
var revised_mat := 0
var texture_cache: Dictionary = {}
var probe: ReflectionProbe

func file_texture(name: String) -> Texture2D:
	var path := "res://assets/material09/"+name
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if texture_cache.has(name):
		return texture_cache[name] as Texture2D
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	if image == null or image.is_empty():
		return null
	image.generate_mipmaps()
	var created := ImageTexture.create_from_image(image)
	texture_cache[name] = created
	return created

func revised_surfaces(n: Node, labelled_only: bool) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh:
			var mesh_name := String(mi.name).to_lower()
			for i in range(mi.mesh.get_surface_count()):
				var original := mi.get_active_material(i) as BaseMaterial3D
				if original == null:
					continue
				var tag := mesh_name+" "+original.resource_name.to_lower()
				if labelled_only and not mesh_name.begins_with("a09_"):
					continue
				var brick := "brick" in tag or "红砖" in tag
				var stone := "stone" in tag or "concrete" in tag or "花岗岩" in tag or "tread" in tag
				var glass := "glass" in tag or "glazing" in tag or "玻璃" in tag
				var metal := "steel" in tag or "metal" in tag or "钢" in tag
				if not (brick or stone or glass or metal):
					continue
				var mat := original.duplicate() as BaseMaterial3D
				mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				if glass:
					# Actual facade apertures are checked and receive the
					# shared Fresnel pane material when site14 installs.
					mat.vertex_color_use_as_albedo=false
					mat.albedo_texture=null
					mat.albedo_color=Color(.53,.65,.66,.10)
					mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
					mat.roughness=.29
					mat.metallic=.012
					mat.metallic_specular=.39
				elif brick or stone:
					var kind := "brick" if brick else "stone"
					if mat.albedo_texture != null and not "stone_stair" in tag:
						mat.albedo_texture = file_texture(kind+"-base09.jpg")
						mat.roughness = 1.0
						mat.roughness_texture = file_texture(kind+"-rough09.png")
						mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
					else:
						mat.roughness = .9 if brick else .82
					# Tune only the reworked orange fired-clay and central granite. A
					# reference image matches their render patch locations, not absolute lux.
					if brick and labelled_only and mat.albedo_texture != null:
						mat.albedo_color *= Color(1.32,1.018,.984,1)
					if "stone_stair" in tag:
						mat.albedo_color *= Color(.83,.84,.85,1)
					mat.normal_scale = .31 if brick else (.47 if "stone_stair" in tag else .40)
					mat.metallic_specular = .34 if brick else .37
				elif metal:
					mat.roughness = clampf(mat.roughness, .29, .63)
					mat.metallic = .32
					mat.metallic_specular = .48
				mi.set_surface_override_material(i, mat)
				revised_mat += 1
	for child in n.get_children():
		revised_surfaces(child, labelled_only)

func daylight(game: Node3D) -> void:
	game.env.ambient_light_color = Color("d4e1eb")
	game.env.ambient_light_energy = .385
	game.env.tonemap_exposure = 1.016
	game.env.adjustment_enabled = true
	game.env.adjustment_contrast = 1.047
	game.env.adjustment_saturation = 1.055
	game.env.fog_density = .00084
	game.sun.look_at_from_position(Vector3(-.48,.81,-.34)*30.0, Vector3.ZERO)
	game.sun.light_energy = 1.204
	game.sun.light_color = Color("ffefd8")
	game.sun.shadow_normal_bias = .41
	game.sun.shadow_bias = .049
	game.sun.shadow_blur = 1.90
	game.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	game.sun.directional_shadow_max_distance = 181.0
	apply_capture17(game,game.startup_q17)

func apply_capture17(game:Node3D,quality:int)->void:
	# A09 is the only zone with a custom cubemap. Use the same fallback
	# sky on the economical/adaptive tiers, not a global render pass.
	if quality!=2:
		if is_instance_valid(probe):
			# Retire its world instance immediately. Several preset events may
			# arrive before the next render, but only one capture may be live.
			probe.queue_free()
			if probe.get_parent()==game:game.remove_child(probe)
			probe=null
		return
	if is_instance_valid(probe):return
	# A single local, static cubemap; doesn't relight or replace the rest of the scene.
	probe = ReflectionProbe.new()
	probe.name = "A09_BoxReflection"
	probe.position = Vector3(148,11,-143)
	probe.size = Vector3(77,37,46)
	probe.max_distance = 55
	probe.box_projection = true
	probe.intensity = .80
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.enable_shadows = true
	game.add_child(probe)

func read_model(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var code := doc.append_from_file(path, state)
	if code != OK:
		push_error("Gltf stage invalid: "+str(code)+" "+path)
		return null
	return doc.generate_scene(state) as Node3D

func add_hero(game: Node3D,pretrimmed:bool=false) -> bool:
	var a: Node = game.model_world.find_child("OUT_A", true, false) as Node3D
	var path := "res://assets/hero09.glb"
	var pack := load(path) as PackedScene if ResourceLoader.exists(path) else null
	var incoming := pack.instantiate() as Node3D if pack else read_model(ProjectSettings.globalize_path(path))
	if (a == null and not pretrimmed) or incoming == null:
		return false
	if not pretrimmed:
		var replace_list: Array[Node] = []
		var prev := game.get_node_or_null("EvidenceRefinements08")
		if prev == null:
			return false
		for n in prev.find_children("*","MeshInstance3D",true,false):
			if String(n.name).begins_with("A08"):
				replace_list.append(n)
		if replace_list.size() != 4:
			push_error("Expected 4 old A08 overlays, got "+str(replace_list.size()))
			return false
		a.hide()
		for n in replace_list:
			(n as Node3D).hide()
	incoming.name = "A09_HeroSegment"
	game.add_child(incoming)
	hero_meshes = incoming.find_children("*","MeshInstance3D",true,false).size()
	revised_surfaces(incoming, true)
	return hero_meshes>0 and revised_mat>0

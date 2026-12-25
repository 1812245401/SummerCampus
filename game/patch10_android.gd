extends RefCounted

var work: String
var texture_cache: Dictionary={}
var terrazzo: ShaderMaterial
var patch_floor_meshes := 0
var patch_glass_meshes := 0
var patch_trims := 0
var installed_sha: Dictionary={}

func _init(root: String) -> void:
	work=root

func texture_absolute(path: String, _mip=true) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

func build_floor(bake_dir: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := preload("res://assets/revision111/floor10.gdshader")
	m.shader = sh
	m.set_shader_parameter("stone_color",texture_absolute(work.path_join("maps/terrazzo10-albedo.jpg")))
	m.set_shader_parameter("stone_normal",texture_absolute(work.path_join("maps/terrazzo10-normal.png")))
	m.set_shader_parameter("stone_rough",texture_absolute(work.path_join("maps/terrazzo10-roughness.png")))
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(bake_dir.path_join("contact10.json")))
	if not p is Dictionary:
		return null
	var heights := Vector2(11.834,9.909)
	for one: Dictionary in p.get("fields",[]):
		var main: bool = one["name"]=="corridor"
		var path := bake_dir.path_join(String(one["image"]))
		var mp := texture_absolute(path)
		if mp == null:
			return null
		m.set_shader_parameter("contact_main" if main else "contact_turn",mp)
		var b: Array = one["box"]
		m.set_shader_parameter("bounds_main" if main else "bounds_turn",Vector4(float(b[0]),float(b[1]),float(b[2]),float(b[3])))
		if main:
			heights.x=float(one["z"])
		else:
			heights.y=float(one["z"])
	m.set_shader_parameter("contact_height",heights)
	return m

func gltf(path: String) -> Node3D:
	var scene := load(path) as PackedScene if ResourceLoader.exists(path) else null
	return scene.instantiate() as Node3D if scene != null else null

func material_pass(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var nm := String(mi.name).to_lower()
		var plane := ("terrazzo_walk" in nm or "stair__stair_tread" in nm) and not ("skirt" in nm or "baseboard" in nm)
		var window := "glass_observation" in nm or "glass_transom" in nm
		var trim := ("handrail" in nm or "railing" in nm or "door_frame" in nm) and nm.begins_with("t10")
		if mi.mesh:
			for s in range(mi.mesh.get_surface_count()):
				if plane:
					mi.set_surface_override_material(s,terrazzo)
				elif window:
					var m := StandardMaterial3D.new()
					# Dielectric glazing with restrained transmission through the real
					# open geometry. Existing frame and collider are kept solid.
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					m.albedo_color = Color(.48,.52,.50,.58) if "transom" in nm else Color(.47,.51,.50,.53)
					m.metallic = 0.00
					m.metallic_specular = 0.5
					m.roughness = .26 if "transom" in nm else .195
					m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					mi.set_surface_override_material(s,m)
				elif trim:
					var m := mi.get_active_material(s) as BaseMaterial3D
					if m != null:
						var d := m.duplicate() as BaseMaterial3D
						# Painted steel is dielectric; do not turn black paint into chrome.
						d.metallic = 0.0
						d.metallic_specular = .48
						d.roughness = .51 if "handrail" in nm else .61
						mi.set_surface_override_material(s,d)
			if plane:
				patch_floor_meshes += 1
			if window:
				mi.layers = (1 << 5)
				patch_glass_meshes += 1
			if trim:
				patch_trims += 1
	for child in n.get_children():
		material_pass(child)

func add_probe(game: Node3D) -> void:
	var probe:=ReflectionProbe.new()
	probe.name="C4_LocallyCapturedDoor10"
	probe.position=Vector3(124.65,13.48,-30.80)
	probe.size=Vector3(7.6,4.6,6.4)
	probe.max_distance=18.0
	probe.box_projection=true
	probe.origin_offset=Vector3(0.0,.04,-.40)
	probe.intensity=.71
	probe.blend_distance=.6
	probe.cull_mask=1 # geometry originals and nearby visible surroundings; no new reflection-only panes
	probe.reflection_mask=1 << 5
	probe.enable_shadows=true
	probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
	probe.update_mode=ReflectionProbe.UPDATE_ONCE
	game.add_child(probe)

func install(game: Node3D) -> bool:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(work.path_join("input10.json")))
	if not raw is Dictionary:
		return false
	var support := work.path_join("contact")
	terrazzo = build_floor(support)
	if terrazzo==null:
		return false
	var incoming: Array[Node3D]=[]
	for spec: Dictionary in raw["visual"]:
		var f := String(spec["path"])
		var h := String(spec["sha256"]) # source SHA is enforced before importing this project
		var branch := gltf(f)
		if branch == null:
			return false
		branch.name = String(spec["label"])
		incoming.append(branch)
		installed_sha[f.get_file()]=h
	var to_hide: Array[Node3D]=[]
	for key: String in raw.get("hide",[]):
		var n := game.model_world.find_child(key,true,false) as Node3D
		if n==null:
			push_error("CAMPUS10 expected baseline branch missing: "+key)
			return false
		to_hide.append(n)
	for branch in incoming:
		game.add_child(branch)
		material_pass(branch)
	if patch_floor_meshes <2 or patch_glass_meshes<1:
		push_error("CAMPUS10 missing expected bind targets")
		return false
	for n in to_hide:
		n.hide()
	add_probe(game)
	print("CAMPUS10 PATCH meshes floor=",patch_floor_meshes," glass=",patch_glass_meshes," trim=",patch_trims," old visuals hidden=",to_hide.size()," source SHA (build verified)=",installed_sha)
	return true

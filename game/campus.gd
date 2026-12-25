extends Node3D

const Walker = preload("res://walker13.gd")
const HeroRevision09 = preload("res://hero09_runtime.gd")
const Teaching10 = preload("res://patch10_android.gd")
const Classroom111 = preload("res://patch111_android.gd")
const REVISION_ASSETS := "res://assets/revision111"
const SCHOOL_TEST_ENTRY := Vector3(205.3485,8.065,-60.18)
const SCHOOL_TEST_LOOK := Vector3(205.3485,10.35,-56.8)
const POS: Dictionary = {
	"庭院": [Vector3(151,0.13,-78), Vector3(153,8,-124), false],
	"正面": [Vector3(148,0.16,-153.7), Vector3(148,12,-116), false],
	"艺术中心": [Vector3(205.5,.15,-70.45), Vector3(223.4,3.45,-78.1), false],
	"球馆": [Vector3(58,0.15,-92), Vector3(89,7,-109), false],
	"球场": [Vector3(53,0.14,-40), Vector3(0,4,-14), false],
	"南门": [Vector3(255.5,0.19,-32.2),Vector3(230,8,-60),false],
	"B连桥": [Vector3(175,15.76,-38), Vector3(175,17.3,-28), false],
	"C连桥": [Vector3(122,15.76,-8), Vector3(122,17.3,-22), false],
	"校园上空": [Vector3(155,105,-100), Vector3(144,0,-22), true],
}
const FORE := Color("eff7ed")
const MINT := Color("ace8c9")
const MUTED := Color("acd0c1")
const DARK := Color("142b29")
const PANEL := Color(0.077,0.169,0.16,0.95)

var site14
var perf16=preload("res://perf16.gd").new()
var day16: Node
var boot16:Dictionary={}
var boot_tick16:=0
func record_boot16(step:String)->void:
	var now:=Time.get_ticks_usec()
	boot16[step]=snappedf((now-boot_tick16)*.001,.01)
	boot_tick16=now
	profile_stage17(step)
var dusk: Node
var player: Walker
var model_world: Node3D
var env: Environment
var sun: DirectionalLight3D
var ui: CanvasLayer
var controls: Control
var left_joy: Control
var joystick_cursor: Control
var build_label: Label
var state_label: Label
var help_label: Label
var perf_label: Label
var tips: Label
var tip_until := 0
var motion_hud_17
var motion_header_13: Control
var motion_info_13: Control
var fly_button: Button
var up_button: Button
var down_button: Button
var nav_menu: PanelContainer
var shade_toggle: Button
var landmarks: Dictionary = {}
var track_frames: Array[float] = []
var update_tick := 0.0
var update_stats := 0.0
var near_lights_tick := 0.0
var preset_quality := 2
var pacing=preload("res://pacing151.gd").new()
var paving_style: ShaderMaterial
var style_hits := 0
var normal_surfaces := 0
var joystick_id := -1
var look_id := -1
var look_anchor17:=Vector2.ZERO
var look_travel17:=0.
var mouse_look := false
var stick_origin := Vector2.ZERO
var surface_layer_ready := false
var arrival17:CanvasLayer
var paced_boot17:=false
var boot_done17:=false
var boot_stage17:=[]
var startup_q17:=0
var ceiling17:int=60
func startup_rendering17()->void:
	# Preselect the user's saved mode before the first Surface pipeline.
	# This avoids compiling 0x then 2x/4x variants on every cold start.
	startup_q17=3 if OS.get_name()=="Android" else 2
	var measured:=OS.get_environment("CAMPUS17_VISUAL_PROFILE")
	if OS.get_name()!="Android" and measured in ["0","1","2","3"]:startup_q17=int(measured)
	if preload("res://prefs183.gd").enabled(get_tree()):
		var options:=preload("res://prefs183.gd").read()
		startup_q17=int(options.get("quality",startup_q17))
	Engine.max_fps=ceiling17
	var viewport:=get_viewport()
	viewport.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X,Viewport.MSAA_2X][startup_q17]
	# Keep the native 2D progress sheet active, but don't shade an
	# unfinished placeholder or six faces of a probe during setup.
	if paced_boot17:viewport.disable_3d=true
func profile_stage17(label17:String)->void:
	if OS.get_name()=="Android" or OS.get_environment("CAMPUS17_LOAD_TRACE")!="1":return
	var counts:=[]
	for id in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS,
		RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
		RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
		RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
		RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION,
		RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED,
		RenderingServer.RENDERING_INFO_BUFFER_MEM_USED]:
		counts.append(RenderingServer.get_rendering_info(id))
	print("PROFILE17 ",Time.get_ticks_msec()," ",label17," CPU=",OS.get_static_memory_usage()," counters=",counts)
func stage17(text17:String)->void:
	arrival17.paint(text17)
	profile_stage17("before_"+str(arrival17.stage))
	await get_tree().process_frame
	profile_stage17("process_"+str(arrival17.stage))
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
	profile_stage17("rendered_"+str(arrival17.stage))
	var mark:=[arrival17.stage,Time.get_ticks_msec(),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)]
	boot_stage17.append(mark)
	print("LOAD17 phase,ms,textures,buffers ",mark)
func fault17(message:String)->void:
	if is_instance_valid(arrival17):arrival17.paint(message)
	if is_instance_valid(tips):tips.text=message
func allow_input17()->bool:
	if boot_done17:return true
	get_viewport().set_input_as_handled()
	return false
var mobile_model := false
var collision_count := 0
var overlay_hidden := 0
var hero09_enabled := false
var revision09 = HeroRevision09.new()
var revision10 = Teaching10.new(REVISION_ASSETS)
var revision111 = Classroom111.new(REVISION_ASSETS)
var revision110_ready := false
var overlay_colliders := 0
var overlay_expected := false
var draw_initialized := false
var perf_visible := false
var qa_active := false
var floor_zones: Dictionary = {}
var seat_groups: Dictionary = {}
var seats_mesh: Mesh
var last_station_key: String = ""
var station_materials: Array[Mesh] = []
var window_bounce: OmniLight3D
var active_layout: Dictionary = {}
var world_shell: bool = false

func xyz(p: Array) -> Vector3:
	return Vector3(float(p[0]),float(p[1]),float(p[2]))

func _ready() -> void:
	record_boot16("pre_main_including_process_boot")
	build_ui()
	paced_boot17=DisplayServer.get_name()!="headless" or OS.get_environment("CAMPUS17_BOOT_CHECK")=="yes"
	startup_rendering17()
	if paced_boot17:
		ui.hide()
		arrival17=preload("res://loading17.gd").new()
		add_child(arrival17)
		await stage17("正在铺开校园")
	# Complete the original 3D label meshes before opening the material
	# libraries. Visibility is unchanged after the first camera is ready.
	var signs17:=preload("res://words17.gd").new()
	if not signs17.mount17(self):
		fault17("校园标识没有载入")
		push_error("Missing decoded site metadata")
		return
	if paced_boot17:
		await get_tree().process_frame
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
	record_boot16("signs_ready")
	site14=load("res://site14.gd").new()
	site14.scene_data=signs17.scene_data
	site14.item_labels=signs17.item_labels
	record_boot16("library_ready")
	create_environment()
	record_boot16("ui_sky")
	var used: String = "res://assets/campus07-mobile.glb" if ResourceLoader.exists("res://assets/campus07-mobile.glb") else "res://assets/campus06.glb"
	var world_res := load(used) as PackedScene
	record_boot16("campus_read")
	if world_res == null:
		fault17("场景资源没有载入")
		push_error("APP07 campus asset missing "+used)
		return
	model_world = world_res.instantiate() as Node3D
	world_res=null
	model_world.name = "CampusGeometry"
	add_child(model_world)
	preload("res://yard184.gd").fix(model_world)
	apply_exterior_materials(model_world)
	record_boot16("campus_attach")
	if paced_boot17:await stage17("正在准备广场和校园小路")
	var trimmed:=int(model_world.get_meta("cold_trim17",0))
	if trimmed==0:
		install_evidence_overlay()
	else:
		print("COLD17 ready: obsolete surfaces removed on import ",trimmed)
	record_boot16("overlay")
	hero09_enabled = revision09.add_hero(self,trimmed>0)
	if trimmed>0 and not hero09_enabled:
		fault17("综合楼资源没有载入")
		push_error("Missing current comprehensive building in compiled scene")
		return
	if hero09_enabled:
		revision09.daylight(self)
		if not preload("res://court188.gd").new().install(self):
			push_warning("Courtyard elevation skipped: incompatible mesh")
	mobile_model = used.ends_with("campus07-mobile.glb")
	record_boot16("hero")
	if load_collisions():
		if hero09_enabled and not preload("res://court184g.gd").install(get_node_or_null("OptimizedColliders") as Node3D, collision_source184):
			fault17("广场碰撞资源不匹配")
			push_error("COURT184G collision check failed")
			return
	elif hero09_enabled:
		fault17("场地碰撞未能载入")
		return
	else:
		build_visual_collisions(model_world)
	if not hero09_enabled:
		add_evidence_collisions()
	add_base()
	record_boot16("collision")
	if ResourceLoader.exists("res://assets/backdrop07.glb"):
		var scene_res := load("res://assets/backdrop07.glb") as PackedScene
		add_child(scene_res.instantiate())
	site14.clean(self)
	record_boot16("backdrop_clean")
	if paced_boot17:await stage17("正在接通楼梯和走廊")
	revision110_ready = site14.build_cells17(self)
	if paced_boot17:await stage17("正在布置教室")
	if revision110_ready:revision110_ready=site14.build_classes17(self)
	record_boot16("detail_mesh")
	if not revision110_ready:
		tips.show()
		fault17("教学楼资源没有载入")
		push_error("TEST111 missing frozen geometry")
		if "--campus-qa" in OS.get_cmdline_user_args():
			get_tree().quit(3)
		return
	site14.prepare_lights(self)
	load("res://finish131.gd").install(self)
	record_boot16("branches")
	if paced_boot17:await stage17("正在打开教室的灯")
	site14.classrooms(self)
	load("res://study15.gd").install(self)
	record_boot16("class_batches")
	if paced_boot17:await stage17("正在准备场景")
	player = Walker.new()
	player.name = "Player"
	add_child(player)
	player.mode_changed.connect(mode_labels)
	player.safety_notice.connect(show_tip)
	var params := OS.get_cmdline_user_args()
	if "--campus-qa" in params or "--same-07-view" in params:
		player.seek(POS["庭院"][0],POS["庭院"][1])
	else:
		player.seek(SCHOOL_TEST_ENTRY,SCHOOL_TEST_LOOK)
	var decoration:=preload("res://lunch_prop16.gd").new()
	add_child(decoration)
	decoration.install(self)
	surface_layer_ready = true
	qa_active = "--campus-qa" in OS.get_cmdline_user_args()
	var osz: Vector2i = DisplayServer.window_get_size()
	var method := RenderingServer.get_current_rendering_method()
	var driver := RenderingServer.get_current_rendering_driver_name()
	print("CAMPUS08 RAY AO vertex-color surfaces=", count_vertex_color_surfaces(model_world)," paving shader surfaces=",style_hits," normal-mapped surfaces=",normal_surfaces)
	print("CAMPUS09 hero=",hero09_enabled," geometry=",revision09.hero_meshes," revised surfaces=",revision09.revised_mat)
	print("CAMPUS08 START method=%s driver=%s gpu=%s window=%s static_colliders=%d mesh=%s" % [method,driver,RenderingServer.get_video_adapter_name(),str(osz),collision_count,used])
	apply_quality(startup_q17)
	mode_labels()
	show_tip("左摇杆移动，右侧滑动看周围",3600)
	# Local matches can select their opening camera while the opaque loading
	# layer is still up. Do not render the exploration view just to discard it.
	var match_data:Dictionary=get_tree().get_meta("match185",{})
	var early=null
	if not match_data.is_empty():
		set_process_input(false)
		set_process_unhandled_input(false)
		if paced_boot17 and match_data.get("kind","")=="solo":
			early=attach_match195(match_data,true)
			if is_instance_valid(arrival17):arrival17.paint("正在准备本局场景")
			for start_tick in 12:
				if not early.pending:break
				await get_tree().physics_frame
			profile_stage17("first_match_camera")
	elif qa_active:
		run_qa.call_deferred()
	else:
		install_simple186()
	if paced_boot17:
		# Settle under the loading sheet. The first visible frame already has
		# the correct floor, classroom batch and camera, including after a save.
		for settle in 12:
			if not is_instance_valid(player) or player.flying or player.locked:break
			if player.is_on_floor():break
			await get_tree().physics_frame
		if is_instance_valid(player) and not player.locked and player.is_on_floor():
			record_boot16("controls_grounded")
		if early==null:position_ready195()
		get_viewport().disable_3d=false
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
		await get_tree().process_frame
		profile_stage17("first_world_present")
		if is_instance_valid(player):player.clear_transient_input_13()
		if is_instance_valid(arrival17):arrival17.queue_free()
		if match_data.is_empty():ui.show()
	profile_stage17("ready")
	boot_done17=true
	add_child(preload("res://ambience192.gd").new())
	if early!=null:
		early.release_boot195()
	elif not match_data.is_empty():
		attach_match195(match_data,false)
	if not match_data.is_empty():get_tree().remove_meta("match185")
	if is_instance_valid(pacing) and pacing.enabled:pacing.reset_samples(Time.get_ticks_usec())

func attach_match195(data:Dictionary,covered:bool):
	ui.hide()
	var game_mode:=preload("res://arena185.gd").new()
	game_mode.boot195=covered
	add_child(game_mode)
	game_mode.setup(self,data)
	return game_mode

func position_ready195():
	if not surface_layer_ready or not is_instance_valid(player):return
	site14.refresh(self,player.global_position)
	update_tick=0.

func install_evidence_overlay() -> void:
	if not FileAccess.file_exists("res://assets/overlay08.json"):
		return
	overlay_expected = true
	var spec: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/overlay08.json"))
	if not spec is Dictionary or not ResourceLoader.exists("res://assets/evidence08.glb"):
		push_error("CAMPUS08 evidence bundle incomplete")
		return
	var fix := load("res://assets/evidence08.glb") as PackedScene
	if fix == null:
		return
	var overlay := fix.instantiate() as Node3D
	overlay.name = "EvidenceRefinements08"
	add_child(overlay)
	apply_exterior_materials(overlay)
	for key: String in spec.get("hide_07_visual_nodes",[]):
		var old := model_world.find_child(key, true, false) as Node3D
		if old:
			old.visible = false
			overlay_hidden += 1
	print("CAMPUS08 OVERLAY replacement base meshes hidden=", overlay_hidden)

func add_evidence_collisions() -> void:
	if not ResourceLoader.exists("res://assets/evidence08-collision.glb"):
		return
	var res := load("res://assets/evidence08-collision.glb") as PackedScene
	if res == null:
		return
	var root := res.instantiate() as Node3D
	root.name = "EvidenceCollisions08"
	add_child(root)
	var prior := collision_count
	attach_proxy(root)
	overlay_colliders = collision_count - prior
	print("CAMPUS08 OVERLAY supplemental collisions=",overlay_colliders)

func apply_exterior_materials(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh:
			for i in range(mi.mesh.get_surface_count()):
				var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
				if m == null:
					continue
				m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				if m.normal_texture != null:
					normal_surfaces+=1
				if m.resource_name.contains("brushed indoor") or not m.resource_name.contains("concrete_pavement_02"):
					continue
				if paving_style == null:
					var arm: Texture2D
					if m is ORMMaterial3D:
						arm=(m as ORMMaterial3D).orm_texture
					if arm == null:
						arm=m.ao_texture
					if m.albedo_texture != null and m.normal_texture != null and arm != null:
						paving_style=ShaderMaterial.new()
						paving_style.shader=preload("res://paving08.gdshader")
						paving_style.set_shader_parameter("base_map",m.albedo_texture)
						paving_style.set_shader_parameter("normal_map",m.normal_texture)
						paving_style.set_shader_parameter("arm_map",arm)
				if paving_style != null:
					mi.set_surface_override_material(i,paving_style)
					style_hits+=1
	for node in n.get_children():
		apply_exterior_materials(node)

func count_vertex_color_surfaces(n: Node) -> int:
	var hits := 0
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in range(mi.mesh.get_surface_count()):
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m != null and m.vertex_color_use_as_albedo:
				hits+=1
	for child in n.get_children():
		hits+=count_vertex_color_surfaces(child)
	return hits

func create_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var panorama := PanoramaSkyMaterial.new()
	panorama.panorama = load("res://assets/campus_sky.jpg") as Texture2D
	panorama.energy_multiplier = 0.96
	sky.sky_material = panorama
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c6d8e1")
	env.ambient_light_energy = 0.385
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.045
	env.fog_enabled = true
	env.fog_light_color = Color("c1d6df")
	env.fog_density = 0.00061
	env.fog_sky_affect = 0.13
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)
	sun = DirectionalLight3D.new()
	sun.name = "Warm afternoon daylight"
	sun.rotation_degrees = Vector3(-32,-19,0)
	sun.light_color = Color("fff1e6")
	sun.light_energy = 1.16
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 168.0
	sun.shadow_normal_bias = 0.14
	sun.shadow_bias = 0.025
	add_child(sun)
	window_bounce = OmniLight3D.new()
	window_bounce.name = "Soft nearby window fill (not ray traced)"
	window_bounce.light_color = Color("e2eaff")
	window_bounce.light_energy = .38
	window_bounce.omni_range = 7.5
	window_bounce.shadow_enabled = false
	window_bounce.hide()
	add_child(window_bounce)

func add_base() -> void:
	var ground := MeshInstance3D.new()
	var m := PlaneMesh.new()
	m.size = Vector2(6600,6600)
	var matte := StandardMaterial3D.new()
	matte.albedo_color = Color("8f9f74")
	material_on(ground, m, matte)
	ground.position.y = -2.64
	add_child(ground)
	var base := StaticBody3D.new()
	base.collision_layer = 1
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(580,0.5,520)
	col.shape = box
	base.position = Vector3(120,-1.90,-21)
	base.add_child(col)
	add_child(base)

func material_on(mi: MeshInstance3D, m: Mesh, mat: Material) -> void:
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func add_box_collider(host: StaticBody3D, center: Vector3, size: Vector3) -> void:
	if minf(size.x,minf(size.y,size.z)) < 0.003:
		return
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	col.position = center
	host.add_child(col)
	collision_count += 1

var collision_source184 := ""

func load_collisions() -> bool:
	collision_source184 = ""
	var prior184 := collision_count
	if hero09_enabled and site14.land17.mount(self):
		collision_source184 = "surface17"
		return true
	var collision_scene := "res://assets/colliders09.glb" if hero09_enabled else "res://assets/colliders07.glb"
	if ResourceLoader.exists(collision_scene):
		var r := load(collision_scene) as PackedScene
		if r:
			var c := r.instantiate() as Node3D
			c.name = "OptimizedColliders"
			add_child(c)
			site14.trim_colliders(c)
			attach_proxy(c)
			collision_source184 = "colliders09" if hero09_enabled else "colliders07"
			return collision_count > prior184
	if hero09_enabled and FileAccess.file_exists(collision_scene):
		if FileAccess.get_sha256(collision_scene)!=preload("res://surface17.gd").SCENE:return false
		var runtime_collision := revision09.read_model(ProjectSettings.globalize_path(collision_scene)) as Node3D
		if runtime_collision != null:
			runtime_collision.name = "OptimizedColliders"
			add_child(runtime_collision)
			attach_proxy(runtime_collision)
			collision_source184 = "raw09"
			return collision_count > prior184
	return false

func attach_proxy(branch: Node) -> void:
	if branch is MeshInstance3D:
		var mi := branch as MeshInstance3D
		mi.create_trimesh_collision()
		mi.visible = false
		collision_count += 1
	for n in branch.get_children():
		if not n is StaticBody3D:
			attach_proxy(n)

func build_visual_collisions(branch: Node) -> void:
	if branch is MeshInstance3D:
		var mi := branch as MeshInstance3D
		var k := String(mi.name)
		var p := String(branch.get_parent().name)
		var full := k+"|"+p
		var structure := ("BCD_RAIL_" in full or "BCD_ROOF_" in full or "06_B_F" in full or "06_C_F" in full or "06_D_F" in full)
		var outdoor := ["场地","广场","钢架连桥","底层灰砖","艺术中心","室内球馆","综合楼","实验楼","教学区浅层","跑道","篮球","入口","围墙","周边年","连体"]
		var include := structure
		for key in outdoor:
			if key in full:
				include = true
		if not include:
			for key in ["E 球场北侧","E_球场北侧","01_","02_","03_"]:
				if key in full:
					include = true
		if include:
			mi.create_trimesh_collision()
			collision_count += 1
	for n in branch.get_children():
		if not n is StaticBody3D:
			build_visual_collisions(n)

func style(bg: Color, border: Color, roundness: int = 17) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_border_width_all(1)
	s.border_color = border
	s.set_corner_radius_all(roundness)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	return s

func small(text: String, size: int, color: Color = FORE) -> Label:
	var a := Label.new()
	a.text = text
	a.add_theme_color_override("font_color",color)
	a.add_theme_font_size_override("font_size",size)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return a

func button(text: String, width: float = 110, height: float = 60) -> Button:
	var a := Button.new()
	a.text = text
	a.focus_mode = Control.FOCUS_NONE
	a.custom_minimum_size = Vector2(width,height)
	a.add_theme_font_size_override("font_size",21)
	a.add_theme_color_override("font_color",FORE)
	a.add_theme_color_override("font_pressed_color",DARK)
	a.add_theme_stylebox_override("normal",style(PANEL,Color(0.78,0.90,0.81,0.28)))
	a.add_theme_stylebox_override("hover",style(Color("294c44"),Color(0.78,0.89,0.81,0.47)))
	a.add_theme_stylebox_override("pressed",style(MINT,MINT))
	a.add_theme_stylebox_override("disabled",style(Color(0.12,0.21,0.20,0.58),Color(0.4,0.5,0.45,0.2)))
	return a

func stack(align: int = 0) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation",7)
	v.alignment = align
	return v

func panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel",style(PANEL,Color(0.72,0.85,0.77,0.29)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	controls = Control.new()
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(controls)
	# Use an embedded OFL subset so Android does not rely on a Latin-only default font.
	if ResourceLoader.exists("res://assets/ui_zh.ttf"):
		var theme := Theme.new()
		theme.default_font = load("res://assets/ui_zh.ttf") as Font
		controls.theme = theme
	# Keep compatibility references, without obscuring the scene with permanent text.
	state_label=small("",18,MUTED)
	state_label.hide()
	controls.add_child(state_label)
	help_label=small("",18,MUTED)
	help_label.hide()
	controls.add_child(help_label)
	motion_info_13=help_label
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",8)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.add_child(header)
	header.hide()
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	header.offset_top = 23
	header.offset_left = -432
	header.offset_right = -26
	var guide := button("操作",104)
	var qual := button("画质 · 原生",142)
	shade_toggle = qual
	var pf := button("性能",104)
	header.add_child(guide);header.add_child(qual);header.add_child(pf)
	guide.pressed.connect(func():
		if OS.get_name()!="Android": motion_action_13("help"))
	qual.pressed.connect(func():
		if OS.get_name()!="Android": motion_action_13("quality"))
	pf.pressed.connect(func():
		if OS.get_name()!="Android": motion_action_13("perf"))
	# Main menu owns access to these; retain real nodes for legacy APIs.
	for b:Button in [guide,qual,pf]:b.hide()
	motion_widgets_13={"help":guide,"quality":qual,"perf":pf}
	motion_header_13=header
	var perf_card := panel()
	controls.add_child(perf_card)
	perf_card.position=Vector2(22,26)
	perf_label=small("",17,MUTED)
	perf_card.add_child(perf_label)
	perf_label.hide()
	perf_label.visibility_changed.connect(func(): perf_card.visible=perf_visible)
	perf_card.hide()
	tips=small("",20)
	tips.name="ExplorationHint"
	tips.add_theme_stylebox_override("normal",style(Color("132820c4"),Color("cadbba52"),14))
	tips.add_theme_color_override("font_shadow_color",Color("081710"))
	tips.add_theme_constant_override("shadow_offset_y",1)
	tips.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tips.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	tips.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	controls.add_child(tips)
	tips.hide()
	motion_hud_17=preload("res://motion_hud17.gd").new()
	controls.add_child(motion_hud_17)
	motion_hud_17.bind(self)
	controls.move_child(tips,-1)

var studio192:Node3D
var toggle192:Button
func creative_toggle192():
	if is_instance_valid(studio192):
		studio192.finish()
		studio192=null
		show_tip("已恢复自由探索",1350)
	else:
		studio192=preload("res://creative192.gd").new()
		add_child(studio192)
		studio192.setup(self,toggle192)
var simple186:HBoxContainer
func home186():
	get_tree().remove_meta("campus183_launch")
	get_tree().change_scene_to_file("res://title183.tscn")
func install_simple186():
	simple186=HBoxContainer.new()
	controls.add_child(simple186)
	simple186.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	simple186.offset_left=-267
	simple186.add_theme_constant_override("separation",10)
	simple186.offset_right=-25
	simple186.offset_top=22
	toggle192=button("创造",110)
	toggle192.name="Create192"
	simple186.add_child(toggle192)
	toggle192.pressed.connect(creative_toggle192)
	var home:=button("返回",110)
	home.name="Home192"
	simple186.add_child(home)
	home.pressed.connect(home186)
func toggle_menu() -> void:
	show_tip("左摇杆移动 · 右侧拖动看 · 跑步/跳跃 · 飞行后独立升降",4500)

func show_tip(t: String, duration_ms: int = 2100) -> void:
	tips.text=t
	tips.show()
	tip_until=Time.get_ticks_msec()+duration_ms

func set_spot(k: String) -> void:
	var a: Array = POS.get(k,POS["庭院"])
	player.seek(a[0],a[1],a[2])
	show_tip(k+" · 模型视点")
	
func mode_labels() -> void:
	if not is_instance_valid(player):
		return
	motion_hud_17.refresh()

func set_ceiling17(wanted:int)->void:
	ceiling17=60 if wanted==60 else 30
	Engine.max_fps=ceiling17
	pacing.set_target(30,Time.get_ticks_usec()) # keep 186 adaptive quality thresholds independent of render cap
func apply_quality(p: int) -> void:
	preset_quality=clampi(p,0,3)
	if hero09_enabled:revision09.apply_capture17(self,preset_quality)
	var n: Array[String]=["流畅","均衡","高清","自动"]
	shade_toggle.text="画质 · "+n[preset_quality]
	if preset_quality==3:
		pacing.start(RenderingServer.get_video_adapter_name(),DisplayServer.window_get_size(),Time.get_ticks_usec())
		pacing.apply(get_viewport(),sun)
	else:
		pacing.stop()
		get_viewport().scaling_3d_scale=[0.72,0.88,1.0][preset_quality]
		get_viewport().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][preset_quality]
		sun.shadow_enabled=preset_quality>0
		sun.directional_shadow_max_distance=[78.0,106.0,124.0][preset_quality]
	site14.apply_budget((pacing.tier if preset_quality==3 else [4,1,0][preset_quality]))
	set_ceiling17(ceiling17)
	show_tip("画质 "+n[preset_quality],1100)

func _exit_tree()->void:
	if is_instance_valid(perf16) and perf16.active:perf16.finish()
func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and boot_done17 and is_instance_valid(simple186):
		if is_instance_valid(studio192):creative_toggle192.call_deferred()
		else:home186.call_deferred()
		return
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and boot_done17 and is_instance_valid(day16) and is_instance_valid(dusk):
		if dusk.screen=="exit_game183":day16.journal()
		elif dusk.modal:dusk.close()
		else:day16.journal()
		return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_IN] and is_instance_valid(perf16):
		perf16.note_focus(what==NOTIFICATION_APPLICATION_FOCUS_OUT,Time.get_ticks_usec())
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_IN] and is_instance_valid(pacing) and pacing.enabled:
		pacing.reset_samples(Time.get_ticks_usec())
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(motion_hud_17):
		motion_hud_17.cancel()

func _unhandled_input(event: InputEvent) -> void:
	if not allow_input17():return
	if is_instance_valid(dusk) and dusk.modal:return
	if not is_instance_valid(player) or player.locked:
		return
	if event is InputEventScreenTouch:
		if motion_hud_17.begin_free(event):get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and OS.get_name()!="Android":
		if event.button_index==MOUSE_BUTTON_RIGHT:
			mouse_look=event.pressed
	elif event is InputEventMouseMotion and mouse_look:
		player.turn(event.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE: player.queue_jump_13()
			KEY_F: player.change_mode()
			KEY_TAB: toggle_menu()
			KEY_E: pass
			KEY_ESCAPE: home186()
			KEY_F3:
				perf_visible=not perf_visible
				perf_label.visible=perf_visible

func _process(dt: float) -> void:
	if not surface_layer_ready:
		return
	if not boot_done17:return
	if preset_quality==3:
		var is_menu:bool=(is_instance_valid(dusk) and dusk.modal) or player.locked
		if pacing.tick(Time.get_ticks_usec(),is_menu):
			pacing.apply(get_viewport(),sun)
			site14.apply_budget(pacing.tier)
	# The story hides the overlay for immersion. Continue only a recording
	# that the player explicitly started, not any normal play session.
	var follow_story:bool=perf16.active and is_instance_valid(dusk) and dusk.active and bool(dusk.game_before.get("perf",false))
	if perf_visible or follow_story:
		var now_us:=Time.get_ticks_usec()
		if not perf16.active and not perf16.ended:
			perf16.start(self,now_us,OS.get_name()=="Android" or OS.get_environment("DUSK151_SAVE_TEST")=="yes")
		perf16.update(self,now_us)
		track_frames.append(dt*1000.0)
		if track_frames.size()>180:track_frames.pop_front()
	elif not track_frames.is_empty():
		track_frames.clear()
		if perf16.active:perf16.finish()
		perf16.ended=false
	if tips.visible and Time.get_ticks_msec()>tip_until:tips.hide()
	update_tick+=dt
	update_stats+=dt
	near_lights_tick+=dt
	if update_tick>0.27:
		update_tick=0
		var eye:=get_viewport().get_camera_3d()
		var here:Vector3=player.global_position
		if is_instance_valid(eye) and eye!=player.cam:here=eye.global_position-Vector3.UP*1.60
		site14.refresh(self,here)
	if perf_visible and update_stats>0.66:
		update_stats=0.0
		var order := track_frames.duplicate()
		order.sort()
		var p95: float = order[int((order.size()-1)*0.95)] if not order.is_empty() else 0.0
		var fb: Vector2i = DisplayServer.window_get_size()
		var estimate := Vector2(fb)*get_viewport().scaling_3d_scale
		var draw := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var primitives := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		perf_label.text="%s / %s\n%d×%d ³D≈%d×%d\n%d FPS · p95 %.1f ms\n%d draw · %d prim\n坐标 %.1f  %.1f  %.1f" % [RenderingServer.get_current_rendering_method(),RenderingServer.get_current_rendering_driver_name(),fb.x,fb.y,int(estimate.x),int(estimate.y),Engine.get_frames_per_second(),p95,draw,primitives,player.position.x,player.position.y,-player.position.z]
		perf_label.text+="\n"+perf16.label()

func first_mesh(n: Node) -> Mesh:
	if n is MeshInstance3D:
		return n.mesh
	for q in n.get_children():
		var found := first_mesh(q)
		if found != null:
			return found
	return null

func load_stations() -> void:
	if not FileAccess.file_exists("res://assets/asset07.json") or not ResourceLoader.exists("res://assets/station07.glb"):
		return
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/asset07.json"))
	if not manifest is Dictionary:
		return
	active_layout = manifest
	var pro := load("res://assets/station07.glb") as PackedScene
	var tmp: Node = pro.instantiate()
	seats_mesh=first_mesh(tmp)
	tmp.free()
	if seats_mesh == null:
		return
	var station: Dictionary = active_layout.get("station",{})
	var container:=Node3D.new()
	container.name="ClassroomFurniture"
	add_child(container)
	for raw: Dictionary in station.get("rooms",[]):
		var points: Array = raw.get("origins_g3d",[])
		var p := xyz(points[0])
		var q := xyz(points[-1])
		var mesh_instance:=MultiMeshInstance3D.new()
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=seats_mesh
		mm.instance_count=points.size()
		var hero_room: bool = raw.get("id","") in ["C1-03","B1-03"] and ResourceLoader.exists("res://assets/hero_school_desk.glb")
		var static_room:=StaticBody3D.new()
		static_room.collision_layer=0
		static_room.collision_mask=0
		for i in range(points.size()):
			var t:=xyz(points[i])
			if hero_room and i==11:
				mm.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ZERO),t))
				add_hero("desk",t)
				add_hero("chair",t+Vector3(0,0,-.46))
				add_hero("textbook",t+Vector3(.09,.752,0))
				add_hero("backpack",t+Vector3(-.33,.002,.18))
				add_box_collider(static_room,t+Vector3(-.33,.215,.18),Vector3(.28,.43,.26))
			else:
				mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,t))
			# Desk and chair proxy bodies preserve actual walkable aisle and doorway space.
			add_box_collider(static_room,t+Vector3(0,.38,0),Vector3(.60,.74,.40))
			add_box_collider(static_room,t+Vector3(0,.41,-.46),Vector3(.39,.82,.37))
		mesh_instance.multimesh=mm
		mesh_instance.visibility_range_end=47.0
		mesh_instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		container.add_child(mesh_instance)
		container.add_child(static_room)
		seat_groups[raw["id"]]=[mesh_instance,static_room,(p+q)*0.5]

func add_hero(kind: String, at: Vector3) -> void:
	var file: String = "res://assets/hero_school_"+kind+".glb"
	if not ResourceLoader.exists(file):
		return
	var r := load(file) as PackedScene
	var m := r.instantiate() as Node3D
	m.position=at
	m.name="AfterClass_"+kind
	add_child(m)

func update_regions() -> void:
	var at:=player.global_position
	var inside := false
	var bounce_anchor:=Vector3.ZERO
	var best := 9.5
	for g: Array in seat_groups.values():
		var c: Vector3=g[2]
		var dist := Vector2(at.x-c.x,at.z-c.z).length()
		var vis: bool = dist<52.0 and absf(at.y-c.y)<8.5
		g[0].visible=vis
		var on: bool = dist<26.0 and absf(at.y-c.y)<5.0
		var body: StaticBody3D=g[1]
		body.collision_layer=1 if on else 0
		if absf(at.y-c.y)<1.6 and dist<best:
			best=dist
			inside=true
			bounce_anchor=c+Vector3(0,2.58,2.15)
	if inside and not player.flying:
		window_bounce.position=bounce_anchor
		window_bounce.show()
	else:
		window_bounce.hide()
	if revision110_ready and not player.flying:
		revision111.preserve_local_fill(self,at)

func qa_probe(label: String, feet0: Vector3, delta: Vector3, expect_hit: bool, fail: Array[String]) -> void:
	var tr := player.global_transform
	tr.origin=feet0
	var r := KinematicCollision3D.new()
	var found := player.test_move(tr,delta,r,0.012)
	if found!=expect_hit:
		fail.append(label+" wrong-block "+str(found))
	var hit_name := "none"
	var travel := delta.length()
	if found:
		travel=r.get_travel().length()
		var collider := r.get_collider() as Node
		if collider != null:
			hit_name=String(collider.get_parent().name)
	print("CAMPUS08 QA SWEEP ",label," expects=",expect_hit," got=",found," travel=",travel," fixture=",hit_name)

func run_qa() -> void:
	for i in range(24):
		await get_tree().physics_frame
	var fail: Array[String]=[]
	if not player.is_on_floor(): fail.append("spawn airborne")
	var original := player.global_position
	if overlay_expected:
		if overlay_hidden != 2 or (not hero09_enabled and overlay_colliders != 9):
			fail.append("overlay expected 2 replacements, 9 new colliders")
		player.seek(POS["正面"][0], POS["正面"][1])
		for j in range(27):
			await get_tree().physics_frame
		var at_north := player.global_position
		var north_ok := player.is_on_floor() and at_north.distance_to(POS["正面"][0]) < .65
		print("CAMPUS08 QA north spawn landing=",north_ok," feet=",at_north)
		if not north_ok:fail.append("north scene spawn invalid")
		player.seek(original + Vector3.UP * .065, POS["庭院"][1])
		for j in range(21):
			await get_tree().physics_frame
	var p0:=player.global_position
	player.walk_axis=Vector2(0,-1)
	for i in range(25):
		await get_tree().physics_frame
	player.walk_axis=Vector2.ZERO
	if player.global_position.distance_to(p0)<0.3:fail.append("walk stuck")
	player.change_mode()
	player.lift_axis=1.0
	for i in range(38):
		await get_tree().physics_frame
	player.lift_axis=0.0
	var high := player.global_position.y
	if not player.flying or high < p0.y+2.0:fail.append("no ascent")
	player.change_mode()
	for i in range(132):
		await get_tree().physics_frame
	if player.flying or not player.is_on_floor():fail.append("land did not reach a surface")
	qa_probe("walk-clears-open-classroom-door", Vector3(156.60,8.00,-29.88),Vector3(0,0,0.92),false,fail)
	qa_probe("walk-wall-next-to-door",Vector3(158.55,8.00,-29.88),Vector3(0,0,1.15),true,fail)
	qa_probe("terminal-flight-through-outer-window",Vector3(153.25,9.05,-13.30),Vector3(0,0,-3.0),true,fail)
	qa_probe("bridge-side-mesh",Vector3(175.0,16.19,-37.1),Vector3(3.0,0,0),true,fail)
	qa_probe("ascending-into-ceiling",Vector3(156.62,8.01,-23.50),Vector3(0,3.9,0),true,fail)
	qa_probe("descending-roof",Vector3(156.62,29.3,-23.50),Vector3(0,-18.0,0),true,fail)
	for portal: Dictionary in active_layout.get("ground_floor_retrofits",[]):
		var corridor: Array = portal.get("g3d_entry_path",[])
		if corridor.size()>=3:
			var outside := xyz(corridor[0])+Vector3.UP*.028
			var inside := xyz(corridor[-1])+Vector3.UP*.028
			qa_probe("portal-"+String(portal["id"]),outside,inside-outside,false,fail)
	var rooms_json: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/layout_simulated06.json"))
	var clear_rooms := 0
	if rooms_json is Dictionary:
		for door: Dictionary in rooms_json.get("doors",[]):
			var ray: Array=door.get("ray",[])
			if ray.size()!=2:continue
			var a:=Vector3(float(ray[0][0]),float(ray[0][2])+.020,-float(ray[0][1]))
			var b:=Vector3(float(ray[1][0]),float(ray[1][2])+.020,-float(ray[1][1]))
			var tr:=player.global_transform
			tr.origin=a
			if player.test_move(tr,b-a):
				fail.append("room-door-"+String(door["id"]))
			else:
				clear_rooms+=1
	if clear_rooms!=106:fail.append("room doors passed "+str(clear_rooms)+"/106")
	print("CAMPUS08 QA ORIGINAL SIMULATED CLASSROOM AND TOILET DOORS ",clear_rooms,"/106")
	var office: Dictionary=active_layout.get("staff_office",{})
	var office_walk: Array=office.get("g3d_entry_path",[])
	for i in range(1,office_walk.size()):
		var a:=xyz(office_walk[i-1])+Vector3.UP*.028
		var b:=xyz(office_walk[i])+Vector3.UP*.028
		qa_probe("office-segment-"+str(i),a,b-a,false,fail)
	for portal: Dictionary in active_layout.get("ground_floor_retrofits",[]):
		if portal.get("id") != "H" or not portal.has("approach_ramp_g3d"):
			continue
		var ramp: Array=portal["approach_ramp_g3d"]
		var start:=xyz(ramp[0])+Vector3.UP*.034
		var goal:=xyz(portal["g3d_entry_path"][-1])
		player.seek(start,goal+Vector3.UP*1.60)
		for j in range(18):
			await get_tree().physics_frame
		player.walk_axis=Vector2(0,-1)
		for j in range(356):
			await get_tree().physics_frame
		player.walk_axis=Vector2.ZERO
		var pos:=player.global_position
		var ok:=pos.x>=244.9 and pos.y>=.36 and player.is_on_floor()
		print("CAMPUS08 QA WALK H-RAMP ",ok," start=",start," final=",pos)
		if not ok:fail.append("H approach blocked")
	if fail.is_empty():
		print("CAMPUS08 QA PASS spawn walking ascent landing colliders=",collision_count)
		get_tree().quit(0)
	else:
		printerr("CAMPUS08 QA FAIL ",fail," p0=",p0," high=",high," now=",player.global_position)
		get_tree().quit(2)

var run_button_13: Button
var jump_button_13: Button
var motion_widgets_13: Dictionary={}
var motion_fingers_13: Dictionary={}

func ground_state_13()->String:
	if not player.is_on_floor():
		return "离地"
	return "跑步" if player.run_latched_13 or Input.is_physical_key_pressed(KEY_SHIFT) else "步行"

func motion_action_13(key:String)->void:
	if not is_instance_valid(player): return
	match key:
		"run": player.toggle_run_13()
		"jump": player.queue_jump_13()
		"flight": player.change_mode()
		"help": toggle_menu()
		"quality": apply_quality((preset_quality+1)%4)
		"perf":
			perf_visible=not perf_visible
			perf_label.visible=perf_visible

func sum_lift_13()->void:
	var actions:=motion_fingers_13.values()
	player.lift_axis=float(actions.has("rise"))-float(actions.has("lower"))

func _input(event:InputEvent)->void:
	if not allow_input17():return
	if is_instance_valid(motion_hud_17) and motion_hud_17.held(event):
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(dusk) and dusk.modal and dusk.screen=="lift16_ride":
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(dusk) and dusk.route_input(event):return
	if event is InputEventKey and event.pressed and not event.echo and is_instance_valid(day16) and not dusk.modal and not dusk.active:
		if event.keycode==KEY_E and day16.use.visible and not player.flying:
			day16.interact()
			get_viewport().set_input_as_handled()
			return
		if event.keycode==KEY_J:
			day16.journal()
			get_viewport().set_input_as_handled()
			return
	if not is_instance_valid(player) or player.locked:return
	if motion_hud_17.press_button(event):
		get_viewport().set_input_as_handled()
		return
	if motion_widgets_13.is_empty():return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			for key:String in motion_widgets_13:
				var b:Button=motion_widgets_13[key]
				if b.is_visible_in_tree() and b.get_global_rect().has_point(event.position):
					motion_fingers_13[event.index]=key
					if key=="jump": motion_action_13(key)
					if key=="rise" or key=="lower": sum_lift_13()
					get_viewport().set_input_as_handled()
					return
		elif motion_fingers_13.has(event.index):
			var key:String=motion_fingers_13[event.index]
			motion_fingers_13.erase(event.index)
			sum_lift_13()
			var hit:Button=motion_widgets_13.get(key)
			if is_instance_valid(hit) and not event.canceled and hit.is_visible_in_tree() and hit.get_global_rect().has_point(event.position): motion_action_13(key)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and motion_fingers_13.has(event.index):
		get_viewport().set_input_as_handled()

func normalized_look_13(event:InputEventScreenDrag)->void:
	var w:=DisplayServer.window_get_size()
	var dims:=get_viewport().get_visible_rect().size
	var px:=event.screen_relative
	if px.is_zero_approx() and not event.relative.is_zero_approx():
		px=event.relative*Vector2(float(w.x)/maxf(dims.x,1.0),float(w.y)/maxf(dims.y,1.0))
	if is_instance_valid(day16) and day16.use.visible and day16.selected=="listening" and day16.modules.has("listening"):
		var instrument=day16.modules.listening
		var span:=event.position.distance_to(look_anchor17)*1080./maxf(320.,minf(dims.x,dims.y))
		look_travel17=maxf(span,look_travel17)
		px*=instrument.precision17(look_travel17)
		day16.ticker=0.
	player.turn_touch_13(px,float(mini(w.x,w.y)))


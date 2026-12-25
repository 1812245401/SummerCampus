class_name CampusWalker
extends CharacterBody3D

signal mode_changed
signal safety_notice(message: String)

const HEIGHT: float = 1.70
const EYE: float = 1.60
const RADIUS: float = 0.24
const STEP: float = 0.285
const WORLD_TOP: float = 160.0
const WALK_SPEED: float = 2.80
const RUN_SPEED: float = 5.8
const FLY_SPEED: float = 16.5
const VERT_SPEED: float = 9.0
var campus_limit: PackedVector2Array = PackedVector2Array([Vector2(-43,166),Vector2(-59,151),Vector2(-78,-6),Vector2(-89,-109),Vector2(-76,-118),Vector2(-16,-103),Vector2(63,-70),Vector2(194,-4),Vector2(304,42),Vector2(317,58),Vector2(322,82),Vector2(279,144),Vector2(251,158),Vector2(120,166)])
var cam: Camera3D
var yaw: float = -0.42
var pitch: float = -0.055
var walk_axis: Vector2 = Vector2.ZERO
var lift_axis: float = 0.0
var flying := false
var landing := false
var locked := false
var last_safe := Vector3(151,0.06,-78)
var last_warn_ms := 0

func _ready() -> void:
	floor_snap_length = 0.26
	floor_max_angle = deg_to_rad(47)
	floor_stop_on_slope = true
	safe_margin = 0.012
	collision_layer = 2
	collision_mask = 1
	var cap := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = HEIGHT
	capsule.radius = RADIUS
	cap.position.y = HEIGHT * 0.5
	cap.shape = capsule
	add_child(cap)
	cam = Camera3D.new()
	cam.name = "Eye"
	cam.position.y = EYE
	cam.fov = 65
	cam.near = 0.07
	cam.far = 5000.0
	add_child(cam)
	cam.make_current()
	apply_look()

func apply_look() -> void:
	rotation.y = yaw
	if is_instance_valid(cam):
		cam.rotation.x = pitch

func turn(delta: Vector2) -> void:
	yaw -= delta.x * 0.0033
	pitch = clampf(pitch - delta.y * 0.0031, -1.43, 1.43)
	apply_look()

func face(target: Vector3) -> void:
	var d := target - (global_position + Vector3.UP * EYE)
	yaw = atan2(-d.x, -d.z)
	pitch = atan2(d.y, Vector2(d.x,d.z).length())
	apply_look()

func change_mode() -> void:
	if landing:
		landing = false
		flying = true
		velocity.y = 0.0
		mode_changed.emit()
		return
	if flying:
		landing = true
		velocity.y = 0.0
	else:
		flying = true
		velocity.y = 1.65
	mode_changed.emit()

func seek(at: Vector3, target: Vector3, air: bool = false) -> void:
	global_position = at
	velocity = Vector3.ZERO
	flying = air
	landing = false
	face(target)
	if not air:
		last_safe = at
	mode_changed.emit()

func key_axis() -> Vector2:
	var val := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	return val.limit_length()

func _physics_process(dt: float) -> void:
	if locked or not is_instance_valid(cam):
		return
	var a := (walk_axis + key_axis()).limit_length()
	var direction := Basis(Vector3.UP,yaw) * Vector3(a.x,0,a.y)
	var speed := FLY_SPEED if flying else (RUN_SPEED if Input.is_physical_key_pressed(KEY_SHIFT) else WALK_SPEED)
	if landing:
		speed = 1.9
	var side := direction * speed
	var next := global_position + side * dt
	if not Geometry2D.is_point_in_polygon(Vector2(next.x,-next.z), campus_limit):
		if not Geometry2D.is_point_in_polygon(Vector2(global_position.x + side.x * dt,-global_position.z), campus_limit):
			side.x = 0
		if not Geometry2D.is_point_in_polygon(Vector2(global_position.x,-(global_position.z + side.z*dt)), campus_limit):
			side.z = 0
		if Time.get_ticks_msec() - last_warn_ms > 1600:
			safety_notice.emit("到达校园活动边界")
			last_warn_ms = Time.get_ticks_msec()
	velocity.x = side.x
	velocity.z = side.z
	if flying:
		var rise := lift_axis + float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
		var want := clampf(rise,-1.0,1.0)*VERT_SPEED
		if landing:
			want = -5.6
		if global_position.y > WORLD_TOP and want > 0.0:
			want = 0.0
		velocity.y = move_toward(velocity.y,want,dt*24.0)
		move_and_slide()
		if landing and is_on_floor():
			flying = false
			landing = false
			velocity.y = -0.1
			last_safe = global_position
			mode_changed.emit()
	else:
		var grounded := is_on_floor()
		velocity.y = maxf(velocity.y - 10.4 * dt,-24.0)
		if grounded and a.length() > 0.05:
			try_step(side*dt)
		move_and_slide()
		if is_on_floor():
			last_safe = global_position
	if global_position.y < -5.6:
		seek(last_safe + Vector3.UP*0.06, last_safe + Vector3(0,EYE,-5))
		safety_notice.emit("已回到最近站稳的位置")

func try_step(motion: Vector3) -> void:
	# Only step onto a nearby solid top. Do not move through a door jamb or up a tall obstacle.
	if motion.length_squared() < 0.000001 or not test_move(global_transform,motion):
		return
	var raised := global_transform
	var lift := Vector3.UP * STEP
	if test_move(raised,lift):
		return
	raised.origin += lift
	if test_move(raised,motion):
		return
	raised.origin += motion
	var hit := KinematicCollision3D.new()
	if not test_move(raised,Vector3.DOWN*(STEP+0.08),hit):
		return
	var n := hit.get_normal()
	if n.y < cos(floor_max_angle):
		return
	var rise := STEP + hit.get_travel().y
	if rise > 0.022 and rise <= STEP+0.012:
		global_position.y += rise + 0.018
		velocity.y = 0

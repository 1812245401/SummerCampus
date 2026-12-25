extends "res://step09.gd"
const RUN_13 := 4.8
const COYOTE_13 := .065
const BUFFER_13 := .105
const JUMP_13 := 4.30
const DEAD_13 := .135
var boost192:=1.0
var shove192:=Vector2.ZERO
var run_latched_13 := false
var jump_buffer_13 := 0.0
var jump_credit_13 := 0.0
var spent_jump_13 := false
var stair_eye_13 := 0.0
var jumps_started_13 := 0
var drive_13 := Vector2.ZERO

func toggle_run_13() -> void:
	if not flying and not landing and not locked:
		run_latched_13=not run_latched_13
		mode_changed.emit()

func queue_jump_13() -> void:
	if not flying and not landing and not locked:
		jump_buffer_13=BUFFER_13

func clear_transient_input_13() -> void:
	drive_13=Vector2.ZERO
	walk_axis=Vector2.ZERO
	lift_axis=0.0
	jump_buffer_13=0.0

func turn_touch_13(raw_pixels: Vector2, short_edge_pixels: float) -> void:
	var k:=2.45/maxf(short_edge_pixels,320.0)
	var d:=raw_pixels.limit_length(maxf(short_edge_pixels*.7,220.0))
	yaw=wrapf(yaw-d.x*k,-PI,PI)
	pitch=clampf(pitch-d.y*k,-1.43,1.43)
	apply_look()

# Fly is a player-selected observation mode. While airborne the world and
# every physics layer remain intact; the only body moved analytically is self.
const PARK17:=Vector3(205.3485,8.065,-60.18)
const FLIGHT_BOTTOM17:=-.04
const STEP_OFF17:=.41
var landed_via17:="walk"
var last_flight_search17:=0

func _seat17(space:PhysicsDirectSpaceState3D,shape:PhysicsShapeQueryParameters3D,p:Vector3,depth:float)->Vector3:
	last_flight_search17+=1
	if not p.is_finite() or not in_bounds_13(p.x,p.z):return Vector3.INF
	var exclude:Array[RID]=[get_rid()]
	var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*STEP_OFF17,p-Vector3.UP*depth,1,exclude)
	var hit:=space.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y<cos(floor_max_angle):return Vector3.INF
	var at:Vector3=hit.position
	if at.y<-.16 or at.y>WORLD_TOP:return Vector3.INF
	# The capsule is *not* a point, especially beside a thin guard or a
	# closed door. Lift by an allowance for a tangent on a sloping surface.
	var gap:=.031+RADIUS*(1./float(hit.normal.y)-1.)
	shape.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*(HEIGHT*.5+gap))
	if not space.intersect_shape(shape,1).is_empty():return Vector3.INF
	# A ray on a mullion, rail cap or narrow wall is not a landing pad.
	# Require room around both sides as well as contact with a real floor.
	for v in [Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]:
		var side:Vector3=at+v*.188
		if not in_bounds_13(side.x,side.z):return Vector3.INF
		ray.from=side+Vector3.UP*.245
		ray.to=side-Vector3.UP*.245
		var q:=space.intersect_ray(ray)
		if q.is_empty() or q.normal.y<cos(floor_max_angle):return Vector3.INF
	# The campus mesh is a set of hollow triangle boxes. Reject an enclosed
	# cavity inside a massive column even if its lower polygon looks level.
	var exit_exists:=false
	for v in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
		ray.from=at+Vector3.UP*1.13
		ray.to=ray.from+v*.72
		if space.intersect_ray(ray).is_empty():
			exit_exists=true
			break
	return at+Vector3.UP*gap if exit_exists else Vector3.INF

func landing_spot17()->Vector3:
	var current:=global_position
	var space:=get_world_3d().direct_space_state
	var body:CollisionShape3D
	for child in get_children():
		if child is CollisionShape3D and child.shape is CapsuleShape3D:
			body=child
			break
	if not body:return Vector3.INF
	var shape:=PhysicsShapeQueryParameters3D.new()
	shape.shape=body.shape
	shape.collision_mask=1
	shape.exclude=[get_rid()]
	shape.margin=.01
	last_flight_search17=0
	landed_via17="below"
	var direct:=_seat17(space,shape,current,4.1)
	if direct.is_finite():return direct
	if current.y<34.:
		# Rings are evaluated only once, on the player's request to land.
		# Search the same level before a distant fallback. Prefer the nearest
		# foot point in 3D rather than the first random side of a wall.
		var found:=Vector3.INF
		var dist:=INF
		for ring in [.325,.625,1.05,1.64,2.52]:
			if dist<ring:break
			for i in 8:
				var offset:=Vector3.FORWARD.rotated(Vector3.UP,yaw+float(i)*TAU*.125)*float(ring)
				var spot:=_seat17(space,shape,current+offset,3.64)
				if spot.is_finite() and spot.distance_to(current)<dist:
					dist=spot.distance_to(current)
					found=spot
		if found.is_finite():
			landed_via17="near"
			return found
	# Flying above roof level can safely land on the *first* real surface,
	# not an arbitrary storey under its ceiling.
	if current.y>4.:
		direct=_seat17(space,shape,current,minf(current.y+.6,WORLD_TOP+.6))
		if direct.is_finite():return direct
	landed_via17="safe"
	var safe:=_seat17(space,shape,last_safe,.62)
	if safe.is_finite():return safe
	# A moved elevator or a timed dining door can invalidate the origin.
	# Spawn lies on the fixed corridor; verify it rather than teleport blindly.
	landed_via17="spawn"
	return _seat17(space,shape,PARK17,.53)

func drop17()->void:
	var next:=landing_spot17()
	clear_transient_input_13()
	velocity=Vector3.ZERO
	run_latched_13=false
	jump_credit_13=0.
	stair_eye_13=0.
	cam.position.y=EYE
	landing=false
	if not next.is_finite():
		safety_notice.emit("这里不便落脚，换个位置试试")
		mode_changed.emit()
		return
	flying=false
	floor_snap_length=.26
	global_position=next
	last_safe=next
	if landed_via17 in ["safe","spawn"]:safety_notice.emit("回到了可以站稳的地方")
	elif landed_via17=="near":safety_notice.emit("已在旁边落地")
	mode_changed.emit()

func change_mode() -> void:
	if locked:
		return
	jump_buffer_13=0.0
	jump_credit_13=0.0
	spent_jump_13=true
	lift_axis=0.0
	stair_eye_13=0.0
	clear_transient_input_13()
	velocity=Vector3.ZERO
	run_latched_13=false
	if flying:
		# Mode requests originate in _input; query the world only inside the
		# next physics tick, never while the physics server is locked.
		if landing:return
		landing=true
	else:
		flying=true
		landing=false
		floor_snap_length=0.
		landed_via17="flying"
	mode_changed.emit()

func seek(at: Vector3, target: Vector3, air: bool = false) -> void:
	clear_transient_input_13()
	jump_credit_13=0.0
	spent_jump_13=false
	stair_eye_13=0.0
	run_latched_13=false
	super.seek(at,target,air)
	if is_instance_valid(cam):
		cam.position.y=EYE

func input_axis_13() -> Vector2:
	var raw:=walk_axis.limit_length()
	var size:=raw.length()
	var mobile:=Vector2.ZERO
	if size>DEAD_13:
		mobile=raw*((size-DEAD_13)/((1.0-DEAD_13)*size))
	var k:=key_axis()
	return k if k.length_squared()>0.0 else mobile

func in_bounds_13(x:float,z:float) -> bool:
	return Geometry2D.is_point_in_polygon(Vector2(x,-z),campus_limit)

func inside_border_13(p:Vector3,side:Vector2,dt:float) -> Vector2:
	if side.length_squared()<1e-8 or in_bounds_13(p.x+side.x*dt,p.z+side.y*dt):
		return side
	var x_ok:=in_bounds_13(p.x+side.x*dt,p.z)
	var z_ok:=in_bounds_13(p.x,p.z+side.y*dt)
	if Time.get_ticks_msec()-last_warn_ms>1600:
		safety_notice.emit("到达校园活动边界")
		last_warn_ms=Time.get_ticks_msec()
	if x_ok and (not z_ok or absf(side.x)>=absf(side.y)):
		return Vector2(side.x,0.0)
	if z_ok:
		return Vector2(0.0,side.y)
	return Vector2.ZERO

func physics_jump_13(dt:float,grounded:bool) -> bool:
	jump_buffer_13=maxf(0.0,jump_buffer_13-dt)
	if grounded:
		jump_credit_13=COYOTE_13
		spent_jump_13=false
	else:
		jump_credit_13=maxf(0.0,jump_credit_13-dt)
	if jump_buffer_13<=0.0 or jump_credit_13<=0.0 or spent_jump_13:
		return false
	jump_credit_13=0.0
	jump_buffer_13=0.0
	spent_jump_13=true
	jumps_started_13+=1
	velocity.y=JUMP_13
	return true

func _physics_process(dt:float) -> void:
	if locked or not is_instance_valid(cam):
		return
	if landing:
		drop17()
		return
	var grounded:=is_on_floor()
	var axis:=input_axis_13()
	var dir:=Basis(Vector3.UP,yaw)*Vector3(axis.x,0.0,axis.y)
	var want_run:=run_latched_13 or Input.is_physical_key_pressed(KEY_SHIFT)
	var speed:=1.9 if landing else (10.0 if flying else (RUN_13 if want_run else WALK_SPEED))
	var goal:=Vector2(dir.x,dir.z)*speed*boost192+shove192
	shove192=shove192.move_toward(Vector2.ZERO,dt*20.)
	# Keep intent across the solver clipping horizontal velocity on a stair nose.
	# Geometry still clips actual motion: this does not bypass the stair sweeps.
	var side:=drive_13
	var accel:=13.0
	if flying:
		accel=21.0 if landing or goal.is_zero_approx() else 13.5
	elif not grounded:
		accel=1.25 if goal.is_zero_approx() else 5.0
	elif goal.is_zero_approx():
		accel=20.0
	elif goal.dot(side)<0.0:
		accel=24.0
	side=inside_border_13(global_position,side.move_toward(goal,accel*dt),dt)
	drive_13=side
	velocity.x=side.x
	velocity.z=side.y
	var contact17:=global_position
	var before:=contact17.y
	var stepped:=0.0
	if flying:
		floor_snap_length=0.0
		var lift:=lift_axis+float(Input.is_physical_key_pressed(KEY_E))-float(Input.is_physical_key_pressed(KEY_Q))
		var climb:=clampf(lift,-1.0,1.0)*6.0
		velocity.y=move_toward(velocity.y,climb,dt*16.0)
		var step:=global_position+velocity*dt
		step.y=clampf(step.y,FLIGHT_BOTTOM17,WORLD_TOP)
		if step.y<=FLIGHT_BOTTOM17+.00005 or step.y>=WORLD_TOP-.00005:velocity.y=0.
		if not in_bounds_13(step.x,step.z):
			step.x=global_position.x
			step.z=global_position.z
		global_position=step
	else:
		floor_snap_length=.26
		var new_jump:=physics_jump_13(dt,grounded)
		if not new_jump:
			velocity.y=maxf(velocity.y-10.4*dt,-24.0)
			if grounded and side.length_squared()>.025:
				var old_y:=global_position.y
				try_step(Vector3(side.x,0.0,side.y)*dt)
				stepped=global_position.y-old_y
		move_and_slide()
		if grounded and not new_jump and is_on_floor() and before-global_position.y>.035 and before-global_position.y<.22:
			keep_support17(contact17)
		if is_on_floor():
			last_safe=global_position
		var dy:=global_position.y-before
		# Probe clearance can be much higher than the final stride over
		# a smooth landing. Offset only the NET rise after move_and_slide.
		# At a .05 m threshold the continuous 4.8 m/s ramp gets no
		# extra up/down camera impulse from speculative step checks.
		if stepped>.018 and dy>.05 and grounded and is_on_floor():
			stair_eye_13=clampf(stair_eye_13-dy,-.12,.055)
		elif grounded and is_on_floor() and dy<-.05 and dy>=-.27:
			stair_eye_13=clampf(stair_eye_13-dy,-.12,.055)
	stair_eye_13=move_toward(stair_eye_13,0.0,dt*1.15)
	cam.position.y=EYE+stair_eye_13
	if global_position.y < -5.6:
		var b:=last_safe
		seek(b+Vector3.UP*.06,b+Vector3(0,EYE,-5))
		safety_notice.emit("已回到最近站稳的位置")
# A wall slide can snap through the top of an overlapping courtyard slab.
# Restore only an unchanged stance with a wall contact and 6 matching
# top-surface hits (whether before or after the attempted movement) at the original foot height. Never pull the
# player up a legitimate descent, across a seam or away from a jump.
func keep_support17(previous:Vector3)->void:
	var motion:=global_position-previous
	if motion.x*motion.x+motion.z*motion.z>.007225:return
	var tangent:=Vector3.ZERO
	for i in range(get_slide_collision_count()):
		var hit:=get_slide_collision(i)
		for j in range(hit.get_collision_count()):
			var n:=hit.get_normal(j)
			if absf(n.y)<.20:
				tangent=Vector3(-n.z,0,n.x)*.073
				break
		if not tangent.is_zero_approx():break
	if tangent.is_zero_approx():return
	var space:=get_world_3d().direct_space_state
	var plane:=0.
	for k in range(-3,3):
		var at:=(previous if k<0 else Vector3(global_position.x,previous.y,global_position.z))+tangent*float(posmod(k,3)-1)
		var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.038,at-Vector3.UP*.053,collision_mask,[get_rid()])
		var support:=space.intersect_ray(ray)
		if support.is_empty() or support.normal.y<.98:return
		var gap:=previous.y-float(support.position.y)
		if gap<-.018 or gap>.026:return
		if k==-3:plane=float(support.position.y)
		elif absf(float(support.position.y)-plane)>.001:return
	global_position=previous
	velocity.y=0.

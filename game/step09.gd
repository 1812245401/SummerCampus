extends "res://walker.gd"

func try_step(motion: Vector3) -> void:
	if motion.length_squared() < 0.000001:
		return
	var origin := global_transform
	var first := KinematicCollision3D.new()
	if not test_move(origin,motion,first,0.004):
		return
	# The capsule may meet a steep but walkable stair chamfer before
	# the next tread. Treat that lead-in as a step candidate only after
	# testing all three supports and both swept volumes below. Flat floor
	# and daylight paint seams should never trigger an artificial lift.
	if first.get_normal().y >= .9659258:
		return
	# The normal at a rounded capsule's first contact with a stair lip is
	# not the tread normal. Sample the real solid just beyond that lip;
	# keep the actual forward increment unchanged and verify both body sweeps.
	var forward := motion.normalized()
	var edge := forward.cross(Vector3.UP)
	var step_sample := origin.origin + forward*(RADIUS+0.073)
	var hits: Array[float] = []
	for width in [0.0,-0.115,0.115]:
		var p := step_sample + edge*float(width)
		var ray := PhysicsRayQueryParameters3D.create(
			p+Vector3.UP*(STEP+.024),p-Vector3.UP*.075,collision_mask,[get_rid()])
		var record := get_world_3d().direct_space_state.intersect_ray(ray)
		if record.is_empty():
			return
		var normal: Vector3 = record["normal"]
		var contact: Vector3 = record["position"]
		if normal.y < cos(floor_max_angle):
			return
		hits.append(contact.y)
	var height: float = maxf(hits[0],maxf(hits[1],hits[2]))
	if height-minf(hits[0],minf(hits[1],hits[2]))>.055:
		return
	var rise := height-origin.origin.y
	if rise < .024 or rise > STEP-.011:
		return
	var lift := Vector3.UP*(rise+.019)
	if test_move(origin,lift,null,0.004):
		return
	var raised := origin
	raised.origin += lift
	if test_move(raised,motion,null,0.004):
		return
	# A one-tick forward sweep can clear the plaster plinth but stop with
	# the hips pressed against the window immediately behind it, before a
	# full foot ever fits. Check the actual standing capsule at the future
	# centre of support. Only used for an otherwise valid step, never on
	# open ground. The lowest slice is exempt so a following stair nose
	# or the same continuous slope cannot masquerade as a wall.
	if not fits_step17(raised,forward):
		return
	global_position.y += lift.y
	velocity.y = 0.0
var step_torso17:PhysicsShapeQueryParameters3D
func fits_step17(raised:Transform3D,forward:Vector3)->bool:
	const LIFT_GAP17:=STEP+.025
	if step_torso17==null:
		var body:=CapsuleShape3D.new()
		body.radius=RADIUS
		body.height=HEIGHT-LIFT_GAP17
		step_torso17=PhysicsShapeQueryParameters3D.new()
		step_torso17.shape=body
		step_torso17.margin=.004
		step_torso17.exclude=[get_rid()]
	step_torso17.collision_mask=collision_mask
	step_torso17.transform=Transform3D(Basis.IDENTITY,raised.origin+Vector3.UP*((HEIGHT+LIFT_GAP17)*.5))
	step_torso17.motion=forward*(RADIUS+.048)
	var window:=get_world_3d().direct_space_state.cast_motion(step_torso17)
	return window.size()==2 and window[0]>=.9999

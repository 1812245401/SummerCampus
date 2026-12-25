extends Node3D
# Local after-hours storefronts. No mission state, scene changes or save data.
# Each door's local +Z points OUT. The four main entrances are stable IDs.
const ENTRANCES:=[&"lower_left",&"lower_right",&"upper_left",&"upper_right"]
const OPEN_PERIODS:=["morning","day","afternoon","dusk"]
const PERIODS:=["morning","day","afternoon","dusk","night","after_study"]
var doors:Dictionary={}
var actor:Node3D
var phase:String="day"
var is_open:bool=true
var glass:=StandardMaterial3D.new()
var frame:=StandardMaterial3D.new()
var cream:=StandardMaterial3D.new()
var enamel:=StandardMaterial3D.new()

func install(game:Node3D)->void:
	if not doors.is_empty():return
	actor=game.get("player") as Node3D
	process_physics_priority=-9
	glass.albedo_color=Color(.13,.28,.33,.41)
	glass.roughness=.28
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic=.17
	frame.albedo_color=Color("38474d")
	frame.roughness=.39
	frame.metallic=.51
	cream.albedo_color=Color("e6d7b8")
	enamel.albedo_color=Color("285c60")
	# X, floor height, Z; clear width, lintel rise and outward yaw.
	for floor17 in 2:
		var base:=.09 if floor17==0 else 4.98
		_leaf(ENTRANCES[floor17*2],Vector3(69.505,base,-106.),2.811,2.607,0.)
		_leaf(ENTRANCES[floor17*2+1],Vector3(107.395,base,-106.),3.55,2.607,0.)
	# Legacy passages are handled too, so the day shortcut isn't a night bypass.
	_leaf(&"lower_arcade",Vector3(89.,.09,-106.),4.,3.094,0.)
	_leaf(&"upper_arcade",Vector3(89.,4.98,-106.),4.,3.06,0.)
	_leaf(&"lower_rear",Vector3(89.,.09,-151.),4.,3.094,PI)
	_leaf(&"lower_west",Vector3(68.,.09,-128.5),4.,4.39,-PI*.5)
	_leaf(&"lower_east",Vector3(110.,.09,-128.5),4.,4.39,PI*.5)
	# This existing opening sits above a fixed sill/guard; it is not an exit.
	_leaf(&"upper_rear_window",Vector3(89.,6.18,-151.),4.,1.854,PI,false)
	_sync(0.)

func set_phase(next:String)->void:
	if not next in PERIODS:return
	phase=next
	set_open(phase in OPEN_PERIODS)

func set_open(value:bool)->void:
	is_open=value
	_sync(.0)

func _box(parent:Node3D,position17:Vector3,size17:Vector3,mat:Material)->void:
	var panel:=MeshInstance3D.new()
	var block:=BoxMesh.new()
	block.size=size17
	panel.mesh=block
	panel.material_override=mat
	panel.position=position17
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.visibility_range_end=53.
	panel.visibility_range_end_margin=3.
	parent.add_child(panel)

func _leaf(key:StringName,at:Vector3,w:float,h:float,angle:float,usable:bool=true)->void:
	var shutter:=StaticBody3D.new()
	shutter.name=key
	shutter.rotation.y=angle
	shutter.position=at
	shutter.collision_layer=0
	shutter.collision_mask=0
	add_child(shutter)
	var hit:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(w,h,.094)
	hit.shape=shape
	hit.position=Vector3(0.,h*.5,0.)
	shutter.add_child(hit)
	var left:=Node3D.new()
	var right:=Node3D.new()
	for leaf in [left,right]:
		shutter.add_child(leaf)
		var half:float=w*.5
		_box(leaf,Vector3(0.,h*.5,0.),Vector3(half-.021,h-.101,.026),glass)
		for side in [-1.,1.]:
			_box(leaf,Vector3(side*(half*.5-.027),h*.5,0.),Vector3(.054,h,.07),frame)
		for rise in [.052,h-.051]:
			_box(leaf,Vector3(0.,rise,0.),Vector3(half,.104,.075),frame)
		if usable:
			_box(leaf,Vector3(0.,1.06,0.),Vector3(half,.095,.064),enamel)
			_box(leaf,Vector3(0.,1.113,0.),Vector3(half,.015,.063),cream)
			_box(leaf,Vector3((1. if leaf==left else -1.)*(half*.5-.146),1.17,0.),Vector3(.042,.525,.119),frame)
	if usable:
		var caption:=Label3D.new()
		caption.position=Vector3(0.,1.654,.059)
		caption.font=preload("res://assets/ui_zh.ttf")
		caption.font_size=48
		caption.pixel_size=.0037
		caption.text="已 闭 餐"
		caption.modulate=Color("fff3d0")
		caption.outline_size=7
		caption.outline_modulate=Color("203237")
		caption.double_sided=false
		caption.visibility_range_end=18.
		shutter.add_child(caption)
		var back:=caption.duplicate() as Label3D
		back.text="靠近自动离场"
		back.position.z=-.059
		back.rotation.y=PI
		shutter.add_child(back)
	shutter.visible=false
	doors[key]={"node":shutter,"w":w,"h":h,"exit":usable,"left":left,"right":right,"phase":0.,"closed":false}

func _physics_process(delta:float)->void:_sync(delta)

func _sync(delta:float)->void:
	var valid:=is_instance_valid(actor) and actor.is_inside_tree()
	var feet:=actor.global_position if valid else Vector3.ZERO
	for id in doors:
		var entry:Dictionary=doors[id]
		var gate:StaticBody3D=entry.node
		var width:float=entry.w
		var height:float=entry.h
		var shut:bool=not is_open or not entry.exit
		if shut and valid:
			var pos:=gate.to_local(feet)
			var in_band:=pos.y<height+.08 and pos.y+1.70>-.08 and absf(pos.x)<width*.5+.43
			# Only a person already inside can trigger a closed leaf. Hysteresis
			# protects the whole 0.24-m capsule through a phase change at the sill.
			var exiting:=pos.z<-.055 and pos.z>-2.47 and bool(entry.exit)
			var crossing:=absf(pos.z)<.49 and not bool(entry.closed)
			if in_band and (exiting or crossing):shut=false
		if shut!=entry.closed:
			entry.closed=shut
			gate.collision_layer=1 if shut else 0
		var old:float=entry.phase
		var amount:=move_toward(old,1. if shut else 0.,delta*4.8)
		if is_equal_approx(amount,old):continue
		entry.phase=amount
		gate.visible=amount>.002
		if not gate.visible:continue
		var shift:=width*(.5-.25*amount)
		entry.left.position.x=-shift
		entry.right.position.x=shift
		entry.left.scale.x=maxf(amount,.002)
		entry.right.scale.x=maxf(amount,.002)
		for i in range(3,gate.get_child_count()):
			gate.get_child(i).visible=amount>.955

extends Node3D
# Original, optional day transport. No network, external machine, or control
# system is consulted. Coordinates and dimensions are game units.
const Look=preload("res://lift_look16.gd")
const IDLE:=0
const CLOSING:=1
const MOVING:=2
const OPENING:=3
const DOOR_TIME:=.52
# Carry the capsule centre on the same clearance as the landing.
# Floor top +.0035; measured native skin ~.0106 (game units).
const SILL:=.0135
var g:Node3D
var day:Node
var ui:Node
var look=Look.new()
var cars:Array[Dictionary]=[]
var tones:Array[AudioStreamWAV]=[]
var state:=IDLE
var selected:=-1
var chosen_floor:=1
var ride:=false
var elapsed:=.0
var travel_time:=.0
var origin_y:=.0
var dest_y:=.0
var previous_yaw:=.0
var previous_pitch:=.0
var waiting:=0.
var label:Label
var completed:=0
var pauses:=false
var departure_foot:=Vector3.ZERO
var floor_shown:=-1
var original_run:=false
var panel_wing:=-1

func install(host:Node3D)->void:
	g=host
	day=g.day16
	ui=g.dusk
	look.digits=ui.text_font
	var table:Array=g.site14.scene_data.get("lifts16",[])
	if table.size()!=3 or g.site14.lift_guards.size()!=table.size():
		push_error("LIFT16 invalid geometry; static lobby panels retained")
		set_physics_process(false)
		return
	for entry:Dictionary in table:
		var base:=Node3D.new()
		base.name="LiftWing"+str(int(entry.wing))
		base.position=Vector3(entry.x,0,entry.z)
		add_child(base)
		var holder:=look.cabin(base)
		holder.body.position.y=float(entry.origin_y)
		var gates:Array=g.site14.lift_guards[cars.size()]
		var stops:Array=[]
		for i in range(6):
			var one:=look.landing(base,float(entry.floor_points[i]),i)
			one["blocker"]=gates[i].shape
			gates[i].back.hide()
			stops.append(one)
		cars.append({"node":base,"x":float(entry.x),"z":float(entry.z),
		 "floors":entry.floor_points,"holder":holder,"stops":stops,
		 "floor":1,"open":false,"shown":0,"amount":.0,"clear":.0})
		update_display(cars[-1],1)
	for i in 4:tones.append(Look.signal_tone(i))
	var overlay:=CanvasLayer.new()
	overlay.layer=39
	add_child(overlay)
	label=g.small("",25,Color("f8ecd0"))
	label.name="Lift16Readout"
	label.add_theme_font_override("font",ui.text_font)
	label.add_theme_stylebox_override("normal",g.style(Color("142125eb"),Color("d6be865c"),11))
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	label.offset_left=-214.
	label.offset_right=214.
	label.offset_top=-98.
	label.offset_bottom=-38.
	label.hide()
	print("LIFT16 READY wings=",cars.size()," independent stops=",g.site14.lift_guards.size()*6)

func floor_for(y:float)->int:
	return clampi(1+roundi((y-.28)/3.85),1,6)

func floor_y(car:Dictionary,k:int)->float:
	return float(car.floors[k-1])

func belonging(p:Vector3,inside_only:bool=false)->int:
	for i in cars.size():
		var car:Dictionary=cars[i]
		var x:float=p.x-car.x
		var z:float=absf(p.z-car.z)
		if x<(-.17 if inside_only else -2.92) or x>2.37 or z>1.13:continue
		if absf(p.y-floor_y(car,floor_for(p.y)))>.26:continue
		return i
	return -1

func seat_ready(car:Dictionary,at:Vector3)->bool:
	return (car.open and at.x-car.x>=.658 and at.x-car.x<=2.17
		and absf(at.z-car.z)<.951 and absf(at.y-floor_y(car,int(car.floor)))<.16)

func prompt(p:Vector3)->String:
	if ride or state!=IDLE or not g.player.is_on_floor():return ""
	var at:=belonging(p)
	if at<0:return ""
	var car:Dictionary=cars[at]
	var k:=floor_for(p.y)
	if car.floor==k and car.open:
		if seat_ready(car,p):return "选择楼层"
		return "走进电梯"
	if p.x>car.x+.06:return ""
	if car.x-p.x>1.1 and g.player.cam.global_basis.z.x>.18:return ""
	return "叫电梯 · %d 楼"%k

func interact()->void:
	if ui.modal or ui.active or ride or state!=IDLE:return
	var p:Vector3=g.player.global_position
	if prompt(p).is_empty():return
	var index:=belonging(p)
	if index<0:return
	var car:Dictionary=cars[index]
	if seat_ready(car,p):
		panel(index)
	elif car.floor==floor_for(p.y) and car.open:
		day.say("沿地面走进轿厢，站稳后点「选择楼层」。",3.2)
	else:
		start(index,floor_for(p.y),false)

func panel(index:int)->void:
	if state!=IDLE:return
	panel_wing=index
	var car:Dictionary=cars[index]
	ui.page("lift16","%s教楼  /  轿厢内"%(str("一二三"[index])),"现在是 %d 楼，想去几楼？"%int(car.floor),755)
	ui.words("到层会自动转向出口。门开后走出去即可。",23,ui.QUIET)
	for j in 2:
		var row:HBoxContainer=ui.row()
		for col in 3:
			var dest:int=j*3+col+1
			var hot:bool=dest==2 or dest==5
			var b:Button=ui.btn(row,"LiftFloor"+str(dest),"%d 楼"%dest+(" · 连桥" if hot else ""),choose.bind(index,dest),199.,hot)
			b.disabled=(dest==car.floor)
	ui.hr()
	ui.btn(ui.row(),"LiftCancel","留在本层",ui.close,184.)

func choose(index:int,dest:int)->void:
	if ui.active or not ui.modal or ui.screen!="lift16" or index!=panel_wing:return
	if state!=IDLE or ride or dest<1 or dest>6 or index<0 or index>=cars.size():return
	if dest==int(cars[index].floor):return
	if not seat_ready(cars[index],g.player.global_position):
		ui.close()
		return
	start(index,dest,true)

func update_display(car:Dictionary,k:int)->void:
	if k!=car.shown:
		car.shown=k
		for stop in car.stops:stop.display.text=str(k)
		car.holder.front.text="%d F"%k
		car.holder.above.text="%d F"%k
	if ride and floor_shown!=k:
		floor_shown=k
		label.text="第 %d 层  ·  %s  ·  去 %d 层"%[k,"上行" if dest_y>origin_y else "下行",chosen_floor]

func slides(car:Dictionary,amount:float)->void:
	var k:int=car.floor
	var slot:Dictionary=car.stops[k-1]
	car.amount=amount
	for i in 2:
		var pos:float=(-1. if i==0 else 1.)*(.32+.675*amount)
		slot.leaves[i].position.z=pos
		car.holder.doors[i].position.z=pos

func lock_landing(car:Dictionary,disabled:bool)->void:
	var n:int=car.floor
	var barrier:CollisionShape3D=car.stops[n-1].blocker
	barrier.set_deferred("disabled",disabled)
	car.open=disabled

func set_suspended(value:bool)->void:
	pauses=value

func zone(i:int)->Vector3:
	var car:Dictionary=cars[i]
	return Vector3(float(car.x)-.07,floor_y(car,car.floor)+1.23,float(car.z))

func lit(car:Dictionary,level:int,busy:bool)->void:
	var lamp:=look.paint("eb9842",.07,.43,.81)
	for j in car.holder.levels.size():
		car.holder.levels[j].material_override=lamp if busy and ride and j==level-1 else null
	for i in car.stops.size():
		for cap in car.stops[i].pads:
			cap.material_override=lamp if busy and not ride and i==level-1 else null

func door_sound(car:Dictionary)->void:
	var p:=Vector3(car.x,car.holder.body.position.y+1.14,car.z)
	day.sound(tones[1],p,"",.4,-6.)

func start(index:int,dest:int,passenger:bool)->void:
	if state!=IDLE or dest<1 or dest>6:return
	var car:Dictionary=cars[index]
	previous_yaw=g.player.yaw
	previous_pitch=g.player.pitch
	original_run=g.player.run_latched_13
	departure_foot=g.player.global_position
	selected=index
	chosen_floor=dest
	origin_y=floor_y(car,car.floor)
	dest_y=floor_y(car,dest)
	ride=passenger
	lit(car,dest,true)
	elapsed=0.
	floor_shown=-1
	travel_time=1.18+.575*absf(float(chosen_floor-car.floor))
	if ride:
		ui.screen="lift16_ride"
		ui.taps.clear()
		ui.backplate.hide()
		g.player.velocity=Vector3.ZERO
		g.player.clear_transient_input_13()
		label.show()
		update_display(car,car.floor)
		day.sound(tones[0],zone(index),"",.24,-5.)
	else:
		day.sound(tones[0],Vector3(car.x-.12,dest_y+1.12,car.z+.93),"已呼叫  ·  电梯正在来 %d 楼"%dest,3.6,-5.)
	if car.open:
		lock_landing(car,false)
		state=CLOSING
		door_sound(car)
	elif chosen_floor==car.floor:
		begin_opening(car)
	else:begin_motion(car)

func begin_motion(car:Dictionary)->void:
	elapsed=0.
	state=MOVING
	if ride:day.sound(tones[3],zone(selected),"",.4,-4.)
	update_display(car,car.floor)

func begin_opening(car:Dictionary)->void:
	elapsed=0.
	state=OPENING
	car.floor=chosen_floor
	car.holder.body.position.y=dest_y
	car.holder.lamp.show()
	if ride:g.player.global_position.y=dest_y+SILL
	update_display(car,chosen_floor)
	if ride:label.text="第 %d 层  ·  正在开门"%chosen_floor
	day.sound(tones[2],zone(selected),"",.56,-4.)

func finish_opening(car:Dictionary)->void:
	slides(car,1.)
	lock_landing(car,true)
	car.clear=.0
	lit(car,chosen_floor,false)
	var had_ride:=ride
	var near:bool=belonging(g.player.global_position)==selected
	state=IDLE
	elapsed=0.
	selected=-1
	if had_ride:
		g.player.yaw=PI*.5
		g.player.pitch=-.082
		g.player.apply_look()
		g.player.velocity=Vector3.ZERO
		g.player.last_safe=g.player.global_position
		g.player.clear_transient_input_13()
		g.player.run_latched_13=original_run
		ui.screen="lift16"
		ui.close()
		label.hide()
		completed+=1
		g.site14.refresh(g,g.player.global_position)
		g.mode_labels()
	ride=false
	day.ticker=0.
	if near or had_ride:
		day.say("电梯到 %d 楼了，往前走出轿厢。"%chosen_floor if had_ride else "电梯到了，走进去选楼层。",3.15)

func before_travel()->void:
	if ride:return
	# If the player explicitly switches to an activity while waiting for an
	# unoccupied car, keep all six landing doors closed until it is needed.
	if selected>=0:
		var car:Dictionary=cars[selected]
		lit(car,chosen_floor,false)
		lock_landing(car,false)
		slides(car,0.)
		car.holder.body.position.y=floor_y(car,car.floor)
		car.holder.lamp.hide()
		update_display(car,car.floor)
		selected=-1
		state=IDLE
		elapsed=0.

func restore_bookmark(p:Vector3)->void:
	# Returning to a saved spot inside the car must never put someone into
	# an empty shaft after that car was called from another floor.
	var index:=belonging(p,true)
	if index<0 or ride:return
	var car:Dictionary=cars[index]
	lock_landing(car,false)
	slides(car,0.)
	car.floor=floor_for(p.y)
	car.holder.body.position.y=floor_y(car,car.floor)
	car.holder.lamp.show()
	slides(car,1.)
	lock_landing(car,true)
	update_display(car,car.floor)
	car.clear=.0

func _physics_process(delta:float)->void:
	if not is_instance_valid(g) or not is_instance_valid(g.player):return
	if not ride and (pauses or ui.active or ui.modal):return
	var feet:Vector3=g.player.global_position
	if state==IDLE:
		waiting+=delta
		if waiting<.122:return
		var poll:=waiting
		waiting=0.
		for i in cars.size():
			var parked:Dictionary=cars[i]
			if not parked.open:continue
			# No timer ever closes the doors against a character stopped on
			# the threshold, jumping in the lobby, or resting inside the car.
			if absf(parked.x-feet.x)<3.86 and absf(parked.z-feet.z)<2.08 and absf(feet.y-floor_y(parked,parked.floor))<3.04:
				parked.clear=0.
				continue
			parked.clear+=poll
			if parked.clear>1.12:
				selected=i
				chosen_floor=parked.floor
				origin_y=floor_y(parked,parked.floor)
				dest_y=origin_y
				lock_landing(parked,false)
				elapsed=.0
				state=CLOSING
				door_sound(parked)
				break
		return
	var car:Dictionary=cars[selected]
	elapsed+=delta
	if state==CLOSING:
		if ride:
			g.player.global_position.y=lerpf(departure_foot.y,origin_y+SILL,smoothstep(0.,DOOR_TIME,elapsed))
		slides(car,1.-smoothstep(.0,DOOR_TIME,elapsed))
		if elapsed>=DOOR_TIME:
			slides(car,0.)
			if chosen_floor==car.floor:
				car.holder.lamp.hide()
				selected=-1
				state=IDLE
			else:begin_motion(car)
	elif state==MOVING:
		var u:=clampf(elapsed/travel_time,.0,1.)
		var y:=lerpf(origin_y,dest_y,smoothstep(.0,1.,u))
		car.holder.body.position.y=y
		if ride:
			var turn:=smoothstep(.0,.82,u)
			g.player.global_position=Vector3(departure_foot.x,y+SILL,departure_foot.z)
			g.player.yaw=lerp_angle(previous_yaw,PI*.5,turn)
			g.player.pitch=lerpf(previous_pitch,-.082,turn)
			g.player.apply_look()
		update_display(car,floor_for(y))
		if u>=1.:begin_opening(car)
	elif state==OPENING:
		slides(car,smoothstep(.0,DOOR_TIME,elapsed))
		if elapsed>=DOOR_TIME:finish_opening(car)


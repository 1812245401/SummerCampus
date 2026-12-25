extends Control
## Clean movement deck. Parent owns menus and forwarders; this node never handles world UI.
const MOUSE_SLOT:=-4096
var host:Node3D
var stick:=Control.new()
var buttons:Dictionary={}
var press_style:StyleBoxFlat
var muted_style:StyleBoxFlat
var live_style:StyleBoxFlat
var scale_ui:=1.
var stick_travel:=59.
var safe_override:=Rect2()
var deck_hidden:=false

static func layout_spec(bounds:Rect2)->Dictionary:
	var v:=bounds.size
	var s:=clampf(minf(v.x/980.,v.y/780.),.60,1.18)
	var m:=roundf(clampf(minf(v.y*.031,v.x*.031),12.,30.))
	var d:=roundf(clampf(minf(v.x*.265,v.y*.233),88.,224.))
	var o:=bounds.position
	var r:=bounds.end
	var b:=r-Vector2(m,m)
	var big:=Vector2(101.,92.)*s
	var aux:=Vector2(104.,65.)*s
	var flight_size:=Vector2(125.,59.)*s
	var big_at:=b-big
	var aux_at:=Vector2(big_at.x-aux.x-15.*s,b.y-aux.y)
	var flight_at:=Vector2(b.x-flight_size.x,big_at.y-flight_size.y-15.*s)
	return {"scale":s,"stick":Rect2(o.x+m,b.y-d,d,d),"jump":Rect2(big_at,big),"rise":Rect2(big_at,big),"run":Rect2(aux_at,aux),"lower":Rect2(aux_at,aux),"flight":Rect2(flight_at,flight_size),"toast":Rect2(o.x+v.x*.5-minf(v.x*.32,315.),r.y-clampf(v.y*.339,116.,326.),minf(v.x*.64,630.),maxf(48.,67.*s))}

static func valid_area(logical:Vector2,physical:Vector2,safe:Rect2)->Rect2:
	var full:=Rect2(Vector2.ZERO,logical)
	if physical.x<1. or physical.y<1. or safe.size.x<1. or safe.size.y<1.:return full
	var window:=Rect2(Vector2.ZERO,physical).intersection(safe)
	if window.size.x<physical.x*.64 or window.size.y<physical.y*.64:return full
	var mul:=logical/physical
	return Rect2(window.position*mul,window.size*mul)

func bind(game:Node3D)->void:
	host=game
	name="ExplorationMotionHUD"
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	stick.name="MovementStick"
	stick.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(stick)
	stick.draw.connect(paint_stick)
	muted_style=host.style(Color("112823b3"),Color("e6efe159"),28)
	live_style=host.style(Color("296351ed"),Color("e8f8d6b7"),28)
	press_style=host.style(Color("bce8c7"),Color("e7fae1"),28)
	for slab:StyleBoxFlat in [muted_style,live_style,press_style]:
		slab.content_margin_left=8.
		slab.content_margin_right=8.
	var labels:Dictionary={"run":"跑步","jump":"跳跃","flight":"飞行","rise":"上升","lower":"下降"}
	for id:String in labels:
		var b:Button=host.button(labels[id],0.,0.)
		b.name="Motion_"+id
		b.mouse_filter=MOUSE_FILTER_IGNORE
		b.add_theme_color_override("font_color",Color("f6fbf0"))
		b.add_theme_color_override("font_hover_color",Color("f6fbf0"))
		b.add_theme_stylebox_override("normal",muted_style)
		buttons[id]=b
		add_child(b)
	host.left_joy=stick
	host.run_button_13=buttons.run
	host.jump_button_13=buttons.jump
	host.fly_button=buttons.flight
	host.up_button=buttons.rise
	host.down_button=buttons.lower
	buttons.rise.hide()
	buttons.lower.hide()
	resized.connect(reflow)
	visibility_changed.connect(on_visibility)
	reflow()

func on_visibility()->void:
	if not is_visible_in_tree():cancel()
	elif is_instance_valid(host.player):refresh()

func set_suspended(value:bool)->void:
	deck_hidden=value
	visible=not value
	if value:cancel()
	else:refresh()

func cancel()->void:
	if not is_instance_valid(host):return
	host.motion_fingers_13.clear()
	host.joystick_id=-1
	host.look_id=-1
	host.mouse_look=false
	if is_instance_valid(host.player):host.player.clear_transient_input_13()
	if is_instance_valid(stick):stick.queue_redraw()
	paint_buttons()

func place(c:Control,area:Rect2)->void:
	c.set_anchors_preset(PRESET_TOP_LEFT)
	c.position=area.position
	c.size=area.size

func reflow()->void:
	if size.x<100. or size.y<100. or buttons.is_empty():return
	var area:=Rect2(Vector2.ZERO,size)
	if safe_override.has_area():area=area.intersection(safe_override)
	elif OS.get_name()=="Android":
		var os_size:=Vector2(DisplayServer.window_get_size())
		area=valid_area(size,os_size,Rect2(DisplayServer.get_display_safe_area()))
	if not area.has_area():return
	var spec:=layout_spec(area)
	scale_ui=spec.scale
	for key:String in buttons:
		var b:Button=buttons[key]
		b.add_theme_font_size_override("font_size",roundi((24. if key=="jump" or key=="rise" else 21.)*scale_ui))
		place(b,spec[key])
	place(stick,spec.stick)
	stick_travel=stick.size.x*.258
	if is_instance_valid(host.tips):
		place(host.tips,spec.toast)
		host.tips.add_theme_font_size_override("font_size",maxi(roundi(23.*scale_ui),14))
	cancel()

func paint_stick()->void:
	var mid:=stick.size*.5
	var radius:=mid.x-2.
	if radius<5.:return
	var active:bool=is_instance_valid(host.player) and host.joystick_id>=0
	var axis:Vector2=host.player.walk_axis if active else Vector2.ZERO
	var offset:=axis*stick_travel
	stick.draw_circle(mid,radius,Color("10292382") if active else Color("12241f5a"),true,-1.,true)
	stick.draw_arc(mid,radius,0.,TAU,80,Color("eefaf18a") if active else Color("dce8dc72"),2.,true)
	stick.draw_circle(mid+offset,radius*.355,Color("c5ead3") if active else Color("dfeae0bd"),true,-1.,true)
	stick.draw_arc(mid+offset,radius*.355,0.,TAU,52,Color("f4fff3ca"),1.35,true)

func paint_buttons()->void:
	if not is_instance_valid(host) or buttons.is_empty():return
	var held:Dictionary=host.motion_fingers_13
	var run:bool=is_instance_valid(host.player) and host.player.run_latched_13
	for key:String in buttons:
		var b:Button=buttons[key]
		var active:=held.values().has(key)
		b.add_theme_stylebox_override("normal",press_style if active else (live_style if key=="jump" or key=="rise" or key=="run" and run else muted_style))
		b.add_theme_color_override("font_color",Color("11251c") if active else Color("f6fbf0"))

func refresh()->void:
	if not is_instance_valid(host.player):return
	var air:bool=host.player.flying and not host.player.landing
	var ground:bool=not host.player.flying and not host.player.landing
	buttons.rise.visible=air
	buttons.lower.visible=air
	buttons.run.visible=ground
	buttons.jump.visible=ground
	buttons.run.text="跑步中" if host.player.run_latched_13 else "跑步"
	buttons.flight.text="取消降落" if host.player.landing else ("落地" if air else "飞行")
	for index in host.motion_fingers_13.keys():
		var slot:String=host.motion_fingers_13[index]
		if buttons.has(slot) and not buttons[slot].visible:host.motion_fingers_13.erase(index)
	lift()
	paint_buttons()

func enabled()->bool:
	return is_instance_valid(host.player) and is_visible_in_tree() and not deck_hidden and not host.player.locked

func local_point(n:Control,p:Vector2)->Vector2:
	return n.get_global_transform_with_canvas().affine_inverse()*p

func hit(b:Button,p:Vector2)->bool:
	return b.is_visible_in_tree() and Rect2(Vector2.ZERO,b.size).has_point(local_point(b,p))

func lift()->void:
	if not is_instance_valid(host.player):return
	var acts:Array=host.motion_fingers_13.values()
	var air:bool=host.player.flying and not host.player.landing
	host.player.lift_axis=(float(acts.has("rise"))-float(acts.has("lower"))) if air else 0.

func update_stick(p:Vector2)->void:
	host.player.walk_axis=((local_point(stick,p)-stick.size*.5)/maxf(stick_travel,1.)).limit_length()
	stick.queue_redraw()

func held(event:InputEvent)->bool:
	if not enabled():return false
	if event is InputEventScreenDrag:
		if event.index==host.joystick_id:update_stick(event.position);return true
		if event.index==host.look_id:host.normalized_look_13(event);return true
		return host.motion_fingers_13.has(event.index) and buttons.has(host.motion_fingers_13[event.index])
	if event is InputEventScreenTouch and (not event.pressed or event.canceled):
		if event.index==host.joystick_id:
			host.player.walk_axis=Vector2.ZERO
			host.joystick_id=-1
			stick.queue_redraw()
			return true
		if event.index==host.look_id:host.look_id=-1;return true
		return release(event.index,event.position,event.canceled)
	if event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		return release(MOUSE_SLOT,event.position,event.canceled)
	return false

func release(index:int,p:Vector2,canceled:bool)->bool:
	if not host.motion_fingers_13.has(index):return false
	var key:String=host.motion_fingers_13[index]
	if not buttons.has(key):return false
	host.motion_fingers_13.erase(index)
	lift()
	paint_buttons()
	if not canceled and key in ["run","flight"] and hit(buttons[key],p):host.motion_action_13(key)
	return true

func press_button(event:InputEvent)->bool:
	if not enabled():return false
	var token:=MOUSE_SLOT
	var point:=Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		token=event.index
		point=event.position
	elif event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION and event.pressed and not event.canceled and event.button_index==MOUSE_BUTTON_LEFT:
		point=event.position
	else:return false
	for key:String in buttons:
		if not hit(buttons[key],point):continue
		host.motion_fingers_13[token]=key
		if key=="jump":host.motion_action_13("jump")
		lift()
		paint_buttons()
		return true
	return false

func begin_free(event:InputEvent)->bool:
	if not enabled() or not (event is InputEventScreenTouch and event.pressed and not event.canceled):return false
	var p:Vector2=event.position
	var pt:=local_point(stick,p)-stick.size*.5
	if pt.length()<=stick.size.x*.62:
		if host.joystick_id<0:
			host.joystick_id=event.index
			update_stick(p)
		return true
	if p.x>=get_viewport_rect().size.x*.5 and host.look_id<0:
		host.look_id=event.index
		host.look_anchor17=p
		host.look_travel17=0.
		return true
	return false

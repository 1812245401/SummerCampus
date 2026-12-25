extends Node3D
# Opt-in toy box. No match, AI, damage to players, networking or save writes.
const N:=0
const kind:="create"
const LIMIT:=20
const LABELS:=["脉冲","弹跳球","火箭筒","震荡","木板","棱镜"]
const ACTIONS:=["发射","投掷","发射","释放","放置","放置"]
const FONT=preload("res://assets/ui_zh.ttf")
const F=preload("res://field190.gd")
var world
var p
var finished:=false
var hp:=PackedInt32Array()
var positions:=PackedVector3Array()
var field:=F.new()
var ordnance:=preload("res://payload190.gd").new()
var debris:=preload("res://particles190.gd").new()
var audio:=preload("res://pulse187.gd").new()
var pack:Node3D
var stage:=CanvasLayer.new()
var hud:=Control.new()
var pick:=0
var set_hand:=preload("res://flux190.gd").new()
var gun:MeshInstance3D
var tube:MeshInstance3D
var old_near:=.05
var selections:Dictionary={}
var trigger:=-1
var action_wait:=0.
var kick:=0.
var pending:=false
var uses:=0
var placed:Array=[]
var storage:Array=[]
var launch_index:=1
var hint:=""
var hint_time:=0.
var flash:=0.
var push_ref:Button
var pressed_slots:Dictionary={}
func setup(host,toggle:Button):
 name="Studio192"
 world=host
 p=world.player
 push_ref=toggle
 old_near=p.cam.near
 p.cam.near=.041
 stage.layer=18
 add_child(stage)
 hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
 stage.add_child(hud)
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hud.draw.connect(paint)
 hud.resized.connect(layout)
 add_child(audio)
 pack=Node3D.new()
 add_child(pack)
 field.setup(world,pack)
 add_child(debris)
 ordnance.owner_match=self
 add_child(ordnance)
 gun=set_hand.build()
 tube=preload("res://flux190.gd").new().launcher()
 for item:MeshInstance3D in [gun,tube]:
  p.cam.add_child(item)
  item.position=Vector3(.175,-.199,-.492)*.225
  item.rotation.y=.105
  item.scale=Vector3.ONE*.172
  item.hide()
 select_tool(0)
 push_ref.text="收起"
 layout()
 world.tips.hide()
 banner("玻璃和桌椅可破坏   ·   收起即还原")
func banner(text:String):
 hint=text
 hint_time=2.4
 hud.queue_redraw()
func select_tool(n:int):
 pending=false
 trigger=-1
 pick=n
 gun.visible=n==0
 tube.visible=n==2
 action_wait=0.
 flash=0.
 hud.queue_redraw()
 audio.play("switch")
func layout():
 var s:=get_viewport().get_visible_rect().size
 var u:=minf(s.x/1280.,s.y/720.)
 selections.clear()
 for j in LABELS.size():
  selections[j]=Rect2(Vector2(s.x*.5+(j*103.-305.)*u,s.y-89.*u),Vector2(96.,62.)*u)
 selections[6]=Rect2(Vector2(s.x-165.*u,s.y-341.*u),Vector2(121.,111.)*u)
 selections[7]=Rect2(Vector2(s.x*.5-122.*u,28.*u),Vector2(116.,54.)*u)
 selections[8]=Rect2(Vector2(s.x*.5+6.*u,28.*u),Vector2(116.,54.)*u)
 hud.queue_redraw()
func centered(pt:Vector2,t:String,px:int,ink:Color):
 var x:=FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
 var start:=pt+Vector2(-x,(FONT.get_ascent(px)-FONT.get_descent(px))*.5)
 hud.draw_string(FONT,start,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)
func paint():
 var s:=get_viewport().get_visible_rect().size
 var u:=minf(s.x/1280.,s.y/720.)
 var mid:=s*.5
 var mint:=Color("92ffe1")
 var light:=Color("fff7e2")
 var ink:=Color("102b39ed")
 for j:int in selections:
  var box:Rect2=selections[j]
  var focus:=j==pick or (j==6 and trigger!=-1)
  var style:=StyleBoxFlat.new()
  style.set_corner_radius_all(roundi((33. if j==6 else 15.)*u))
  style.bg_color=mint if focus else ink
  style.border_color=Color("dbfffabb") if focus or j==6 else Color("e7faff51")
  style.set_border_width_all(maxi(1,roundi(1.48*u)))
  hud.draw_style_box(style,box)
  var name192:String=LABELS[j] if j<6 else ([ACTIONS[pick],"撤销","全部复原"][j-6])
  centered(box.get_center(),name192,roundi((25. if j==6 else 21.)*u),Color("0b3939") if focus else light)
 if hint_time>0.:
  hud.draw_rect(Rect2(Vector2(s.x*.5-182.*u,92.*u),Vector2(364.,45.)*u),Color("071d26b5"))
  centered(mid+Vector2.UP*(s.y*.5-116.*u),hint,roundi(19.*u),light)
 var shade:=Color("0b2039ce")
 for j in 4:
  var v:=Vector2.RIGHT.rotated(j*PI/2.)
  hud.draw_line(mid+v*5.8*u,mid+v*14.*u,shade,4.7*u)
  hud.draw_line(mid+v*5.8*u,mid+v*14.*u,mint if flash>0. else light,2.*u)
 hud.draw_circle(mid,2.5*u,mint)
 field.ticks196(hud,mid,u)
func input_part(at:Vector2,id:int,down:bool,canceled:bool)->bool:
 if canceled or not down:
  if id==trigger:
   trigger=-1
   if canceled:pending=false
   hud.queue_redraw()
  return pressed_slots.erase(id)
 for j:int in selections:
  if not selections[j].has_point(at):continue
  pressed_slots[id]=j
  if j<6:select_tool(j)
  elif j==6:
   trigger=id
   pending=true
   hud.queue_redraw()
  elif j==7:undo()
  else:restore_all()
  return true
 return false
func _input(e:InputEvent):
 if finished:return
 var handled:=false
 if e is InputEventScreenTouch:handled=input_part(e.position,e.index,e.pressed,e.canceled)
 elif e is InputEventScreenDrag and pressed_slots.has(e.index):
  if trigger==e.index:p.turn_touch_13(e.relative,minf(hud.size.x,hud.size.y))
  handled=true
 elif e is InputEventMouseButton and e.device!=InputEvent.DEVICE_ID_EMULATION and e.button_index==MOUSE_BUTTON_LEFT:
  handled=input_part(e.position,-2,e.pressed,e.canceled)
 elif e is InputEventKey and not e.echo:
  if e.pressed and e.keycode>=KEY_1 and e.keycode<=KEY_6:
   select_tool(e.keycode-KEY_1)
   handled=true
  elif e.keycode==KEY_E:
   trigger=-3 if e.pressed else -1
   pending=e.pressed
   hud.queue_redraw()
   handled=true
  elif e.pressed and e.keycode==KEY_Z:undo();handled=true
 if handled:get_viewport().set_input_as_handled()
func _notification(what:int):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  trigger=-1
  pressed_slots.clear()
  pending=false
  if is_instance_valid(hud):hud.queue_redraw()
func _physics_process(dt:float):
 if finished or not is_instance_valid(p):return
 if hint_time>0.:
  hint_time-=dt
  if hint_time<=0.:hud.queue_redraw()
 if flash>0.:
  flash-=dt
  if flash<=0.:hud.queue_redraw()
 if field.hit_fade>0.:
  field.hit_fade-=dt
  if field.hit_fade<=.15:hud.queue_redraw()
 action_wait-=dt
 if p.locked:pending=false;trigger=-1
 if action_wait<=0. and (pending or (trigger!=-1 and pick<4)):
  use()
  action_wait=[.144,.43,.52,.56,.15,.15][pick]
 pending=false
 if kick>0.:
  kick=move_toward(kick,0.,dt*5.7)
  for hand:MeshInstance3D in [gun,tube]:
   hand.position.z=(-.492+.036*kick)*.225
   hand.rotation.x=.051*kick
  set_hand.paint.set_shader_parameter("impulse",kick)
 ordnance.update(dt)
func use():
 var a:Vector3=p.cam.global_position
 var dir:Vector3=-p.cam.global_basis.z
 uses+=1
 if pick in [1,2]:
  if ordnance.packets.size()>=ordnance.MAX_ACTIVE:return
  var velocity:=dir*23. if pick==2 else (dir+Vector3.UP*.33).normalized()*11.
  ordnance.add_ball(launch_index,0,pick-1,a,velocity,true)
  launch_index+=1
  kick=1.
  audio.play("lob" if pick==1 else "launch")
 elif pick==0:
  audio.play("pulse")
  kick=1.
  var space:=get_world_3d().direct_space_state
  var left:=175.
  for j in 6:
   var hit:=field.impact(space,a,dir,left)
   if not hit:return
   if hit.id<0:
    if hit.point.distance_squared_to(a)<744.:debris.burst(hit.point-dir*.035,2,-dir,2)
    return
   if field.health[hit.id]>0:
    var solid:bool=field.material[hit.id]>=2
    crack(hit.id,1,hit.point,dir)
    if solid:return
   a+=dir*float(hit.skip)
   left-=hit.skip
   if left<=0.:break
 elif pick==3:
  wave(p.global_position+Vector3.UP,6.1,3)
 else:build_at(a,dir)
func crack(id:int,hits:int,point:Vector3,dir:Vector3):
 if not field.apply(id,maxi(0,field.health[id]-hits),point):return
 var mat:=field.material[id]
 if hits==1:field.confirm196(id)
 if mat<3 and field.health[id]==0 and point.distance_squared_to(p.position)<658.:
  debris.sheets.fracture(point,field.centres[id],field.spans[id],dir,mat,id)
 if mat>=3 and field.health[id]==0:
  audio.effect("snap" if mat!=5 else "rattle",point)
  debris.burst(field.centres[id],mat,dir,9 if hits==1 else 3)
 else:
  audio.effect("glass" if mat in [0,2] else "wood",point)
  debris.burst(point,0 if mat in [0,2] else 1,dir,6 if field.health[id]==0 else 2)
 flash=.13
 hud.queue_redraw()
func foley190(key:String,at:Vector3):audio.effect(key,at)
func discharge190(id:int,at:Vector3,which:int,_owner:int):
 ordnance.remove_ball(id)
 wave(at,5.63 if which==1 else 4.87,2 if which==1 else 3)
func wave(at:Vector3,r:float,hue:int):
 debris.wave(at,r,hue)
 debris.burst(at,2,Vector3.UP,5)
 audio.effect("shock",at)
 var space:=get_world_3d().direct_space_state
 for id in field.nearby(at,r):
  var pt:=field.centres[id]
  var v:=pt-at
  var hit:=field.impact(space,at,v.normalized(),v.length(),false) if v.length()>.016 else {}
  if not hit or hit.id==id or hit.point.distance_squared_to(pt)<.031:
   crack(id,4,pt,v.normalized())
func send_flights190(_ids:PackedInt32Array,_points:PackedVector3Array):pass


func build_at(a:Vector3,dir:Vector3):
 var space:=get_world_3d().direct_space_state
 var ahead:=Vector3(dir.x,0,dir.z).normalized()
 if ahead.length_squared()<.91:banner("请朝前方平地放置");return
 var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(a,a+dir*9.,1))
 if not hit or hit.normal.y<.93:
  var anchor:=a+ahead*3.62
  hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(anchor,anchor-Vector3.UP*10.,1))
 if not hit or hit.normal.y<.93 or hit.position.distance_to(p.position)<1.75:
  banner("请留出一小片平地")
  return
 var at:Vector3=hit.position
 var long_x:=absf(dir.z)>absf(dir.x)
 var side:=Vector3.RIGHT if long_x else Vector3.BACK
 for j:float in [-1.,1.]:
  var spot:=at+side*j
  var floor_hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(spot+Vector3.UP*.11,spot-Vector3.UP*.14,1))
  if not floor_hit or absf(floor_hit.position.y-at.y)>.08:
   banner("两端都需要支撑")
   return
 var query:=PhysicsShapeQueryParameters3D.new()
 var box:=BoxShape3D.new()
 box.size=Vector3(2.29,1.87,.51) if long_x else Vector3(.51,1.87,2.29)
 query.shape=box;query.collision_mask=1
 query.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*.977)
 if not space.intersect_shape(query,1).is_empty() or not field.visible(space,a,at+Vector3.UP*.85):
  banner("前方已有物体")
  return
 spawn_prop(at,long_x,pick==4)
func spawn_prop(at:Vector3,across:bool,wood:bool):
 if placed.size()>=LIMIT:stow(placed.pop_front())
 var start:=-1
 for j:int in storage:
  if (field.material[j]==F.WOOD)==wood:start=j;break
 if start>=0:
  storage.erase(start)
  field.relocate192(start,at,across)
 else:
  start=field.centres.size()
  if wood:field.planks(at,across)
  else:field.barrier(at,across)
 placed.append(start)
 audio.play("lock")
func stow(id:int):
 if storage.has(id):return
 for i in range(id,id+(4 if field.material[id]==F.WOOD else 1)):
  field.apply(i,0)
 storage.append(id)
func undo():
 if placed.is_empty():banner("还没有放置物件");return
 stow(placed.pop_back())
 audio.play("rack")
 banner("已撤回上一个物件")
func restore_all():
 trigger=-1
 pending=false
 for id in ordnance.packets.keys():ordnance.remove_ball(id)
 for j:int in placed:stow(j)
 placed.clear()
 field.restore_round192()
 debris.clear196()
 for id:int in storage:
  for index in range(id,id+(4 if field.material[id]==F.WOOD else 1)):
   field.apply(index,0)
 field.broken=0
 audio.play("start")
 banner("已恢复场景")
func finish():
 if finished:return
 finished=true
 field.restore()
 if is_instance_valid(push_ref):push_ref.text="创造"
 if is_instance_valid(p):
  p.cam.near=old_near
  p.clear_transient_input_13()
 for item in [gun,tube]:
  if is_instance_valid(item):item.hide();item.queue_free()
 stage.hide()
 hide()
 queue_free()

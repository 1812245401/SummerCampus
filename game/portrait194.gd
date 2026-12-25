extends Control
const Roles=preload("res://roles192.gd")
var cast:=preload("res://cast194.gd").new()
signal switch_to(i:int)
var stage:SubViewport
var actor:MeshInstance3D
var render:TextureRect
var shade:=GradientTexture2D.new()
var tint:=Color.WHITE
var id:=-1
var spin:=-.31
var resting:=-.31
var holding:=-2
var idle:=0.
var life:=0.
var target_size:=0
var font:Font
var loaded:=false
func _ready():
 name="Portrait194"
 mouse_filter=Control.MOUSE_FILTER_STOP
 focus_mode=Control.FOCUS_NONE
 mouse_default_cursor_shape=Control.CURSOR_DRAG
 shade.gradient=Gradient.new()
 shade.fill=GradientTexture2D.FILL_RADIAL
 shade.width=288;shade.height=288
 shade.fill_from=Vector2(.5,.5);shade.fill_to=Vector2(1.,.5)
 shade.gradient.offsets=PackedFloat32Array([0.,.487,.721,.838,.983,1.])
 shade.gradient.colors=PackedColorArray([Color("113b4ceb"),Color("0d2939ed"),Color("072031da"),Color("10303c91"),Color("12313e00"),Color("12313e00")])
 if DisplayServer.get_name()=="headless":
  set_process(false)
  return
 stage=SubViewport.new()
 actor=MeshInstance3D.new()
 render=TextureRect.new()
 stage.world_3d=World3D.new()
 stage.transparent_bg=true
 stage.size=Vector2i(408,408)
 stage.msaa_3d=Viewport.MSAA_2X
 stage.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
 add_child(stage)
 var sky:=Environment.new()
 sky.background_mode=Environment.BG_COLOR
 sky.background_color=Color(0.,0.,0.,0.)
 sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 sky.ambient_light_color=Color("e1f1ff")
 sky.ambient_light_energy=.63
 stage.world_3d.environment=sky
 var camera:=Camera3D.new()
 stage.add_child(camera)
 camera.position=Vector3(0.,1.42,4.56)
 camera.look_at(Vector3(0.,.969,0.))
 camera.fov=32.7
 camera.make_current()
 stage.add_child(actor)
 light(Vector3(-2.2,3.45,2.49),Color("fff0df"),1.37)
 light(Vector3(1.84,1.,-2.7),Color("a8ddff"),1.94)
 light(Vector3(1.3,-2.,1.4),Color("85cce4"),.21)
 render.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 render.texture=stage.get_texture()
 render.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(render)
 render.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 loaded=true
func light(loc:Vector3,hue:Color,energy:float):
 var sun:=DirectionalLight3D.new()
 sun.light_color=hue
 sun.light_energy=energy
 stage.add_child(sun)
 sun.look_at_from_position(loc,Vector3.ZERO)
func set_actor(index:int,face:Font):
 if id==index:return
 id=index
 font=face
 tint=Roles.glow(id)
 spin=-.62
 resting=-.32
 life=0.
 holding=-2;idle=0.
 if loaded:cast.outfit(actor,id,3)
 queue_redraw()
func fit(room:Rect2):
 var reach:=minf(room.size.x,room.size.y)
 visible=reach>190.
 if not visible:return
 size=Vector2.ONE*reach
 position=room.get_center()-size*.5
 var nominal:=clampi(ceili(reach/16.)*16,304,608)
 if nominal!=target_size and loaded:
  target_size=nominal
  stage.size=Vector2i.ONE*target_size
 queue_redraw()
func _gui_input(e:InputEvent):
 if (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT)) and e.pressed:
  if e.position.y>size.y*.854 and absf(e.position.x-size.x*.5)<size.x*.255:
   switch_to.emit(posmod(id+(1 if e.position.x>=size.x*.5 else -1),6))
   accept_event()
   return
 if e is InputEventScreenTouch:
  if e.pressed and holding<0:holding=e.index
  elif not e.pressed and holding==e.index:holding=-2
 elif e is InputEventScreenDrag and e.index==holding:turn(e.relative.x)
 elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and holding<0:holding=-1 if e.pressed else -2
 elif e is InputEventMouseMotion and holding==-1:
  if e.button_mask&MOUSE_BUTTON_MASK_LEFT:turn(e.relative.x)
  else:holding=-2
 accept_event()
func turn(dx:float):
 spin=wrapf(spin+dx*4.5/maxf(size.x,20.),-PI,PI)
 resting=spin
 idle=3.42
func _process(dt:float):
 if not visible or not loaded or id<0:return
 life+=dt
 idle-=dt
 if holding==-2 and idle<=0.:
  resting=lerp_angle(resting,-.32,1.-exp(-dt*3.2))
  spin=lerp_angle(spin,resting+.21*sin(life*.96),1.-exp(-dt*6.5))
 actor.rotation=Vector3(.047*sin(life*1.03),spin,.049*cos(life*1.55))
 actor.position.y=.053*sin(2.38*life)-.057*exp(-life*6.)
func _draw():
 if id<0 or size.x<20:return
 var k:=size.x/520.
 var mid:=size*.5
 draw_texture_rect(shade,Rect2(Vector2.ZERO,size),false)
 var cold:=Color(tint,.55)
 draw_arc(mid,195*k,0.,TAU,132,Color("defffb4e"),1.2*k,true)
 for s in [0.,PI]:
  draw_arc(mid,195*k,s-.47,s+.27,28,cold,3.*k,true)
  draw_circle(mid+Vector2.from_angle(s+.27)*195*k,k*3.45,tint,true,-1.,true)
  for j in 8:
   var a:=Vector2.from_angle(s+.32+j*.062)
   draw_line(mid+a*195.*k,mid+a*(201.+float(j%3==0)*5.)*k,Color("ffffff79"),1.6*k,true)
 draw_set_transform(mid+Vector2(0.,157.)*k,0.,Vector2(1.,.176))
 for j in range(9,0,-1):
  draw_circle(Vector2.ZERO,(55.+j*6.)*k,Color("03192418"),true,-1.,true)
 draw_arc(Vector2.ZERO,115*k,0.,TAU,73,Color(tint,.79),2.8*k,true)
 draw_arc(Vector2.ZERO,102*k,-.5,2.55,40,Color(tint,.44),2.*k,true)
 draw_set_transform(Vector2.ZERO)
 var bar:=Rect2(mid+Vector2(-116,187)*k,Vector2(232,43)*k)
 var card:=StyleBoxFlat.new()
 card.bg_color=Color("0a2331ea")
 card.set_corner_radius_all(maxi(3,roundi(14*k)))
 draw_style_box(card,bar)
 var line:="‹     "+Roles.title(id)+"     ›"
 var px:=roundi(k*23.)
 draw_string(font,bar.position+Vector2.DOWN*(29.*k),line,HORIZONTAL_ALIGNMENT_CENTER,bar.size.x,px,tint)

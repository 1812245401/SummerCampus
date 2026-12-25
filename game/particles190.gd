extends Node3D
# Bounded cosmetic debris. Physics is local, while damage and hit events are authoritative.
const MAX_SHARDS:=22
const PARTS=preload("res://splinters196.gd")
const SALVAGE:=[[3,5,4,3,6,5,1,3,4],[3,5,3,1,3,5,3],[5,3,5,1,3,5]]
var recycled196:=0
const MAX_WAVES:=5
var shards:Array[RigidBody3D]=[]
var lifetime:=PackedFloat32Array()
var cursor:=0
var waves:Array[MeshInstance3D]=[]
var ages:=PackedFloat32Array()
var sizes:=PackedFloat32Array()
var next_wave:=0
var flares:Array[MeshInstance3D]=[]
var bits:Array[Mesh]=[]
var fx_rng:=RandomNumberGenerator.new()
var total_shards:=0
var total_impacts:=0
var calls:=0
var lamp:OmniLight3D
var sheets:=preload("res://fragments193.gd").new()
func _ready():
 name="Effects190"
 add_child(sheets)
 fx_rng.seed=194171
 for i in 3:
  var mat:=StandardMaterial3D.new()
  mat.albedo_color=[Color("bde9ea"),Color("c18246"),Color("ffdba2")][i]
  mat.metallic=.07 if i==1 else .32
  mat.roughness=.71 if i==1 else .25
  mat.emission_enabled=i!=1
  mat.emission=[Color("719ca7"),Color.BLACK,Color("ff8936")][i]
  mat.emission_energy_multiplier=1.55 if i==2 else .57
  var mesh:PrimitiveMesh
  if i==0:
   var prism:=PrismMesh.new()
   prism.left_to_right=.225
   prism.size=Vector3(.043,.094,.009)
   mesh=prism
  else:
   mesh=BoxMesh.new()
   mesh.size=Vector3(.036,.167,.022) if i==1 else Vector3(.022,.092,.023)
  mesh.material=mat
  bits.append(mesh)
 bits.append(PARTS.wood())
 bits.append(PARTS.page())
 bits.append(PARTS.steel())
 bits.append(PARTS.seat())
 var bounce:=PhysicsMaterial.new()
 bounce.bounce=.27
 bounce.friction=.72
 var shape:=SphereShape3D.new()
 shape.radius=.032
 for i in MAX_SHARDS:
  var piece:=RigidBody3D.new()
  piece.mass=.06
  piece.freeze=true
  piece.gravity_scale=1.32
  piece.collision_layer=0
  piece.collision_mask=1
  piece.physics_material_override=bounce
  var image:=MeshInstance3D.new()
  image.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  piece.add_child(image)
  var c:=CollisionShape3D.new()
  c.shape=shape
  piece.add_child(c)
  piece.visible=false
  add_child(piece)
  shards.append(piece)
  lifetime.append(0.)
 var puff:=SphereMesh.new()
 puff.height=2.
 puff.radius=1.
 puff.radial_segments=28
 puff.rings=10
 for i in MAX_WAVES:
  var v:=MeshInstance3D.new()
  v.mesh=puff
  var mat:=ShaderMaterial.new()
  mat.shader=preload("res://shock190.gdshader")
  v.material_override=mat
  v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  v.hide()
  add_child(v)
  waves.append(v)
  var glow:=MeshInstance3D.new()
  glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  glow.mesh=QuadMesh.new()
  var flash:=ShaderMaterial.new()
  flash.shader=preload("res://flare193.gdshader")
  glow.material_override=flash
  glow.extra_cull_margin=2.4
  glow.hide()
  add_child(glow)
  flares.append(glow)
  ages.append(2.);sizes.append(0.)
 lamp=OmniLight3D.new()
 lamp.shadow_enabled=false
 lamp.hide()
 add_child(lamp)
func wave(at:Vector3,size:float,code:int):
 var v:=waves[next_wave]
 v.position=at
 v.scale=Vector3.ONE*.082
 var ink:Color=[Color("8deefb"),Color("ffbe70"),Color("ffba71"),Color("61ffce")][code]
 v.material_override.set_shader_parameter("hue",ink)
 v.material_override.set_shader_parameter("phase",0.)
 v.show()
 var flare:=flares[next_wave]
 if size>1.8 and code>=2:
  var cam:=get_viewport().get_camera_3d()
  var towards:=(cam.global_position-at).normalized() if cam else Vector3.UP
  flare.position=at+towards*.198
  flare.scale=Vector3.ONE*minf(3.85,size*.71)
  flare.material_override.set_shader_parameter("hue",ink)
  flare.material_override.set_shader_parameter("phase",0.)
  flare.material_override.set_shader_parameter("twist",float(next_wave)*3.92)
  flare.material_override.set_shader_parameter("power",.82 if code==2 else .62)
  flare.show()
 else:flare.hide()
 sizes[next_wave]=size
 ages[next_wave]=0.
 next_wave=(next_wave+1)%MAX_WAVES
 if size>1.:
  lamp.position=at
  lamp.omni_range=5.1
  lamp.light_color=ink
  lamp.light_energy=2.
  lamp.show()
func burst(at:Vector3,kind:int,dir:Vector3,amount:int):
 if amount<1 or calls>=14:return
 total_impacts+=1
 var count:=mini(14-calls,amount)
 for j in count:
  var piece:=shards[cursor]
  var model:MeshInstance3D=piece.get_child(0)
  var pick:=kind
  if kind>=3:
   var styles:Array=SALVAGE[kind-3]
   pick=styles[j%styles.size()]
   recycled196+=1
  model.mesh=bits[pick]
  model.scale=Vector3.ONE*(fx_rng.randf_range(.76,1.19) if kind>=3 else fx_rng.randf_range(.48,1.25))
  var v:=Vector3(fx_rng.randf_range(-1.,1.),fx_rng.randf_range(-.5,1.),fx_rng.randf_range(-1.,1.)).normalized()
  piece.freeze=true
  piece.position=at+v*fx_rng.randf_range(.042,.22)
  if kind>=3:
   piece.position.y+=.085
   if kind==4:piece.position.x+=fx_rng.randf_range(-.53,.53)
  piece.rotation=v*4.77
  piece.reset_physics_interpolation()
  piece.freeze=false
  piece.sleeping=false
  piece.linear_velocity=v*fx_rng.randf_range(1.78,4.09)+dir*1.36+Vector3.UP*1.31
  piece.angular_velocity=Vector3(v.z,v.x,-v.y)*fx_rng.randf_range(5.,19.)
  if kind>=3:
   piece.linear_velocity=Vector3(v.x,absf(v.y)*.74,v.z)*fx_rng.randf_range(1.53,2.7)+dir*.71+Vector3.UP*1.06
   if pick==4:piece.linear_velocity.y+=1.16
  piece.show()
  lifetime[cursor]=fx_rng.randf_range(.49,.95) if kind!=2 else fx_rng.randf_range(.105,.204)
  if kind>=3:lifetime[cursor]=fx_rng.randf_range(1.08,1.48)
  cursor=(cursor+1)%MAX_SHARDS
  total_shards+=1
  calls+=1
func clear196():
 calls=0
 for i in MAX_SHARDS:
  if lifetime[i]<=0.:continue
  lifetime[i]=0.
  shards[i].freeze=true
  shards[i].hide()
 for i in MAX_WAVES:
  ages[i]=2.
  waves[i].hide()
  flares[i].hide()
 for j in sheets.plates.size():
  sheets.phase[j]=2.
  sheets.plates[j].hide()
 lamp.hide()
func _physics_process(dt:float):
 calls=0
 for i in MAX_SHARDS:
  if lifetime[i]<=0.:continue
  lifetime[i]-=dt
  if lifetime[i]<=0.:
   shards[i].freeze=true
   shards[i].hide()
 for i in MAX_WAVES:
  if ages[i]>=1.:continue
  ages[i]+=dt*(3.13 if sizes[i]>1. else 7.12)
  var q:=ages[i]
  if q>=1.:
   waves[i].hide()
   flares[i].hide()
   continue
  if flares[i].visible:flares[i].material_override.set_shader_parameter("phase",q)
  waves[i].scale=Vector3.ONE*maxf(.026,sizes[i]*(1.-pow(1.-q,2.86)))
  waves[i].material_override.set_shader_parameter("phase",q)
 if lamp.visible:
  lamp.light_energy=move_toward(lamp.light_energy,0.,dt*15.)
  if lamp.light_energy<.001:lamp.hide()


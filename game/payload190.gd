extends Node3D
# Server integrates projectiles in the game world's 3D physics space.
# Guest graphics predict between authoritative samples and never apply damage.
const MAX_ACTIVE:=12
var owner_match
var packets:Dictionary={}
var next_id:=1
var count_bounces:=0
var count_bursts:=0
var samples_at:=0.
var mesh_core:Array[Mesh]=[]
var band:TorusMesh
var physics:PhysicsMaterial
func _ready():
 name="Payloads190"
 for color:String in ["40efcb","ff9c41"]:
  var ball:=SphereMesh.new()
  ball.radius=.135
  ball.height=.27
  ball.radial_segments=14
  ball.rings=8
  var mat:=StandardMaterial3D.new()
  mat.emission_enabled=true
  mat.emission=Color(color)
  mat.albedo_color=Color(color)
  mat.emission_energy_multiplier=2.04
  ball.material=mat
  mesh_core.append(ball)
 band=TorusMesh.new()
 band.inner_radius=.14
 band.outer_radius=.183
 band.rings=16
 band.ring_segments=8
 var dark:=StandardMaterial3D.new()
 dark.albedo_color=Color("22334a")
 dark.roughness=.37
 dark.metallic=.42
 band.material=dark
 physics=PhysicsMaterial.new()
 physics.friction=.47
 physics.bounce=.58
func add_ball(id:int,who:int,kind:int,pos:Vector3,motion:Vector3,server:bool):
 if packets.has(id) or packets.size()>=MAX_ACTIVE:return
 var orb:=RigidBody3D.new()
 orb.position=pos
 orb.gravity_scale=.88 if kind==0 else 0.
 orb.mass=.42
 orb.collision_layer=0
 orb.collision_mask=1 if server else 0
 orb.linear_damp_mode=RigidBody3D.DAMP_MODE_REPLACE
 orb.linear_damp=.12 if kind==0 else .0
 orb.continuous_cd=server
 orb.physics_material_override=physics
 orb.contact_monitor=server
 orb.max_contacts_reported=3 if server else 0
 orb.freeze=not server
 var skin:=MeshInstance3D.new()
 skin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 skin.mesh=mesh_core[kind]
 orb.add_child(skin)
 for j in 2:
  var stripe:=MeshInstance3D.new()
  stripe.mesh=band
  stripe.rotation=Vector3(j*1.570796,.52,0.)
  stripe.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  orb.add_child(stripe)
 if server:
  var col:=CollisionShape3D.new()
  var shape:=SphereShape3D.new()
  shape.radius=.134
  col.shape=shape
  orb.add_child(col)
  orb.body_entered.connect(touch.bind(id))
 add_child(orb)
 if server:
  orb.linear_velocity=motion
  orb.angular_velocity=Vector3(1.8,7.,-5.3)
 packets[id]={"ball":orb,"time":0.,"kind":kind,"owner":who,"pos":pos,"vel":motion,"contact":false,"physical":server}
func touch(_body:Node,id:int):
 if not packets.has(id):return
 var q:Dictionary=packets[id]
 q.contact=true
 if q.kind==0:
  count_bounces+=1
  owner_match.foley190("ping",q.ball.position)
func remove_ball(id:int):
 if not packets.has(id):return
 var obj:RigidBody3D=packets[id].ball
 obj.collision_mask=0
 obj.hide()
 obj.queue_free()
 packets.erase(id)
func sync(ids:PackedInt32Array,coords:PackedVector3Array):
 if coords.size()!=ids.size()*2:return
 for j in ids.size():
  if not packets.has(ids[j]):continue
  var q:Dictionary=packets[ids[j]]
  if q.physical:continue
  q.ball.position=q.ball.position.lerp(coords[j*2],.58)
  q.vel=coords[j*2+1]
func update(dt:float):
 if packets.is_empty():return
 var ids:=PackedInt32Array()
 var coords:=PackedVector3Array()
 samples_at-=dt
 var publish:bool=owner_match.kind=="host" and samples_at<=0.
 for id:int in packets.keys():
  var q:Dictionary=packets[id]
  q.time+=dt
  var obj:RigidBody3D=q.ball
  if not q.physical:
   if q.kind==0:q.vel.y-=8.632*dt
   obj.position+=q.vel*dt
   obj.rotation.z+=dt*4.
   if q.time>6.:remove_ball(id)
   continue
  var point:=obj.position
  var stop:bool=q.time>=(1.86 if q.kind==0 else 3.38)
  if q.kind==1:
   stop=stop or q.contact
   var path:Vector3=point-q.pos
   if path.length_squared()>.0001:
    var near:Dictionary=owner_match.field.impact(get_world_3d().direct_space_state,q.pos,path.normalized(),path.length())
    if near:
     point=near.point
     stop=true
   if not stop:
    for k in owner_match.N:
     if k==q.owner or owner_match.hp[k]<=0:continue
     var centre:Vector3=owner_match.positions[k]+Vector3.UP
     if Geometry3D.get_closest_point_to_segment(centre,q.pos,point).distance_squared_to(centre)<.57:
      stop=true
      break
  q.pos=point
  if stop or point.y< -4.:
   count_bursts+=1
   owner_match.discharge190(id,point,q.kind,q.owner)
   if owner_match.finished:break
  elif publish:
   ids.append(id)
   coords.append(point)
   coords.append(obj.linear_velocity)
 if publish:
  samples_at=.08
  if not ids.is_empty():owner_match.send_flights190(ids,coords)


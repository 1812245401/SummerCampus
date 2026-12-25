extends Node3D
# Sky relay. The marker never changes collisions, damage, play boundaries or visibility.
const INTERVAL:=84
const STAGES:=10
const RADIUS:=6.25
const MINT:=Color("60f3cf")
const RIVAL:=Color("ff8a63")
const NEUTRAL:=Color("ffd378")
const STALE:=Color("d9baff")
var host
var index:=-1
var instant:=0
var settled:=0
var state:=-1
var next_point:=Vector3.INF
var points:=PackedInt32Array([0,0])
var seconds:=PackedInt32Array()
var members:=0
var targets:Array[Vector3]=[]
var landing:Array[Vector3]=[]
var graphite:ShaderMaterial
var glow:StandardMaterial3D
var crown:=Node3D.new()
var core:=Node3D.new()
var switches:=0
var captured:=0
var disputed:=0
var slots:Array[Vector3]=[]
var last_stamp:=-1
var last_update:=-10.
var announce_until:=0.
var last_points:=Vector2i.ZERO
func add_part(parent:Node3D,shape:Mesh,at:Vector3)->MeshInstance3D:
 var b:=MeshInstance3D.new()
 b.mesh=shape;b.position=at
 b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(b)
 return b
func setup(h):
 host=h
 name="Relay194"
 seconds.resize(host.N)
 slots.resize(host.N)
 graphite=ShaderMaterial.new()
 graphite.shader=preload("res://beacon194.gdshader")
 var halo:=QuadMesh.new()
 halo.size=Vector2.ONE*(RADIUS*2./.967)
 halo.material=graphite
 var base:=add_part(self,halo,Vector3.UP*.036)
 base.rotation.x=-PI*.5
 glow=StandardMaterial3D.new()
 glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 glow.emission_enabled=true
 glow.emission_energy_multiplier=.52
 var bronze:=StandardMaterial3D.new()
 bronze.metallic=.42;bronze.roughness=.31
 bronze.albedo_color=Color("375465")
 var circle:=TorusMesh.new()
 circle.rings=24;circle.ring_segments=6
 circle.inner_radius=.506;circle.outer_radius=.563
 circle.material=glow
 add_part(self,circle,Vector3.UP*.077)
 var plinth:=CylinderMesh.new()
 plinth.radial_segments=9;plinth.rings=1
 plinth.bottom_radius=.45;plinth.top_radius=.326
 plinth.height=.096;plinth.material=bronze
 add_part(self,plinth,Vector3.UP*.054)
 add_child(crown)
 for j in 4:
  var fin:=BoxMesh.new()
  fin.material=glow
  fin.size=Vector3(.059,.375,.059)
  var arm:=add_part(crown,fin,Vector3(.448,0,0).rotated(Vector3.UP,j*PI*.5))
  arm.rotation.y=j*PI*.5
  arm.rotate_object_local(Vector3.FORWARD,.34)
 crown.add_child(core)
 var jewel:=SphereMesh.new()
 jewel.radial_segments=6;jewel.rings=1
 jewel.radius=.241;jewel.height=.773;jewel.material=glow
 add_part(core,jewel,Vector3.ZERO)
 var hoop:=TorusMesh.new()
 hoop.rings=21;hoop.ring_segments=5;hoop.inner_radius=.417;hoop.outer_radius=.456;hoop.material=bronze
 var r:=add_part(core,hoop,Vector3.ZERO)
 r.rotation.z=1.14
 hide()
 if host.server():choose()
func choose():
 # Derive each sequence from full-map game samples, favouring uncluttered level surfaces.
 var pool:Array[Vector3]=[]
 var rng:=RandomNumberGenerator.new()
 rng.seed=randi()
 for place:Vector3 in host.random_spots:
  var free:=0
  for angle in 4:
   var step:=Vector3.RIGHT.rotated(Vector3.UP,angle*PI*.5)*2.65
   if host.lanes.supported193(place,place+step):free+=1
  if free>=3:pool.append(place)
 if pool.size()<STAGES:pool=host.random_spots.duplicate()
 for seg in STAGES:
  var best:=-INF
  var target:Vector3=pool[0]
  for v in pool:
   var novelty:=INF
   for prev in targets:novelty=minf(novelty,prev.distance_to(v))
   var distance:float=82. if targets.is_empty() else targets.back().distance_to(v)
   var primary:=absf(distance-82.)*.44
   var fair:=0.
   if targets.is_empty():
    var near_count:=[0,0]
    var quickest:=[INF,INF]
    for j in host.N:
     var gap:float=v.distance_to(host.positions[j])
     if gap<54.:near_count[j%2]+=1
     quickest[j%2]=minf(gap,quickest[j%2])
    fair=absf(near_count[0]-near_count[1])*8.+absf(quickest[0]-quickest[1])*.94
    if minf(quickest[0],quickest[1])<18.:fair+=30.
    if maxf(quickest[0],quickest[1])>63.:fair+=33.
   var utility:=minf(109.,novelty)*.57-primary-fair+rng.randf_range(0.,25.)
   if seg%3==2 and v.y>2.9:utility+=29.
   if not targets.is_empty() and distance<49.:utility-=85.
   if utility>best:best=utility;target=v
  targets.append(target)
  if pool.size()>1:pool.erase(target)
func local_state()->Color:
 if state==-2:return STALE
 if state<0:return NEUTRAL
 return MINT if state==host.local%2 else RIVAL
func refresh_slots():
 landing.clear()
 var centre:=position-Vector3.UP*.029
 for j in 16:
  var step:=Vector3.RIGHT.rotated(Vector3.UP,float(j)*2.39996)*(1.66+float(j%4)*.96)
  if not host.lanes.supported193(centre,centre+step):continue
  var spot:Vector3=centre+step
  var floor_hit:Dictionary=host.lanes.space.intersect_ray(PhysicsRayQueryParameters3D.create(spot+Vector3.UP*.27,spot-Vector3.UP*.27,1))
  if not floor_hit.is_empty() and host.lanes.locate(floor_hit.position,true)>=0:landing.append(floor_hit.position)
 if landing.is_empty():landing.append(centre)
 for i in host.N:
  slots[i]=landing[(i+3*index)%landing.size()]
 for i:int in host.bots:
  var unit=host.bots[i]
  if not drawn(i):continue
  if absf(unit.next_lift193())<.23:unit.reset_route193()
  host.goals[i]=slots[i]
  host.brain[i][2]=0.
func drawn(i:int)->bool:
 return index>=0 and (i/2+index)%8<(6 if points[1-i%2]-points[i%2]>=32 else 5)
func check_members():
 var flag:=0
 var sides:=0
 var centre:=position+Vector3.UP*.93
 var space:=get_world_3d().direct_space_state
 for i in host.N:
  if host.hp[i]<=0 or host.inv_until[i]>host.elapsed:continue
  var seat:Vector3=host.positions[i]
  if absf(seat.y-position.y)>1.05:continue
  if seat.distance_squared_to(position)>RADIUS*RADIUS:continue
  if not host.field.visible(space,seat+Vector3.UP*1.04,centre):continue
  flag|=1<<i
  sides|=1<<(i%2)
 members=flag
 state=[-1,0,1,-2][sides]
func accrue():
 if state<0:
  if state==-2:disputed+=1
  return
 points[state]+=1
 captured+=1
 for j in host.N:
  if (members&(1<<j))!=0:
   seconds[j]+=1
   host.scores[j]+=5
func tick():
 if not host.server() or host.finished:return
 var current:=clampi(floori(host.elapsed-host.READY+.00001),0,INTERVAL*STAGES)
 if host.elapsed-last_update<.218 and current==settled and index>=0:return
 last_update=host.elapsed
 var before:=state
 var was:=members
 var was_index:=index
 var sequence:=mini(STAGES-1,current/INTERVAL)
 if index>=0:check_members()
 if current>settled:
  if index>=0:accrue()
  settled=current
 if sequence!=index:
  index=sequence
  position=targets[index]-Vector3.UP*.06
  next_point=targets[index+1] if index+1<targets.size() else Vector3.INF
  refresh_slots()
  check_members()
 var send:=current!=last_stamp or was_index!=index or before!=state or was!=members
 if not send:return
 last_stamp=current
 update(index,current,position,next_point,state,members,points,seconds)
 if host.kind=="host":host.broadcast194(index,current,position,next_point,state,members,points,seconds)
func update(seq:int,stamp:int,at:Vector3,later:Vector3,owner:int,mask:int,tally:PackedInt32Array,time_held:PackedInt32Array):
 if seq<index or stamp<instant or host.finished:return
 var moved:=seq!=index or switches<seq+1
 index=seq;instant=stamp
 state=owner;members=mask
 points=tally;seconds=time_held;position=at;next_point=later
 host.team_score=points.duplicate()
 var tone:=local_state()
 glow.albedo_color=tone;glow.emission=tone
 graphite.set_shader_parameter("tint",tone)
 graphite.set_shader_parameter("contest",float(state==-2))
 show()
 if moved:
  if seq==0 and host.elapsed<.81 and host.hp[host.local]>0:
   var from:Vector3=host.p.position
   if position.distance_squared_to(from)>4.:
    host.p.seek(from,Vector3(position.x,from.y+1.65,position.z),false)
  switches+=1
  announce_until=host.elapsed+2.45
  if seq>0:host.audio.play("switch")
func _process(_dt:float):
 if not visible or host==null or host.finished or (host.kind=="solo" and host.menu_open):return
 var clock:float=host.elapsed
 crown.position.y=.945+.115*sin(clock*2.53)
 crown.rotation.y=clock*1.036
 core.rotation.y=clock*1.69
 graphite.set_shader_parameter("t",clock)
func time_left()->int:
 return maxi(0,ceili((index+1)*INTERVAL-maxf(.0,host.elapsed-host.READY)))
func hud(mid:Vector2,s:Vector2,u:float):
 if index<0:return
 var hue:=local_state()
 var top:=Vector2(mid.x,127.*u)
 var delay:=time_left()
 var nearby:bool=(members&(1<<host.local))!=0
 var hint:="等待占领"
 if state==-2:hint="双方争夺"
 elif state>=0:hint="我方占领" if state==host.local%2 else "对方占领"
 if nearby and state>=0:hint="占领中  +5"
 var caption:="%02d    %s    %d 秒"%[index+1,hint,delay]
 host.panel(top,Vector2(316.,35.)*u,Color("0b2334df"),8.*u)
 host.label(top,caption,roundi(18.*u),hue)
 var cam:Camera3D=host.p.cam
 if host.hp[host.local]<=0:return
 var delta:Vector3=position-host.p.position
 var flat:=delta.rotated(Vector3.UP,-host.p.yaw)
 var distance:=roundi(delta.length())
 if not nearby and distance>1 and host.elapsed>=host.round_start:
  var label_at:=Vector2.ZERO
  var pin:=position+Vector3.UP*1.97
  var in_front:=not cam.is_position_behind(pin)
  if in_front:label_at=cam.unproject_position(pin)
  var extent:=Rect2(Vector2(120.,198.)*u,s-Vector2(252.,400.)*u)
  if not in_front or not extent.has_point(label_at):
   var vector:=Vector2(flat.x,flat.z).normalized()
   var dir:=vector.angle()
   if absf(vector.y)>.75:vector.y=signf(vector.y)*.75
   label_at=mid+Vector2(vector.x*minf(mid.x*.72,414.*u),vector.y*minf(mid.y*.59,207.*u))
   var end:=label_at+Vector2.from_angle(dir)*61.*u
   for side in [-1.,1.]:
    host.draw_line(end,end-Vector2.from_angle(dir+side*.69)*14.*u,hue,4.*u,true)
  if label_at.distance_to(mid)<87.*u:label_at.y=mid.y-108.*u
  if host.elapsed-host.recent_at<1. and label_at.y>mid.y-180.*u and label_at.y<mid.y-48.*u and absf(label_at.x-mid.x)<165.*u:
   label_at.x=mid.x+(-166. if label_at.x<mid.x else 166.)*u
  var step:="↑" if delta.y>2.52 else ("↓" if delta.y< -2.52 else "")
  host.panel(label_at,Vector2(103.,32.)*u,Color("0a2134cd"),7.*u)
  host.label(label_at,"%s %d 米"%[step,distance],int(19.*u),hue)
 if host.elapsed<host.round_start:
  host.panel(Vector2(mid.x,176.*u),Vector2(237.,34.)*u,Color("092031db"),7.*u)
  host.label(Vector2(mid.x,176.*u),"首个占领区    %d 米"%distance,int(20.*u),hue)
 elif host.elapsed<announce_until and index>0:
  host.panel(Vector2(mid.x,177.*u),Vector2(217.,34.)*u,Color("092031d9"),8.*u)
  host.label(Vector2(mid.x,177.*u),"占领区已转移",int(21.*u),NEUTRAL)
 elif delay<=10 and index<STAGES-1:
  var next_delta:Vector3=(next_point-host.p.position).rotated(Vector3.UP,-host.p.yaw)
  var mark:="前方" if absf(next_delta.z)>absf(next_delta.x) and next_delta.z<0. else ("后方" if absf(next_delta.z)>absf(next_delta.x) else ("左侧" if next_delta.x<0. else "右侧"))
  host.panel(Vector2(mid.x,174.*u),Vector2(261.,32.)*u,Color("0b2334cf"),7.*u)
  host.label(Vector2(mid.x,174.*u),"下个占领区    %s  %d 米"%[mark,roundi(next_delta.length())],int(17.*u),NEUTRAL)


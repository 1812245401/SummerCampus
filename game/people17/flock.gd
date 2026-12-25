extends Node3D
const Tracks=preload("res://people17/paths.gd")
const Road=preload("res://people17/pupil.gd").Road
const CAP:=48
var routes:Array=[]
var flock:Array=[]
var batch:=MultiMesh.new()
var clock:=0.
var chase:=0.
var near_id:=-1
var focus_id:=-1
var cluck:AudioStreamWAV
var replies:=0
var origin:=Vector3.ZERO
func _init()->void:
 name="RoosterFlock"
 # Keep the runs on the game's already authored pedestrian paths.
 for wing in 3:
  for path in [0,1]:
   var r:=Road.new()
   for point in Tracks.TRACKS[wing][path]:r.add(point)
   routes.append(r)
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 batch.use_colors=RenderingServer.get_current_rendering_method()=="gl_compatibility"
 batch.mesh=preload("res://people17/rooster-generic.res")
 batch.instance_count=CAP
 batch.visible_instance_count=0
 if batch.use_colors:
  for i in CAP:batch.set_instance_color(i,Color.WHITE)
 var mesh:=MultiMeshInstance3D.new()
 mesh.multimesh=batch
 mesh.name="RoosterFlock"
 var mat:=ShaderMaterial.new()
 mat.shader=preload("res://people17/rooster.gdshader")
 mesh.material_override=mat
 mesh.extra_cull_margin=.31
 mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(mesh)
func clear_all()->void:
 flock.clear()
 batch.visible_instance_count=0
 near_id=-1
 focus_id=-1
 chase=0.
func nearest(at:Vector3)->Vector2:
 var best:=INF
 var result:=Vector2.ZERO
 var source:=at*Vector3(1.,4.,1.)
 for k in routes.size():
  var r:Road=routes[k]
  for j in range(1,r.points.size()):
   var a:=r.points[j-1]*Vector3(1.,4.,1.)
   var b:=r.points[j]*Vector3(1.,4.,1.)
   var t:=clampf((source-a).dot(b-a)/a.distance_squared_to(b),0.,1.)
   var d:=source.distance_squared_to(a.lerp(b,t))
   if d<best:
    best=d
    result=Vector2(k,lerpf(r.metres[j-1],r.metres[j],t))
 return result
func spawn(n:int,at:Vector3)->void:
 var closest:=nearest(at)
 for j in mini(n,CAP-flock.size()):
  var i:=flock.size()
  var k:=int(closest.x) if j<4 else (i*5+j/4)%routes.size()
  var r:Road=routes[k]
  var d:=fposmod(float(i+1)*.618034,1.)*r.length
  if j<4:
   var start:=clampf(closest.y,0.,r.length)
   var side:=-1. if start>r.length-9. else 1.
   d=clampf(start+side*(2.65+float(j)*1.47+float(i/8)*.56),.25,r.length-.25)
   for tries in 18:
    var busy:=false
    for other in flock:
     if other.pos.distance_squared_to(r.sample(d))<.85:busy=true;break
    if not busy:break
    d=fposmod(d+side*1.18,r.length)
  var dir:=-1. if i%3==2 else 1.
  var forward:=r.sample(d+.17)-r.sample(d-.17)
  flock.append({"debt":0.,"path":k,"d":d,"dir":dir,"pos":r.sample(d),"yaw":atan2(forward.x*dir,forward.z*dir),"speed":1.54+fposmod(i*.573,1.)*1.13,"t":i*2.171,"rest":2.3 if i==0 else .17*j,"run":0.,"pause_in":2.9+fposmod(i*.77,4.),"scale":1.0 if i==0 else .81+fposmod(i*.237,.34)})
 update_flock(0.,at)
func update_flock(frame:float,at:Vector3)->void:
 origin=at
 clock+=frame
 chase=maxf(0.,chase-frame)
 var shown:=0
 near_id=-1
 var best:=3.15*3.15
 for i in flock.size():
  var q:Dictionary=flock[i]
  # Beyond the fade distance, integrate at 4 Hz. On travel, immediately catch up.
  var dt:float=q.debt+frame
  if frame>0. and dt<.25 and at.distance_squared_to(q.pos)>62.*62.:
   q.debt=dt
   continue
  q.debt=0.
  var r:Road=routes[q.path]
  var close:bool=at.distance_squared_to(q.pos)<12.*12.
  var alarm:=chase>0. and close
  q.rest=maxf(0.,q.rest-dt)
  q.pause_in-=dt
  if q.pause_in<=0.:
   q.rest=.55+absf(sin(clock+i))*.98
   q.pause_in=4.+fposmod(q.t*.739,4.)
  if alarm:q.rest=0.
  q.run=move_toward(q.run,0. if q.rest>0. else (1.72 if alarm else 1.),dt*5.)
  var step:float=q.speed*q.run*dt
  q.t=fposmod(q.t+step*8.4+dt*2.4,TAU*5.)
  q.d+=step*q.dir
  if q.d>r.length or q.d<0.:
   q.d=clampf(q.d,0.,r.length)
   q.dir=-q.dir
   q.rest=.35
  q.pos=r.sample(q.d)
  # Wider authored gallery stretches admit little meanders, never the steps.
  var drift:float=.34*sin(i*2.31+.17*q.d)+.104*sin(q.d*1.04+float(i))
  if q.path<2 and q.d<35.:
   q.pos.z+=drift*(1.-smoothstep(32.,35.,q.d))
  elif q.path in [2,3] and q.d<21.:
   q.pos.z+=drift*(1.-smoothstep(18.,21.,q.d))
  elif q.path==4 and q.d<43.:
   q.pos.z+=drift*(1.-smoothstep(39.,43.,q.d))
  var d:float=at.distance_squared_to(q.pos)
  if d>58.*58.:continue
  var face:Vector3=(r.sample(q.d+.17)-r.sample(q.d-.17))*q.dir
  if q.rest>0. and d<20.:face=at-q.pos
  q.yaw=lerp_angle(q.yaw,atan2(face.x,face.z),minf(1.,dt*12.))
  if d<best and absf(q.pos.y-at.y)<1.25 and d>.09:near_id=i;best=d
  var keep:float=smoothstep(.08,.27,d)*(1.-smoothstep(47.*47.,58.*58.,d))
  var axis:=Basis(Vector3.UP,q.yaw).scaled_local(Vector3.ONE*q.scale)
  batch.set_instance_transform(shown,Transform3D(axis,q.pos))
  batch.set_instance_custom_data(shown,Color(q.t,minf(1.,q.run),minf(1.,chase) if close else 0.,keep))
  shown+=1
 batch.visible_instance_count=shown
func voice()->AudioStreamWAV:
 if cluck!=null:return cluck
 var pcm:=PackedByteArray()
 pcm.resize(26460)
 for k in 13230:
  var t:=float(k)/22050.
  var sample:=0.
  for onset:float in [.0,.141,.307]:
   var u:=t-onset
   if u<0. or u>.164:continue
   var phase:=TAU*((781.+onset*712.)*u-1480.*u*u+.55*sin(38.*u))
   var env:=smoothstep(0.,.011,u)*(1.-smoothstep(.028,.157,u))
   sample+=env*(.54*sin(phase)+.235*sin(2.*phase+.22)+.10*sin(3.*phase))
  pcm.encode_s16(k*2,int(sample*27000.))
 cluck=AudioStreamWAV.new()
 cluck.format=AudioStreamWAV.FORMAT_16_BITS
 cluck.mix_rate=22050
 cluck.data=pcm
 return cluck
func shout()->String:
 chase=3.5
 replies+=1
 return ["小公鸡：咯？刚才谁点我名？","小公鸡率先起跑。身后的鸡也没问为什么。","小公鸡：别追了！我真没带走你的饭卡。","小公鸡跑得太快，把自己的回声甩掉了。"][(replies-1)%4]

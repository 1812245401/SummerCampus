extends RefCounted
# Game-only physics graph. Coarse search runs in AStar3D. Every coarse edge
# expands back to adjacent capsule sweeps, never to a line between landmarks.
const EDGE:=3.6
var points:=PackedVector3Array()
var data:=PackedInt32Array()
var regions:=PackedInt32Array()
var nearest:Dictionary={}
var edges:Dictionary={}
var network:=AStar3D.new()
var called:=0
var routes:=0
var longest_usec:=0
var pre_usec:=0
var blocks:=0
var total_query_usec:=0
var live:=false
var gate:=0
var refresh:=0
var rejected:=0
var support:=PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.UP,1)
var volume:=PhysicsShapeQueryParameters3D.new()
var space:PhysicsDirectSpaceState3D
func init(world:Node3D):
 var stamp:=Time.get_ticks_usec()
 space=world.get_world_3d().direct_space_state
 var shape:=CapsuleShape3D.new()
 shape.height=1.59
 shape.radius=.258
 volume.shape=shape
 volume.collision_mask=1
 var f:=FileAccess.open("res://assets/wander193.bin",FileAccess.READ)
 if f==null or f.get_32()!=1933:return
 var count:=f.get_32()
 var k:=f.get_32()
 var links:=f.get_32()
 if count<1 or count>175000 or k<1 or k>30000 or links>150000:return
 var coords:=f.get_buffer(count*12).to_float32_array()
 points.resize(count)
 for j in count:points[j]=Vector3(coords[3*j],coords[3*j+1],coords[3*j+2])
 data=f.get_buffer(count*12).to_int32_array()
 regions=f.get_buffer(k*4).to_int32_array()
 var pairs:=f.get_buffer(links*16).to_int32_array()
 var cells:=f.get_32()
 if f.get_position()+cells*12!=f.get_length():return
 var index:=f.get_buffer(cells*12).to_int32_array()
 for i in range(0,index.size(),3):nearest[index[i]]=Vector2i(index[i+1],index[i+2])
 network.reserve_space(k)
 for i in k:network.add_point(i,points[regions[i]])
 for j in range(0,pairs.size(),4):
  var a:=pairs[j]
  var b:=pairs[j+1]
  var v:=Vector2i(pairs[j+2],pairs[j+3])
  network.connect_points(a,b)
  edges[a*k+b]=v
  edges[b*k+a]=Vector2i(v.y,v.x)
 live=true
 pre_usec=Time.get_ticks_usec()-stamp
 print("MOVEMENT193 ",count," samples ",k," regions / ",pre_usec," us")
func traversable(a:Vector3,b:Vector3)->bool:
 if absf(a.y-b.y)>.27:return false
 volume.motion=b-a
 volume.transform=Transform3D(Basis.IDENTITY,a+Vector3.UP*.91)
 var safe:=space.cast_motion(volume)
 if safe.is_empty() or safe[0]<.998:return false
 var n:=ceili(a.distance_to(b)/.72)
 for i in range(1,n):
  var pt:=a.lerp(b,float(i)/n)
  support.from=pt+Vector3.UP*.26
  support.to=pt-Vector3.UP*.35
  var hit:=space.intersect_ray(support)
  if not hit or hit.normal.y<.73:return false
 return true
func cell(a:Vector3)->int:
 return floori(a.x/EDGE)+512*floori(a.z/EDGE)
func locate(a:Vector3,strict:=false)->int:
 if not live or not a.is_finite():return -1
 var key:=cell(a)
 var best:=-1
 var min_d:=4.9 if strict else 10.36
 for delta:int in [0,-1,1,512,-512,511,513,-511,-513]:
  if not nearest.has(key+delta):continue
  var group:Vector2i=nearest[key+delta]
  for i in range(group.x,group.x+group.y):
   var spot:=points[i]
   var dist:=spot.distance_squared_to(a)
   if dist>=min_d or absf(spot.y-a.y)>.255:continue
   if strict and data[3*i+2]!=0:continue
   best=i
   min_d=dist
  if min_d<.120:break
 if best<0:return -1
 if min_d<.115 or traversable(a,points[best]):return best
 # A centre-line point on the far side of a thin wall is not a valid attachment.
 var other:=-1
 min_d=4.8 if strict else 9.
 for delta:int in [0,-1,1,512,-512,511,513,-511,-513]:
  if not nearest.has(key+delta):continue
  var group:Vector2i=nearest[key+delta]
  for i in range(group.x,group.x+group.y):
   var spot:=points[i]
   if i==best or absf(spot.y-a.y)>.25:continue
   var dist:=spot.distance_squared_to(a)
   if dist>=min_d or (strict and data[i*3+2]!=0) or not traversable(a,spot):continue
   other=i
   min_d=dist
 return other
func branch(id:int)->Array[int]:
 var chain:Array[int]=[]
 while id>=0:
  chain.append(id)
  id=data[id*3]
 return chain
func region194(block:Vector3)->int:
 var node:=locate(block)
 return data[node*3+1] if node>=0 else -1
func route(a:Vector3,b:Vector3,avoid:=-1)->Array[Vector3]:
 var walk:Array[Vector3]=[]
 var now:=Time.get_ticks_usec()
 called+=1
 var start:=locate(a)
 var last:=locate(b)
 if start<0 or last<0:return walk
 var k:=regions.size()
 # Local cost for this single synchronous query. A runner can still use the only
 # connection if no other option exists. Other runners never inherit this cost.
 var detour:=avoid>=0 and avoid<k and avoid!=data[3*start+1] and avoid!=data[3*last+1]
 if detour:network.set_point_weight_scale(avoid,12.)
 var options:=network.get_id_path(data[3*start+1],data[3*last+1])
 if detour:network.set_point_weight_scale(avoid,1.)
 if options.is_empty():return walk
 var path:=branch(start)
 for j in range(1,options.size()):
  var portal:Vector2i=edges[options[j-1]*k+options[j]]
  var back:=branch(portal.x)
  back.reverse()
  path.append_array(back)
  path.append_array(branch(portal.y))
 var end:=branch(last)
 end.reverse()
 path.append_array(end)
 var ids:Array[int]=[]
 for i in path:
  if not ids.is_empty() and ids.back()==i:continue
  if ids.size()>1 and ids[-2]==i:ids.pop_back()
  else:ids.append(i)
 for i in ids:
  var pos:=points[i]
  if walk.size()>=2:
   var v:Vector3=walk[-1]-walk[-2]
   var w:Vector3=pos-walk[-1]
   if v.normalized().dot(w.normalized())>.99996 and v.length_squared()<12.:walk.pop_back()
  walk.append(pos)
 if walk.size()>1 and a.distance_squared_to(walk[0])<.051:walk.pop_front()
 routes+=1
 var cost:=Time.get_ticks_usec()-now
 longest_usec=maxi(longest_usec,cost)
 total_query_usec+=cost
 return walk
func populate(points_in:Array[Vector3])->Array[Vector3]:
 var good:Array[Vector3]=[]
 if not live:return points_in
 var keys:Dictionary={}
 for pt in points_in:
  var ix:=locate(pt,true)
  if ix>=0 and not keys.has(ix):
   keys[ix]=true
   good.append(pt)
  else:rejected+=1
 if good.size()<24:return points_in
 return good

func local_exit193(at:Vector3)->Vector3:
 var max_score:=-1.
 var exit:=Vector3.INF
 var key:=cell(at)
 for delta:int in [0,-1,1,512,-512,511,513,-511,-513]:
  if not nearest.has(key+delta):continue
  var group:Vector2i=nearest[key+delta]
  for i in range(group.x,group.x+group.y):
   var spot:=points[i]
   var d:=at.distance_squared_to(spot)
   if d<1.35 or d>13.8 or absf(spot.y-at.y)>.26 or d<=max_score:continue
   if not traversable(at,spot):continue
   exit=spot
   max_score=d
 return exit
func supported193(at:Vector3,ahead:Vector3)->bool:
 support.from=ahead+Vector3.UP*.29
 support.to=ahead-Vector3.UP*.29
 var r:=space.intersect_ray(support)
 if not r or r.normal.y<.76:return false
 var base:Vector3=r.position
 if absf(base.y-at.y)>.24:return false
 return locate(base)>=0 and traversable(at,base)


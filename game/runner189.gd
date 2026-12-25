extends "res://step09.gd"
const FLIGHTS=preload("res://runs189.gd").RUNS
var path:Array[Vector3]=[]
var idle_time:=0.
var rest:=0.
var last_check:=Vector3.INF
var checked_time:=0.
var left_wall:=1.
var hold:=0.
var failures:=0
func _ready():
 set_physics_process(false)
 floor_snap_length=.26
 floor_max_angle=deg_to_rad(47.)
 safe_margin=.012
 collision_layer=0
 collision_mask=1
 var col:=CollisionShape3D.new()
 var shape:=CapsuleShape3D.new()
 shape.radius=RADIUS
 shape.height=HEIGHT
 col.shape=shape
 col.position.y=HEIGHT*.5
 add_child(col)
func plot(goal:Vector3)->bool:
 if rest>0. or not path.is_empty() or absf(goal.y-position.y)<2.45:return false
 var best:=INF
 var route:Array=[]
 var up:=goal.y>position.y
 for entry:Array in FLIGHTS:
  var start_y:float=entry[4] if up else entry[6]
  if absf(position.y-start_y)>.24 or absf(position.z-entry[2])>1.94:continue
  var start_x:float=entry[0] if up else entry[1]
  var distance:=absf(start_x-position.x)
  if distance>37.:continue
  if position.z>entry[2]+.49 and distance>1.:continue
  var score:=distance+.24*absf(start_x-goal.x)
  if score>=best:continue
  best=score
  route=entry
 if route.is_empty():return false
 var a:=Vector3(route[0],route[4],route[2])
 var b:=Vector3(route[0],route[5],route[3])
 var c:=Vector3(route[1],route[5],route[3])
 var d:=Vector3(route[1],route[6],route[2])
 path.assign([a,b,c,d] if up else [d,c,b,a])
 if absf(position.x-path[0].x)>1.:
  var lead:=path[0]
  lead.z-=.73
  path.push_front(lead)
 last_check=position
 checked_time=0.
 idle_time=0.
 return true
func drive(wish:Vector3,dt:float):
 rest=maxf(0.,rest-dt)
 var v:=wish
 if not path.is_empty():
  while not path.is_empty():
   var delta:=path[0]-position
   var dy:=delta.y
   delta.y=0.
   if delta.length_squared()<.042 and absf(dy)<.31:
    path.pop_front()
    continue
   var speed:=2.62 if absf(dy)>.29 else 3.86
   v=delta.limit_length(.61)*(speed/.61)*stride193
   break
  if path.is_empty():
   rest=maxf(.24,rest)
   v=Vector3.ZERO
 var prev:=Vector2(velocity.x,velocity.z)
 var lateral:=prev.move_toward(Vector2(v.x,v.z),dt*21.)
 velocity=Vector3(lateral.x,maxf(-16.,velocity.y-11.*dt),lateral.y)
 if is_on_floor() and lateral.length_squared()>.02:
  if blocked193 or absf(next_lift193())>.095:try_step(Vector3(lateral.x,0,lateral.y)*dt)
 move_and_slide()
 blocked193=false
 for j in get_slide_collision_count():
  var hit:=get_slide_collision(j)
  if hit.get_normal().y<.52:
   blocked193=true
   break

var avoid194:=-1
var until194:=-1.
var recovery194:=0
var last_obstacle194:=Vector3.INF
var repeats194:=0
var escape192:=Vector3.ZERO
var escape_until192:=0.
func reset192():
 rest=0.
 avoid194=-1;until194=-1.;repeats194=0
 last_obstacle194=Vector3.INF
 next_travel193=0.;detour_time193=0.
 last_check=position
 checked_time=0.
 idle_time=0.
 escape_until192=0.
 escape192=Vector3.ZERO
 hold=0.
 progress193=INF
 point193=Vector3.INF
 stalled193=0.
 blocked193=false
 smooth193=-1.
 retry193=0.
 recent193=Vector3.INF
 last_clear193=Vector3.INF
 trail193.clear()
 lost193=0;returning193=false;safe_point193=Vector3.INF
 detours193=0
 next_travel193=0.
var progress193:=INF
var point193:=Vector3.INF
var stalled193:=0.
var blocked193:=false
var retry193:=0.
var stride193:=1.
var smooth193:=-1.
var last_clear193:=Vector3.INF
var recent193:=Vector3.INF
var detours193:=0
var escapes193:=0
var next_travel193:=0.
var nav_last193:=-1.
var misses193:=0
var max_lock193:=0.
var detour_time193:=0.
func next_lift193()->float:
 if path.is_empty():return 0.
 return path[0].y-position.y
func reset_route193():
 path.clear()
 point193=Vector3.INF
 stalled193=0.
 progress193=INF
func follow193(now:float,nav,goal:Vector3)->bool:
 if path.is_empty() and rest<=0. and now>=retry193:
  if goal.distance_squared_to(position)<.65:return false
  # The end of a short clear segment need not first lead back to the centre of a cell.
  if goal.distance_squared_to(position)<22. and nav.supported193(position,goal):
   path.append(goal)
  else:
   path=nav.route(position,goal,avoid194 if now<until194 else -1)
  retry193=now+.76
  if path.is_empty():
   misses193+=1
   return false
 if path.is_empty():return false
 if now>smooth193 and now>detour_time193 and path.size()>1:
  smooth193=now+.48
  for j in range(mini(4,path.size()-1),0,-1):
   if path[j].distance_squared_to(position)>14. or absf(position.y-path[j].y)>.17:continue
   if nav.traversable(position,path[j]):
    path=path.slice(j)
    break
 var close:float=position.distance_to(path[0])
 if point193!=path[0] or progress193-close>.135:
  point193=path[0]
  progress193=close
  stalled193=now
  if not blocked193 and is_on_floor() and position.distance_squared_to(last_clear193)>1.4:
   recent193=last_clear193
   last_clear193=position
 var duration:=now-stalled193
 max_lock193=maxf(max_lock193,duration)
 if duration<(.94 if blocked193 else 1.51):return true
 repeats194=repeats194+1 if position.distance_squared_to(last_obstacle194)<7.29 and now<until194 else 1
 last_obstacle194=position
 var start:int=nav.region194(position)
 avoid194=-1
 for j in mini(6,path.size()):
  var region:int=nav.region194(path[j])
  if region>=0 and region!=start:
   avoid194=region
   break
 until194=now+12.
 if repeats194>=2:
  var backtrack:=Vector3.INF
  for crumb in trail193:
   var distance:=crumb.distance_squared_to(position)
   if distance<5. or distance>26.:continue
   if nav.supported193(position,crumb):
    backtrack=crumb;break
  if not backtrack.is_finite():backtrack=nav.local_exit193(position)
  if backtrack.is_finite():
   reset_route193()
   path.append(backtrack)
   smooth193=now+1.28
   next_travel193=now+.77
   returning193=true
   retry193=now+.84
   recovery194+=1
   repeats194=0
   return true
 failures+=1
 nav.blocks+=1
 left_wall=-left_wall
 var forward:=path[0]-position
 forward.y=0.
 if forward.length_squared()<.012:forward=-Basis(Vector3.UP,rotation.y).z
 forward=forward.normalized()
 # Check enough room for the entire capsule, including the support below a sidestep.
 for angle:float in [1.47,-1.47,1.94,-1.94,2.64,-2.64]:
  var to:=position+forward.rotated(Vector3.UP,angle*left_wall)*1.87
  if not nav.supported193(position,to):continue
  var tail:=mini(3,path.size()-1)
  var past:=to+forward*2.22
  if nav.supported193(to,past) and nav.traversable(past,path[tail]):
   path=path.slice(tail)
   path.push_front(past)
   path.push_front(to)
   smooth193=now+1.46;detour_time193=now+1.55
   detours193+=1
   return true
 var retreat:=recent193
 reset_route193()
 if retreat.is_finite() and retreat.distance_squared_to(position)>.82 and retreat.distance_squared_to(position)<16. and nav.traversable(position,retreat):
  path.append(retreat)
  recent193=Vector3.INF
  escapes193+=1
  next_travel193=now+.72
  return true
 escape192=forward.rotated(Vector3.UP,left_wall*2.35)
 escape_until192=now+1.
 retry193=now+1.05
 return false

var trail193:Array[Vector3]=[]
var lost193:=0
var returning193:=false
var rewind_count193:=0
var safe_time193:=0.
var safe_point193:=Vector3.INF
var max_still193:=0.
var jammed193:=0
func mark193(nav,clock:float,fighting:bool):
 # Bread crumbs come from the capsule after move_and_slide, never from target positions.
 if not is_on_floor():return
 if fighting or position.distance_squared_to(safe_point193)>2.89:
  safe_time193=clock
  safe_point193=position
 var idle:=clock-safe_time193
 max_still193=maxf(max_still193,idle)
 if returning193 and not path.is_empty() and idle<5.2:return
 returning193=false
 if not path.is_empty() and absf(next_lift193())>.235 and idle<4.8:return
 if trail193.is_empty() or position.distance_squared_to(trail193.back())>.30:
  trail193.append(position)
  if trail193.size()>18:trail193.pop_front()
 var place:int=nav.locate(position)
 if place>=0:lost193=0
 else:lost193+=1
 if fighting or (lost193<3 and idle<4.9):return
 # Prefer a physical walk back. Forget the previous route so a blocked goal cannot win again.
 var retrace:Array[Vector3]=[]
 var found:=false
 for j in range(trail193.size()-1,-1,-1):
  var pt:=trail193[j]
  if not retrace and pt.distance_squared_to(position)<.14:continue
  retrace.append(pt)
  if pt.distance_squared_to(position)>1.76 and nav.locate(pt)>=0:
   found=true;break
 if not found and idle>3.1:
  var alt:Vector3=nav.local_exit193(position)
  if alt.is_finite():
   retrace=[alt]
   found=true
 if not found:return
 reset_route193()
 path=retrace
 trail193.clear()
 returning193=true
 rewind_count193+=1
 if idle>4.9:jammed193+=1
 safe_time193=clock
 smooth193=clock+2.25
 retry193=clock+1.26
 lost193=0


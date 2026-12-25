extends RefCounted

# Local field geometry from campus07-mobile.glb, not a claim about as-built dimensions.
# Motion does not change the player body, collision layers or the main scene clock.
const FOOT:=0
const BASKET:=1
const TURF:=.085
const PAINT:=.099
const GOAL:=Vector3(0.,1.,-50.70)
const NET_Z:=-52.0689
const RIM:=Vector3(37.,3.08,-97.125)
const PICKUP:=[Vector3(0.,.195,-39.70),Vector3(37.,.219,-101.25)]
const RAD:=[.11,.12]
const DT:=1./120.
const GRAVITY:=9.81
const PATH_HZ:=30
const MAX_TICKS:=348
const SCORE_DAMP:=.14
const AIM_LIMIT:=.06457718 # ±3.7° horizontal assistance; height is automatic.

var kind:=FOOT
var p:=Vector3.ZERO
var v:=Vector3.ZERO
var ticks:=0
var carry:=0.
var active:=false
var scored:=false
var frame_hits:=0
var bounces:=0
var score_tick:=-1
var contacts:PackedStringArray=[]
var path:=PackedVector3Array()
var collision_cooldown:=0
var dead_time:=0.
var last_impact:=""

static func flat(a:Vector3)->Vector3:
	return Vector3(a.x,0.,a.z)

static func distance(a:Vector3,b:Vector3)->float:
	return flat(a-b).length()

static func degrees_off(k:int,feet:Vector3,forward:Vector3)->float:
	var axis:=flat(forward).normalized()
	var to:=flat((GOAL if k==FOOT else RIM)-feet)
	return axis.signed_angle_to(to,Vector3.UP)

static func in_zone(k:int,feet:Vector3)->bool:
	if feet.y<-.34 or feet.y>.52:return false
	if k==FOOT:return absf(feet.x)<12.0 and feet.z>=-48.3 and feet.z<=-32.4
	return absf(feet.x-37.)<5.5 and feet.z<=-98.72 and feet.z>=-105.6

static func height_at(k:int,point:Vector3)->float:
	if k==FOOT:return TURF if point.z>=GOAL.z else .039
	# Prior mesh: green acrylic at .09, coral key at .099, chalk lines .13–.141.
	var h:=PAINT if absf(point.x-37.)<2.30 and absf(point.z+98.50)<2.95 else .09
	var at_mark:=Vector2(point.x-37.,point.z+101.41).length()
	if absf(at_mark-1.77)<.105 or (absf(point.z+101.41)<.097 and absf(point.x-37.)<2.36):return .141
	if absf(absf(point.x-37.)-2.281)<.105 and absf(point.z+98.45)<3.0:return .141
	if absf(Vector2(point.x-37.,point.z+97.125).length()-6.46)<.135:return .141
	return h

static func can_catch(k:int,feet:Vector3)->bool:
	return in_zone(k,feet) and distance(feet,PICKUP[k])<=2.35

func launch(k:int,feet:Vector3,ball:Vector3,forward:Vector3)->void:
	var heading:=flat(forward).normalized()
	var target:Vector3=GOAL if k==FOOT else RIM
	var d:=distance(ball,target)
	var off:=degrees_off(k,feet,forward)
	if absf(off)<=AIM_LIMIT:
		heading=flat(target-ball).normalized()
	var vel:Vector3
	if k==FOOT:
		var t:=clampf(d/14.35,.23,1.3)
		var lift:float=clampf(.38+d*.055,.46,1.24)
		vel=heading*clampf(d/t,8.1,15.3)+Vector3.UP*((lift-ball.y)/t+.5*GRAVITY*t)
	else:
		# The first apex is deliberately above the rim. Use the descending root at the hoop.
		var apex:=RIM.y+.285+d*.073+d*d*.01075
		var vy:=sqrt(2.*GRAVITY*maxf(.1,apex-ball.y))
		var t:=vy/GRAVITY+sqrt(2.*(apex-RIM.y)/GRAVITY)
		vel=heading*d/t+Vector3.UP*vy
	start(k,ball,vel)

func start(k:int,at:Vector3,velocity:Vector3)->void:
	kind=k
	p=at
	v=velocity
	carry=0.
	ticks=0
	active=true
	scored=false
	score_tick=-1
	bounces=0
	frame_hits=0
	dead_time=0.
	last_impact=""
	collision_cooldown=0
	contacts.clear()
	path=PackedVector3Array([p])

func advance(dt:float)->void:
	contacts.clear()
	if not active:return
	carry+=clampf(dt,0.,.25)
	while carry+.0000001>=DT and active:
		carry-=DT
		tick()

func tick()->void:
	ticks+=1
	collision_cooldown=maxi(0,collision_cooldown-1)
	var prev:=p
	p+=v*DT+Vector3.DOWN*(.5*GRAVITY*DT*DT)
	v.y-=GRAVITY*DT
	if kind==FOOT:
		football(prev)
	else:
		basketball(prev)
	var floor_y:=height_at(kind,p)+float(RAD[kind])
	if p.y<floor_y:
		p.y=floor_y
		if v.y<-.7:
			bounces+=1
			v.y=-v.y*(.53 if kind==FOOT else .69)
			v.x*=.72
			v.z*=.72
			contacts.append("bounce")
			if kind==BASKET and scored and bounces==1:
				# Cloth dissipates the downward speed. The first bounce sends the ball
				# back along the lane; a player can catch it or let it settle.
				v=flat(path[0]-p).normalized()*minf(4.25,distance(p,path[0]))+Vector3.UP*3.55
		else:
			v.y=0.
			v=v.move_toward(Vector3.ZERO,DT*2.1)
	if v.length_squared()<.033:dead_time+=DT
	if ticks%4==0:path.append(p)
	var outside:=false
	if kind==FOOT:
		outside=absf(p.x)>21.0 or p.z<GOAL.z-2.12 or p.z> -27.0
	else:
		outside=absf(p.x-37.)>6.83 or p.z> -95.61 or p.z< -109.0
	if outside or ticks>=MAX_TICKS or dead_time>.26 or (kind==FOOT and scored and ticks-score_tick>=80):
		if path[-1].distance_squared_to(p)>.00003:path.append(p)
		active=false
		contacts.append("done")

func football(before:Vector3)->void:
	# Substeps travel <= 13 cm per tick for a normal kick. The sphere is
	# tested against each solid bar before the whole ball can cross the line.
	if p.z<NET_Z+.24 and absf(p.x)<3.76 and p.y<2.54 and v.z<0.:
		if before.z>=NET_Z+.12 and p.z<=NET_Z+.12:
			p.z=NET_Z+.1205
			v=Vector3(v.x*.29,v.y*.58,absf(v.z)*.24)
			contacts.append("net")
	if absf(p.z-GOAL.z)>.37 and absf(before.z-GOAL.z)>.37:return
	for side:float in [-1.,1.]:
		box_contact(Vector3(side*3.65,1.22,GOAL.z),Vector3(.075,1.22,.075),"post",.67)
	box_contact(Vector3(0,2.475,GOAL.z),Vector3(3.725,.075,.08),"crossbar",.64)
	var plane:float=GOAL.z-float(RAD[FOOT])
	if not scored and before.z>plane and p.z<=plane and v.z<0.:
		var at:=before.lerp(p,(plane-before.z)/(p.z-before.z))
		if absf(at.x)<3.465 and at.y<=2.29001 and at.y>=.1:
			award("goal")
			v=Vector3(v.x*.32,minf(v.y,.22),v.z*SCORE_DAMP)

func basketball(before:Vector3)->void:
	if scored:return
	if absf(p.x-37.)>1.25 or p.z< -97.75:return
	box_contact(Vector3(37.,3.465,-96.74),Vector3(.915,.525,.0425),"board",.67)
	box_contact(Vector3(37.,1.495,-94.86),Vector3(.114,1.105,.1135),"support",.63)
	var away:=flat(p-RIM)
	if absf(p.y-RIM.y)<.18 and away.length_squared()>.000001:
		var ring_point:=RIM+away.normalized()*.2365
		var offset:=p-ring_point
		if offset.length_squared()<.1435*.1435:
			reflect_at(ring_point,offset,.1435,"rim",.52)
	if before.y>RIM.y and p.y<=RIM.y and v.y<0. and bounces==0:
		var at:=before.lerp(p,(before.y-RIM.y)/(before.y-p.y))
		if distance(at,RIM)<=.093:
			award("hoop")
			v=Vector3(v.x*.048,v.y*.59,v.z*.048)

func box_contact(center:Vector3,half:Vector3,label:String,rest:float)->void:
	var q:=p.clamp(center-half,center+half)
	var off:=p-q
	var radius:float=RAD[kind]
	if off.length_squared()<radius*radius:
		reflect_at(q,off,radius,label,rest)

func reflect_at(surface:Vector3,off:Vector3,radius:float,label:String,rest:float)->void:
	var normal:=off.normalized()
	if normal.is_zero_approx():normal=-v.normalized()
	p=surface+normal*(radius+.0005)
	if v.dot(normal)>=-.001:return
	v=v.bounce(normal)*rest
	if collision_cooldown==0:
		contacts.append(label)
		last_impact=label
		frame_hits+=1
		collision_cooldown=7

func award(event:String)->void:
	if scored:return
	scored=true
	score_tick=ticks
	contacts.append(event)

static func valid_path(k:int,samples:PackedVector3Array)->bool:
	if k not in [FOOT,BASKET] or samples.size()<2 or samples.size()>MAX_TICKS/4+2:return false
	for i in samples.size():
		var q:=samples[i]
		if not q.is_finite() or q.y<.1 or q.y>8.0:return false
		if i>0 and q.distance_to(samples[i-1])>.91:return false
		if k==FOOT and (absf(q.x)>21.3 or q.z< -53.2 or q.z> -26.6):return false
		if k==BASKET and (absf(q.x-37.)>7.2 or q.z< -109.3 or q.z> -95.3):return false
	return true

static func reverse_point(samples:PackedVector3Array,fraction:float)->Vector3:
	if samples.is_empty():return Vector3.ZERO
	var t:=float(samples.size()-1)*(1.-clampf(fraction,0.,1.))
	var index:=floori(t)
	return samples[index].lerp(samples[mini(index+1,samples.size()-1)],t-index)

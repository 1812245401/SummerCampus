extends RefCounted
# Stable day-tracks in local game coordinates. Shared building spines are baked
# from the prototype's colliders; every student also walks their own seat spur.
const Paths=preload("res://people17/paths.gd")
const ROOMS:=[Vector3(210.48,7.98,-51.),Vector3(145.2,.28,-22.),Vector3(93.2,.28,8.)]
const SEAT_ORDER:=[12,29,2,43,28,37,10,19,36,5,26,35,20,45,34,11,4,21,42,27,44,13,18,3]
const CART_X:=[140.54,135.70,130.86,126.02]
const EAT:=[105.6,101.4,93.,84.6,80.4,72.]
const SCHOOL:=0
const DINING:=1
const MARKET:=2
const GATE:=3
const PASSING:=4
const LEFT:=5
var wing:=0
var ordinal:=0
var identity:=0
var essential:=false
var seed:=0.
var height:=1.
var pose:=0
var place:=SCHOOL
var position:=Vector3.ZERO
var yaw:=-PI*.5
var stride:=-1.
var seated:=1.
var opacity:=1.
var eligible:=false
var guard_new:=false
var paths:Array=[]
var arrival_until:=0.
var meal_slot:=0
var room_id:=0
var lunch_speed:=0.
var dinner_speed:=0.
var attended:=0
var clock_span:=0.

class Road:
	var points:=PackedVector3Array()
	var metres:=PackedFloat32Array()
	var length:=0.
	var to_door:=0.
	var lead:=0.
	var shared:=0.
	var end_face:=0.
	func add(point:Vector3)->void:
		if not points.is_empty():
			var edge:=points[-1].distance_to(point)
			if edge<.015:return
			length+=edge
		points.append(point)
		metres.append(length)
	func sample(dist:float)->Vector3:
		if dist<=0.:return points[0]
		if dist>=length:return points[-1]
		var k:=clampi(metres.bsearch(dist),1,points.size()-1)
		return points[k-1].lerp(points[k],clampf((dist-metres[k-1])/(metres[k]-metres[k-1]),0.,1.))

func _init(w:int,index:int)->void:
	wing=w
	ordinal=index
	identity=w*24+index
	essential=index==0
	seed=fposmod(float(identity+5)*.61803398875,1.)
	height=.942+.108*seed
	pose=1 if (index*7+w*3)%11<5 else 0
	# Spread the regular group over two classrooms per wing. These six
	# rooms are a representative slice, not an occupancy survey.
	room_id=1 if index%3==2 else 0
	var shift:=(-12.28 if w==0 else 12.28)*float(room_id)
	var desk:Vector2=Paths.SEATS[SEAT_ORDER[(index+w*7)%24]]
	var room:Vector3=ROOMS[w]+Vector3(shift,0.,0.)
	var aisle:=2.718 if desk.y>1.25 else .125
	var seat:=room+Vector3(desk.x,0,desk.y)
	position=seat
	for kind in 4:
		var track:=Road.new()
		track.add(seat)
		track.add(room+Vector3(desk.x,0,aisle))
		track.add(room+Vector3(-3.89,0,aisle))
		track.add(room+Vector3(-3.89,0,-5.53))
		track.add(room+Vector3(-5.13,0,-6.07))
		track.add(room+Vector3(-5.13,0,-7.44))
		var chain:Array=Paths.TRACKS[wing][1 if kind==3 else kind]
		var first:Vector3=chain[0]
		track.add(first+Vector3(shift,0.,0.))
		track.to_door=track.length
		track.lead=track.to_door+(-shift if wing==2 and kind==0 else shift)
		for k in range(1,chain.size()):track.add(chain[k])
		track.shared=track.length-track.lead
		if kind==1 or kind==3:
			# Six six-person benches; leave the two column bays free. Neighbouring
			# diners sit on the aisle side, never in the serving aperture.
			var rank:=index if kind==3 else floori(index*.5)
			var table:=floori(rank/6.)
			if wing==2:table=5-table
			if wing==1:table+=2
			var tx:float=EAT[table]
			var sit_side:float=1. if rank%2==0 else -1.
			var slot:int=floori(rank*.5)%3
			var chair:=tx+(slot-1)*.598
			var row:float=-130.65 if sit_side>0. else -123.75
			track.add(Vector3(chair,.09,track.points[-1].z))
			track.add(Vector3(chair,.09,row+sit_side*.83))
			track.end_face=PI if sit_side>0. else 0.
		elif kind==2:
			# Three loose queues on the customer side of the four stalls.
			var cart:float=CART_X[floori(index*.5)%4]
			var queue:int=floori(index*.125)
			var slot_x:=cart+(float(wing)-1.)*.747
			track.add(Vector3(slot_x,.084,track.points[-1].z))
			track.add(Vector3(slot_x,.084,-168.73-.58*queue))
		paths.append(track)
	# First arrivals reach the classroom before the player; other pupils
	# are already on their way. No actors materialise at a classroom door.
	var arrive:Road=paths[0]
	var rear:Road=paths[2]
	var supper:Road=paths[3]
	# Keep the same velocity along shared legs, accounting for different
	# seat-to-door distances so the whole group doesn't merge on the stairs.
	lunch_speed=maxf(1.62,(rear.shared+58.)/120.)
	dinner_speed=maxf(1.62,(supper.shared+50.)/95.5)
	arrival_until=0. if index%4==1 or index%4==2 else 33.+index*4.35+wing*7.4+arrive.lead/1.51

func settle(where:int,track:Road)->void:
	place=where
	position=track.points[0] if where==SCHOOL else track.points[-1]
	yaw=-PI*.5 if where==SCHOOL else track.end_face
	seated=1. if where==SCHOOL or where==DINING else 0.
	stride=-1.
	opacity=1. if where!=LEFT else 0.

func travel(track:Road,metres:float,going_out:bool,gate:bool=false)->void:
	var distance:=clampf(metres,0.,track.length)
	position=track.sample(distance)
	# Only open stretches admit two or three abreast. Feather back to
	# centreline before stairs, furniture, doors and narrow connections.
	var lane:float=clampf((seed-.5)*2.25,-1.,1.)
	if wing==0 and position.y<.16 and position.x>119. and position.x<163. and position.z< -63. and position.z> -67.:
		position.z+=lane*.588*smoothstep(119.,127.,position.x)*(1.-smoothstep(154.,163.,position.x))
	elif wing==2 and position.x>57. and position.x<69. and position.z< -19. and position.z> -92.:
		position.x+=lane*smoothstep(-92.,-82.,position.z)*(1.-smoothstep(-29.,-19.,position.z))
	elif position.z< -69. and position.z> -123. and absf(position.x-117.56)<.61:
		position.x+=lane*.093*smoothstep(-123.,-118.,position.z)*(1.-smoothstep(-76.,-69.,position.z))
	elif position.z< -39. and position.z> -59. and absf(position.x-117.56)<.39:
		position.x+=lane*.441*smoothstep(-59.,-54.,position.z)*(1.-smoothstep(-44.,-39.,position.z))
	var delta:=track.sample(distance+.41)-track.sample(distance-.41)
	if not going_out:delta=-delta
	var heading:=atan2(delta.x,delta.z)
	var away:=track.length-distance
	yaw=lerp_angle(-PI*.5,heading,smoothstep(.01,.72,distance))
	if not gate:yaw=lerp_angle(track.end_face,yaw,smoothstep(.01,.72,away))
	seated=1.-smoothstep(0.,.68,distance)
	if track==paths[1] or track==paths[3]:seated=maxf(seated,1.-smoothstep(0.,.7,away))
	stride=fposmod((distance if going_out else -distance)*.649+seed,1.)
	place=PASSING
	# Beyond the gate only: a departure dissolves along the far street,
	# not in the learning wing or on a floor, even at double speed.
	opacity=smoothstep(.18,5.25,away) if gate else 1.
	if gate and away<15.:place=GATE

func sample(day:int,phase:int,sec:float)->void:
	clock_span=sec
	var road:Road=paths[0]
	var finish:float=0.
	var start:float=0.
	var t:=sec
	var order:=ordinal
	attended=0
	meal_slot=0
	if phase>=5:
		settle(LEFT,road)
		return
	if phase==0:
		var remaining:=arrival_until-t
		if remaining>0.:travel(road,remaining*1.51,false,true)
		else:settle(SCHOOL,road)
		return
	if phase==2:
		attended=1
		settle(SCHOOL,road)
		return
	if phase==3 and wing>0 or phase==4:
		attended=2 if wing==0 else 1
		if phase==4 and wing>0:
			settle(LEFT,road)
			return
		var speed:=2.07 if phase==4 else 1.57
		start=(151. if phase==4 else 0.)+order*1.03+wing*2.6+(8. if wing==1 else 0.)+(32.-road.lead)/speed
		finish=start+road.length/speed
		if t<=start:settle(SCHOOL,road)
		elif t>=finish:settle(LEFT,road)
		else:travel(road,(t-start)*speed,true,true)
		return
	# Lunch is one outing for every pupil; dinner is only a senior outing.
	# All return before the following phase. Separate neat groups are staggered.
	var supper:=phase==3
	var weekday:=(day-1)%7
	var market:=not supper and (ordinal+weekday+1+wing)%2==0
	meal_slot=2 if supper else 1
	attended=1 if supper else 0
	road=paths[3 if supper else (2 if market else 1)]
	var span:=240. if supper else 300.
	# Avoid simultaneous crossings at lunch by shifting each group slightly.
	var stagger:=0. if supper else (4.3 if wing==2 else (-4.4 if wing==1 else 0.))
	var delay:=.84*float(order)+stagger
	var route_speed:=dinner_speed if supper else lunch_speed
	var correction:=(32.-road.lead)/route_speed
	start=1.+delay+correction
	var sitting_at:=start+road.length/route_speed
	# Last in each queue leaves first; no walking through those still waiting.
	finish=span-21.5+(delay if supper else (.84*(23-order)-stagger))-correction
	var returning_at:=finish-road.length/route_speed
	if t<start:settle(SCHOOL,road)
	elif t<sitting_at:travel(road,(t-start)*route_speed,true)
	elif t<returning_at:
		attended+=1
		settle(MARKET if market else DINING,road)
	elif t<finish:
		attended+=1
		travel(road,(finish-t)*route_speed,false)
	else:
		attended+=1
		settle(SCHOOL,road)

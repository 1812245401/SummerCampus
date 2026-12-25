extends Node
# Lunch memory. Only the four user's memories (the gate, noon stalls, two
# dining levels, higher sports hall) are premises. Positions, products, hours,
# characters and the building solution below are fictional, not survey data.
const Props=preload("res://lunch_prop16.gd")
const STREET_RIM=[Vector2(116.45,162.5),Vector2(165.62,160.),Vector2(165.62,172.51),Vector2(116.45,172.51)]
const CART=["凉拌冷粉","蒸饺子粑","炒碱水粑","树荫凉饮"]
const VERB=["碰一碰碗沿","抬起竹笼盖","听铁铲擦锅","摇一摇冰杯"]
const SFX=["bowl","lid","wok","ice"]
const HEAR=["[瓷勺碰了两下碗沿]","[竹笼咯噔一声，白汽绕开了你的手]","[先是一声刮响，后来才是热油声]","[杯子里滚过几粒小冰块]"]
const AUDIO={
	"bowl":preload("res://assets/lunch16/bowl.wav"),
	"lid":preload("res://assets/lunch16/lid.wav"),
	"wok":preload("res://assets/lunch16/wok.wav"),
	"ice":preload("res://assets/lunch16/ice.wav"),
	"tray":preload("res://assets/lunch16/tray.wav"),
	"second":preload("res://assets/lunch16/second.wav"),
	"bounce":preload("res://assets/lunch16/bounce.wav"),
	"leaves":preload("res://assets/lunch16/leaves.wav"),
	"return":preload("res://assets/lunch16/return.wav")}
# (location on front face, feet height, interaction from this side, depth, half-width)
# A local line-of-sight ray also rejects a through-wall target. No full-building triggers.
const AT=[
	[Vector3(140.54,1.306,-167.741),.084,Vector2(0,-1),2.28,1.547],
	[Vector3(135.70,1.496,-167.741),.084,Vector2(0,-1),2.28,1.547],
	[Vector3(130.86,1.442,-167.741),.084,Vector2(0,-1),2.28,1.547],
	[Vector3(126.02,1.305,-167.741),.084,Vector2(0,-1),2.28,1.547],
	[Vector3(121.34,.792,-168.012),.084,Vector2(0,-1),2.11,1.97],
	[Vector3(88.60,1.329,-145.299),.09,Vector2(0,1),2.78,1.812],
	[Vector3(89.82,5.843,-113.82),4.98,Vector2(-1,0),1.68,1.28],
	[Vector3(103.75,11.31,-106.611),9.886,Vector2(0,-1),2.41,1.282],
	[Vector3(154.50,1.552,-167.741),.084,Vector2(0,-1),2.28,1.547],
	[Vector3(159.34,1.552,-167.741),.084,Vector2(0,-1),2.28,1.547]]
var g:Node3D
var ui:Node
var day:Node
var stage:Node3D
var phase:="day"
var suspended:=false
var state:={"ticket":-1,"seat":0,"stalls":0,"night":0,"tray":false,"served":false,"hung":false,"returned":false,"book":false,"umbrella":false}
var active_spot:=-1
var shift:=1
var touched:=false
var latest_voice:=-1
var hold:=0.
var check:=.0
var connected:=false
var last_zone:=-1
var ambient_visits:=0
var saves:=0
var ticket_count:=0

func install(host:Node3D)->void:
	g=host
	day=g.day16
	ui=g.dusk
	# This union extends just the strip behind the existing portal, not the whole border.
	var ext:=Geometry2D.merge_polygons(g.player.campus_limit,PackedVector2Array(STREET_RIM))
	if ext.size()!=1:
		push_error("Lunch lane: disconnected campus geometry")
		return
	g.player.campus_limit=ext[0]
	# Restore only the existing stone apron in front of the south lintel.
	# The coarse old boundary clipped this mesh through the centre line.
	var apron:=PackedVector2Array()
	for p in [Vector2(-5.12,-1.27),Vector2(5.12,-1.27),Vector2(5.12,4.31),Vector2(-5.12,4.31)]:
		apron.append(Vector2(256.+cos(.42)*p.x+sin(.42)*p.y,25.+sin(.42)*p.x-cos(.42)*p.y))
	var union:=Geometry2D.merge_polygons(g.player.campus_limit,apron)
	if union.size()==1:g.player.campus_limit=union[0]
	else:push_error("South apron must meet the gate")
	stage=Props.new()
	stage.name="LunchProps16"
	g.add_child(stage)
	stage.install(g)
	connected=stage.mesh.size()==18
	if not connected:return
	stage.state(state,phase)
	print("LUNCH16 anchors=",AT.size()," prop batches=",stage.mesh.size()," volume follows journal")
func set_phase(next:String)->void:
	if not next in ["morning","day","dusk","night"]:return
	if phase!=next:
		latest_voice=-1
		last_zone=-1
		hold=1.5
	phase=next
	if connected:stage.state(state,phase)
func set_suspended(b:bool)->void:
	suspended=b
	if b:last_zone=-1
	if connected and ui.active:stage.reset_fx()
func late()->bool:
	return phase in ["night","dusk"]
func near16(at:Vector3)->int:
	if not connected:return -1
	for i in AT.size():
		var a:Array=AT[i]
		if absf(at.y-float(a[1]))>.284:continue
		var p:Vector3=a[0]
		var n:Vector2=a[2]
		var diff:=Vector2(at.x-p.x,at.z-p.z)
		var d:=diff.dot(n)
		if d<-.01 or d>float(a[3]) or absf(diff.cross(n))>float(a[4]):continue
		var from:=at+Vector3.UP*1.56
		var ray:=PhysicsRayQueryParameters3D.create(from,p,1,[g.player.get_rid()])
		var clip:=g.get_world_3d().direct_space_state.intersect_ray(ray)
		if not clip.is_empty() and (clip.position as Vector3).distance_to(p)>.12:continue
		return i
	return -1
func prompt(at:Vector3)->String:
	if not connected or suspended or ui.modal or g.player.flying or not g.player.is_on_floor():return ""
	var i:=near16(at)
	if i<0:return ""
	if i<4:return VERB[i] if not late() else "轻碰卷帘"
	return ["听树叶声","轻碰餐盘","拉动椅子","拍一下球","翻一页旧书","轻拨伞面"][i-4]
func interact()->void:
	if prompt(g.player.global_position).is_empty():return
	var i:=near16(g.player.global_position)
	if i<0:return
	var point:Vector3=AT[i][0]
	# Always a direct response in the scene. No item, purchase, token,
	# destination, tutorial, modal dialogue or journal requirement.
	if i<4 and not late():
		stage.pulse(SFX[i],point)
		play(SFX[i],point,HEAR[i],2.84,-4.2)
		return
	if i<4 or i==9:
		
		# This is a looping environmental bed. Never start it as a one-shot.
		day.cue("fold",point,"［风掀起帘角］" if i<4 else "［伞面簌簌轻响］",2.2,-6.)
	elif i==4:play("leaves",point,"［树叶沙沙响］",2.45,-5.)
	elif i==5:play("tray",point,"［两只餐盘碰到一起］",2.65,-4.)
	elif i==6:day.cue("chair",point,"［椅脚在地砖上蹭了一下］",2.,-6.)
	elif i==7:
		stage.pulse("bounce",point)
		play("bounce",point,"［球馆里传回来几声空响］",2.65,-2.)
	else:day.sound(preload("res://assets/foley16/page16.wav"),point,"［旧纸页擦过拇指］",2.4,-4.)
	hold=3.35
func play(key:String,where:Vector3,caption:String,time16:float=3.85,db:float=-2.5)->void:
	if ui.active:return
	# Avoid doubled rings on rapid reclicks. Never stop another area's sound.
	if latest_voice>=0 and latest_voice<day.actors.size():
		var old:AudioStreamPlayer3D=day.actors[latest_voice]
		if old.stream in AUDIO.values():old.stop()
	latest_voice=day.channel if ui.volume else -1
	day.sound(AUDIO[key],where,caption,time16,db)
	hold=maxf(hold,time16+2.)
func _process(dt:float)->void:
	if not connected or suspended or ui.active or ui.modal:return
	var p:Vector3=g.player.global_position
	if p.z> -72. or p.x<58. or p.x>174.:
		if not stage.last_fx.is_empty():stage.reset_fx()
		last_zone=-1
		return
	stage.tick(dt,p)
	hold=maxf(hold-dt,0.)
	check-=dt
	if check>0. or g.player.flying or g.player.locked:return
	check=.242
	var zone:=-1
	if p.z< -165.42 and p.z> -172.59 and p.y<.58 and p.x>117. and p.x<165.:
		zone=near16(p)
		if zone<0 and absf(p.x-148.)<2.47:zone=10
	elif p.x>86.5 and p.x<91.2 and p.z< -139. and p.z> -145.26 and absf(p.y-.09)<.26:zone=5
	if zone==last_zone:return
	last_zone=zone
	if zone<0 or hold>0. or day.time_left>.314 or (ambient_visits&(1<<zone)):return
	if zone==10:
		play("leaves",Vector3(142.,1.51,-167.15),"[摊前的叶子翻了面]  左边四家，最远是树荫。" if not late() else "[卷帘门都放下了。巷子里只听见风声。]",3.9,-5.)
	elif zone<4 and not late():play(SFX[zone],AT[zone][0],HEAR[zone],2.84,-8.)
	elif zone==5:play("tray",AT[5][0],"[盘沿轻轻响了两下]  第五扇窗口的灯还亮着。",3.,-7.7)
	else:return
	ambient_visits|=1<<zone

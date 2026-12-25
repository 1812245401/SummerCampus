extends Node
# Lunch memory. Only the four user's memories (the gate, noon stalls, two
# dining levels, higher sports hall) are premises. Positions, products, hours,
# characters and the building solution below are fictional, not survey data.
const SAVE="user://lunch16.cfg"
const Props=preload("res://lunch_prop16.gd")
const Ticket=preload("res://lunch_ticket16.gd")
const STREET_RIM=[Vector2(116.45,162.5),Vector2(165.62,160.),Vector2(165.62,172.51),Vector2(116.45,172.51)]
const CART=["凉拌冷粉","蒸饺子粑","炒碱水粑","树荫凉饮"]
const VERB=["碰一碰碗沿","抬起竹笼盖","听铁铲擦锅","摇一摇冰杯"]
const SFX=["bowl","lid","wok","ice"]
const HEAR=["[瓷勺碰了两下碗沿]","[竹笼咯噔一声，白汽绕开了你的手]","[先是一声刮响，后来才是热油声]","[杯子里滚过几粒小冰块]"]
const NOTES=[
	"湿毛巾上还印着一圈蓝边。蒜末搁在旁边，没拌进去。那碗是你的。",
	"隔着蒸汽，挡板上歪歪斜斜写着反过来的「等我」。你这边是摊里，还是摊外？",
	"锅里还有一片没翻面。纸盒夹着一双长筷，边上是另一双筷子压过的印子。",
	"你说过不要放冰。杯套写着「少冰」，对面那一只写着「再少一点」。"]
const SHUT=[
	"碗底只剩一道红油圈。鱼尾形的贴纸揭走了，背纸还粘在碗沿。",
	"玻璃上没有字了。两道指尖画的圈，在生了雾的那一面。",
	"铁锅翻过来了。灯下那一双筷子旁，又多了一双。",
	"碎冰融光了。杯底留下的两个水圈，连成一把蓝伞。"]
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
	restore()
	stage=Props.new()
	stage.name="LunchProps16"
	g.add_child(stage)
	stage.install(g)
	connected=stage.mesh.size()==18
	if not connected:return
	stage.state(state,phase)
	print("LUNCH16 anchors=",AT.size()," prop batches=",stage.mesh.size()," volume follows journal")
func allow_save()->bool:
	return OS.get_name()=="Android" or OS.get_environment("DUSK151_SAVE_TEST")=="yes"
func restore()->void:
	if not allow_save():return
	var cfg:=ConfigFile.new()
	if cfg.load(SAVE)!=OK or cfg.get_value("noon","schema",0)!=1:return
	for key in state:
		var v:Variant=cfg.get_value("noon",key,state[key])
		if typeof(v)==typeof(state[key]):state[key]=v
	state.ticket=clampi(state.ticket,-1,3)
	state.seat=clampi(state.seat,0,2)
	state.stalls=int(state.stalls)&15
	state.night=int(state.night)&15
	if state.ticket<0:state.seat=0
	elif state.ticket>=0:state.stalls|=1<<int(state.ticket)
	if state.served:state.tray=true
	if state.seat==0 or not state.served:state.returned=false
func save()->void:
	if not allow_save():return
	var cfg:=ConfigFile.new()
	cfg.set_value("noon","schema",1)
	for key in state:cfg.set_value("noon",key,state[key])
	if cfg.save(SAVE)!=OK:
		push_warning("Lunch16 could not save this memory")
	else:saves+=1
func record()->void:
	stage.state(state,phase)
	save()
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
	if not connected or suspended or ui.active or ui.modal or g.player.flying or g.player.landing or g.player.locked or not g.player.is_on_floor():return ""
	var i:=near16(at)
	match i:
		0,1,2,3:return ("闭市 · " if late() else "")+CART[i]
		4:return "树下的空位" if not state.returned else "再看那张票"
		5:return "05 号取餐口" if not state.tray else "餐盘上的鱼"
		6:return "靠过道的空位" if not state.served else "打开垫纸"
		7:return "球馆的空钩" if not state.hung else "再拍一下球"
		8:return "旧书摊的书签"
		9:return "修伞摊的蓝线"
	return ""
func interact()->void:
	if prompt(g.player.global_position).is_empty():return
	active_spot=near16(g.player.global_position)
	if active_spot<0:return
	hold=7.
	match active_spot:
		0,1,2,3:shop(active_spot)
		4:bench()
		5:kitchen()
		6:table()
		7:gym()
		8,9:side(active_spot)
func page(small:String,title:String)->void:
	ui.page("lunch16","午饭去哪里    /    "+small,title,805.)
func printed(text:String,kind:int=-1,offset:int=0)->void:
	var pic:=Ticket.new()
	pic.name="LunchTicket"
	pic.setup(ui.heading_font,text,kind,offset,805.)
	ui.body.add_child(pic)
func back(r:Control)->void:
	ui.btn(r,"LunchClose","先走走",ui.close,144.)
func ours(i:int)->bool:
	return not ui.active and ui.modal and ui.screen=="lunch16" and active_spot==i
func play(key:String,where:Vector3,caption:String,time16:float=3.85,db:float=-2.5)->void:
	if ui.active:return
	# Avoid doubled rings on rapid reclicks. Never stop another area's sound.
	if latest_voice>=0 and latest_voice<day.actors.size():
		var old:AudioStreamPlayer3D=day.actors[latest_voice]
		if old.stream in AUDIO.values():old.stop()
	latest_voice=day.channel if ui.volume else -1
	day.sound(AUDIO[key],where,caption,time16,db)
	hold=maxf(hold,time16+2.)
func agenda()->void:
	if ui.active:return
	page("12 : 17   /   午间小事","替我占个位")
	ui.words("从二教走最近的楼梯下到底，出楼后朝食堂走；侧门进一层取餐。绕过窗口到楼后，沿路牌就能走到后门。门外左转是小摊，最远处有棵树。",24)
	ui.words("一层 05 号拿盘，沿外面的大台阶上二层找空位。二层门外再上一段才是球馆。先去哪里都可以。",23,ui.QUIET)
	var food:String="空手" if state.ticket<0 else CART[state.ticket]+"存根"
	var seat:String=["未留座","明天的我","同桌"][state.seat]
	var dish:String="已落座" if state.served else ("端着餐盘" if state.tray else "尚未取餐")
	ui.words("%s    /    留给：%s    /    %s"%[food,seat,dish],22,ui.GOLD)
	if late():ui.words("摊主收摊了。想吃热的，回手记翻到午后；手里的存根不会丢。",22,ui.QUIET)
	elif state.returned:ui.words("后门里外的钟，终于只差一分钟。",22,ui.QUIET)
	ui.hr()
	var r:HBoxContainer=ui.row()
	ui.btn(r,"LunchBook","回手记",day.journal,143.)
	ui.btn(r,"LunchMarket","从后门开始",launch.bind(true),197.,true)
	ui.btn(r,"LunchHall","从餐厅开始",launch.bind(false),197.)
	ui.btn(r,"LunchStay","留在这里",ui.close,152.)
	ui.words("选起点会暂时换位置。想回去，在手记里点「回上次位置」。",19,ui.QUIET)
func launch(street:bool)->void:
	if not ui.modal or ui.active or ui.screen!="lunch16":return
	if street:day.travel(Vector3(148.,.137,-153.7),Vector3(147.5,1.934,-168.4))
	else:day.travel(Vector3(88.6,.186,-140.35),Vector3(88.6,1.61,-145.71))
func shop(i:int)->void:
	page("后门    /    "+("收摊以后" if late() else "摊前"),CART[i])
	ui.words(SHUT[i] if late() else NOTES[i],27)
	if late():
		if not int(state.night)&(1<<i):
			state.night|=1<<i
			record()
		ui.words("从手记切回午后，摊子就会重新开张。",22,ui.QUIET)
		if i==3 and bool(ui.read_sms):ui.words("空杯套里夹着一只纸鹤。翅膀上写着：雨停我就下来。",22,ui.GOLD)
		var r:HBoxContainer=ui.row()
		back(r)
		ui.btn(r,"LunchOpenBook","去翻手记",day.journal,197.,true)
		return
	printed(CART[i],i)
	ui.words("任一摊只取一张存根。沿摊子走到树下，能替人留座。" if state.ticket<0 else "你有一张「%s」存根了。只尝味道，不必再取一张。"%CART[state.ticket],22,ui.QUIET)
	var row:HBoxContainer=ui.row()
	back(row)
	ui.btn(row,"LunchTouch"+str(i),VERB[i],touch_shop.bind(i,false),212.,state.ticket>=0)
	if state.ticket<0:ui.btn(row,"LunchTake","取这张存根",touch_shop.bind(i,true),210.,true)
func touch_shop(i:int,take:bool)->void:
	if not ours(i) or late():return
	var fresh:bool=not (int(state.stalls)&(1<<i))
	var took:bool=take and state.ticket<0
	if took:
		state.ticket=i
		ticket_count+=1
	state.stalls|=1<<i
	if fresh or took:record()
	ui.close()
	stage.pulse(SFX[i],AT[i][0])
	play(SFX[i],AT[i][0],HEAR[i]+("  存根收好了。去树下看看。" if took else ""))
func bench()->void:
	page("后门    /    树荫","那一截还暖着的长凳")
	if state.ticket<0:
		ui.words("纸上画着一条鱼。尾巴那一半，摊子上的存根刚好能补齐。",25)
		ui.words("旁边四个摊，挑一个就行。"+("天晚了，手记里能回到午后。" if late() else ""),22,ui.QUIET)
		var r:HBoxContainer=ui.row()
		back(r)
		ui.btn(r,"LunchRest","坐一小会儿",rest,201.,true)
		return
	printed(CART[state.ticket],state.ticket)
	if state.returned:
		ui.words("食堂里夹过的那张垫纸，回到了你手上。上面多出一道圆圆的杯印。",25)
		ui.words(("「我先坐下了，等你来。」" if state.seat==2 else "「昨天留的位，今天刚好轮到你。」"),24,ui.GOLD)
		var r:HBoxContainer=ui.row()
		back(r)
		ui.btn(r,"LunchReplay","再看一次",respond.bind(4),192.,true)
		return
	if state.seat==0:
		ui.words("把票压在凳子上。你想把旁边那一小块树荫留给谁？",25)
		var r:HBoxContainer=ui.row()
		back(r)
		ui.btn(r,"LunchSolo","明天的我",reserve.bind(1),205.)
		ui.btn(r,"LunchFriend","同桌",reserve.bind(2),184.,true)
	else:
		ui.words("杯子还在。"+("二楼那张垫纸回来了，背后多出陌生的字。" if state.served else "食堂二层，靠过道的那张桌子上，出现了同样的纸。"),24)
		var r:HBoxContainer=ui.row()
		back(r)
		if state.served:ui.btn(r,"LunchReturn","翻到背面",respond.bind(4),191.,true)
		else:ui.btn(r,"LunchWind","听听风",rest,168.,true)
func rest()->void:
	if not ours(4):return
	ui.close()
	play("leaves",AT[4][0],"[树叶擦过长凳。远处有人把杯盖按了两下。]")
func reserve(which:int)->void:
	if not ours(4) or state.seat or state.ticket<0 or which not in [1,2]:return
	state.seat=which
	record()
	ui.close()
	stage.pulse("fish",Vector3(121.369,.632,-167.747))
	play("return",AT[4][0],"桌上多了一张存根。"+("回食堂二层看看。" if not state.served else "餐盘垫纸回信了。再看一眼树下。"),5.1)
func kitchen()->void:
	page("食堂一层    /    05 号","两声，别多敲一下")
	if not state.tray:
		ui.words("不锈钢盘下面垫着一张纸。蓝线一直画到纸边，刚好少了半条鱼。",25)
		ui.words("拿起它，沿中间过道回到另一头。从靠大阶梯的侧门出去，走外阶上二层。",23,ui.QUIET)
	else:
		ui.words("空盘已经收走，给你留的那一份还在二楼。" if state.served else "盘子在你手里。上二层，找「靠过道的空位」。",25)
		if ui.traded:ui.words("录音带里那两声，就是从这里来的。",23,ui.GOLD)
	var r:HBoxContainer=ui.row()
	back(r)
	ui.btn(r,"LunchTray","端起餐盘" if not state.tray else "再碰两下盘沿",take_tray,239.,true)
func take_tray()->void:
	if not ours(5):return
	if not state.tray:
		state.tray=true
		record()
	ui.close()
	play("tray",AT[5][0],"[勺子碰了两下盘沿]  循过道走到另一端，侧门外的台阶通往二层。",5.)
func table()->void:
	page("食堂二层    /    窗边第二排","少了一截的鱼尾")
	if not state.tray:
		ui.words("盘子不在这儿。木桌上只有半张垫纸，下面压了四个字：一楼，零五。",25)
		if state.seat:ui.words(("明天的我" if state.seat==1 else "同桌")+"。这是你在树底下写的。",22,ui.GOLD)
		ui.words("从外面的大阶梯下楼，进一层 05 号取餐口，再回来。",22,ui.QUIET)
		back(ui.row())
	elif not state.served:
		shift=-1 if state.ticket in [0,2] else 1
		touched=false
		fold_page()
	else:
		printed("下午体育课",state.ticket)
		if state.seat:
			ui.words("两地的字迹压在了一起。"+("「抄作业归抄作业，别把我的名字也抄走了。」" if state.seat==2 else "「明天带件外套。靠窗这排风好大。」"),25)
		else:ui.words("纸背指向后门外的树荫。你还可以去那里留一个位置。",25)
		ui.words("餐厅门外再上一段高阶，球馆里有一只空钩。",22,ui.QUIET)
		var r:HBoxContainer=ui.row()
		back(r)
		ui.btn(r,"LunchSheet","看鱼游走" if not state.seat else "拆开回信",respond.bind(6),220.,true)
func fold_page()->void:
	page("食堂二层    /    垫纸","把鱼尾移到同一条线上")
	printed("留给谁呢",state.ticket,shift)
	ui.words("蓝线接起来了。鱼尾正对着你。" if shift==0 else ("垫纸往上挪一格。" if shift>0 else "垫纸往下挪一格。") if touched else "盘里的鱼身，正好对着桌上那半条鱼。",25)
	var row:HBoxContainer=ui.row()
	back(row)
	if shift==0:ui.btn(row,"LunchFit","把餐盘放下",serve,212.,true)
	else:
		ui.btn(row,"LunchUp","上移一格",slide.bind(-1),171.)
		ui.btn(row,"LunchDown","下移一格",slide.bind(1),171.)
		ui.btn(row,"LunchAuto","帮我对齐",slide.bind(0),155.)
func slide(step:int)->void:
	if not ours(6) or state.served or shift==0:return
	touched=true
	shift=0 if step==0 else clampi(shift+step,-1,1)
	fold_page()
func serve()->void:
	if not ours(6) or state.served or not state.tray or shift!=0:return
	state.served=true
	record()
	ui.close()
	stage.pulse("fish",Vector3(90.465,5.793,-113.741))
	play("second",AT[6][0],"[对面的椅子向后挪了一点]  垫纸翻过来，写着「下午体育课」。"+("再看一眼，里面有封回信。" if state.seat else ""),5.5)
func respond(i:int)->void:
	if not ours(i) or i not in [4,6] or not state.served:return
	if state.seat and not state.returned:
		state.returned=true
		record()
	ui.close()
	stage.pulse("fish",Vector3(90.465,5.793,-113.741) if i==6 else Vector3(121.369,.632,-167.747))
	var note:="纸鱼游出垫纸，带走了下课前的最后一分钟。"
	if state.seat==2:note="「来晚了。还好你把这边的树荫也留给我了。」"
	if state.seat==1:note="「你昨天的那张票，我今天才拿到。」"
	play("return",AT[i][0],note,5.4)
func gym()->void:
	page("球馆    /    17 : 17","比分从来没有再动过")
	ui.words("门边有三只挂钩。中间空着，蓝绳落在了你鞋尖旁。" if not state.hung else "绳子挂好了。球还在地上，没人碰它。",25)
	if state.served:ui.words("垫纸背后那节体育课，没有被借走。",22,ui.GOLD)
	var row:HBoxContainer=ui.row()
	back(row)
	ui.btn(row,"LunchHang","挂回蓝绳" if not state.hung else "再拍一下球",hang,218.,true)
func hang()->void:
	if not ours(7):return
	if not state.hung:
		state.hung=true
		record()
	ui.close()
	stage.pulse("bounce",AT[7][0])
	play("bounce",AT[7][0],"[篮球落下，又自己弹起来。最后一下像有人在楼下敲了个空盘。]",4.6)
func side(i:int)->void:
	var old:bool=i==8
	page("后门    /    另一侧",("书页夹着晴天" if old else "这把伞有人来过"))
	var copy:="卷帘门上压着一截旧书签。铅笔写着「请把晴天归还给借书的人」。" if old else "修伞铺的门缝里，别着短短的一根蓝线。旁边有个纸做的小钩。"
	if state.book and state.umbrella:copy="书签和蓝线合在一起，拼出明天的天气预报：只在伞里面下雨。"
	elif state.book and not old:copy="书签的缺口和这根蓝线一模一样。把它穿起来？"
	elif state.umbrella and old:copy="拿来的蓝线，正好能穿过书签的小孔。"
	ui.words(copy,25)
	var r:HBoxContainer=ui.row()
	back(r)
	if (old and not state.book) or (not old and not state.umbrella):ui.btn(r,"LunchKeep","取下书签" if old else "解下蓝线",keepsake.bind(i),190.,true)
func keepsake(i:int)->void:
	if not ours(i):return
	if i==8:state.book=true
	else:state.umbrella=true
	record()
	if state.book and state.umbrella:side(i)
	else:
		ui.close()
		day.cue("fold",AT[i][0],"[纸条轻轻响了一声]  隔壁那扇卷帘门上也有东西。")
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
		play("leaves",Vector3(142.,1.51,-167.15),"[摊前的叶子翻了面]  左边四家，最远是树荫。" if not late() else "[卷帘门都放下了。门外的钟还停在午饭。]",3.9,-5.)
	elif zone<4 and not late():play(SFX[zone],AT[zone][0],HEAR[zone],2.84,-8.)
	elif zone==5:play("tray",AT[5][0],"[盘沿轻轻响了两下]  第五扇窗口的灯还亮着。",3.,-7.7)
	else:return
	ambient_visits|=1<<zone


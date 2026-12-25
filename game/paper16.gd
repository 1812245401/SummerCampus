extends Node3D
# Inspect the writing directly, or leave one pre-written line. No names are
# collected. This optional module never touches the main story's ending bits.
const FILE:="user://compact_ink16.json"
const CHALK=preload("res://assets/foley16/chalk16.wav")
const PAGE=preload("res://assets/foley16/page16.wav")
# Two responses and two alternate readings across day / night.
const LINES:=[
 ["我也听到了","替我叫醒它","有一只停在了窗台。","它比铃声早醒三分钟。"],
 ["记得留一半","我把瓶盖拧紧了","后排的桌面还是暖的。","瓶盖下藏着落日。"],
 ["我把伞撑开了","今天不下雨","它撑起了一小片晴天。","窗台的水是谁留下的？"],
 ["位置还空着","我帮你占座","哨子又响了一声。","书包里多了一张入场券。"],
 ["我上桥了","风到哪儿了","风在另一头等你。","灯管下的纸动了一下。"],
 ["靠窗，等我","帮我拿双筷子","饭还有点烫。","多出来的那双是留给你的。"],
 ["我站最后","这次让我先走","最后一个今天最先到。","门开了，队首还是你。"],
 ["最后一声呢","球借我一下","它从篮网落回手里。","别弄丢了那道弧线。"],
 ["我愿意签收","毕业后再寄","照片里少了一个折角。","收件日期写着昨天。"],
 ["窗户也点名","老师我在","一排窗户轻轻应了一声。","有人在花名册上打了个勾。"],
 ["我听见了","下课再告诉你","下半句在另一张桌上。","下课铃这次没有迟到。"],
 ["保留这一面","倒到第一页","雨停在了这一行。","两面录的都是同一场雨。"],
 ["我按了保存","下午三点见","光标还在慢慢闪。","那天下午还没有结束。"],
 ["放学一起走","先借我支笔","有人把书包往旁边挪了挪。","用完放在左边的笔槽。"],
 ["我只写一个字","空一块给明年","那个字没有被擦掉。","旁边多了一行小字：谢谢。"]]
var game:Node3D
var day:Node
var ui:Node
var style:Node3D
var ink:=PackedInt32Array()
var current:=-1
var direct_room17:=""
var light_period:="day"
var quiet:=false
var fault:=false

func install(host:Node3D)->void:
 game=host
 day=host.day16
 ui=host.dusk
 style=host.site14.style16
 style.responses=LINES
 ink.resize(LINES.size())
 load_page()
 set_phase(day.phase)

func load_page()->void:
 if not FileAccess.file_exists(FILE):return
 var fh:=FileAccess.open(FILE,FileAccess.READ)
 if not fh or fh.get_length()>2048:return
 var source_text:=fh.get_as_text()
 fh.close()
 var parser:=JSON.new()
 if parser.parse(source_text)!=OK:return
 var data:Variant=parser.data
 if typeof(data)!=TYPE_DICTIONARY or data.get("version")!=1:return
 var rows=data.get("marks",[])
 if typeof(rows)!=TYPE_ARRAY or rows.size()!=ink.size():return
 for j in rows.size():
  var n=rows[j]
  if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(n)) or float(n)!=floorf(float(n)) or n<0 or n>4:return
 for j in rows.size():ink[j]=int(rows[j])

func save_page()->bool:
 var temp:=FILE+".tmp"
 var fh:=FileAccess.open(temp,FileAccess.WRITE)
 if not fh:return false
 fh.store_string(JSON.stringify({"version":1,"marks":Array(ink)}))
 fh.flush()
 var err:=fh.get_error()
 fh.close()
 if err!=OK:return false
 return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(FILE))==OK

func set_phase(k:String)->void:
 if k!=light_period:stop_clock()
 light_period=k
 if is_instance_valid(style):
  style.light_period=k
  style.notes=ink
  style.dim=light_period in ["night","dusk"]
  style.update_chalk()

func set_suspended(v:bool)->void:
 quiet=v
 if v:stop_clock()

func stop_clock()->void:
 if not is_instance_valid(style) or not is_instance_valid(style.desk_rig):return
 var rig:Node3D=style.desk_rig
 rig.stop_rewind()
 if not is_instance_valid(day):return
 for player in day.actors:
  if player.playing and player.stream==rig.tick_source:player.stop()

func dial_prompt(p:Vector3)->bool:
 var k:int=style.active_index
 if not style.is_answer(k) or absf(p.z)>1.66 or p.x>1.35 or p.x< -3.36:return false
 if not is_instance_valid(style.desk_rig) or style.desk_rig.clock_class!=k or style.desk_rig.rewind_t>=0.:return false
 var view:Vector3=-game.player.cam.global_basis.z
 var aim:Vector3=(style.centres[k]+Vector3(-3.699,2.952,0.)-game.player.cam.global_position).normalized()
 return view.y>.244 and view.dot(aim)>.981

func direct_index17(at:Vector3)->int:
 if -game.player.cam.global_basis.z.x>=-.18:return -1
 for k in game.site14.prior:
  var base:Vector3=game.site14.origin+game.site14.offsets[k]
  var q:=at-base
  # Deliberately stop inside the physical front wall and front aisle.
  if q.x>=-5.77 and q.x< -3.58 and absf(q.y)<.25 and absf(q.z-1.20)<4.48:return k
 return -1

func position_kind(at:Vector3)->String:
 if not is_instance_valid(style) or game.player.flying or not game.player.is_on_floor():return ""
 if direct_index17(at)>=0:return "ordinary"
 if style.active_index<0:return ""
 var p:Vector3=at-style.centres[style.active_index]
 # The media rig also streams when seen through the doorway from the
 # gallery. Interaction is deliberately narrower than rendering. The
 # separating walls sit at +/-3.845 m; their inside faces are +/-3.77.
 if absf(p.y)>.25 or absf(p.x)>3.695:return ""
 if is_instance_valid(style.desk_rig) and style.desk_rig.rewind_t>=0.:return ""
 if dial_prompt(p):return "dial"
 var gaze:float=-game.player.cam.global_basis.z.x
 if p.x< -1.98 and absf(p.z)<3.31 and gaze<-.18:return "front"
 if p.x>1.64 and absf(p.z)<3.15 and gaze>.18:return "rear"
 return ""

func prompt(at:Vector3)->String:
 if quiet:return ""
 match position_kind(at):
  "dial":return "听听挂钟"
  "front","ordinary":return "看清两块题板"
  "rear":
   var k:=int(style.active_index)
   return ("读粉笔回音" if style.is_answer(k) else ("看留字" if ink[k]>0 else "翻开班刊"))
 return ""

func interact()->void:
 if quiet or ui.active or ui.modal:return
 var p:Vector3=game.player.global_position
 var which:=position_kind(p)
 if which=="":return
 direct_room17=""
 current=style.active_index
 if which=="ordinary":
  var slot17:=direct_index17(p)
  if slot17<0:return
  direct_room17=style.chalk.direct[slot17]
  var centre17:Vector3=game.site14.origin+game.site14.offsets[slot17]
  board(0 if p.z>centre17.z+1.2 else 1)
  return
 if which=="dial":
  if style.desk_rig.start_rewind():
   day.sound(style.desk_rig.tick_source,style.centres[current]+Vector3(-3.65,2.95,.0),"讲台上方，分针逆走了二十一格。隔着一面墙，又响起半声铃。",4.15,-.75)
  return
 day.sound(PAGE,p+Vector3.UP*1.08,"",.35,-6.)
 if which=="front":board(1 if p.z>style.centres[current].z else 0)
 else:paper()

func readable()->bool:
 return current>=0 and current<ink.size() and not ui.active and style.active_index==current

func board(which:int)->void:
 if ui.active or which not in [0,1]:return
 var title:=direct_room17
 if title.is_empty():
  if not readable():return
  title=style.papers[current].id
 else:
  var nearest:=direct_index17(game.player.global_position)
  if nearest<0 or style.chalk.direct[nearest]!=title:return
 ui.page("paper16_front","","",884.)
 ui.centre_image(style.chalk.detail(title,which),840,525)
 var nav:HBoxContainer=ui.row()
 ui.btn(nav,"PaperOther","另一块题板",board.bind(1-which),221.)
 ui.btn(nav,"PaperClose","收起",ui.close,183.,true)

func paper()->void:
 if not readable():return
 var k:=current
 var words:Array=style.PAPERS[k]
 var issue:String=style.class_name17(k)
 ui.page("paper16_rear",str("一二三"[k/5])+"教楼  /  "+issue+"  ·  班刊栏",words[0],865.)
 ui.words(words[1]+"\n"+words[2]+"\n"+words[3],30)
 ui.hr()
 if ink[k]==0:ui.words("右下角还留着一小块空白。拿粉笔写一句？",23,ui.QUIET)
 else:
  var mine:=str(LINES[k][(ink[k]-1)%2])
  if style.is_answer(k):
   ui.words("你写的「"+mine+"」旁，多了一句：\n"+style.last_caption(k),26)
   ui.words("一行小字：站到中间过道，抬头看看讲台上的钟。",22,ui.QUIET)
  else:ui.words("你留下了「"+mine+"」。"+("明早" if style.dim else "傍晚")+"再来看看。",23,ui.QUIET)
 if fault:ui.words("暂时没能写入本机存档，这次仍然可以看。",20,ui.QUIET)
 var nav:HBoxContainer=ui.row()
 for choice in [0,1]:
  var b:Button=ui.btn(nav,"PaperChoice"+str(choice),LINES[k][choice],write_line.bind(choice),258.,false)
  b.disabled=ink[k]>0 and (ink[k]-1)%2==choice
 ui.btn(nav,"PaperClose","收起",ui.close,158.,true)

func write_line(which:int)->void:
 if ui.screen!="paper16_rear" or not ui.modal or not readable() or which not in [0,1]:return
 var k:=current
 ink[k]=which+1+(2 if style.dim else 0)
 fault=not save_page()
 set_phase(light_period)
 var source:Vector3=style.centres[k]+Vector3(3.58,1.94,.32)
 ui.close()
 var caption:="粉笔在班刊栏上响了几下。"+("明早" if style.dim else "傍晚")+"再回来看看。"
 if fault:caption="粉笔写好了。这次未能保存到本机。"
 day.sound(CHALK,source,caption,3.84,-4.2)

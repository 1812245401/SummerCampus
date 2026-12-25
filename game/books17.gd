extends Node3D
# The physical blackboards and class bulletin remain readable. No data is
# collected. This optional module never touches the main story's ending bits.
const PAGE=preload("res://assets/foley16/page16.wav")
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
 ink.resize(style.PAPERS.size())
 set_phase(day.phase)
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
 if absf(p.z)>1.66 or p.x>1.35 or p.x< -3.36:return false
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
 if -game.player.cam.global_basis.z.x>.28:
  for k in game.site14.prior:
   var q:Vector3=at-game.site14.origin-game.site14.offsets[k]
   if q.x>3.7 and q.x<5.93 and absf(q.y)<.25 and absf(q.z-1.175)<3.64:return "mural"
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
  "mural":return "看黑板报"
  "rear":
   return "翻开班刊"
 return ""

func interact()->void:
 if quiet or ui.active or ui.modal:return
 var p:Vector3=game.player.global_position
 var which:=position_kind(p)
 if which=="":return
 direct_room17=""
 current=style.active_index
 if which=="mural":
  ui.page("mural17","教室后墙","星海奇遇",1040.)
  ui.centre_image(style.chalk.mural,995.,199.)
  ui.btn(ui.row(),"PaperClose","合上",ui.close,190.,true)
  return
 if which=="ordinary":
  var slot17:=direct_index17(p)
  if slot17<0:return
  direct_room17=style.chalk.direct[slot17]
  var centre17:Vector3=game.site14.origin+game.site14.offsets[slot17]
  board(0 if p.z>centre17.z+1.2 else 1)
  return
 if which=="dial":
  if style.desk_rig.start_rewind():
   day.sound(style.desk_rig.tick_source,style.centres[current]+Vector3(-3.65,2.95,.0),"讲台上方，分针往回走。隔着墙传来半声铃。",4.15,-.75)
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
 ui.centre_image(style.chalk.mural,812.,162.4)
 ui.words(words[1]+"\n"+words[2]+"\n"+words[3],30)
 ui.btn(ui.row(),"PaperClose","合上",ui.close,191.,true)

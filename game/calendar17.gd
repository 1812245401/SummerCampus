extends Node
# A school day starts at 07:00 in this fiction. All these times are artwork,
# never meant to describe a real school's timetable, pupils or exam venue.
const VERSION:=1
const HOURS:=[420.,690.,780.,1050.,1140.,1300.,1860.]
const SPEED:=[0.,.6,1.,2.]
# Exactly 28 minutes of unpaused play in the normal setting.
const PHASE_SECONDS:=[240.,300.,420.,240.,300.,180.]
const RATES:=["暂停","舒缓","正常","加快"]
const FILES:=["user://campus17-a.json","user://campus17-b.json"]
const SPAWN:=Vector3(205.3485,8.065,-60.18)
const HOME_VIEW:=Vector3(205.3485,10.35,-56.8)
var host:Node
var clock:=420.
var sequence:=0
var active_file:=-1
var elapsed:=0.
var speed:=2
var keep_running:=true
var pending:=false
var persisted:=false
var resumed:=false
var startup_ticks:=0
var saved_pos:=SPAWN
var saved_yaw:=PI
var saved_pitch:=.025
var seq_minute:=-1
var last_record:=""
var last_hint:=""
var last_day:=0
var last_error:=OK
var stale:=false
var n_writes:=0
var natural_changes:=0
var last_banner:=""
var _closing:=false

func allowed()->bool:
 var tree:=Engine.get_main_loop() as SceneTree
 return OS.get_name()=="Android" or OS.get_environment("EXPLORE17_QA_ALLOW_SAVE")=="yes" or (tree!=null and tree.has_meta("campus183_launch"))
func bounded(value:Variant,lo:float,hi:float)->bool:
 return (value is int or value is float) and is_finite(float(value)) and value>=lo and value<=hi
func safeint(v:Variant,low:int,high:int,k:int)->int:
 if not bounded(v,float(low),float(high)):return k
 return int(v) if float(v)==floorf(float(v)) else k
func read_record(path:String)->Dictionary:
 if not FileAccess.file_exists(path):return {}
 var rd:=FileAccess.open(path,FileAccess.READ)
 if not rd:return {}
 var size:=rd.get_length()
 if size<64 or size>12288:
  rd.close()
  return {}
 var raw:=rd.get_as_text()
 rd.close()
 if raw.length()<=65 or raw[64]!="\n":return {}
 var body:=raw.substr(65)
 if body.sha256_text()!=raw.left(64):return {}
 var j:=JSON.new()
 if j.parse(body)!=OK or not (j.data is Dictionary):return {}
 var record:Dictionary=j.data
 if safeint(record.get("schema"),VERSION,VERSION,-1)!=VERSION:return {}
 if safeint(record.get("revision"),1,2000000000,-1)<0:return {}
 if safeint(record.get("day"),1,999999,-1)<0:return {}
 if not bounded(record.get("time"),420.,1859.999999):return {}
 return record

func read_best()->Dictionary:
 if not allowed():return {}
 var best:={}
 for i in 2:
  var val:=read_record(FILES[i])
  if val.is_empty():continue
  if int(val.revision)>sequence:
   sequence=int(val.revision)
   active_file=i
   best=val
 return best
func load_state(saved:Dictionary)->void:
 if saved.is_empty():return
 host.day_index=int(saved.day)
 clock=float(saved.time)
 speed=safeint(saved.get("tempo"),0,3,2)
 host.g.set_ceiling17(60 if safeint(saved.get("ceiling"),30,60,30)==60 else 30)
 var ui=host.ui
 ui.volume=safeint(saved.get("volume"),0,2,ui.volume)
 if saved.get("captions") is bool:ui.captions=saved.captions
 ui.density=safeint(saved.get("density"),0,3,ui.density)
 ui.quality_setting=safeint(saved.get("quality"),-1,3,ui.quality_setting)
 var use:bool=preload("res://prefs183.gd").enabled(get_tree())
 if use:
  var options:=preload("res://prefs183.gd").read()
  ui.volume=int(options.get("volume",ui.volume))
  ui.captions=bool(options.get("captions",ui.captions))
  ui.quality_setting=int(options.get("quality",ui.quality_setting))
 ui.world.set_level(ui.volume)
 if ui.quality_setting>=0:host.g.apply_quality(ui.quality_setting)
 for m in host.modules.values():
  if m.has_method("set_density"):m.set_density(ui.density)
 var pos:Variant=saved.get("anchor")
 if pos is Array and pos.size()==3 and bounded(pos[0],-90.,322.) and bounded(pos[1],-.16,34.) and bounded(pos[2],-174.,120.):
  var candidate:=Vector3(pos[0],pos[1],pos[2])
  if host.g.player.in_bounds_13(candidate.x,candidate.z):saved_pos=candidate
 if bounded(saved.get("yaw"),-PI-.001,PI+.001):saved_yaw=float(saved.yaw)
 if bounded(saved.get("pitch"),-1.43,1.43):saved_pitch=float(saved.pitch)
 pending=true
 resumed=true
 persisted=true
 host.g.player.locked=true

func install(day:Node)->void:
 host=day
 name="SchoolCalendar"
 var latest:=read_best()
 # Even a new session keeps sequence and previous-slot bookkeeping, so its
 # first successful checkpoint takes precedence without deleting either slot.
 if str(get_tree().get_meta("campus183_launch","legacy"))!="new":load_state(latest)
 if pending and host.modules.has("principal"):
  saved_pos=host.modules.principal.prepare_arrival(saved_pos)
 var ph:=which_phase()
 assign_time()
 host.set_phase(host.PERIOD[ph],false,false)
 if not pending:prime_notice()
 if not pending:checkpoint()
func prime_notice()->void:
 var caption:="接着探索 · " if resumed else ""
 caption+=stamp()
 if not resumed:caption+="    /    高三（8）班"
 if not resumed and host.day_index==1:
  caption+="\n左边走，右边转头。靠近了就能互动。"
  last_hint=caption
 host.say(caption,4.8 if not resumed else 2.95)
func _physics_process(_dt:float)->void:
 if not pending or not is_instance_valid(host):return
 startup_ticks+=1
 if startup_ticks<2:return
 # Geometry has now reached the physics server. Never reinstate a transient
 # lift/door overlap, free-flight position, stale velocity or a dialogue box.
 var p=host.g.player
 p.global_position=saved_pos
 var point:Vector3=p.landing_spot17()
 if not point.is_finite():point=SPAWN
 p.seek(point,point+Vector3(0.,1.6,1.))
 p.yaw=saved_yaw
 p.pitch=saved_pitch
 p.apply_look()
 p.locked=false
 p.run_latched_13=false
 host.g.site14.refresh(host.g,point)
 host.g.mode_labels()
 if is_instance_valid(host.atmos):host.atmos.silent_resume(p.global_position)
 pending=false
 prime_notice()
func which_phase()->int:
 for k in 6:
  if clock<HOURS[k+1]:return k
 return 0
func stamp()->String:
 var m:=int(clock)%1440
 return "第 %d 天 · %02d:%02d"%[host.day_index,m/60,m%60]
func label()->String:
 return "校园日常    ·    自由探索"
func assign_time()->void:
 var k:=which_phase()
 host.minute_of_day=fposmod(clock,1440.)
 host.phase_progress=clampf((clock-HOURS[k])/(HOURS[k+1]-HOURS[k]),0.,1.)
func sync(forced:bool)->void:
 assign_time()
 var m:=int(host.minute_of_day)
 if not forced and m==seq_minute and last_day==host.day_index:return
 seq_minute=m
 last_day=host.day_index
 for module in host.modules.values():
  if module.has_method("set_clock"):module.set_clock(host.day_index,host.minute_of_day,forced)
 if is_instance_valid(host.atmos) and host.atmos.has_method("set_clock"):
  host.atmos.set_clock(host.day_index,host.minute_of_day,forced)
func jump(phase:String)->void:
 var idx:int=host.PERIOD.find(phase)
 if idx<0:return
 clock=HOURS[idx]
 assign_time()
func rest()->void:
 if pending:return
 host.ui.close()
 host.day_index=mini(999999,host.day_index+1)
 host.set_phase("morning",false)
 host.say(stamp()+"    /    清晨",4.28)
func advance_minutes(amount:float)->void:
 if pending or amount<=0. or not is_finite(amount):return
 var old:=which_phase()
 var day0:int=host.day_index
 clock+=amount
 if clock>=HOURS[-1]:
  var days:=floori((clock-HOURS[0])/1440.)
  clock=fposmod(clock-HOURS[0],1440.)+HOURS[0]
  host.day_index=mini(999999,host.day_index+days)
 assign_time()
 var ph:=which_phase()
 if old!=ph or day0!=host.day_index:
  natural_changes+=1
  host.set_phase(host.PERIOD[ph],true,false)
  if ph==0:host.say(stamp()+"    /    天亮了。",3.85)
  checkpoint()
 else:sync(false)
func advance_elapsed(seconds:float)->void:
 if pending or seconds<=0. or not is_finite(seconds):return
 var left:=minf(seconds,1680.*8.)
 while left>.0000001:
  var idx:=which_phase()
  var rate:float=(HOURS[idx+1]-HOURS[idx])/PHASE_SECONDS[idx]
  var needed:float=(HOURS[idx+1]-clock)/rate
  if needed<=left+.00000005:
   advance_minutes(float(HOURS[idx+1])-clock)
   left-=needed
  else:
   advance_minutes(left*rate)
   left=0.
func _process(dt:float)->void:
 if pending or not keep_running or _closing or not is_instance_valid(host):return
 if host.ui.modal or host.ui.active or host.g.player.locked:return
 # Pause on focus loss. A stall on resume must never burn a day offscreen.
 var use:=clampf(dt,0.,.25)
 advance_elapsed(use*float(SPEED[speed]))
 if not last_hint.is_empty() and host.subtitles.text==last_hint and host.g.player.walk_axis.length_squared()>.01:
  host.time_left=minf(.45,host.time_left)
  last_hint=""
 elapsed+=use
 if elapsed>=41.:checkpoint()
func remember()->void:
 if pending or not is_instance_valid(host.g.player):return
 var p=host.g.player
 var pos:Vector3=p.last_safe
 if not pos.is_finite() or not p.in_bounds_13(pos.x,pos.z) or pos.y<-.16 or pos.y>34.:return
 # Keep a clear point outside any lift car. The cabin can be on another
 # storey after reopening; never serialize the car animation or its offset.
 for c in [Vector2(204,-51),Vector2(151,-22),Vector2(99,8)]:
  if pos.x>c.x+39.52 and pos.x<c.x+44.3 and absf(pos.z-c.y+8.58)<1.96:
   pos=Vector3(c.x+38.91,.28+3.85*clampi(roundi((pos.y-.28)/3.85),0,5),c.y-8.58)
 saved_pos=pos
 saved_yaw=wrapf(float(p.yaw),-PI,PI)
 saved_pitch=clampf(float(p.pitch),-1.43,1.43)
func checkpoint(force:=false)->bool:
 if pending or not allowed() or not is_instance_valid(host) or not is_instance_valid(host.g) or not is_instance_valid(host.ui):return false
 remember()
 var ui=host.ui
 var profile:={"schema":VERSION,"day":host.day_index,"time":snappedf(minf(clock,1859.999),.0001),"tempo":speed,"ceiling":host.g.ceiling17,
  "anchor":[saved_pos.x,saved_pos.y,saved_pos.z],"yaw":saved_yaw,"pitch":saved_pitch,
  "density":int(ui.density),"volume":int(ui.volume),"quality":int(ui.quality_setting),"captions":bool(ui.captions)}
 elapsed=.0
 var fingerprint:=JSON.stringify(profile)
 if last_record==fingerprint and not force:return persisted
 var n:=1 if active_file==0 else 0
 profile["revision"]=sequence+1
 var body:=JSON.stringify(profile)
 var f:=FileAccess.open(FILES[n],FileAccess.WRITE)
 if f==null:
  last_error=FileAccess.get_open_error()
  stale=true
  return false
 f.store_string(body.sha256_text()+"\n"+body)
 f.flush()
 last_error=f.get_error()
 f.close()
 var checked:=read_record(FILES[n])
 if last_error!=OK or checked.is_empty() or int(checked.revision)!=sequence+1:
  stale=true
  return false
 active_file=n
 sequence+=1
 n_writes+=1
 last_record=fingerprint
 last_error=OK
 stale=false
 persisted=true
 return true
func _notification(what:int)->void:
 if not is_instance_valid(host) or pending:return
 if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_CLOSE_REQUEST]:
  keep_running=false
  checkpoint()
 elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:keep_running=true
func _exit_tree()->void:
 if not is_instance_valid(host):return
 _closing=true
 checkpoint()

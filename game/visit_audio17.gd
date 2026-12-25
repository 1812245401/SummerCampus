extends Node

# Two objects only. The player never enters a playing mode. The existing
# DayUse key, pause rules, captions and three spatial foley voices are reused.
const BANK := "res://assets/a09hit17.bin"
const RATE := 32000
const SPACING := .02358
const SCALE := [0,2,4,5,7,9,11]
const SHARPS := [0,1,3,4,5]
const NAMES := ["C","C#","D","D#","E","F","F#","G","G#","A","A#","B"]
const POT_NAMES := ["青瓷罐","陶杯","白瓷瓶","浅碗"]
const POT_CAPTIONS := ["青瓷罐低低地响了一声。","陶杯发出一声轻响。","细颈瓶的余音绕着瓶口。","浅碗叮的一声，很快就静了。"]
var game:Node3D
var board:=Vector3.ZERO
var pots:=PackedVector3Array()
var keypad:ShaderMaterial
var wheel:ShaderMaterial
var targets_ready:=false
var paused:=true
var phase:=""
var current:=-1
var hit_at:=Vector3.ZERO
var note_down:=-1
var elapsed:=0.
var clips:Dictionary={}
var index:Dictionary={}
var header_ok:=false
var tried_header:=false
var next_probe:=0.
var tip:Control
var on_keys:=false

func install(host:Node3D)->void:
 game=host
 set_process(false)
 var area=game.site14
 if not is_instance_valid(area) or not is_instance_valid(area.admin17):return
 var rows:Array=area.scene_data.get("upper17",[])
 if rows.size()!=32 or area.admin17.meshes.size()!=32:return
 for i in [4,14]:
  var d:Dictionary=rows[i]
  var node:MeshInstance3D=area.admin17.meshes[i]
  if not is_instance_valid(node) or not node.material_override is ShaderMaterial:return
  if not d.has("events") or d.events.size()!=(1 if i==4 else 4):return
  for entry:Array in d.events:
   if entry.size()!=5:return
   var pin:=node.to_global(Vector3(entry[1],entry[2],entry[3]))
   if i==4 and entry[0]=="keyboard":
    board=pin
   elif i==14 and entry[0]=="ceramic" and int(entry[4])==pots.size():
    pots.push_back(pin)
   else:return
  # Material instances, not a material per key. No extra surfaces or bodies.
  var local:ShaderMaterial=node.material_override.duplicate(false)
  node.material_override=local
  if i==4:keypad=local
  else:wheel=local
 targets_ready=board!=Vector3.ZERO and pots.size()==4
 if targets_ready:
  tip=Control.new()
  tip.name="KeyAim17"
  tip.mouse_filter=Control.MOUSE_FILTER_IGNORE
  tip.size=Vector2(26.,20.)
  tip.hide()
  game.dusk.hud.add_child(tip)
  tip.draw.connect(paint_tip)
  tip.get_viewport().size_changed.connect(place_tip)
  place_tip()

func place_tip()->void:
 if not is_instance_valid(tip) or not tip.is_inside_tree():return
 # The optical centre stays put even when the safe-area HUD is asymmetric.
 var mid:=tip.get_viewport_rect().get_center()
 var canvas:CanvasItem=tip.get_parent() as CanvasItem
 tip.position=canvas.get_global_transform_with_canvas().affine_inverse()*mid-tip.size*.5

func paint_tip()->void:
 var c:=tip.size*.5
 var amber:=Color("ffde9e")
 var edge:=Color("1b1e22dd")
 tip.draw_circle(c,3.,edge,true,-1.,true)
 tip.draw_circle(c,1.75,amber,true,-1.,true)
 for side in [-1.,1.]:
  var a:=c+Vector2.RIGHT*5.*float(side)
  var b:=c+Vector2.RIGHT*9.*float(side)
  tip.draw_line(a,b,edge,3.5,true)
  tip.draw_line(a,b,amber,1.6,true)

func precision17(reach:float)->float:
 # Per-gesture travel, not event speed: a long turn escapes the fine band
 # even on a high-refresh screen. A moving player never slows the camera.
 if not on_keys or current<36 or current>96 or blocked():return 1.
 var pawn=game.player
 if pawn.walk_axis.length_squared()>.001 or not pawn.is_on_floor():return 1.
 if absf(pawn.velocity.x)+absf(pawn.velocity.z)>.14:return 1.
 if pawn.global_position.distance_squared_to(board)>3.64:return 1.
 return lerpf(.355,1.,smoothstep(11.,32.,reach))

func indicator()->void:
 if not is_instance_valid(tip):return
 var show:bool=on_keys and current>=36 and current<=96 and not blocked() and game.player.global_position.distance_squared_to(board)<=3.64
 if show and not tip.visible:place_tip()
 tip.visible=show

func open_bank()->bool:
 if tried_header:return header_ok
 tried_header=true
 var f:=FileAccess.open(BANK,FileAccess.READ)
 if not f:return false
 if f.get_length()!=1410780:return false
 if f.get_buffer(4).get_string_from_ascii()!="M17A" or f.get_32()!=1 or f.get_32()!=RATE or f.get_32()!=17:return false
 var next:=220
 for i in 17:
  var code:=f.get_32()
  var pos:=f.get_32()
  var size:=f.get_32()
  if code!=(36+i*5 if i<13 else 100+i-13) or pos!=next or size<8000 or size>128000 or size%2!=0:return false
  next+=size
  index[code]=Vector2i(pos,size)
 header_ok=next==f.get_length()
 f.close()
 return header_ok

func clip(id:int)->AudioStreamWAV:
 if clips.has(id):return clips[id]
 if not ((id>=36 and id<=96) or (id>=100 and id<=103)):return null
 if not open_bank():return null
 var seed:=id if id>=100 else 36+5*roundi(float(id-36)/5.)
 if not index.has(seed):return null
 var where:Vector2i=index[seed]
 var f:=FileAccess.open(BANK,FileAccess.READ)
 if not f:return null
 f.seek(where.x)
 var data:=f.get_buffer(where.y)
 f.close()
 if data.size()!=where.y:return null
 var stream:=AudioStreamWAV.new()
 stream.stereo=false
 stream.format=AudioStreamWAV.FORMAT_16_BITS
 stream.mix_rate=roundi(RATE*pow(2.,float(id-seed)/12.))
 stream.data=data
 stream.set_meta("a09hit17",id)
 if clips.size()>=5:clips.erase(clips.keys()[0])
 clips[id]=stream
 return stream

func set_phase(value:String)->void:
 if value!=phase:clear()
 phase=value

func set_suspended(on:bool)->void:
 paused=on
 if on:clear()

func blocked()->bool:
 if paused or not targets_ready or not is_instance_valid(game) or not is_instance_valid(game.player):return true
 return game.player.locked or game.player.flying or game.dusk.active or game.dusk.modal

func clear()->void:
 on_keys=false
 if is_instance_valid(tip):tip.hide()
 if current>=0 or note_down>=0:
  current=-1
  note_down=-1
  sync_pose(0.)
 if is_instance_valid(game) and is_instance_valid(game.day16):
  for actor in game.day16.actors:
   if is_instance_valid(actor) and actor.stream!=null and actor.stream.has_meta("a09hit17"):
    actor.stop()
    actor.stream=null
 set_process(false)

func _notification(code:int)->void:
 if code==NOTIFICATION_APPLICATION_FOCUS_OUT or code==NOTIFICATION_APPLICATION_PAUSED:
  clear()

func _exit_tree()->void:
 clear()
 if is_instance_valid(tip):tip.queue_free()
 clips.clear()

func note_label(id:int)->String:
 return str(NAMES[id%12],floori(id/12.)-1)

func key_at(origin:Vector3,dir:Vector3)->int:
 # Perspective-correct separate plane for black notes. North keyboard
 # faces +Z; from the player's bench, higher pitches are to the right (+X).
 on_keys=false
 if dir.y>=-.11:return 60
 var kb:=origin+dir*((board.y+.016-origin.y)/dir.y)-board
 var k:=roundi(kb.x/SPACING+17.)
 if k>=0 and k<35 and k%7 in SHARPS:
  var candidate:=37+12*floori(k/7.)+int(SCALE[k%7])
  var held:=candidate==current
  var edge:=.01045 if held else .0074
  var depth_slack:=.0045 if held else 0.
  if absf(kb.x-(k-17.)*SPACING)<edge and kb.z>=-.078-depth_slack and kb.z<=.0175+depth_slack:
   hit_at=board+Vector3((k-17.)*SPACING,.016,-.033)
   on_keys=true
   return candidate
 var kw:=origin+dir*((board.y-origin.y)/dir.y)-board
 if absf(kw.z)>.26 or absf(kw.x)>.552:return 60
 on_keys=absf(kw.z)<.084 and absf(kw.x)<18.*SPACING
 k=clampi(roundi(kw.x/SPACING+17.5),0,35)
 if on_keys and current>=36 and current<=96:
  var prior:=int(SCALE.find(current%12))
  if prior>=0:
   var saved:=prior+7*floori(float(current-36)/12.)
   if absf(kw.x-(saved-17.5)*SPACING)<.0142:k=saved
 hit_at=board+Vector3((k-17.5)*SPACING,0.,.049)
 return 36+12*floori(k/7.)+int(SCALE[k%7])

func visible_from(eye:Vector3,point:Vector3)->bool:
 var query:=PhysicsRayQueryParameters3D.create(eye,point)
 query.exclude=[game.player.get_rid()]
 return game.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func aimed(p:Vector3)->int:
 on_keys=false
 if blocked():return -1
 var eye:Vector3=game.player.cam.global_position
 var sight:Vector3=-game.player.cam.global_basis.z.normalized()
 if absf(p.y-(board.y-.75))<.125 and p.z>board.z+.23 and p.distance_squared_to(board)<4.97:
  var to:Vector3=(board-eye).normalized()
  if sight.dot(to)<.811:return -1
  hit_at=board+Vector3(-3.5*SPACING,0.,.049)
  var key:=key_at(eye,sight)
  return key if visible_from(eye,hit_at) else -1
 if absf(p.y-(pots[0].y-1.0705))>.125 or p.z>pots[0].z-.26:return -1
 var best:=-1
 var score:=.833
 for j in 4:
  var pin:Vector3=pots[j]
  if p.distance_squared_to(pin)>4.99:continue
  var dot:=sight.dot((pin-eye).normalized())
  if dot>score:
   best=j
   score=dot
 if best<0:return -1
 hit_at=pots[best]
 return 100+best if visible_from(eye,hit_at) else -1

func prompt(p:Vector3)->String:
 var choice:=aimed(p)
 if choice!=current:
  current=choice
  sync_pose(depth())
  if choice>=0:
   next_probe=.11
   set_process(true)
 indicator()
 if current<0:return ""
 if current>=100:return "轻敲"+str(POT_NAMES[current-100])
 return "弹琴 · "+note_label(current)

func interact()->void:
 if blocked() or current<0 or aimed(game.player.global_position)!=current:return
 var ui=game.dusk
 var caption:="电子琴 · "+note_label(current) if current<100 else str(POT_CAPTIONS[current-100])
 var snd:AudioStreamWAV=clip(current) if ui.volume!=0 else null
 if snd:
  game.day16.sound(snd,hit_at,caption,1.45 if current<100 else 2.20,-1.)
 else:game.day16.say(caption,1.45 if current<100 else 2.20)
 note_down=current
 elapsed=0.
 sync_pose(.42)
 set_process(true)

func depth()->float:
 return 0. if note_down<0 else minf(.42+elapsed*22.,1.)*(1.-smoothstep(.082,.204,elapsed))

func sync_pose(amount:float)->void:
 if not targets_ready:return
 var aim:=float(current+128) if current>=36 and current<=96 else 0.
 var down:=float(note_down+128) if note_down>=36 and note_down<=96 else 0.
 # Authored key coordinates are in final room-local space. Both rear
 # hinges stay fixed while the two free edges move by 4.75 or 6 mm.
 var black:=note_down%12 in [1,3,6,8,10]
 var slope:=(-.00475/.095) if black else (-.006/.15325)
 var hinge:=-1.0085 if black else -1.00525
 keypad.set_shader_parameter("tactile17",Vector4(aim,down,slope*amount,hinge) if down>0. else Vector4(aim,0.,0.,0.))
 var vessel:=float(current-100+1) if current>=100 else 0.
 var glow:=amount if note_down>=100 and current==note_down else 0.
 wheel.set_shader_parameter("tactile17",Vector4(0.,0.,glow,vessel))

func _process(dt:float)->void:
 if blocked():
  clear()
  return
 if note_down>=0:
  elapsed+=minf(dt,.05)
  if elapsed>=.205:note_down=-1
  sync_pose(depth())
 next_probe-=dt
 if next_probe<=0.:
  next_probe=.11
  if current>=0 and aimed(game.player.global_position)<0:
   current=-1
   sync_pose(depth())
 if is_instance_valid(tip) and tip.visible and (current<0 or not game.day16.use.visible or game.day16.selected!="listening"):tip.hide()
 if current<0 and note_down<0:set_process(false)

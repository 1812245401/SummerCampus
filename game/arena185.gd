extends Node2D
const FONT=preload("res://assets/ui_zh.ttf")
const PORT=31922
var menu_open:=false
var focus_lost:=false
var reload_pos:=Vector2(251,68)

const N=16
const EYE=Vector3.UP*1.60
const CENTER=Vector3(138,0,-64)
var aiming:=false
var zoom:=0.
var stride:=0.
var kick:=0.
var base_fov:=65.
var audio:=preload("res://pulse187.gd").new()
var feed:=""
var feed_time:=0.
var text_font:=FontVariation.new()
var world:Node3D
var p
var arena:Node3D
var kind:String
var local:=0
var clients:Array[int]=[1]
var peer:ENetMultiplayerPeer
var pin:=""
var address:=""
var status:=""
var started:=false
var finished:=false
var leaving:=false
var pending:=false
var t:=0.
var elapsed:=0.
var lives:=N
var positions:=PackedVector3Array()
var facing:=PackedFloat32Array()
var hp:=PackedInt32Array()
var rank:=PackedInt32Array()
var seconds:=PackedFloat32Array()
var kills:=PackedInt32Array()
var cool:=PackedFloat32Array()
var rounds:=PackedInt32Array()
var models:Array[Node3D]=[]
var recoil189:=PackedFloat32Array()
var impact189:=PackedFloat32Array()
var tilt189:=PackedFloat32Array()
var previous189:=PackedVector3Array()
var bots:Dictionary={}
var goals:Dictionary={}
var brain:Dictionary={}
var requests:Dictionary={}
var tick:=0.
var phase:=0
var decision_peak:=0
var next_hud:=""
var hurt:=0.
var hit:=0.
var gun:=0.
var reload_time:=0.
var ammo:=30
var cooldown:=0.
var left:=-1
var right:=-1
var trigger:=-1
var origin:=Vector2.ZERO
var firing:=false
var tapped:=false
var blaster:Node3D
var muzzle:MeshInstance3D
var prop190:=preload("res://flux190.gd").new()
const VIEW_FACTOR:=.225
var spectate:Camera3D
var watch:=-1
var wait:=0.
var report_time:=0.
var note:=""
var timeout:Dictionary={}
var connected:=false
var human_count:=1
var ai_move:=PackedVector3Array()
var input_cd:=0.
var last_shot:=PackedFloat32Array()
var random_spots:Array[Vector3]=[]
func pose_weapon(dt:float):
 var sight:=aiming and reload_time<=0.
 zoom=move_toward(zoom,1. if sight else 0.,dt*5.8)
 var a:=smoothstep(0.,1.,zoom)
 var speed:=minf(1.,Vector2(p.velocity.x,p.velocity.z).length()/4.8) if p.is_on_floor() else 0.
 p.run_latched_13=left>=0 and p.walk_axis.length()>.9 and not sight
 stride+=dt*speed*12.
 kick=move_toward(kick,0.,dt*6.2)
 input_cd=maxf(0.,input_cd-dt)
 var cycle:=sin(PI*maxf(input_cd/.48,clampf(reload_time/Roles.reload_time(kit[local]),0.,1.)))
 var offset:=Vector3(sin(stride)*.012,cos(stride*2.)*.009,0.)*speed*(1.-a)
 p.cam.fov=lerpf(base_fov,44.,a)
 blaster.position=(Vector3(.175,-.199,-.492).lerp(Vector3(0,-.099,-.456),a)+offset+Vector3(-.050*cycle,-.042*cycle,.035*kick))*VIEW_FACTOR
 prop190.paint.set_shader_parameter("impulse",kick)
 prop190.paint.set_shader_parameter("charge",ammo/30.)
 prop190.paint.set_shader_parameter("swap",cycle*cycle)
 blaster.rotation=Vector3(.044*kick-.36*cycle,.105*(1.-a),-.48*cycle+.014*sin(stride)*speed*(1.-a))
func confirm_hit(target:int,value:int,body:int,guard:int,cracked:bool):
 if not started or finished or target<0 or target>=N:return
 var down:=body<=0
 var follow:=tagged193==target and elapsed-recent_at<.56
 combo193=combo193+value if follow else value
 tag_break193=cracked or (follow and tag_break193)
 tagged193=target
 tag_body193=body;tag_shield193=guard
 recent_at=elapsed
 hit=.21
 audio.play("out" if down else "tag")
 if down:
  feed="已淘汰对手"
  feed_time=1.6
@rpc("authority","call_remote","reliable")
func confirm_remote(target:int,value:int,body:int,guard:int,cracked:bool):
 confirm_hit(target,value,body,guard,cracked)
@rpc("authority","call_remote","unreliable",3)
func hear(i:int,source_at:Vector3,end_at:Vector3):
 if not started or finished or i<0 or i>=N:return
 arcade194.pulse(i,source_at,end_at)
 if i!=local:
  recoil189[i]=1.
  audio.distant(positions[i]+EYE)
func server()->bool:return kind!="join"
var boot195:=false
func release_boot195():
 boot195=false
 p.clear_transient_input_13()
 if focus_lost and started and not finished:set_menu(true)
 queue_redraw()
func refresh_local195():
 if world.has_method("position_ready195"):world.position_ready195()
func setup(game:Node3D,data:Dictionary):
 process_mode=Node.PROCESS_MODE_ALWAYS
 world=game
 p=game.player
 base_fov=p.cam.fov
 prepare_pads()
 add_child(audio)
 text_font.base_font=FONT
 text_font.variation_opentype={0x77676874:620}
 text_font.variation_embolden=.32
 selected=clampi(int(data.get("role",0)),0,5)
 format_id=clampi(int(data.get("format",0)),0,3)
 game_length=[720.,900.,240.,840.][format_id]
 lobby_kit[1]=selected
 kind=data.kind
 name="Survival"
 var layer:=CanvasLayer.new()
 layer.name="MatchHUD"
 layer.layer=90
 world.add_child(layer)
 reparent(layer)
 arena=Node3D.new()
 world.add_child(arena)
 p.locked=true
 p.clear_transient_input_13()
 equip()
 cannon=preload("res://flux190.gd").new().launcher()
 cannon.hide()
 blaster.add_child(cannon)
 configure_world190()
 blaster.hide()
 if kind=="solo":pending=true;return
 peer=ENetMultiplayerPeer.new()
 multiplayer.peer_disconnected.connect(disconnected)
 multiplayer.server_disconnected.connect(lost)
 multiplayer.connection_failed.connect(lost)
 if server():
  var ips:=PackedStringArray()
  for ip in IP.get_local_addresses():
   if local_ip(ip):ips.append(ip)
  if ips.is_empty():fail("没有可用的局域网地址");return
  address=" / ".join(ips)
  pin=str(randi_range(10000,99999))
  if peer.create_server(PORT,N-1)!=OK:fail("无法创建房间");return
  status=address+"    房间码 "+pin
 else:
  pin=data.code
  multiplayer.connected_to_server.connect(greet)
  status="正在连接…"
  if peer.create_client(data.ip,PORT)!=OK:fail("无法连接");return
 multiplayer.multiplayer_peer=peer
func fail(msg:String):
 if menu_open:set_menu(false)
 status=msg
 finished=true
 p.locked=true
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
func lost():
 if not leaving and not finished:
  fail("房主已断开" if connected else "加入失败，请核对游戏版本、房间码和网络")
  started=false
func disconnected(id:int):
 if not server() or leaving or finished:return
 timeout.erase(clients.find(id))
 var idx:=clients.find(id)
 if idx<1:return
 if not started:
  clients.erase(id)
  lobby_kit.erase(id)
  announce()
 else:
  # Continue with a CPU avatar in the same slot, preserving score.
  requests.erase(idx)
  if not bots.has(idx):
   var bot:=preload("res://runner189.gd").new()
   arena.add_child(bot)
   bot.left_wall=-1. if (idx+idx/2)%2 else 1.
   bot.position=positions[idx];bots[idx]=bot
   goals[idx]=random_spots.pick_random()
   brain[idx]=[-1,0.,0.,positions[idx],elapsed+1.,0.]
const LINK_VERSION194:="-match196"
func greet():hello.rpc_id(1,pin+LINK_VERSION194,selected)
@rpc("any_peer","call_remote","reliable")
func hello(code:String,role:int):
 if not server() or started or finished:return
 var id:=multiplayer.get_remote_sender_id()
 if clients.has(id):return
 if code!=pin+LINK_VERSION194 or not local_ip(peer.get_peer(id).get_remote_address().trim_prefix("::ffff:")) or clients.size()>=N:
  peer.disconnect_peer(id)
  return
 lobby_kit[id]=clampi(role,0,5)
 clients.append(id)
 announce()
func announce():
 human_count=clients.size()
 for id in clients:
  if id!=1:lobby.rpc_id(id,human_count,format_id)
@rpc("authority","call_remote","reliable")
func lobby(count:int,format_index:int):
 format_id=format_index
 connected=true
 human_count=count
 status="已加入，等待房主开始"
func start_request():
 if not started and not finished and kind=="host" and clients.size()>=2:pending=true
func grounded(x:float,z:float,top:float,depth:float)->Vector3:
 var space:=world.get_world_3d().direct_space_state
 var a:=Vector3(x,top,z)
 if not p.in_bounds_13(x,z):return Vector3.INF
 var info:=space.intersect_ray(PhysicsRayQueryParameters3D.create(a,a-Vector3.UP*depth,1))
 if info.is_empty() or info.normal.y<.95:return Vector3.INF
 var at:Vector3=info.position
 if at.y<-.52 or at.y>25:return Vector3.INF
 var q:=PhysicsShapeQueryParameters3D.new()
 var capsule:=CapsuleShape3D.new()
 capsule.radius=.31
 capsule.height=1.83
 q.shape=capsule
 q.collision_mask=1
 q.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*.99)
 if not space.intersect_shape(q,1).is_empty():return Vector3.INF
 for d in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
  var s:Vector3=at+d*.28+Vector3.UP*.17
  if space.intersect_ray(PhysicsRayQueryParameters3D.create(s,s-Vector3.UP*.38,1)).is_empty():return Vector3.INF
 return at+Vector3.UP*.085
func candidates()->Array[Vector3]:
 var list:Array[Vector3]=[]
 for row in world.POS.values():
  var v:Vector3=row[0]
  var pt:=grounded(v.x,v.z,v.y+.8,1.7)
  if pt.is_finite():list.append(pt)
 for room in world.site14.scene_data.compact16:
  for x in room.entry_x:
   var pt:=grounded(x,float(room.door_z)-1.05,float(room.position[1])+.9,1.55)
   if pt.is_finite():list.append(pt)
 for v in [Vector3(89,4.98,-110),Vector3(89,4.93,-102),Vector3(107.14,9.88,-107.67),Vector3(205.35,8.065,-60.18),Vector3(239,4.16,-82.1),Vector3(0,.15,-22)]:
  var pt:=grounded(v.x,v.z,v.y+.8,1.7)
  if pt.is_finite():list.append(pt)
 # Also sample the actual playable room shells.
 var indoor:Array=world.site14.offsets.duplicate()
 indoor.shuffle()
 for room_id in mini(38,indoor.size()):
  var centre:Vector3=world.site14.origin+indoor[room_id]
  for dx:float in [-3.71,3.71,-.19]:
   var spot:=grounded(centre.x+dx,centre.z-5.33,centre.y+.46,.94)
   if spot.is_finite():list.append(spot);break
 for i in 180:
  var x:=randf_range(-25,263)
  var z:=randf_range(-150,26)
  var level:float=[0.,0.,0.,4.,8.,12.,16.].pick_random()
  var pt:=grounded(x,z,level+1.8,2.4)
  if pt.is_finite():list.append(pt)
 return list
func spread(pool:Array[Vector3])->PackedVector3Array:
 var chosen:Array[Vector3]=[]
 var quality:=-1.
 for trial in 12:
  var slots:Array[Vector3]=[pool.pick_random()]
  var min_gap:=INF
  var nearest:=PackedFloat32Array()
  nearest.resize(pool.size())
  nearest.fill(INF)
  while slots.size()<N:
   var far:=-1.
   var next:=Vector3.ZERO
   var last:Vector3=slots.back()
   for k in pool.size():
    var v:=pool[k]
    var dx:=v.x-last.x
    var dz:=v.z-last.z
    nearest[k]=minf(nearest[k],dx*dx+dz*dz)
    if nearest[k]>far:far=nearest[k];next=v
   min_gap=minf(min_gap,far)
   slots.append(next)
  if min_gap>quality:quality=min_gap;chosen=slots
 chosen.shuffle()
 print("ARCADE192 valid=",pool.size()," min_gap=",sqrt(quality))
 return PackedVector3Array(chosen)
var lanes:=preload("res://wander193.gd").new()
func selections194()->PackedInt32Array:
 var roster:=PackedInt32Array()
 for i in N:roster.append(lobby_kit.get(clients[i],0) if i<clients.size() else -1)
 if format_id==0:
  for i in range(clients.size(),N):roster[i]=randi_range(0,5)
  return roster
 # Alternate sides. Preserve every human choice. Fill paired empty seats from
 # a shuffled deck rather than accidentally giving one team all the same class.
 var deck:=range(6)
 deck.shuffle()
 for j in range(0,N,2):
  if roster[j]<0 and roster[j+1]<0:
   if deck.is_empty():
    deck=range(6);deck.shuffle()
   var role:int=deck.pop_back()
   roster[j]=role;roster[j+1]=role
  elif roster[j]<0 or roster[j+1]<0:
   var role:=maxi(roster[j],roster[j+1])
   roster[j]=role;roster[j+1]=role
   deck.erase(role)
 return roster
func launch():
 pending=false
 lanes.init(world)
 random_spots=lanes.populate(candidates())
 if random_spots.size()<N:fail("场地加载未完成");return
 var initial:=spread(random_spots)
 for i in N:
  for j in i:
   if initial[i].distance_to(initial[j])<3.:fail("可用位置不足，请重新开始");return
 var layout:=cover_layout190(initial)
 var selection:=selections194()
 if kind=="host":
  peer.refuse_new_connections=true
  for id in clients:
   if id!=1:begin.rpc_id(id,clients.find(id),initial,clients.size(),layout,selection,format_id)
 begin(0,initial,clients.size(),layout,selection,format_id)
@rpc("authority","call_remote","reliable")
func begin(index:int,initial:PackedVector3Array,count:int,layout:PackedVector3Array,selection:PackedInt32Array,mode_id:int):
 if started or finished or initial.size()!=N or selection.size()!=N:return
 mount_panels190(layout)
 local=index
 human_count=count
 positions=initial.duplicate()
 format_id=mode_id
 game_length=[720.,900.,240.,840.][format_id]
 kit=selection
 next_kit194=kit.duplicate()
 init_stats192()
 for i in N:
  hp.append(Roles.HP[kit[i]])
  rank.append(0)
  kills.append(0)
  seconds.append(0.)
  facing.append(0.)
  cool.append(0.)
  rounds.append(30)
  last_shot.append(-10.)
  recoil189.append(0.)
  impact189.append(0.)
  tilt189.append(0.)
  previous189.append(positions[i])
  ai_move.append(Vector3.ZERO)
  var model:=creature(kit[i],i)
  model.position=positions[i]
  model.visible=i!=local
  models.append(model)
  if i>=count and server():
   var bot:=preload("res://runner189.gd").new()
   bot.left_wall=-1. if (i+i/2)%2 else 1.
   arena.add_child(bot)
   bot.position=positions[i]
   bots[i]=bot
   goals[i]=random_spots.pick_random()
   brain[i]=[-1,0.,0.,bot.position,0.,0.]
 p.locked=false
 p.seek(initial[index],Vector3(CENTER.x,initial[index].y+1.65,CENTER.z),false)
 blaster.show()
 started=true
 status=""
 if format_id==3:
  beacon194=preload("res://beacon194.gd").new()
  arena.add_child(beacon194)
  beacon194.setup(self)
  if server():beacon194.tick()
 sort192()
 totals192()
 if OS.get_name()!="Android" and OS.get_environment("G184_OUT").is_empty() and DisplayServer.get_name()!="headless":Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 refresh_local195()
 if focus_lost and not boot195:set_menu(true)
 print("ARCADE192 format=",format_id," started humans=",count," bots=",N-count)


const Roles=preload("res://roles192.gd")
const READY:=3.
const REJOIN:=3.2
var selected:=0
var next_kit194:=PackedInt32Array()
var kit:=PackedInt32Array()
var lobby_kit:Dictionary={}
var shields:=PackedInt32Array()
var deaths:=PackedInt32Array()
var scores:=PackedInt32Array()
var assists:=PackedInt32Array()
var streak:=PackedInt32Array()
var personal_best:=PackedInt32Array()
var inflicted:=PackedInt32Array()
var last_hurt:=PackedFloat32Array()
var ready_for:=PackedFloat32Array()
var respawn_at:=PackedFloat32Array()
var recovering:=PackedFloat32Array()
var fast_until:=PackedFloat32Array()
var slowed_until:=PackedFloat32Array()
var inv_until:=PackedFloat32Array()
var mask_until:=PackedFloat32Array()
var sweep_until:=PackedFloat32Array()
var boost_until:=PackedFloat32Array()
var turbo_until:=PackedFloat32Array()
var push_motion:=PackedVector3Array()
var last_contact:Dictionary={}
var waiting_for_respawn:=false
var respawn_count:=0
var respawn_protected:=0
var broken_by_skill:=0
var ability_count:=0
var next_regen:=0.
var leaders:Array=[]
var event_until:=0.
var event_text:=""
var old_score:=0
var actors194:=preload("res://cast194.gd").new()
var distant194:=PackedByteArray()
var fallback_spots:Array[Vector3]=[]
var respawn_trail:Array[Vector3]=[]
var damage_feed:=0
var last_source:=-1
var recent_at:=-1.
var local_hits:=0
var local_shots:=0
func init_stats192():
 at_goal194.resize(N)
 for id in N:
  shields.append(Roles.GUARD[kit[id]])
  scores.append(0);assists.append(0);deaths.append(0);streak.append(0)
  personal_best.append(0);inflicted.append(0);last_hurt.append(-10.);respawn_at.append(0.)
  ready_for.append(0.);fast_until.append(0.);slowed_until.append(0.)
  mask_until.append(0.);inv_until.append(0.);sweep_until.append(0.)
  recovering.append(0.);boost_until.append(0.);turbo_until.append(0.)
  push_motion.append(Vector3.ZERO)
  last_contact[id]={}
  leaders.append(id)
  if id>=human_count:
   charge_ready[id*2]=randf_range(4.,10.)
   charge_ready[id*2+1]=randf_range(4.,13.)
func order192(a:int,b:int)->bool:
 if scores[a]!=scores[b]:return scores[a]>scores[b]
 if kills[a]!=kills[b]:return kills[a]>kills[b]
 if deaths[a]!=deaths[b]:return deaths[a]<deaths[b]
 if inflicted[a]!=inflicted[b]:return inflicted[a]>inflicted[b]
 return a<b
func sort192():
 leaders.sort_custom(order192)
 for j in N:rank[leaders[j]]=j+1
func close_match():
 if finished:return
 arcade194.beams.visible_instance_count=0
 transit195.clear()
 if menu_open:
  focus_lost=false
  set_menu(false)
 reset_controls()
 sort192()
 if (format_id==0 and rank[local]==1) or (format_id!=0 and winner_side==local%2):audio.play("win")
 elif audio.local.has("out"):audio.play("out")
 p.boost192=1.;p.shove192=Vector2.ZERO
 p.cam.fov=base_fov
 finished=true
 blaster.hide()
 p.locked=true
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 for id in ordnance.packets.keys():ordnance.remove_ball(id)
 if kind=="host":
  for id in clients:
   if id!=1 and multiplayer.get_peers().has(id):results.rpc_id(id,hp,shields,kills,deaths,scores,assists,inflicted,personal_best,elapsed,winner_side,team_wins)
 if OS.get_environment("G184_OUT").is_empty():
  var file:=ConfigFile.new()
  var path:="user://star_record192.cfg"
  file.load(path)
  var category:="lan" if kind!="solo" else "solo"
  old_score=int(file.get_value(category,"best",0))
  file.set_value(category,"best",maxi(old_score,scores[local]))
  file.set_value(category,"rounds",int(file.get_value(category,"rounds",0))+1)
  file.save(path)
 queue_redraw()
@rpc("authority","call_remote","reliable")
func results(h:PackedInt32Array,armour:PackedInt32Array,k:PackedInt32Array,d:PackedInt32Array,points:PackedInt32Array,support:PackedInt32Array,total:PackedInt32Array,high:PackedInt32Array,time:float,win:int,victories:PackedInt32Array):
 if finished or not started or h.size()!=N:return
 hp=h;shields=armour;kills=k;deaths=d;scores=points;assists=support
 inflicted=total;personal_best=high;elapsed=time
 winner_side=win;team_wins=victories
 totals192()
 close_match()
func eliminate(i:int,source:int):
 if finished or respawn_at[i]>0.:return
 hp[i]=0;shields[i]=0
 deaths[i]+=1
 streak[i]=0
 respawn_at[i]=elapsed+REJOIN
 fast_until[i]=0.;mask_until[i]=0.;turbo_until[i]=0.
 slowed_until[i]=0.;sweep_until[i]=0.;recovering[i]=0.;boost_until[i]=0.
 if i==source:source=-1
 if source>=0:
  kills[source]+=1
  streak[source]+=1
  personal_best[source]=maxi(streak[source],personal_best[source])
  scores[source]+=100
  if kit[source]==3:hp[source]=mini(hp[source]+45,Roles.HP[3]) if hp[source]>0 else 0
 var helpers:=PackedInt32Array()
 for id:int in last_contact[i]:
  if id!=source and id!=i and elapsed-float(last_contact[i][id])<6.:
   helpers.append(id)
   assists[id]+=1
   scores[id]+=35
 last_contact[i].clear()
 sort192()
 requests.erase(i)
 if kind=="host":retire192.rpc(i,source,respawn_at[i],deaths[i],helpers)
 retire192(i,source,respawn_at[i],deaths[i],helpers)
@rpc("authority","call_remote","reliable")
func retire192(i:int,source:int,rejoin:float,death_count:int,helpers:PackedInt32Array):
 if finished or not started:return
 transit195.emit(i,transit195.OUT)
 hp[i]=0;shields[i]=0;respawn_at[i]=rejoin;deaths[i]=death_count
 models[i].hide()
 if not server():
  streak[i]=0
  if source>=0:streak[source]+=1
 if i==local:
  if format_id==2:watch192()
  last_source=source
  waiting_for_respawn=true
  reset_controls()
  select_reset192()
  p.cam.fov=base_fov
  p.locked=true
  p.velocity=Vector3.ZERO
  blaster.hide()
  feed_time=0.
 elif source==local:
  event_text="击败 "+Roles.title(kit[i])+"    +100"
  event_until=elapsed+2.36
  if streak[local]>=2:
   event_text+="     %d 连击"%streak[local]
   if streak[local]%3==0:audio.play("top")
 elif helpers.has(local):
  event_text="助攻    +35"
  event_until=elapsed+1.86
func spawn_choice192(i:int)->Vector3:
 var best:=-INF
 var choose:Vector3=random_spots.pick_random()
 var space:=world.get_world_3d().direct_space_state
 var start:=randi_range(0,random_spots.size()-1)
 var point:=Vector3.INF
 if format_id==3 and beacon194 and beacon194.index>=0:
  point=beacon194.position
  if beacon194.time_left()<=11 and beacon194.next_point.is_finite():point=beacon194.next_point
 for j in mini(55,random_spots.size()):
  var v:Vector3=random_spots[(start+j)%random_spots.size()]
  var close_enemy:=INF
  var closest:=-1
  for other in N:
   if i==other or hp[other]<=0:continue
   var distance:=v.distance_squared_to(positions[other])
   if distance<close_enemy:close_enemy=distance;closest=other
  var separation:=sqrt(close_enemy)
  var utility:=minf(separation,39.)-maxf(0.,separation-48.)*.25+randf_range(0.,8.)
  if closest==-1:utility=randf_range(0.,50.)
  if point.is_finite():
   # A respawn is still selected from the whole game, never on the beacon.
   # Prefer a reasonable return time on both sides and keep separation dominant.
   var span:=point.distance_to(v)
   utility-=minf(47.,absf(span-48.)*.39)
   if span<23.:utility-=40.
   if separation<13.:utility-=48.
  if v.distance_squared_to(positions[i])<196.:utility-=35.
  if closest!=-1 and separation<26. and field.visible(space,v+EYE,positions[closest]+EYE):utility-=24.
  if utility>best and grounded(v.x,v.z,v.y+.51,1.04).is_finite():
   best=utility;choose=v
 return choose
# Selection is a promise for the next entry, not an instant equipment or health refill.
func ask_role194(choice:int):
 if not started or finished or choice<0 or choice>=6:return
 if server():confirm_kit194(local,choice)
 else:request_kit194.rpc_id(1,choice)
@rpc("any_peer","call_remote","reliable")
func request_kit194(choice:int):
 if kind!="host" or not started or finished or choice<0 or choice>=6:return
 var id:=multiplayer.get_remote_sender_id()
 var seat:=clients.find(id)
 if seat<=0 or seat>=human_count or bots.has(seat):return
 confirm_kit194(seat,choice)
 confirm_kit194.rpc_id(id,seat,choice)
@rpc("authority","call_remote","reliable")
func confirm_kit194(i:int,choice:int):
 if not started or finished or choice<0 or choice>=6 or i<0 or i>=N:return
 next_kit194[i]=choice
 if i==local:queue_redraw()
func commit_kit194(i:int):
 if not server() or i>=human_count or bots.has(i) or kit[i]==next_kit194[i]:return
 var choice:=next_kit194[i]
 if kind=="host":exchange194.rpc(i,choice)
 exchange194(i,choice)
@rpc("authority","call_remote","reliable")
func exchange194(i:int,choice:int):
 if not started or finished or i<0 or i>=N or choice<0 or choice>=6:return
 kit[i]=choice
 if i==local:
  selected=choice
  get_tree().set_meta("role192",choice)
 (models[i] as MeshInstance3D).mesh=actors194.get_mesh(choice,distant194[i]==1)
 if tagged193==i:tagged193=-1
func reset_seat192(i:int):
 commit_kit194(i)
 var at:=spawn_choice192(i)
 respawn_count+=1
 if kind=="host":redeploy192.rpc(i,at,elapsed+2.4,deaths[i])
 redeploy192(i,at,elapsed+2.4,deaths[i])
@rpc("authority","call_remote","reliable")
func redeploy192(i:int,at:Vector3,until:float,serial:int):
 if finished or not started or serial<deaths[i]:return
 hp[i]=Roles.HP[kit[i]]
 shields[i]=Roles.GUARD[kit[i]]
 inv_until[i]=until
 last_hurt[i]=elapsed
 respawn_at[i]=0.
 fast_until[i]=0.;mask_until[i]=0.;turbo_until[i]=0.
 slowed_until[i]=0.;sweep_until[i]=0.;recovering[i]=0.;boost_until[i]=0.
 deaths[i]=serial
 positions[i]=at;previous189[i]=at;rounds[i]=30;cool[i]=.32
 push_motion[i]=Vector3.ZERO
 timeout[i]=elapsed
 models[i].position=at
 models[i].visible=i!=local
 if format_id!=2:transit195.emit(i,transit195.IN)
 if bots.has(i):
  var unit=bots[i]
  unit.position=at
  unit.velocity=Vector3.ZERO
  unit.path.clear()
  unit.reset192()
  brain[i]=[-1,0.,0.,at,elapsed+1.,0.]
  goals[i]=random_spots.pick_random()
  ai_move[i]=Vector3.ZERO
 if i==local:
  waiting_for_respawn=false
  stop_watch192()
  respawn_trail.append(at)
  reset_controls()
  p.shove192=Vector2.ZERO;p.boost192=1.
  var face_respawn:=Vector3(CENTER.x,at.y+1.65,CENTER.z)
  if format_id==3 and beacon194 and beacon194.index>=0:
   var landmark:Vector3=beacon194.position
   if beacon194.time_left()<=11 and beacon194.next_point.is_finite():landmark=beacon194.next_point
   face_respawn=Vector3(landmark.x,at.y+1.65,landmark.z)
  p.seek(at,face_respawn,false)
  refresh_local195()
  p.locked=menu_open
  blaster.show()
  ammo=30;reload_time=0.;cooldown=.32;hit=0.;hurt=0.;kick=0.;zoom=0.
  if format_id!=2:audio.play("start")
func select_reset192():
 launcher=false
 blaster.mesh=original_prop
 muzzle.hide()
 zoom=0.;input_cd=0.
func damage(i:int,amount:int,source:int):
 if not ongoing192() or hp[i]<=0 or amount<=0 or friendly(i,source):return
 if inv_until[i]>elapsed:respawn_protected+=1;return
 var value:=mini(amount,hp[i]+shields[i])
 var absorbed:=mini(value,shields[i])
 shields[i]-=absorbed
 hp[i]-=value-absorbed
 last_hurt[i]=elapsed
 if source>=0 and source!=i:
  last_contact[i][source]=elapsed
  infused192(source,value)
  impact189[i]=1.
 if i==local:
  hurt=.25
  audio.play("hurt")
 var cracked:=absorbed>0 and shields[i]<=0
 if cracked and hp[i]>0:transit195.emit(i,transit195.CRACK)
 if source>=0 and i!=source:
  var vec:Vector3=positions[source]-positions[i]
  vec.y=0.
  if i==local:side193(vec)
  elif kind=="host" and i<human_count and not bots.has(i) and multiplayer.get_peers().has(clients[i]):
   side193.rpc_id(clients[i],vec)
 if source==local:confirm_hit(i,value,hp[i],shields[i],cracked)
 elif kind=="host" and source>0 and source<human_count and multiplayer.get_peers().has(clients[source]):confirm_remote.rpc_id(clients[source],i,value,hp[i],shields[i],cracked)
 if hp[i]<=0:eliminate(i,source)
func infused192(src:int,value:int):
 inflicted[src]+=value
 if src==local:
  local_hits+=1
  damage_feed=value

var beacon194
const FORMATS:=["个人战","团队战","歼灭战","占领战"]
const FORMAT_INFO:=["16 人   ·   12 分钟   ·   复活计分","8 对 8   ·   15 分钟   ·   团队累计得分","8 对 8   ·   五局三胜   ·   每局 4 分钟","8 对 8   ·   14 分钟   ·   独占得分，争夺停分"]
const ROUND_LENGTH:=240.
var last_snapshot192:=-1.
var format_id:=0
var game_length:=720.
var round_id:=1
var round_start:=3.
var next_round:=0.
var winner_side:=-1
var team_wins:=PackedInt32Array([0,0])
var team_score:=PackedInt32Array([0,0])
var living:=PackedInt32Array([8,8])
var round_base:=PackedInt32Array([0,0])
var inactive:Dictionary={}
var played_round192:=0
var low_cue192:=0.
var last_call192:=0
func friendly(i:int,j:int)->bool:
 return format_id!=0 and i>=0 and j>=0 and i%2==j%2
func ongoing192()->bool:
 return started and not finished and next_round<=0. and elapsed>=round_start
func totals192():
 if format_id==3 and beacon194:team_score=beacon194.points.duplicate()
 else:team_score.fill(0)
 living.fill(0)
 lives=0
 for j in N:
  if format_id!=3:team_score[j%2]+=scores[j]
  if hp[j]>0 and not inactive.has(j):
   living[j%2]+=1
   lives+=1
func damage_total192()->PackedInt32Array:
 var sums:=PackedInt32Array([0,0])
 for j in N:sums[j%2]+=inflicted[j]
 return sums
func check_clock192()->bool:
 if finished:return true
 if format_id!=2:
  if format_id==3:beacon194.tick()
  if elapsed<game_length+READY:return false
  totals192()
  if format_id==1 or format_id==3:
   if team_score[0]!=team_score[1]:winner_side=int(team_score[1]>team_score[0])
   elif format_id==1:
    var sum_dmg:=damage_total192()
    if sum_dmg[1]!=sum_dmg[0]:winner_side=int(sum_dmg[1]>sum_dmg[0])
  close_match()
  return true
 if next_round>0.:
  if elapsed>=next_round:
   if team_wins[0]>=3 or team_wins[1]>=3 or round_id>=5:
    winner_side=int(team_wins[1]>team_wins[0]) if team_wins[1]!=team_wins[0] else -1
    close_match()
   else:
    var seats:=spread(random_spots)
    for seat in human_count:commit_kit194(seat)
    if kind=="host":round_reset192.rpc(round_id+1,elapsed+READY,seats)
    round_reset192(round_id+1,elapsed+READY,seats)
  return true
 if elapsed<round_start:return false
 totals192()
 if living[0]>0 and living[1]>0 and elapsed<round_start+ROUND_LENGTH:return false
 var win:=-1
 if living[0]!=living[1]:win=int(living[1]>living[0])
 else:
  var dmg:=damage_total192()
  var a:=dmg[0]-round_base[0]
  var b:=dmg[1]-round_base[1]
  if a!=b:win=int(b>a)
 if win>=0:team_wins[win]+=1
 if kind=="host":round_end192.rpc(win,team_wins,elapsed+4.)
 round_end192(win,team_wins,elapsed+4.)
 return true
@rpc("authority","call_remote","reliable")
func round_end192(win:int,wins:PackedInt32Array,start:float):
 team_wins=wins
 arcade194.pieces.clear()
 transit195.clear()
 next_round=start
 winner_side=win
 reset_controls();select_reset192()
 p.locked=true
 blaster.hide()
 for id in ordnance.packets.keys():ordnance.remove_ball(id)
@rpc("authority","call_remote","reliable")
func round_reset192(number:int,time:float,seats:PackedVector3Array):
 if not started or finished or number<=round_id:return
 round_id=number;round_start=time;next_round=0.
 winner_side=-1
 round_base=damage_total192()
 field.restore_round192()
 debris.clear196()
 barrier_out192.clear()
 requests.clear()
 charge_ready.fill(0.)
 for j in N:
  streak[j]=0;last_contact[j].clear()
  if inactive.has(j):continue
  redeploy192(j,seats[j],time,deaths[j])
 totals192()
func clock_label192()->int:
 return maxi(0,ceili((round_start+ROUND_LENGTH-maxf(round_start,elapsed)) if format_id==2 else (game_length+READY-maxf(READY,elapsed))))
func victory192()->String:
 if format_id==0:return "本局第 %d 名      %d 分"%[rank[local],scores[local]]
 var tally:=team_wins if format_id==2 else team_score
 var s:=local%2
 var result:="平局" if winner_side<0 else ("我方胜利" if winner_side==s else "对方胜利")
 return "%s     %d  –  %d"%[result,tally[s],tally[1-s]]
func watch192():
 if spectate or finished or next_round>0.:return
 spectate=Camera3D.new()
 arena.add_child(spectate)
 spectate.make_current()
 cycle_watch()
func cycle_watch():
 if spectate==null or finished:return
 for offset in N:
  var next:=(watch+1+offset)%N
  if hp[next]>0 and friendly(next,local):
   watch=next
   return
func stop_watch192():
 if spectate:
  p.cam.make_current()
  spectate.queue_free()
  spectate=null
  watch=-1
func draw_team192(mid:Vector2,s:Vector2,u:float):
 if finished:return
 if format_id==0:
  panel(Vector2(mid.x+313.*u,47.*u),Vector2(162.,48.)*u,Color("0a202ed8"),8.*u)
  label(Vector2(mid.x+313*u,47*u),"%d / %d 在场"%[lives,N],int(18*u),Color("c7f5ef"))
  return
 var side:=local%2
 var sc:=team_wins if format_id==2 else team_score
 var cyan:=Color("83f7df")
 var peach:=Color("ffb279")
 for own in 2:
  var id:=side if own==0 else 1-side
  var x:=mid.x+(-308 if own==0 else 308)*u
  panel(Vector2(x,47*u),Vector2(152,48)*u,Color("0b2132d5"),8*u)
  var text:=("我方 " if own==0 else "对方 ")+str(sc[id])
  if format_id==2:text+="  · %d 人"%living[id]
  label(Vector2(x,47*u),text,int(18*u),cyan if own==0 else peach)
 if hp[local]>0:
  for j in N:
   if not friendly(j,local) or j==local or hp[j]<=0:continue
   var pt:=positions[j]+Vector3.UP*2.32
   if p.cam.is_position_behind(pt) or pt.distance_squared_to(positions[local])>1400.:continue
   var screen:Vector2=p.cam.unproject_position(pt)
   if screen.x<15 or screen.y<115*u or screen.y>s.y-100.*u or screen.x>s.x-15:continue
   stroke(screen,[-9,-4,0,3,9,-4],u,Color("0c2837"),5.)
   stroke(screen,[-9,-4,0,3,9,-4],u,cyan,2.6)


func shoot(i:int,aim:Vector3):
 if not ongoing192() or hp[i]<=0 or cool[i]>0:return
 if rounds[i]<=0:return
 expose192(i)
 if turbo_until[i]<=elapsed:rounds[i]-=1
 last_shot[i]=elapsed
 cool[i]=(.072 if turbo_until[i]>elapsed else .094) if i<human_count and not bots.has(i) else randf_range(.159,.319)
 if rounds[i]==0:cool[i]=Roles.reload_time(kit[i])-.025
 var a:=positions[i]+EYE
 var best:=INF
 var pick:=-1
 for j in N:
  if j==i or hp[j]<=0 or friendly(i,j):continue
  for y in [.46,1.05,1.51]:
   var d:=cast(a,aim,positions[j]+Vector3.UP*y)
   if d<best:best=d;pick=j
 cast_pulse190(i,a,aim,best if pick>=0 else 350.,pick)
 hear(i,a,end_mark194)
 if kind=="host":hear.rpc(i,a,end_mark194)
func fire():
 if launcher:trigger_special190(1);return
 if menu_open or not ongoing192() or ammo<=0 or cooldown>0 or reload_time>0 or hp[local]<=0:return
 local_shots+=1
 cooldown=.092 if turbo_until[local]>elapsed else .134
 gun=.09
 kick=1.
 audio.play("pulse")
 if turbo_until[local]<=elapsed:ammo-=1
 var aim:Vector3=-p.cam.global_basis.z
 if server():shoot(local,aim)
 else:request.rpc_id(1,aim)
 if ammo<=0:reload(true)
func reload(automatic:=false):
 if launcher:select_launcher190(false);return
 if menu_open or finished or reload_time>0 or ammo==30:return
 reload_time=Roles.reload_time(kit[local])
 audio.play("rack")
 if automatic:return
 if server():start_load(local)
 else:load_remote.rpc_id(1)
func start_load(id:int):
 if hp[id]<=0 or rounds[id]<=0 or rounds[id]>=30:return
 rounds[id]=0
 cool[id]=Roles.reload_time(kit[id])-.025
func enqueue189(id:int,command:Vector3):
 if id<1 or hp[id]<=0 or not ongoing192():return
 if not requests.has(id):requests[id]=[]
 var q:Array=requests[id]
 if q.size()<5:q.append(command)
@rpc("any_peer","call_remote","reliable")
func load_remote():
 if not server() or not started or finished:return
 enqueue189(clients.find(multiplayer.get_remote_sender_id()),Vector3.ZERO)
@rpc("any_peer","call_remote","reliable")
func request(dir:Vector3):
 if not server() or not started or finished:return
 if dir.is_finite() and dir.is_normalized():enqueue189(clients.find(multiplayer.get_remote_sender_id()),dir)
@rpc("any_peer","call_remote","unreliable_ordered",1)
func position_update(at:Vector3,yaw:float):
 if not server() or not started or finished or not at.is_finite() or not is_finite(yaw):return
 var i:=clients.find(multiplayer.get_remote_sender_id())
 if i<1 or hp[i]<=0 or bots.has(i) or not p.in_bounds_13(at.x,at.z) or at.y< -5 or at.y>45:return
 var dist:=positions[i].distance_to(at)
 if dist>maxf(2.,(elapsed-float(timeout.get(i,0.)))*12.):return
 timeout[i]=elapsed
 positions[i]=at
 facing[i]=yaw
@rpc("authority","call_remote","unreliable_ordered",2)
func state_update(pos:PackedVector3Array,y:PackedFloat32Array,h:PackedInt32Array,armour:PackedInt32Array,k:PackedInt32Array,d:PackedInt32Array,points:PackedInt32Array,asst:PackedInt32Array,time:float,mask:int):
 if not started or finished or pos.size()!=N or time<last_snapshot192 or time<round_start-.01:return
 last_snapshot192=time
 if h[local]+armour[local]<hp[local]+shields[local] and h[local]>0:hurt=.25;audio.play("hurt")
 for j in N:
  if d[j]!=deaths[j]:continue
  if h[j]+armour[j]<hp[j]+shields[j]:impact189[j]=1.
  if armour[j]<=0 and shields[j]>0 and h[j]>0:transit195.emit(j,transit195.CRACK)
  if (mask&(1<<j))==0:mask_until[j]=0.
  if j!=local:positions[j]=pos[j]
  if respawn_at[j]<=0. and h[j]>0:
   hp[j]=h[j];shields[j]=armour[j]
 facing=y
 kills=k;scores=points;assists=asst
 elapsed=time
 sort192()
func bot192(i:int):
 if format_id==3 and beacon194.drawn(i):return beacon194.slots[i]
 var here:=positions[i]
 var goal_id:=-1
 var nearest:=INF
 # Favour a reachable nearby encounter in the game. No authored routes to opponents.
 for j in N:
  if i==j or hp[j]<=0 or friendly(i,j) or mask_until[j]>elapsed:continue
  var q:=here.distance_squared_to(positions[j])
  if q<nearest:nearest=q;goal_id=j
 if goal_id>=0 and randf()<(.67 if format_id==0 else .8):return positions[goal_id]
 if random_spots.is_empty():return CENTER
 return random_spots.pick_random()


func plan(i:int):
 var here:=positions[i]
 var nearest:=-1
 var range_now:=65.
 var meta:Array=brain[i]
 for j in N:
  if hp[j]<=0 or i==j or friendly(i,j) or inv_until[j]>elapsed or mask_until[j]>elapsed:continue
  var distance:=here.distance_to(positions[j])
  if distance<range_now and field.visible(world.get_world_3d().direct_space_state,here+EYE,positions[j]+Vector3.UP*1.14):
   range_now=distance
   nearest=j
 if nearest!=meta[0]:
  meta[0]=nearest
  meta[1]=elapsed+randf_range(.52,.96)
 bot_skill192(i,nearest,range_now)
 var relay:bool=format_id==3 and beacon194.drawn(i)
 var secure:bool=relay and (beacon194.members&(1<<i))!=0
 var advance:bool=relay and not secure
 if advance:
  var unit=bots[i]
  if elapsed<unit.until194 and unit.repeats194>0 and beacon194.landing.size()>1 and at_goal194[i]<unit.until194:
   var slot:int=beacon194.landing.find(beacon194.slots[i])
   beacon194.slots[i]=beacon194.landing[(slot+1+i/2)%beacon194.landing.size()]
   at_goal194[i]=unit.until194
  goals[i]=beacon194.slots[i]
 elif nearest>=0:goals[i]=positions[nearest]
 elif bots[i].path.is_empty() and (elapsed>meta[2] or here.distance_to(goals[i])<3.):
  goals[i]=bot192(i)
  meta[2]=elapsed+randf_range(4.6,10.5)
 var dir:Vector3=goals[i]-here
 dir.y=0
 dir=dir.normalized()
 if nearest>=0:
  var ray:=positions[nearest]+Vector3.UP*1.05-here-EYE
  facing[i]=atan2(-ray.x,-ray.z)
  if elapsed>meta[1] and cool[i]<=0 and mask_until[i]-elapsed<2.2:
   var miss:=randf_range(.16,.68)+range_now*.012
   var offset:=Vector3(randf_range(-1.,1.),randf_range(-1.,1.),randf_range(-1.,1.))*miss
   shoot(i,(ray+offset).normalized())
  if range_now<15. and not advance:dir=dir.rotated(Vector3.UP,1.57*signf(sin(elapsed+i)))
 else:facing[i]=atan2(-dir.x,-dir.z)
 var runner=bots[i]
 if secure:
  if nearest<0:facing[i]=fmod(elapsed*.52+i,TAU)
  if here.distance_squared_to(beacon194.slots[i])<1.21:
   if elapsed>float(meta[5]) and beacon194.landing.size()>2:
    meta[5]=elapsed+randf_range(1.94,4.2)
    beacon194.slots[i]=beacon194.landing.pick_random()
   else:
    runner.reset_route193()
    ai_move[i]=Vector3.ZERO
    return
  goals[i]=beacon194.slots[i]
  if lanes.traversable(here,goals[i]):
   runner.reset_route193()
   ai_move[i]=Vector3(goals[i].x-here.x,0.,goals[i].z-here.z).limit_length(1.)*2.36
   return
 runner.stride193=scale_speed192(i)*(1.31 if advance and range_now>16. else 1.)
 var rewinds:int=runner.rewind_count193
 if lanes.live:
  runner.mark193(lanes,elapsed,nearest>=0 and not advance)
  if runner.rewind_count193!=rewinds:
   goals[i]=random_spots.pick_random()
   meta[2]=elapsed+2.2
 if nearest>=0 and not relay and not runner.returning193 and absf(runner.next_lift193())<.24:
  runner.reset_route193()
 elif lanes.live:
  if runner.follow193(elapsed,lanes,goals[i]):
   meta[2]=elapsed+3.5
  elif runner.path.is_empty() and elapsed>runner.next_travel193 and nearest<0 and runner.rest<=0.:
   if runner.plot(goals[i]):meta[2]=elapsed+9.
   elif runner.retry193>elapsed:
    runner.next_travel193=elapsed+1.36
    goals[i]=random_spots.pick_random()
    meta[2]=elapsed+5.
 elif runner.path.is_empty() and (nearest<0 or absf(here.y-goals[i].y)>2.5):
  if runner.plot(goals[i]):meta[2]=elapsed+12.
 if not runner.path.is_empty():
  if nearest<0:
   var steer:Vector3=runner.path[0]-here
   facing[i]=atan2(-steer.x,-steer.z)
  ai_move[i]=Vector3.ZERO
  return
 if elapsed>meta[4]:
  var cover_stall:float=here.distance_to(meta[3])
  if nearest<0 and cover_stall<1.24:
   runner.left_wall=-runner.left_wall
   runner.hold=elapsed+1.59
   runner.escape192=dir.rotated(Vector3.UP,runner.left_wall*randf_range(1.79,2.79))
   runner.escape_until192=elapsed+1.39
   goals[i]=bot192(i)
   meta[2]=elapsed+5.
  meta[4]=elapsed+1.93
  meta[3]=here
 if nearest<0 and elapsed<runner.escape_until192:dir=runner.escape192
 var turn:float=runner.left_wall
 var choices:=[0.,.68,-.68,1.43,-1.43,2.37,-2.37]
 if elapsed<runner.hold:choices=[0.,.54,-.54,1.15,-1.15,1.98,-1.98,PI]
 for angle:float in choices:
  var step:=dir.rotated(Vector3.UP,angle*turn)
  var to:=here+step*.91
  if not p.in_bounds_13(to.x,to.z):continue
  if lanes.live:
   if not lanes.supported193(here,to):continue
  else:
   if not visible_line(here+Vector3.UP*.86,to+Vector3.UP*.86):continue
   if visible_line(to+Vector3.UP*.61,to-Vector3.UP*.88):continue
  if absf(angle)>.3 and elapsed>=runner.hold:runner.left_wall=signf(angle*turn)
  ai_move[i]=step*3.15
  return
 ai_move[i]=Vector3.ZERO
func simulate(dt:float):
 elapsed+=dt
 if check_clock192():return
 if elapsed<round_start:return
 next_regen-=dt
 if next_regen<=0.:
  health192()
  next_regen=.25
  sort192()
  totals192()
 for i in N:
  cool[i]-=dt
  if cool[i]<=0. and rounds[i]==0:rounds[i]=30
 # A packet burst must not overwrite a pending shot or reload ahead of it.
 for id in requests:
  var q:Array=requests[id]
  if q.is_empty() or hp[id]<=0:continue
  if q.front()==Vector3.ZERO:
   q.pop_front()
   start_load(id)
  elif cool[id]<=0.:shoot(id,q.pop_front())
 # At 60 physics ticks each actor decides five times a second.
 phase=(phase+1)%12
 var decisions:=0
 for i:int in bots:
  if hp[i]<=0 or finished:continue
  if i%12==phase:
   plan(i)
   decisions+=1
   if finished:break
  var bot=bots[i]
  if push_motion[i].length_squared()>1.5:bot.reset_route193()
  bot.drive(ai_move[i]*scale_speed192(i)+push_motion[i],dt)
  push_motion[i]=push_motion[i].move_toward(Vector3.ZERO,20.*dt)
  positions[i]=bot.position
  if bot.position.y< -4:eliminate(i,-1)
 decision_peak=maxi(decision_peak,decisions)
 if kind=="host" and tick<=0 and not finished:
  var mask:=0
  for j in N:
   if mask_until[j]>elapsed:mask|=1<<j
  state_update.rpc(positions,facing,hp,shields,kills,deaths,scores,assists,elapsed,mask)
func _physics_process(dt:float):
 if leaving or not is_instance_valid(p):return
 if menu_open and kind=="solo":return
 if pending and kind=="host" and clients.size()<2:pending=false
 if pending:launch()
 if boot195:return
 if field.hit_fade>0.:field.hit_fade-=dt
 # Lobby and results have no continuous animation.
 if not started or finished:
  var token:=str([started,finished,status,human_count,get_viewport_rect().size])
  if next_hud!=token:
   next_hud=token
   queue_redraw()
 else:queue_redraw()
 if finished:return
 if not started:
  wait+=dt
  if kind=="join" and not connected and wait>25.:fail("无法连接，请核对房间码")
  return
 if kind=="join":elapsed+=dt
 tick-=dt
 if next_round<=0.:
  if elapsed>=round_start and played_round192!=round_id:
   played_round192=round_id
   audio.play("start")
  var t_left:=clock_label192()
  if t_left<=30 and t_left>0 and last_call192!=round_id:
   last_call192=round_id
   audio.play("ring")
  if hp[local]>0 and hp[local]<64 and elapsed>low_cue192:
   low_cue192=elapsed+6.8
   audio.play("low")
 if hp[local]>0 and next_round<=0.:
  p.boost192=scale_speed192(local)
  positions[local]=p.position
  facing[local]=p.yaw
  if not server() and tick<=0:position_update.rpc_id(1,p.position,p.yaw)
  if reload_time>0:
   reload_time-=dt
   if reload_time<=0:ammo=30;audio.play("lock")
  cooldown-=dt
  hit-=dt
  hurt-=dt
  gun-=dt
  muzzle.visible=gun>.052
  pose_weapon(dt)
  feed_time-=dt
  if firing or tapped:fire()
  tapped=false
 if not finished:ordnance.update(dt)
 if server() and not finished:simulate(dt)
 if kind=="join":totals192()
 if tick<=0:tick=.06
 for j in N:
  if j==local:continue
  models[j].visible=hp[j]>0 and (mask_until[j]<=elapsed or friendly(j,local))
  if hp[j]>0:pose_actor189(j,dt)
 if spectate!=null and not finished:
  if watch<0 or hp[watch]==0:cycle_watch()
  if watch>=0:
   spectate.position=positions[watch]+EYE
   spectate.rotation.y=facing[watch]
   models[watch].hide()
 arcade194.tick()
 transit195.draw_tick()


static func local_ip(ip:String)->bool:
 if not ip.is_valid_ip_address() or ip.contains(":"):return false
 var a:=ip.split(".")
 return a.size()==4 and (a[0]=="10" or (a[0]=="192" and a[1]=="168") or (a[0]=="172" and int(a[1])>=16 and int(a[1])<=31))
func pose_actor189(i:int,dt:float):
 # Smooth network samples without moving the logical collision centre.
 var obj:=models[i] as MeshInstance3D
 var distance_sq:float=p.cam.global_position.distance_squared_to(positions[i])
 var far194:=distance_sq>(529. if distant194[i]==1 else 729.)
 if int(far194)!=distant194[i]:
  obj.mesh=actors194.get_mesh(kit[i],far194)
  distant194[i]=int(far194)
 var a:=1.-exp(-18.*dt)
 var next:=previous189[i].lerp(positions[i],a)
 var vel:=(next-previous189[i])/maxf(.001,dt)
 previous189[i]=next
 var speed:=minf(1.,Vector2(vel.x,vel.z).length()*.28)
 var yaw:=lerp_angle(obj.rotation.y,facing[i]+PI,1.-exp(-15.*dt))
 var drift:=vel.dot(Vector3(cos(yaw),0.,-sin(yaw)))
 tilt189[i]=lerpf(tilt189[i],clampf(-drift*.03,-.12,.12),a)
 var wave:=elapsed*3.6+i*1.569
 var lift:=.028*(1.+sin(wave))
 if impact189[i]>0. or obj.scale.y!=1.:
  var squash:=.065*impact189[i]
  obj.scale=Vector3(.795+squash,1.-squash,.817+squash)
 obj.position=next+Vector3.UP*lift
 obj.rotation=Vector3(speed*.052-.13*recoil189[i]-.085*impact189[i],yaw,tilt189[i]+.018*sin(wave*.5))
 recoil189[i]=move_toward(recoil189[i],0.,dt*7.)
 impact189[i]=move_toward(impact189[i],0.,dt*5.5)
func replay():
 if kind!="solo" or not started or not finished or leaving:return
 leaving=true
 set_process_input(false)
 restart_deferred.call_deferred()
func restart_deferred():
 var layer:=get_parent()
 p.cam.fov=base_fov
 p.cam.make_current()
 p.clear_transient_input_13()
 p.velocity=Vector3.ZERO
 field.restore()
 arena.free()
 blaster.free()
 world.remove_child(layer)
 var next=get_script().new()
 world.add_child(next)
 next.setup(world,{"kind":"solo","role":selected,"format":format_id})
 layer.queue_free()
func choose_result(at:Vector2,s:Vector2,u:float):
 if kind!="solo" or not started:leave();return
 var delta:Vector2=(at-s*.5)/u
 if absf(delta.y-252.)>38.:return
 if absf(delta.x-149.)<127.:replay()
 elif absf(delta.x+149.)<127.:leave()
func leave():
 if leaving:return
 if menu_open:
  focus_lost=false
  set_menu(false)
 leaving=true
 if peer!=null:
  peer.close()
  multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 get_tree().remove_meta("campus183_launch")
 get_tree().change_scene_to_file("res://title183.tscn")
func reset_controls():
 board193=false;board_finger193=-1
 source_time193=-1.;tagged193=-1
 aiming=false
 firing=false
 tapped=false
 left=-1
 right=-1
 trigger=-1
 p.clear_transient_input_13()
 p.run_latched_13=false
func set_menu(value:bool):
 if leaving or not started or finished or menu_open==value:return
 if not value and focus_lost and kind=="solo":return
 menu_open=value
 reset_controls()
 if kind=="solo":get_tree().paused=value
 p.locked=value or hp[local]<=0 or next_round>0.
 if OS.get_name()!="Android" and DisplayServer.get_name()!="headless" and OS.get_environment("G184_OUT").is_empty():
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
 queue_redraw()
func handle_back():
 if leaving:return
 if board193:board193=false;board_finger193=-1;return
 if started and not finished:set_menu(not menu_open)
 else:leave()
func _notification(what:int):
 if not is_instance_valid(p) or leaving or not is_inside_tree():return
 if not boot195 and what==NOTIFICATION_WM_GO_BACK_REQUEST:handle_back.call_deferred()
 if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
  focus_lost=true
  reset_controls()
  if started and not finished and not boot195:set_menu(true)
 if what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
  focus_lost=false
func choose_menu(at:Vector2,s:Vector2,u:float):
 var delta:=(at-s*.5)/u
 if absf(delta.y+78.)<=31. and absf(delta.x)<270.:
  ask_role194(clampi(floori((delta.x+270.)/90.),0,5))
  return
 if absf(delta.x)>205.:return
 if absf(delta.y-12.)<36.:set_menu(false)
 elif absf(delta.y-103.)<36.:leave()
func draw_menu(mid:Vector2,s:Vector2,u:float):
 draw_rect(Rect2(Vector2.ZERO,s),Color("07152194"))
 panel(mid,Vector2(620,534)*u,Color("102838fa"),18*u)
 draw_line(mid+Vector2(-292,-267)*u,mid+Vector2(310,-267)*u,Color("ffda93"),4*u)
 label(mid-Vector2.DOWN*223*u,"已暂停" if kind=="solo" else "局域网对战",int(37*u),Color("fff9ee"))
 var remark:="本局进度已保留"
 if kind=="host":remark="对局仍在继续，退出将关闭房间"
 elif kind=="join":remark="对局仍在继续，退出将离开本局"
 label(mid-Vector2.DOWN*181*u,remark,int(20*u),Color("c8dce3"))
 var chosen:=next_kit194[local]
 var timing194:="下回合" if format_id==2 else "下次出场"
 var banner:="%s   %s      %s   /   %s"%[timing194,Roles.title(chosen),Roles.ABILITIES[chosen][0],Roles.ABILITIES[chosen][1]]
 label(mid-Vector2.DOWN*134*u,banner,int(22*u),Color("ffe0a0"))
 for index in 6:
  var hot:=index==chosen
  var tab:=mid+Vector2((index-2.5)*90.,-78.)*u
  panel(tab,Vector2(83.,54.)*u,Color("ffe0a0") if hot else Color("233e51"),9.*u)
  label(tab,Roles.title(index),int(22.*u),Color("102838") if hot else Roles.glow(index))
 var info:=["按个人得分排名，击败与助攻均可得分","击败与助攻计入全队得分，分高的一方获胜","每回合一次出场机会，率先拿下三局获胜","单方占领每秒得 1 分，双方争夺时暂停计分"]
 label(mid+Vector2.DOWN*190.*u,info[format_id],int(20.*u),Color("d3e6e9"))
 label(mid+Vector2.DOWN*227.*u,FORMAT_INFO[format_id],int(17.*u),Color("accad0"))
 for i in 2:
  var c:=mid+Vector2.DOWN*(12.+91.*i)*u
  panel(c,Vector2(410,72)*u,Color("187366") if i==0 else Color("324c60"),11*u)
  label(c,"继续对局" if i==0 else "退出到首页",int(26*u),Color.WHITE)
func part(parent:Node3D,at:Vector3,size:Vector3,color:String,round_shape:=false,glow:=false)->MeshInstance3D:
 var model:=MeshInstance3D.new()
 if round_shape:
  var sphere:=SphereMesh.new()
  sphere.radial_segments=12
  sphere.rings=6
  model.mesh=sphere
  size.y*=.5
 else:model.mesh=BoxMesh.new()
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=Color(color)
 mat.roughness=.48
 if parent==blaster:
  mat.metallic=.64 if color=="e6b664" else .27
  mat.roughness=.31 if color=="197268" else .39
  model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if glow:mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 model.material_override=mat
 model.position=at
 model.scale=size
 parent.add_child(model)
 return model
func equip():
 p.cam.near=.041
 blaster=prop190.build()
 p.cam.add_child(blaster)
 blaster.position=Vector3(.175,-.199,-.492)*VIEW_FACTOR
 blaster.rotation.y=.105
 blaster.scale=Vector3.ONE*.764*VIEW_FACTOR
 muzzle=part(blaster,Vector3(0,.003,-.657),Vector3(.105,.108,.155),"ffdb77",true,true)
 muzzle.hide()
func creature(id:int,slot:int)->Node3D:
 var team:=0 if format_id==0 else (1 if friendly(local,slot) else 2)
 var unit:=MeshInstance3D.new()
 actors194.outfit(unit,id,team,true)
 distant194.append(1)
 unit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 arena.add_child(unit)
 return unit
func visible_line(a:Vector3,b:Vector3)->bool:
 return world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1)).is_empty()
func cast(origin3:Vector3,dir:Vector3,center:Vector3)->float:
 var along:=dir.dot(center-origin3)
 if along<=0 or along>350:return INF
 if (origin3+dir*along).distance_to(center)>.50:return INF
 return along
func _input(e:InputEvent):
 if boot195 or leaving or not is_instance_valid(p):return
 var active:=started and not finished and hp[local]>0 and next_round<=0. and not board193
 var s:=get_viewport_rect().size
 var unit:=minf(s.x/1280.,s.y/720.)
 if focus_lost:return
 if scoreboard_input193(e,s,unit):return
 if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:handle_back();return
 if e is InputEventMouse and e.device==-1:return
 if menu_open:
  if e is InputEventScreenTouch and e.pressed and not e.canceled:choose_menu(e.position,s,unit)
  elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:choose_menu(e.position,s,unit)
  elif e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ENTER:set_menu(false)
  return
 if active and e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT:
  aiming=e.pressed
  return
 if e is InputEventKey and e.pressed and not e.echo:
  if finished and e.keycode==KEY_ENTER and kind=="solo" and started:replay();return
  if e.keycode==KEY_ESCAPE or (finished and e.keycode==KEY_ENTER):leave();return
  if e.keycode==KEY_ENTER:start_request()
  if e.keycode==KEY_SPACE and spectate!=null:cycle_watch();return
  if active and e.keycode==KEY_R:reload()
  if active and e.keycode==KEY_G:ability_input192(0);return
  if active and e.keycode==KEY_2:ability_input192(1);return
  if active and e.keycode==KEY_1:select_launcher190(false);return
  if active and e.keycode==KEY_SPACE:p.queue_jump_13()
 if e is InputEventScreenTouch:
  if not e.pressed or e.canceled:
   if e.index==left:
    left=-1
    p.walk_axis=Vector2.ZERO
    p.run_latched_13=false
   if e.index==right:right=-1
   if e.index==trigger:
    trigger=-1
    firing=false
    if e.canceled:tapped=false
  elif e.position.x<160*unit and e.position.y<100*unit:handle_back();return
  elif finished:choose_result(e.position,s,unit);return
  elif spectate!=null:cycle_watch();return
  elif not started:
   if e.position.distance_to(s*.5+Vector2.DOWN*105*unit)<108*unit:start_request()
  elif active:
   if e.position.distance_to(s-TOSS*unit)<51*unit:ability_input192(0);return
   if e.position.distance_to(s-SWITCH*unit)<53*unit:ability_input192(1);return
   if e.position.distance_to(s-Vector2(300,255)*unit)<57*unit:aiming=not aiming;return
   if e.position.distance_to(s-reload_pos*unit)<58*unit:reload();return
   if trigger==-1 and e.position.distance_to(s-Vector2(144,146)*unit)<88*unit:
    trigger=e.index
    firing=true
    tapped=true
   elif e.position.distance_to(s-Vector2(138,320)*unit)<64*unit:p.queue_jump_13()
   elif e.position.x<s.x*.42 and left==-1:
    left=e.index
    origin=e.position
   elif right==-1:right=e.index
 elif e is InputEventScreenDrag and active:
  if e.index==left:p.walk_axis=((e.position-origin)/(94*unit)).limit_length()
  if e.index==right or e.index==trigger:p.turn_touch_13(e.relative*(1.-zoom*.48),minf(s.x,s.y))
 elif e is InputEventMouseMotion and active and OS.get_name()!="Android":p.turn(e.relative*(1.-zoom*.48))
 elif e is InputEventMouseButton and OS.get_name()!="Android" and e.button_index==MOUSE_BUTTON_LEFT:
  if finished and e.pressed:choose_result(e.position,s,unit);return
  if spectate!=null and e.pressed:cycle_watch();return
  if not started:
   if e.pressed:start_request()
   return
  firing=e.pressed
  if firing:tapped=true
func label(at:Vector2,t:String,px:int,c:Color):
 px=maxi(px,1)
 var start:=at+Vector2(-text_font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5,px*.34)
 draw_string_outline(text_font,start,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,2,Color("132133"))
 draw_string(text_font,start,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)
func _draw():
 if boot195:return
 if not is_instance_valid(p):return
 var s:=get_viewport_rect().size
 var u:=minf(s.x/1280.,s.y/720.)
 var mid:=s*.5
 var ink:=Color("102338bb")
 var mint:=Color("76ffdf")
 var gold:=Color("ffd285")
 var white:=Color.WHITE
 panel(Vector2(80,53)*u,Vector2(108,46)*u,ink,8*u)
 label(Vector2(80,53)*u,"暂停" if started and not finished and kind=="solo" else ("菜单" if started and not finished else "返回"),int(24*u),white)
 if menu_open:
  draw_menu(mid,s,u)
  return
 if not started or finished:
  panel(mid,Vector2(1010,616)*u,Color("0d1c30ed"),18*u)
  if finished and started:
   draw_result192(mid,u,white,gold)
  else:
   label(mid-Vector2.DOWN*110*u,FORMATS[format_id]+"     玩家 %d / 16     人机 %d"%[human_count,N-human_count],int(31*u),mint)
   if kind=="host" and not finished:
    var ips:=address.split(" / ")
    label(mid-Vector2.DOWN*43*u,"房间码   "+pin,int(33*u),gold)
    for i in mini(2,ceili(ips.size()/3.)):
     label(mid+Vector2.DOWN*(9+32*i)*u,"    /    ".join(ips.slice(i*3,i*3+3)),int(22*u),white)
   else:label(mid,status,int(22*u),white)
   var msg:="等待好友加入"
   if kind=="host" and human_count>1:msg="开始对局"
   if finished:msg="点击返回"
   label(mid+Vector2.DOWN*105*u,msg,int(33*u),gold)
  return
 score193(mid,s,u,white,gold,mint)
 if board193:return
 match192(mid,s,u,mint,gold,white)
 if hp[local]<=0 or waiting_for_respawn or next_round>0.:return
 if hurt>0:draw_rect(Rect2(Vector2.ZERO,s),Color(1,.13,.08,hurt),false,24*u)
 for j in 4:
  var dir:=Vector2.RIGHT.rotated(j*PI/2.+(.785 if hit>0 else 0.))
  var spread_px:float=(5.+7.*kick+minf(p.velocity.length(),5.))*(1.-zoom*.65)
  var start:=mid+dir*spread_px*u
  var end:=start+dir*(10.-zoom*4.)*u
  draw_line(start,end,ink,5*u)
  draw_line(start,end,gold if hit>0 else white,2.5*u)
 pad(mid,2.4*u,"point")
 if hit<=0.:field.ticks196(self,mid,u)
 feedback193(mid,u)
 actions190(s,u,mid,mint,gold,white)
 tools190(s,u,white,mint,gold)
var pads:={}
func new_pad(body:String,rim:String,edge:=.03)->GradientTexture2D:
 var fill:=Gradient.new()
 fill.offsets=PackedFloat32Array([.0,.82,.955-edge,.966-edge,.977,.99,1.])
 var face:=Color(body)
 var accent:=Color(rim)
 var tinted:=face.lerp(Color("091322"),.18)
 tinted.a=face.a
 fill.colors=PackedColorArray([face,tinted,tinted,accent,accent,Color(0,0,0,.21),Color(0,0,0,0)])
 var tex:=GradientTexture2D.new()
 tex.width=192
 tex.height=192
 tex.fill=GradientTexture2D.FILL_RADIAL
 tex.fill_from=Vector2(.5,.5)
 tex.fill_to=Vector2(1.,.5)
 tex.gradient=fill
 return tex
func prepare_pads():
 pads={
 "normal":new_pad("1025389a","d0eceec7",.024),
 "trigger":new_pad("362d2491","ffda93fa",.029),
 "burst":new_pad("946431b8","ffecc2",.05),
 "active":new_pad("105d5dcc","67ffdd",.043),
 "move":new_pad("12203940","edf7ff76",.006),
 "thumb":new_pad("e3f7fbb0","ecffffd2",.035),
 "point":new_pad("73f9db","182735ba",.046)}
func pad(at:Vector2,rad:float,name:String):
 draw_texture_rect(pads[name],Rect2(at-Vector2.ONE*rad,Vector2.ONE*rad*2.),false)
func stroke(center:Vector2,points:Array,u:float,colour:Color,width:=3.):
 var line:=PackedVector2Array()
 for i in range(0,points.size(),2):line.append(center+Vector2(points[i],points[i+1])*u)
 draw_polyline(line,colour,u*width,true)
func panel(at:Vector2,dim:Vector2,bg:Color,cut:float):
 var a:=at-dim*.5
 var b:=a+dim
 draw_colored_polygon(PackedVector2Array([a+Vector2.RIGHT*cut,Vector2(b.x,a.y),b-Vector2.DOWN*cut,b-Vector2.RIGHT*cut,Vector2(a.x,b.y),a+Vector2.DOWN*cut]),bg)
func actions190(s:Vector2,u:float,mid:Vector2,mint:Color,gold:Color,white:Color):
 var hp_pos:=Vector2(mid.x-60*u,s.y-54*u)
 var vital:=mint if hp[local]>75 else Color("ff907a")
 panel(hp_pos,Vector2(204,56)*u,Color("0b1b2fc9"),9*u)
 var cross:=hp_pos+Vector2(-74,-5)*u
 draw_rect(Rect2(cross-Vector2(9,3)*u,Vector2(18,6)*u),vital)
 draw_rect(Rect2(cross-Vector2(3,9)*u,Vector2(6,18)*u),vital)
 label(hp_pos+Vector2(-34,-5)*u,str(hp[local]),int(25*u),white)
 var blue:=Color("7cd7ff")
 label(hp_pos+Vector2(49,-5)*u,str(shields[local]),int(21*u),blue)
 stroke(hp_pos+Vector2(18,-5)*u,[-7,-7,0,-9,7,-7,7,3,0,9,-7,3,-7,-7],u,blue,2.2)
 for j in 10:
  var d:=Rect2(hp_pos+Vector2(j*17.4-86.,13)*u,Vector2(15.8,5.8)*u)
  draw_rect(d,Color("62758095"))
  d.size.x*=clampf(float(hp[local])/Roles.HP[kit[local]]*10.-j,0.,1.)
  if d.size.x>0.:draw_rect(d,vital)
 draw_rect(Rect2(hp_pos+Vector2(-86.,20)*u,Vector2(171.*minf(1.,float(shields[local])/Roles.GUARD[kit[local]]),3.5)*u),blue)
 var cell:=Vector2(mid.x+102*u,s.y-54*u)
 panel(cell,Vector2(110,56)*u,Color("0b1b2fc9"),9*u)
 if launcher:
  label(cell,"火箭  1",int(21*u),gold)
 elif reload_time>0.:
  label(cell-Vector2.DOWN*4*u,"换弹中",int(20*u),gold)
  draw_rect(Rect2(cell+Vector2(-39,12)*u,Vector2(78.*(1.-reload_time/Roles.reload_time(kit[local])),5.6)*u),gold)
 else:
  label(cell-Vector2.RIGHT*20*u,"%02d"%ammo,int(29*u),white if ammo>6 else gold)
  label(cell+Vector2(20,3)*u,"/ 30",int(18*u),Color("d5e3e8"))
 var aim_pos:=s-Vector2(300,255)*u
 pad(aim_pos,48*u,"active" if aiming else "normal")
 for q in 4:
  var axis:=Vector2.RIGHT.rotated(PI*.5*q)
  draw_line(aim_pos+axis*16*u,aim_pos+axis*24*u,white,2.5*u,true)
 label(aim_pos,"瞄准",int(18*u),mint if aiming else white)
 var ammo_pos:=s-reload_pos*u
 pad(ammo_pos,43*u,"active" if reload_time>0. else "normal")
 stroke(ammo_pos,[19,-10,12,-18,-8,-18,-15,-11],u,gold if reload_time>0. else white,2.4)
 stroke(ammo_pos,[-15,-18,-15,-11,-8,-11],u,white,2.4)
 label(ammo_pos+Vector2.DOWN*6*u,"换弹",int(19*u),white)
 var leap:=s-Vector2(144,320)*u
 pad(leap,49*u,"normal")
 for j in 2:stroke(leap+Vector2.DOWN*j*8*u,[-13,-12,0,-21,13,-12],u,mint,3.)
 label(leap+Vector2.DOWN*12*u,"跳跃",int(18*u),white)
 var button:=s-Vector2(144,146)*u
 pad(button,70*u,"burst" if firing or gun>0. else "trigger")
 for j in 3:
  var at:=button+Vector2((j-1)*10,-15+absf(j-1)*3)*u
  stroke(at,[-7,10,0,-6,5,-10,5,-4,-2,12,-7,10],u,gold,2.)
 label(button+Vector2.DOWN*17*u,"开火",int(24*u),white)
 var stick:=origin if left>=0 else Vector2(161*u,s.y-150*u)
 pad(stick,91*u,"move")
 var arrow:=stick-Vector2.DOWN*76*u
 for j in 2:stroke(arrow-Vector2.DOWN*9.*j*u,[-13,4,0,-5,13,4],u,mint if p.run_latched_13 else Color("e8f9ffc0"),3.)
 if p.run_latched_13:label(stick-Vector2.DOWN*113*u,"奔跑",int(17*u),mint)
 pad(stick+p.walk_axis*60*u,35*u,"thumb")

# Round-local arcade stage, never created in exploration.
var field:=preload("res://field190.gd").new()
var debris:=preload("res://particles190.gd").new()
var ordnance:=preload("res://payload190.gd").new()
var charge_ready:PackedFloat32Array
var launcher:=false
var cannon:Node3D
var original_prop:Mesh
var panel_layout:=PackedVector3Array()
var broken_by_local:=0
var special_count:=0
var last_blast:=-1.
const TOSS:=Vector2(128,468)
const SWITCH:=Vector2(310,402)
func configure_world190():
 arena.add_child(arcade194)
 arcade194.setup(self)
 transit195.setup(self)
 arena.add_child(debris)
 arena.add_child(ordnance)
 ordnance.owner_match=self
 field.setup(world,arena)
 charge_ready.resize(N*2)
 charge_ready.fill(0.)
 original_prop=blaster.mesh
 input_cd=0.
func cover_layout190(spawns:PackedVector3Array)->PackedVector3Array:
 var result:=PackedVector3Array()
 var taken:=PackedVector3Array()
 var space:=world.get_world_3d().direct_space_state
 var vol:=BoxShape3D.new()
 var query:=PhysicsShapeQueryParameters3D.new()
 query.shape=vol;query.collision_mask=1
 var shuffled:=random_spots.duplicate()
 shuffled.shuffle()
 for v:Vector3 in shuffled:
  if result.size()>=20:break
  var reject:=false
  for at in spawns:
   if v.distance_squared_to(at)<47.:reject=true;break
  if reject:continue
  for at in taken:
   if v.distance_squared_to(at)<156.:reject=true;break
  if reject:continue
  var axis:=bool(randi()%2)
  var bend:=Vector3.RIGHT if axis else Vector3.BACK
  var other:=Vector3.BACK if axis else Vector3.RIGHT
  # A wide leave-around area prevents blocking rooms, stairs or narrow walks.
  vol.size=Vector3(3.94,1.74,2.28) if axis else Vector3(2.28,1.74,3.94)
  query.transform=Transform3D(Basis.IDENTITY,v+Vector3.UP*.922)
  if not space.intersect_shape(query,1).is_empty():continue
  for shift in [-1.,0.,1.]:
   for side in [-.42,.42]:
    var edge:Vector3=v+bend*shift+other*side+Vector3.UP*.16
    var support:=space.intersect_ray(PhysicsRayQueryParameters3D.create(edge,edge-Vector3.UP*.31,1))
    if support.is_empty() or support.normal.y<.97 or absf(support.position.y-v.y+.085)>.053:reject=true;break
   if reject:break
  if reject:continue
  taken.append(v)
  result.append(v-Vector3.UP*.085)
  result.append(Vector3.RIGHT if axis else Vector3.BACK)
 return result
func mount_panels190(layout:PackedVector3Array):
 panel_layout=layout.duplicate()
 for j in range(0,layout.size(),2):field.planks(layout[j],layout[j+1].x>.5)
 print("COVER190 props=",layout.size()/2," slats=",field.centres.size()-field.first_panel)
func foley190(key:String,point:Vector3):
 if audio.has_method("effect"):audio.effect(key,point)
func break_ids190(ids:PackedInt32Array,loss:int,point:Vector3,dir:Vector3,who:int):
 if ids.is_empty():return
 if kind=="host":fracture190.rpc(ids,loss,point,dir,who)
 fracture190(ids,loss,point,dir,who)
@rpc("authority","call_remote","reliable")
func fracture190(ids:PackedInt32Array,loss:int,point:Vector3,dir:Vector3,who:int):
 if not started or finished or ids.size()>1500:return
 var heard:=false
 var cam:=get_viewport().get_camera_3d()
 for id in ids:
  if id<0 or id>=field.health.size() or field.health[id]<=0:continue
  var left_hp:=maxi(0,field.health[id]-loss)
  if not field.apply(id,left_hp,point):continue
  var kind_id:=field.material[id]
  if who==local and ids.size()==1 and loss==1:field.confirm196(id)
  if who==local and left_hp==0:broken_by_local+=1
  var at:=field.centres[id] if ids.size()>1 else point
  if not heard:
   var tone:="glass" if kind_id in [0,2] else "wood"
   if left_hp==0 and kind_id>=3:tone="snap" if kind_id!=5 else "rattle"
   foley190(tone,at)
   heard=true
  if not cam or cam.global_position.distance_squared_to(at)>1720.:continue
  var force:Vector3=(at-point).normalized() if ids.size()>1 else dir
  if kind_id<3 and left_hp==0 and cam.global_position.distance_squared_to(at)<658.:
   debris.sheets.fracture(at,field.centres[id],field.spans[id],force,kind_id,id)
  if kind_id>=3:
   var sample:=field.centres[id] if left_hp==0 else at
   debris.burst(sample,kind_id if left_hp==0 else 1,force,(9 if ids.size()==1 else 3) if left_hp==0 else 2)
  else:debris.burst(at,1 if kind_id==1 else 0,force,8 if ids.size()==1 else 3)
  if ids.size()==1 and kind_id==2:debris.wave(at,.39,0)
var end_mark194:=Vector3.ZERO
var at_goal194:=PackedFloat32Array()
var transit195:=preload("res://transit195.gd").new()
var arcade194:=preload("res://arcadefx194.gd").new()
func cast_pulse190(i:int,a:Vector3,dir:Vector3,max_range:float,who:int)->bool:
 end_mark194=a+dir*max_range
 if not dir.is_finite() or not dir.is_normalized():return false
 var space:=world.get_world_3d().direct_space_state
 var value:=21 if i<human_count and not bots.has(i) else 18
 var origin3:=a
 for j in 7:
  var r:=field.impact(space,origin3,dir,max_range)
  if not r:break
  var at:Vector3=r.point
  var id:int=r.id
  if id<0:
   end_mark194=at
   if i==local and at.distance_squared_to(a)<1230.:
    debris.burst(at-dir*.04,2,-dir,2)
   if kind=="host" and i>0 and i<human_count and not bots.has(i) and multiplayer.get_peers().has(clients[i]) and at.distance_squared_to(a)<1230.:surface_ping190.rpc_id(clients[i],at,dir)
   return false
  if field.health[id]>0:
   break_ids190(PackedInt32Array([id]),1,at,dir,i)
   if sweep_until[i]>elapsed:disrupt192(at,2.62,i)
   if field.material[id]>=2:end_mark194=at;return false
   if id>=field.first_wood:value=int(value*.54)
   else:value=int(value*.85)
  max_range-=float(r.skip)
  origin3+=dir*float(r.skip)
  if value<6:end_mark194=at;return false
  if max_range<.01:break
  if j==6:return false
 if who>=0:damage(who,value,i);return true
 return false
@rpc("authority","call_remote","unreliable",3)
func surface_ping190(at:Vector3,dir:Vector3):
 if started and not finished:debris.burst(at-dir*.04,2,-dir,2)
func can_special190(which:int)->bool:
 return ongoing192() and not menu_open and not focus_lost and hp[local]>0 and reload_time<=0. and cooldown<=0. and charge_ready[local*2+which]<=elapsed
func select_launcher190(state:bool):
 if not started or finished or menu_open or hp[local]<=0 or launcher==state:return
 if state and (charge_ready[local*2+1]>elapsed or reload_time>0.):return
 launcher=state
 tapped=false;firing=false;trigger=-1
 aiming=false
 if is_instance_valid(cannon):
  blaster.mesh=cannon.mesh if state else original_prop
  if not state:muzzle.hide()
 queue_redraw()
func trigger_special190(which:int):
 if not can_special190(which):return
 var dir:Vector3=-p.cam.global_basis.z
 if server():
  if not submit190(local,which,dir):return
 else:
  launch_other190.rpc_id(1,which,dir)
  charge_ready[local*2+which]=elapsed+Roles.span(0,which)
 cooldown=.67 if which==1 else .48
 special_count+=1
 if which==1:
  kick=1.;gun=.091
  select_launcher190(false)
 else:
  input_cd=.48
 tapped=false;firing=false;trigger=-1
@rpc("any_peer","call_remote","reliable")
func launch_other190(which:int,dir:Vector3):
 if not server() or not started or finished or which<0 or which>1:return
 var i:=clients.find(multiplayer.get_remote_sender_id())
 if i<1 or i>=human_count:return
 if not submit190(i,which,dir):charge_fix190.rpc_id(clients[i],which,charge_ready[i*2+which])
@rpc("authority","call_remote","reliable")
func charge_fix190(which:int,t:float):
 if started and not finished and which in [0,1]:charge_ready[local*2+which]=t
func submit190(who:int,which:int,dir:Vector3)->bool:
 if not server() or not ongoing192() or kit[who]!=0 or hp[who]<=0 or not dir.is_finite() or not dir.is_normalized():return false
 if ordnance.packets.size()>=ordnance.MAX_ACTIVE or charge_ready[who*2+which]>elapsed or cool[who]>.08:return false
 var start:=positions[who]+EYE
 var motion:=dir*23. if which==1 else (dir+Vector3.UP*.33).normalized()*11.
 var id:=ordnance.next_id
 ordnance.next_id+=1
 expose192(who)
 cool[who]=.41
 charge_ready[who*2+which]=elapsed+Roles.span(0,which)
 if kind=="host":new_orb190.rpc(id,who,which,start,motion,charge_ready[who*2+which])
 new_orb190(id,who,which,start,motion,charge_ready[who*2+which])
 return true
@rpc("authority","call_remote","reliable")
func new_orb190(id:int,who:int,which:int,at:Vector3,motion:Vector3,ready_time:float):
 if not started or finished:return
 charge_ready[who*2+which]=ready_time
 ordnance.add_ball(id,who,which,at,motion,server())
 if who==local and audio.local.has("launch"):audio.play("launch" if which==1 else "lob")
 else:foley190("launch" if which==1 else "lob",at)
func send_flights190(ids:PackedInt32Array,points:PackedVector3Array):
 if not ids.is_empty():flight190.rpc(ids,points)
@rpc("authority","call_remote","unreliable_ordered",4)
func flight190(ids:PackedInt32Array,points:PackedVector3Array):
 if started and not finished:ordnance.sync(ids,points)
func discharge190(id:int,at:Vector3,which:int,owner:int):
 if kind=="host":wave190.rpc(id,at,which)
 wave190(id,at,which)
 var space:=world.get_world_3d().direct_space_state
 var strike:=(4.8 if which==1 else 4.15)*Roles.scaled(kit[owner])
 disrupt192(at,strike,owner)
 for j in N:
  if finished:break
  if hp[j]<=0 or friendly(j,owner):continue
  var to:=positions[j]+Vector3.UP
  var d:=at.distance_to(to)
  if d>strike or not field.visible(space,at,to):continue
  damage(j,roundi(lerpf(84. if which==1 else 71.,12.,d/strike)),-1 if j==owner else owner)
@rpc("authority","call_remote","reliable")
func wave190(id:int,at:Vector3,which:int):
 if not started or finished:return
 ordnance.remove_ball(id)
 last_blast=elapsed
 debris.wave(at,4.8 if which==1 else 4.15,2 if which==1 else 3)
 debris.burst(at,2,Vector3.UP,5)
 foley190("shock",at)


func tools190(s:Vector2,u:float,white:Color,mint:Color,gold:Color):
 for j in 2:
  var loc:=s-(TOSS if j==0 else SWITCH)*u
  var time:=ceili(charge_ready[local*2+j]-elapsed)
  var tint:=mint if j==0 else gold
  pad(loc,45*u,"active" if j==1 and launcher else "normal")
  if time>0:
   label(loc-Vector2.DOWN*10*u,str(time)+"s",int(19*u),white)
  elif kit[local]!=0:
   var shape:int=(kit[local]+2*j)%4
   if shape==0:stroke(loc,[-11,-9,1,-23,-3,-12,10,-12,-2,-1,2,-8,-11,-9],u,tint,2.4)
   if shape==1:stroke(loc,[-10,-19,0,-23,10,-19,9,-10,0,-3,-9,-10,-10,-19],u,tint,2.5)
   if shape==2:
    for a in 2:stroke(loc+Vector2.RIGHT*a*9*u,[-12,-21,-3,-13,-12,-5],u,tint,2.8)
   if shape==3:
    stroke(loc,[-10,-13,10,-13],u,tint,5.)
    stroke(loc,[0,-23,0,-3],u,tint,5.)
  elif j==0:
   stroke(loc,[-9,-16,-6,-20,6,-20,10,-16,10,-8,5,-4,-5,-4,-9,-8,-9,-16,-5,-20,4,-20,15,-17],u,tint,2.5)
   stroke(loc,[-6,-12,6,-12],u,tint,2.4)
  else:
   stroke(loc,[-10,-9,-4,-20,1,-24,8,-25,8,-18,3,-12,-10,-9],u,tint,2.7)
   stroke(loc,[-12,-4,-5,-9],u,tint,2.5)
  var what:String="步枪" if j==1 and launcher else Roles.ABILITIES[kit[local]][j]
  label(loc+Vector2.DOWN*13*u,what,int(17*u),Color("c7d3db") if time>0 else white)
func scale_speed192(i:int)->float:
 var fast:=1.44 if fast_until[i]>elapsed else 1.
 var freeze:=.66 if slowed_until[i]>elapsed else 1.
 return fast*freeze
func expose192(i:int):
 mask_until[i]=0.
 inv_until[i]=0.
 if kind=="host" and i!=local and i<human_count and multiplayer.get_peers().has(clients[i]):
  clear_mask192.rpc(i)
@rpc("authority","call_remote","unreliable",3)
func clear_mask192(i:int):
 mask_until[i]=0.;inv_until[i]=0.
func ability_input192(k:int):
 if kit[local]==0:
  if k==0:trigger_special190(0)
  else:select_launcher190(not launcher)
  return
 if not can_special190(k):return
 var dir:Vector3=-p.cam.global_basis.z
 if server():skill192(local,k,dir)
 else:
  charge_ready[local*2+k]=elapsed+Roles.span(kit[local],k)
  ask_skill192.rpc_id(1,k,dir)
@rpc("any_peer","call_remote","reliable")
func ask_skill192(k:int,dir:Vector3):
 if not started or finished or not server() or k<0 or k>1:return
 var id:=clients.find(multiplayer.get_remote_sender_id())
 if id<1 or id>=human_count or kit[id]==0 or not dir.is_finite() or not dir.is_normalized():return
 if not skill192(id,k,dir):charge_fix190.rpc_id(clients[id],k,charge_ready[id*2+k])
func feasible_wall192(i:int,dir:Vector3)->Vector3:
 var v:=Vector3(dir.x,0.,dir.z).normalized()
 if v.length_squared()<.85:return Vector3.INF
 var at:=positions[i]+v*2.62
 var floor_at:=grounded(at.x,at.z,at.y+1.,1.7)
 if not floor_at.is_finite():return Vector3.INF
 if not visible_line(positions[i]+EYE,floor_at+Vector3.UP*.986):return Vector3.INF
 var q:=PhysicsShapeQueryParameters3D.new()
 var b:=BoxShape3D.new()
 b.size=Vector3(2.29,1.84,.35) if absf(dir.z)>absf(dir.x) else Vector3(.35,1.84,2.29)
 q.shape=b;q.collision_mask=1
 q.transform=Transform3D(Basis.IDENTITY,floor_at+Vector3.UP*.952)
 if not world.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():return Vector3.INF
 for j in N:
  if hp[j]>0 and positions[j].distance_to(floor_at)<1.49:return Vector3.INF
 return floor_at-Vector3.UP*.085
func skill192(i:int,k:int,dir:Vector3)->bool:
 if not server() or not ongoing192() or hp[i]<=0 or kit[i]==0 or charge_ready[i*2+k]>elapsed:return false
 var kind_id:=kit[i]*2+k
 var base:=positions[i]+Vector3.UP
 var point:=base
 var target:=0
 if kind_id==10:
  point=feasible_wall192(i,dir)
  if not point.is_finite():
   if i==local:event_text="前方空间不足";event_until=elapsed+1.3
   return false
  target=int(absf(dir.z)>absf(dir.x))
 if kind_id==6 and hp[i]==Roles.HP[3] and shields[i]>=Roles.GUARD[3]:
  if i==local:event_text="生命和护盾已满";event_until=elapsed+1.3
  return false
 expose192(i)
 if kind=="host":fx_skill192.rpc(i,k,elapsed,point,target)
 fx_skill192(i,k,elapsed,point,target)
 if kind_id in [2,9,11]:
  var extent:float=6.3 if kind_id==2 else (8.5 if kind_id==9 else 7.1)
  disrupt192(point,extent*.76,i)
  var space:=world.get_world_3d().direct_space_state
  for j in N:
   if i==j or hp[j]<=0 or friendly(i,j) or inv_until[j]>elapsed:continue
   var other:=positions[j]+Vector3.UP
   var distance:=base.distance_to(other)
   if distance>extent or not field.visible(space,point,other):continue
   if kind_id==9:
    damage(j,mini(shields[j],72),i)
    slowed_until[j]=elapsed+1.6
   elif kind_id==11:
    damage(j,39,i);slowed_until[j]=elapsed+3.
   else:
    damage(j,51,i)
    var move:=(other-point).normalized()
    move.y=0.
    push_motion[j]=move*6.45
    if j==local:p.shove192=Vector2(move.x,move.z)*6.45
   if kind=="host":change_move192.rpc(j,slowed_until[j],push_motion[j])
 return true
@rpc("authority","call_remote","reliable")
func change_move192(i:int,chill:float,v:Vector3):
 if finished or not started:return
 slowed_until[i]=chill
 if i==local:p.shove192=Vector2(v.x,v.z)
@rpc("authority","call_remote","reliable")
func fx_skill192(i:int,k:int,time:float,where:Vector3,dir:int):
 if not started or finished:return
 ability_count+=1
 var id:=kit[i]*2+k
 charge_ready[i*2+k]=time+Roles.span(kit[i],k)
 var burst:=1.44
 var hue:=3
 match id:
  2:burst=6.3;hue=2
  3:
   shields[i]=mini(shields[i]+100,int(Roles.GUARD[1])+85)
   boost_until[i]=time+7.
  4:fast_until[i]=time+6.
  5:mask_until[i]=time+4.8
  6:recovering[i]=time+5.01
  7:turbo_until[i]=time+5.
  8:sweep_until[i]=time+6.
  9:burst=8.5;hue=0
  10:
   var pane_id:int=field.barrier(where,dir==1)
   barrier_out192[pane_id]=time+13.5
  11:burst=7.1;hue=0
 if i==local:
  event_text=Roles.ABILITIES[kit[i]][k]+"   已启用"
  event_until=elapsed+1.34
  if audio.local.has("switch"):audio.play("switch")
 if burst>2.:foley190("shock",where)
 debris.wave(where,burst,hue)
var barrier_out192:Dictionary={}
func disrupt192(at:Vector3,dist:float,who:int):
 var group:=PackedInt32Array()
 var state:=world.get_world_3d().direct_space_state
 for id in field.nearby(at,dist):
  var pt:=field.centres[id]
  var hit_box:=field.impact(state,at,(pt-at).normalized(),at.distance_to(pt),false)
  if not hit_box or hit_box.id==id or hit_box.point.distance_squared_to(pt)<.026:group.append(id)
 if not group.is_empty():
  broken_by_skill+=group.size()
  break_ids190(group,4,at,Vector3.UP,who)
func health192():
 for j:int in barrier_out192.keys():
  if elapsed>=barrier_out192[j]:
   if field.health[j]>0:break_ids190(PackedInt32Array([j]),4,field.centres[j],Vector3.UP,-1)
   barrier_out192.erase(j)
 for i in N:
  if format_id!=2 and respawn_at[i]>0. and elapsed>=respawn_at[i]:
   reset_seat192(i)
  if hp[i]<=0:continue
  var role:=kit[i]
  if recovering[i]>elapsed:
   hp[i]=mini(hp[i]+6,Roles.HP[role])
   shields[i]=mini(shields[i]+2,Roles.GUARD[role])
  if shields[i]>Roles.GUARD[role] and elapsed>boost_until[i]:
   shields[i]=maxi(shields[i]-8,Roles.GUARD[role])
  if elapsed-last_hurt[i]>(3.52 if role==2 else 5.44) and shields[i]<Roles.GUARD[role]:
   shields[i]=mini(shields[i]+(6 if role==5 else 4),Roles.GUARD[role])
  if elapsed-last_hurt[i]>9.6 and hp[i]<Roles.HP[role]:
   hp[i]=mini(hp[i]+2,Roles.HP[role])
func bot_skill192(i:int,target:int,within:float):
 if elapsed<4. or hp[i]<=0 or inv_until[i]>elapsed or randf()>.22:return
 var me:=kit[i]
 var hurt_now:bool=hp[i]<Roles.HP[me]*.72
 var want:=-1
 match me:
  0:
   if target!=-1 and within<32. and within>6.5:want=1 if within>11. else 0
  1:
   if hurt_now:want=1
   elif within<6.2:want=0
  2:
   if target<0 or within>15.:want=0
   elif hurt_now:want=1
  3:
   if hurt_now:want=0
   elif target!=-1:want=1
  4:
   if within<8.:want=1
   elif target!=-1:want=0
  5:
   if within<7.:want=1
   elif hurt_now and target!=-1:want=0
 if want<0 or charge_ready[i*2+want]>elapsed:return
 var dir:Vector3=(positions[target]-positions[i]).normalized() if target!=-1 else -Basis(Vector3.UP,facing[i]).z
 if me==0:submit190(i,want,dir)
 else:skill192(i,want,dir)


func match192(mid:Vector2,s:Vector2,u:float,mint:Color,gold:Color,white:Color):
 var t:=clock_label192()
 var timer:="%d:%02d"%[int(t/60.),t%60]
 panel(Vector2(mid.x,47*u),Vector2(442,54)*u,Color("0a202ed8"),11*u)
 var emphasis:=gold if t<46 else mint
 draw_line(Vector2(mid.x-207*u,20*u),Vector2(mid.x+219*u,20*u),emphasis,3*u)
 label(Vector2(mid.x-146*u,47*u),"第 %d 名"%rank[local],int(22*u),white)
 label(Vector2(mid.x,47*u),timer,int(30*u),emphasis)
 label(Vector2(mid.x+139*u,47*u),"%d 分"%scores[local],int(23*u),gold)
 panel(Vector2(mid.x,90*u),Vector2(326,31)*u,Color("112135ab"),7*u)
 label(Vector2(mid.x,89*u),"%s     击败 %d    助攻 %d"%[Roles.title(kit[local]),kills[local],assists[local]],int(18*u),white)
 draw_team192(mid,s,u)
 if format_id==3:beacon194.hud(mid,s,u)
 if next_round>0.:
  panel(mid,Vector2(446,171)*u,Color("0b2135f3"),16*u)
  label(mid-Vector2.DOWN*23*u,victory192(),int(33*u),gold)
  label(mid+Vector2.DOWN*31*u,"本回合结束   ·   %d"%ceili(maxf(.0,next_round-elapsed)),int(22*u),white)
  return
 if hp[local]<=0 and format_id==2:
  panel(Vector2(mid.x,s.y-66*u),Vector2(470,62)*u,Color("0e2334ee"),12*u)
  label(Vector2(mid.x,s.y-66*u),"观战队友 %02d    点击切换    ·    下局归队"%[watch+1],int(22*u),gold)
  return
 if hp[local]<=0 or waiting_for_respawn:
  draw_rect(Rect2(Vector2.ZERO,s),Color("10253969"))
  panel(mid,Vector2(436,167)*u,Color("0c2136ed"),17*u)
  var description:="正在重整"
  if last_source>=0:description="被 "+Roles.title(kit[last_source])+" 击败"
  if next_kit194[local]!=kit[local]:description+="   ·   接下来  "+Roles.title(next_kit194[local])
  label(mid-Vector2.DOWN*44*u,description,int(24*u),gold)
  label(mid+Vector2.DOWN*7*u,"%.1f 秒后重新加入"%maxf(0.,respawn_at[local]-elapsed),int(30*u),white)
  var v:=clampf((elapsed-respawn_at[local]+REJOIN)/REJOIN,0.,1.)
  draw_rect(Rect2(mid+Vector2(-141,48)*u,Vector2(282,5)*u),Color("244455"))
  draw_rect(Rect2(mid+Vector2(-141,48)*u,Vector2(282*v,5)*u),mint)
  return
 if elapsed<round_start:
  var launch_at:=mid-Vector2.DOWN*105.*u
  var count:=ceili(round_start-elapsed)
  panel(launch_at,Vector2(66.,72.)*u,Color("0a2539d9"),13.*u)
  label(launch_at,str(count),int(44*u),gold)
  var span:=1.-fposmod(round_start-elapsed,1.)
  draw_line(launch_at+Vector2(-26.,31.)*u,launch_at+Vector2(-26.+52.*span,31.)*u,gold,2.1*u,true)
 elif event_until>elapsed or feed_time>0.:
  var current_text:=event_text if event_until>elapsed else feed
  var face_size:=int((23 if event_until>elapsed else 21)*u)
  var notice:=mid+Vector2.DOWN*85*u
  var width:=text_font.get_string_size(current_text,HORIZONTAL_ALIGNMENT_LEFT,-1,face_size).x
  panel(notice,Vector2(width+33.*u,39.*u),Color("0c2235d9"),8.*u)
  label(notice,current_text,face_size,gold)
 var effects:=""
 if elapsed<inv_until[local]:effects="复活保护"
 elif elapsed<slowed_until[local]:effects="减速"
 elif elapsed<mask_until[local]:effects="隐身"
 elif elapsed<fast_until[local]:effects="疾行"
 elif elapsed<sweep_until[local]:effects="裂解"
 elif elapsed<recovering[local]:effects="恢复中"
 elif elapsed<turbo_until[local]:effects="超频"
 elif elapsed<boost_until[local]:effects="铁壁"
 if effects!="":label(Vector2(mid.x,s.y-103*u),effects,int(21*u),mint)
func draw_result192(mid:Vector2,u:float,white:Color,gold:Color):
 label(mid-Vector2.DOWN*266*u,victory192(),int(34*u),gold)
 var summary:="最高连击 %d     造成伤害 %d     破坏 %d"%[personal_best[local],inflicted[local],broken_by_local]
 if format_id==3:summary+="    ·    有效占领 %d 秒"%beacon194.seconds[local]
 label(mid-Vector2.DOWN*226*u,summary,int(19*u),Color("cce6ef"))
 rows193(mid,u,white,gold,Color("80f6dc"),false)
 if kind=="solo":
  for side in [-1,1]:
   var center:=mid+Vector2(side*149,252)*u
   panel(center,Vector2(250,60)*u,Color("126353") if side==1 else Color("35485b"),10*u)
   label(center,"再来一局" if side==1 else "返回首页",int(24*u),white)
 else:label(mid+Vector2.DOWN*252*u,"点击返回首页",int(24*u),white)


var board193:=false
var board_finger193:=-1
var board_start193:=0.
var tagged193:=-1
var tag_body193:=0
var tag_shield193:=0
var combo193:=0
var tag_break193:=false
var source_time193:=-1.
var source_dir193:=Vector3.ZERO
func scoreboard_input193(e:InputEvent,s:Vector2,u:float)->bool:
 if not started or finished or menu_open:return false
 if e is InputEventKey and e.keycode==KEY_TAB:
  if not e.echo:
   board193=e.pressed
   if board193:cancel_trigger193()
  return true
 if e is InputEventScreenTouch:
  if not e.pressed or e.canceled:
   if e.index==board_finger193:
    if e.canceled or elapsed-board_start193>.31:board193=false
    board_finger193=-1
    return true
   return false
  var spot:=Vector2(s.x-82.*u,51.*u)
  if board193:
   board193=false;board_finger193=-1
   return true
  if absf(spot.x-e.position.x)<73.*u and absf(spot.y-e.position.y)<49.*u:
   board_finger193=e.index
   board_start193=elapsed
   board193=true
   cancel_trigger193()
   return true
 if board193 and e is InputEventMouseButton and e.pressed and e.device!=-1:
  board193=false
  return true
 if e is InputEventScreenDrag and e.index==board_finger193:return true
 return false
func cancel_trigger193():
 firing=false;tapped=false;aiming=false;trigger=-1
func broadcast194(seq:int,stamp:int,point:Vector3,later:Vector3,state:int,mask:int,tally:PackedInt32Array,held:PackedInt32Array):
 if not later.is_finite():later=point
 zone194.rpc(seq,stamp,point,later,state,mask,tally,held)
@rpc("authority","call_remote","reliable")
func zone194(seq:int,stamp:int,point:Vector3,later:Vector3,state:int,mask:int,tally:PackedInt32Array,held:PackedInt32Array):
 if not started or finished or format_id!=3 or not beacon194:return
 if not point.is_finite() or tally.size()!=2 or held.size()!=N:return
 beacon194.update(seq,stamp,point,later,state,mask,tally,held)
func score193(mid:Vector2,s:Vector2,u:float,white:Color,gold:Color,mint:Color):
 panel(Vector2(s.x-82.*u,51.*u),Vector2(109.,46.)*u,Color("102438d7"),8.*u)
 label(Vector2(s.x-82.*u,51.*u),"战绩",int(21.*u),white)
 if not board193:return
 draw_rect(Rect2(Vector2.ZERO,s),Color("06101b65"))
 panel(mid,Vector2(1060.,588.)*u,Color("0c2034f6"),21.*u)
 var sec:=clock_label192()
 label(mid+Vector2(-400,-243)*u,FORMATS[format_id],int(33.*u),gold)
 label(mid+Vector2(0,-243)*u,("%d:%02d"%[int(sec/60.),sec%60]),int(34.*u),white)
 label(mid+Vector2(395,-242)*u,"本局第 %d 名"%rank[local],int(23.*u),mint)
 rows193(mid,u,white,gold,mint,true)
 label(mid+Vector2.DOWN*243*u,"对局继续中    ·    点击关闭",int(20.*u),Color("a4bcc7"))
func rows193(mid:Vector2,u:float,white:Color,gold:Color,mint:Color,live:bool):
 var order:Array=[[],[]]
 for i:int in leaders:
  var col:=int(rank[i]>8) if format_id==0 else int(not friendly(local,i))
  order[col].append(i)
 for col in 2:
  var cx:=mid+Vector2.RIGHT*(col*503.-251.5)*u
  var hue:=Color("b6d3df") if format_id==0 else (mint if col==0 else Color("ffac7c"))
  var team:="角色" if format_id==0 else ("我方" if col==0 else "对方")
  var slots:=[-216.,-113.,-9.,60.,129.,206.]
  for j in 6:
   var head:String=["排名",team,"击败","阵亡","助攻","得分"][j]
   label(cx+Vector2(slots[j],-180.)*u,head,int(18*u),hue)
  for k in order[col].size():
   var i:int=order[col][k]
   var row:Vector2=cx+Vector2.DOWN*(k*43.-138.)*u
   var box:=Rect2(row-Vector2(246.,19.)*u,Vector2(492.,38.)*u)
   draw_rect(box,Color("18675e") if i==local else Color("ffffff10") if k%2==0 else Color("ffffff05"))
   draw_rect(Rect2(box.position,Vector2(3.5*u,box.size.y)),hue)
   var who:=Roles.title(kit[i])+(" · 你" if i==local else (" · %02d"%(i+1) if i<human_count else "  %02d"%(i+1)))
   var shade:=gold if rank[i]==1 else white
   if live and hp[i]<=0:shade=Color("869fb0")
   for j in 6:
    var cell:String=["%02d"%rank[i],who,str(kills[i]),str(deaths[i]),str(assists[i]),str(scores[i])][j]
    label(row+Vector2.RIGHT*slots[j]*u,cell,int(19*u),shade)
@rpc("authority","call_remote","unreliable",3)
func side193(dir:Vector3):
 if finished or not started or not dir.is_finite():return
 source_time193=elapsed
 source_dir193=dir
func feedback193(mid:Vector2,u:float):
 var age:=elapsed-recent_at
 if tagged193>=0 and tag_body193>0 and age<.89:
  var fade:=clampf((.89-age)*3.,0.,1.)
  var pos:=mid+Vector2.UP*91.*u
  var bar:=Vector2(145.,7.)*u
  var xy:=pos-bar*.5
  panel(pos-Vector2.DOWN*13.*u,Vector2(177,54)*u,Color(.031,.089,.154,.73*fade),7.*u)
  draw_rect(Rect2(xy,bar),Color(.13,.19,.24,.95*fade))
  var body:float=tag_body193/float(Roles.HP[kit[tagged193]])
  var guard:=clampf(tag_shield193/float(Roles.GUARD[kit[tagged193]]),0.,1.)
  draw_rect(Rect2(xy,Vector2(body*bar.x,bar.y)),Color(1.,.7,.36,fade))
  if guard>0.:
   draw_rect(Rect2(xy+Vector2.DOWN*9.4*u,Vector2(bar.x*guard,3.8*u)),Color(.4,.83,1.,fade))
  label(pos+Vector2(-41,-18)*u,"破盾" if tag_break193 else Roles.title(kit[tagged193]),int(17*u),Color(.89,.96,1.,fade))
  label(pos+Vector2(47.,-18.-3.*maxf(0.,1.-age*6.))*u,"−%d"%combo193,int(19*u),Color(1.,.86,.55,fade))
 if source_time193>=0. and elapsed-source_time193<.62 and source_dir193.length_squared()>.03:
  var view:=source_dir193.rotated(Vector3.UP,-p.yaw)
  var a:=atan2(view.z,view.x)
  var fade:=clampf((.62-elapsed+source_time193)*2.2,0.,1.)
  draw_arc(mid,132.*u,a-.38,a+.38,21,Color(.25,.051,.026,.39*fade),10.*u,true)
  draw_arc(mid,132.*u,a-.38,a+.38,21,Color(1.,.33,.19,.91*fade),5.8*u,true)

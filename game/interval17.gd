extends Node3D
# Independent ambient events. No saved state or prerequisite; leaving the
# area or opening the menu fades the local event without locking movement.
var host:Node
var g:Node3D
var rails:Array=[]
var phase:=""
var in_view:=true
var last_hub:=-1
var clock:=0.
var next_scan:=0.
var active:=-1
var pulse:=0.
var occupied:=-1
var stage:=0
var edge:=0
var last_pos:=Vector3.ZERO
var light:OmniLight3D
var sound:AudioStreamPlayer3D
var neutral:StandardMaterial3D
var lamp_dark:StandardMaterial3D
var lamp_tinted:StandardMaterial3D
var lamp_bright:StandardMaterial3D
var seen:=0

func ink(col:String,em:float)->StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.albedo_color=Color(col)
 m.roughness=.68
 m.metallic_specular=.14
 m.emission_enabled=em>0.
 m.emission=Color(col)
 m.emission_energy_multiplier=em
 return m
func install(outer:Node)->void:
 host=outer
 g=host.g
 name="Intervals17"
 neutral=ink("6e7779",0.)
 lamp_dark=ink("737b7d",0.)
 lamp_tinted=ink("ffe7b4",.48)
 lamp_bright=ink("ffeecc",1.33)
 light=host.ui.world.bulb(Vector3.ZERO,"ffc87b",4.06,0.)
 light.reparent(self)
 light.hide()
 light.name="LocalAfterlight"
 sound=AudioStreamPlayer3D.new()
 sound.name="AcrossTheCourtyard"
 sound.unit_size=5.81
 sound.max_distance=44.
 sound.attenuation_filter_cutoff_hz=5400.
 sound.attenuation_filter_db=-15.
 add_child(sound)
 var cover:=BoxMesh.new()
 cover.size=Vector3(.86,.053,.102)
 cover.material=neutral
 var lens:=BoxMesh.new()
 lens.size=Vector3(.802,.027,.061)
 for item:Dictionary in g.site14.scene_data.bridges:
  var row:Array=[]
  for k in 4:
   var near_z:=float(item.z0)
   var far_z:=float(item.z1)
   var low:int=2 if int(item.level)==2 else 5
   var z:=lerpf(near_z,far_z,.083+.275*k)
   # Ceiling beams carry the housings. Each lens is a separately
   # switchable shared mesh, never a permanent dynamic point light.
   var lamp:=MeshInstance3D.new()
   lamp.mesh=cover
   lamp.position=Vector3(item.x,float(item.floor_y)+(3.111 if low==2 else 2.928),z)
   lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   lamp.visibility_range_end=34.
   add_child(lamp)
   var face:=MeshInstance3D.new()
   face.mesh=lens
   face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   face.visibility_range_end=38.
   lamp.add_child(face)
   face.position.y=-.037
   row.append(face)
  rails.append(row)
 changed()
func relight()->void:
 if phase.is_empty():return
 for j in rails.size():
  for k in 4:
   var face:MeshInstance3D=rails[j][k]
   var glow:bool=phase=="dusk" or phase=="night" and j<2 or phase=="after_study" and k==3
   face.material_override=lamp_tinted if glow else lamp_dark
func changed()->void:
 phase=host.phase
 clock=0.
 last_hub=-1
 seen=0
 relocated()
func silent_resume(p:Vector3)->void:
 relocated()
 if phase=="after_study":occupied=crossing(p)
func relocated(preserve:bool=false)->void:
 last_pos=g.player.global_position
 active=-1
 next_scan=0.
 stage=-1
 if not preserve:occupied=-1
 light.hide()
 light.light_energy=0.
 sound.stop()
 relight()
func _notification(what:int)->void:
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  in_view=false
  if is_instance_valid(host):relocated(true)
 if what==NOTIFICATION_APPLICATION_FOCUS_IN:in_view=true
func voice(key:String,point:Vector3,words:String,gain:float)->void:
 if host.ui.modal:return
 if host.time_left<.28:host.say(words,2.69)
 if host.ui.volume<1:return
 sound.stop()
 sound.stream=host.ui.world.SOUNDS[key]
 sound.position=point
 sound.volume_db=gain-(5. if host.ui.volume==1 else 0.)
 sound.play()
func crossing(p:Vector3,on_deck:bool=false)->int:
 for j in rails.size():
  var b:Dictionary=g.site14.scene_data.bridges[j]
  if absf(p.x-float(b.x))>1.925 or absf(p.y-float(b.floor_y))>(1.34 if on_deck else .68):continue
  if p.z<float(b.z0)+.1 or p.z>float(b.z1)-.1:continue
  return j
 return -1
func spot(p:Vector3)->int:
 var pts:=[Vector2(204,-51),Vector2(151,-22),Vector2(99,8)]
 for j in 3:
  if absf(p.x-pts[j].x)<40.3 and absf(p.z-pts[j].y+8.72)<1.87 and p.y<23.:return j
 return -1
func _process(dt:float)->void:
 if not is_instance_valid(g) or not in_view:return
 if host.ui.modal or g.player.locked or int(host.ui.volume)==0 and sound.playing:
  if active>=0 or sound.playing:relocated(true)
  return
 clock+=dt
 var p:Vector3=g.player.global_position
 if active>=0:
  if g.player.flying or crossing(p,true)!=active:
   relocated()
   return
  pulse+=dt
  var n:=mini(4,int(pulse/.717))
  if n!=stage:
   stage=n
   relight()
   if n<4:
    var k:=n if edge==0 else 3-n
    var face:MeshInstance3D=rails[active][k]
    face.material_override=lamp_bright
    light.position=face.global_position-Vector3.UP*.36
    light.show()
    if n==0:voice("buzz",light.position,"［头顶的灯管轻轻响了一声］",-12.)
    if n==3:voice("break",light.position-Vector3.UP*1.4,"［另一头传来半声下课铃］",-7.)
   else:light.hide()
  if n<4:light.light_energy=.18+1.07*sin(fmod(pulse,.717)/.717*PI)
  if pulse>=4.36:
   relocated(true)
  return
 next_scan-=dt
 if next_scan>0.:return
 next_scan=.157
 if g.player.flying or g.player.landing or not g.player.is_on_floor():return
 if phase=="after_study":
  var rail:=crossing(p)
  if rail<0:
   occupied=-1
  elif rail!=occupied:
   var data:Dictionary=g.site14.scene_data.bridges[rail]
   edge=0 if (p.z-data.z0)<(data.z1-p.z) else 1
   occupied=rail
   stage=-1
   active=rail
   pulse=.0
   seen+=1
  return
 var hub:=spot(p)
 if hub==last_hub or clock<1.45:return
 last_hub=hub
 if hub<0 or (seen&(1<<hub)):return
 if phase=="night" and hub!=0:return
 if phase=="dusk" and hub==0:
  voice("midday",Vector3(p.x-8.4,p.y+1.56,p.z+2.21),"［楼下有人在收饭盒］",-9.)
  seen|=1<<hub
  return
 seen|=1<<hub
 var at:=Vector3(p.x+8.14,p.y+2.59,p.z+1.61)
 if phase=="morning":voice("bell",at,"［走廊远处响起预备铃］",-7.6)
 if phase=="day":voice("midday",at,"［楼下有几声餐盘碰撞］",-8.)
 if phase=="afternoon":voice("chalk",at,"［隔壁有粉笔落在黑板上的声音］",-5.9)
 if phase=="dusk":voice("chair",at,"［教室里，最后一把椅子推回去了］",-7.2)
 if phase=="night":voice("fold",at,"［隔壁教室传来很轻的翻页声］",-4.9)

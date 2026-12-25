extends Node
# Shared by both modes. Sample ceiling height sparingly, use foot travel rather than input.
const Sound=preload("res://sound192.gd")
const AIR=preload("res://assets/foley16/breeze16.wav")
const SOLE=[preload("res://assets/foley16/sole016.wav"),preload("res://assets/foley16/sole116.wav")]
const TILE=[preload("res://assets/foley16/tile016.wav"),preload("res://assets/foley16/tile116.wav")]
var wind:AudioStreamPlayer
var land:AudioStreamPlayer
var voices:Array[AudioStreamPlayer]=[]
var p:CharacterBody3D
var inside:=false
var next_test:=0.
var distance:=0.
var last:=Vector3.INF
var air_t:=0.
var prev:=0.
var foot:=0
var steps:=0
var landings:=0
var gain:=0.
func _ready():
 name="Weather192"
 p=get_parent().player
 var breeze:AudioStreamWAV=AIR.duplicate()
 breeze.loop_mode=AudioStreamWAV.LOOP_FORWARD
 breeze.loop_end=breeze.get_length()*breeze.mix_rate
 wind=Sound.clip(self,breeze,-60.)
 wind.play()
 for i in 4:voices.append(Sound.clip(self,SOLE[i%2] if i<2 else TILE[i%2],-16.5))
 land=Sound.clip(self,Sound.bank().get("land"),-16.)
func _physics_process(dt:float):
 if not is_instance_valid(p) or not p.cam.current:return
 var here:=p.global_position
 var dist:=here.distance_to(last)
 last=here
 next_test-=dt
 if next_test<=0. or dist>2.:
  next_test=.43
  var eye:Vector3=p.cam.global_position
  var overhead:=PhysicsRayQueryParameters3D.create(eye,eye+Vector3.UP*8.,1,[p.get_rid()])
  inside=not p.get_world_3d().direct_space_state.intersect_ray(overhead).is_empty()
 var fly:bool=p.flying
 gain=move_toward(gain,.041 if inside else (.22 if fly else .14),dt*.22)
 wind.volume_db=linear_to_db(maxf(gain,.0001))
 if p.locked or fly or dist>2.:
  distance=0.
  prev=0.
  air_t=0.
  return
 if not p.is_on_floor():
  air_t+=dt
  prev=minf(prev,p.velocity.y)
  return
 if air_t>.16 and prev< -1.2:
  land.volume_db=-20.+minf(7.,-prev*.62)
  land.pitch_scale=1.04 if inside else .94
  land.play()
  distance=-.37
  landings+=1
 air_t=0.
 prev=0.
 var pace:=Vector2(p.velocity.x,p.velocity.z).length()
 if pace<.26:return
 distance+=minf(pace*dt,dist)
 var span:=.96+minf(pace*.08,.5)
 if distance<span:return
 distance=fmod(distance,span)
 foot=1-foot
 var v:=voices[foot+(2 if inside else 0)]
 v.volume_db=-21.+minf(pace,6.)
 v.pitch_scale=.945+.041*foot+.012*pace+.042*sin(steps*1.91)
 v.play()
 steps+=1
func _exit_tree():
 if wind:wind.stop()
 if land:land.stop()
 for v in voices:v.stop()

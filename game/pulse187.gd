extends Node
const Sound=preload("res://sound192.gd")
const VOLUME:={"pulse":-9.5,"rack":-13.,"lock":-14.,"tag":-16.,"out":-12.,"win":-10.,"hurt":-15.,"low":-16.,"top":-12.,"launch":-9.5,"lob":-11.,"start":-13.,"switch":-15.,"ring":-15.,"land":-17.}
const DEPTH:={"pulse":-15.,"glass":-12.,"wood":-13.,"snap":-11.5,"rattle":-12.5,"shock":-10.,"launch":-14.,"lob":-16.,"ping":-18.}
var local:Dictionary={}
var spatial:Array[AudioStreamPlayer3D]=[]
var played:Dictionary={}
var iteration:int=0
var next:=0
var gen:=RandomNumberGenerator.new()
var last:Dictionary={}
func _ready():
 gen.seed=4361
 Sound.headroom()
 var bank:=Sound.bank()
 for key in bank:
  local[key]=Sound.clip(self,bank[key],VOLUME.get(key,-15.),4 if key=="pulse" else 2)
 for i in 12:
  var v:=AudioStreamPlayer3D.new()
  v.max_distance=76.
  v.max_db=0.
  v.unit_size=7.
  v.panning_strength=1.08
  v.attenuation_filter_cutoff_hz=6600.
  v.attenuation_filter_db=-14.
  add_child(v)
  spatial.append(v)
func allowed(key:String,interval:int)->bool:
 var frame:=Engine.get_physics_frames()
 if frame-int(last.get(key,-1000))<interval:return false
 last[key]=frame
 return true
func play(key:String):
 if not local.has(key):return
 if not allowed(key,6 if key=="hurt" else 2):return
 var voice:AudioStreamPlayer=local[key]
 if key in ["pulse","rack","lock","hurt","lob","launch","land"]:voice.pitch_scale=gen.randf_range(.966,1.035)
 voice.play()
 played[key]=played.get(key,0)+1
func _exit_tree():
 for voice in local.values():voice.stop()
 for v in spatial:v.stop()
func distant(at:Vector3):
 effect("pulse",at)
func effect(key:String,at:Vector3):
 if not local.has(key) or not is_inside_tree():return
 var listener:=get_viewport().get_camera_3d()
 if listener==null:return
 var dist2:=listener.global_position.distance_squared_to(at)
 var radius:=74. if key in ["pulse","launch","shock"] else 38.
 if dist2>radius*radius or not allowed("fx"+key+("near" if dist2<220. else "far"),2 if key=="pulse" else 4):return
 var voice:=spatial[next]
 next=(next+1)%spatial.size()
 voice.stop()
 voice.global_position=at
 voice.stream=local[key].stream
 voice.pitch_scale=gen.randf_range(.937,1.069)
 voice.max_distance=radius
 voice.volume_db=DEPTH.get(key,-16.)
 voice.play()
 played[key]=played.get(key,0)+1


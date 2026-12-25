extends Node3D
# One casually borrowed racket. No scores, time gates, carried object,
# saved activity or separate mode. Leaving the platform puts it back.
var g:Node3D
var day:Node
var ui:Node
var centre:float=122.
var floor_y:float=7.98
var entry:float=-28.26
var end:float=-4.79
var parked:Node3D
var show:Node3D
var bat:MeshInstance3D
var shuttle:MeshInstance3D
var st:SurfaceTool
var brush:StandardMaterial3D
var hit_sound:AudioStreamWAV
var soft_sound:AudioStreamWAV
var phase:=""
var blocked:=false
var elapsed:=0.
var play_time:=-1.
var stroke_age:=5.
var arc:=0.
var offset:=0.
var hand_tilt:=0.
var pending_hit:=false
var near_foot:=false

func piece(a:Vector3,b:Vector3,c:Vector3,m:Color)->void:
 var n:=(b-a).cross(c-a).normalized()
 for v in [a,c,b]:
  st.set_color(m)
  st.set_normal(n)
  st.add_vertex(v)
func tube(a:Vector3,b:Vector3,ra:float,rb:float,col:Color,segments:int=5)->void:
 var w:=(b-a).normalized()
 var x:=w.cross(Vector3.UP if absf(w.y)<.93 else Vector3.RIGHT).normalized()
 var y:=w.cross(x)
 for i in segments:
  var t:=TAU*float(i)/float(segments)
  var v:=t+TAU/float(segments)
  var d0:=x*cos(t)+y*sin(t)
  var d1:=x*cos(v)+y*sin(v)
  piece(a+ra*d0,a+ra*d1,b+rb*d1,col)
  piece(a+ra*d0,b+rb*d1,b+rb*d0,col)
func model(cup:bool)->ArrayMesh:
 st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var white:=Color("f2eeda").srgb_to_linear()
 var trim:=Color("42515d").srgb_to_linear()
 var ink:=Color("32344d").srgb_to_linear()
 if cup:
  tube(Vector3(0,.0002,0),Vector3(0,.013,0),.005,.013,white,9)
  tube(Vector3(0,.013,0),Vector3(0,.026,0),.013,.013,white,9)
  tube(Vector3(0,.021,0),Vector3(0,.025,0),.0137,.0137,trim,9)
  for i in 14:
   var a:=TAU*float(i)/14.
   var outer:=Vector3(cos(a),0.,sin(a))
   var across:=outer.cross(Vector3.UP)
   var base:=outer*.011+Vector3.UP*.025
   var tip:=outer*.032+Vector3.UP*.079
   var bulge:=outer*.028+Vector3.UP*.066
   var col:=white if i%3 else Color("d5d3c2").srgb_to_linear()
   piece(base,bulge+across*.007,tip+across*.004,col)
   piece(base,tip+across*.004,tip-across*.005,col)
   piece(base,tip-across*.005,bulge-across*.006,col)
   tube(base,bulge,.0013,.0008,white,3)
 else:
  for i in 40:
   var a:=TAU*i/40.
   var b:=a+TAU/40.
   var color:=Color("a12d33").srgb_to_linear() if i in [4,5,6,14,15,16] else ink
   tube(Vector3(.108*cos(a),0,.142*sin(a)),Vector3(.108*cos(b),0,.142*sin(b)),.0049,.00492,color,5)
  for k in range(-8,9):
   var rx:=float(k)/8.7
   var oh:=sqrt(1.-rx*rx)
   tube(Vector3(.108*rx,0,-.142*oh),Vector3(.108*rx,0,.142*oh),.00083,.00083,white,3)
   tube(Vector3(-.108*oh,.0007,.142*rx),Vector3(.108*oh,.0007,.142*rx),.00082,.00082,white,3)
  tube(Vector3(0.,0.,.135),Vector3(.002,0.,.364),.0041,.0043,trim,8)
  tube(Vector3(0.,0.,.352),Vector3(0.,0.,.393),.0064,.015,ink,8)
  tube(Vector3(0.,0.,.39),Vector3(0.,0.,.542),.014,.0154,Color("935f39").srgb_to_linear(),8)
  tube(Vector3(0.,0.,.533),Vector3(0.,0.,.547),.0173,.0175,ink,8)
  for k in 13:tube(Vector3(0.,0.,.394+k*.0106),Vector3(0.,0.,.3957+k*.0106),.01549,.01545,trim,7)
 st.index()
 var mesh:=st.commit()
 st=null
 return mesh
func item(host:Node3D,m:ArrayMesh,p:Vector3)->MeshInstance3D:
 var q:=MeshInstance3D.new()
 q.mesh=m
 q.material_override=brush
 q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 q.visibility_range_end=25.
 q.visibility_range_end_margin=1.4
 q.position=p
 host.add_child(q)
 return q
func touch_sound(tap:bool)->AudioStreamWAV:
 # Short cork transient + woven string resonance, authored procedurally.
 var wave:=AudioStreamWAV.new()
 wave.format=AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate=24000
 var frames:=3152
 var buf:=PackedByteArray()
 buf.resize(frames*2)
 var r:=RandomNumberGenerator.new()
 r.seed=612264
 var prior:=0.
 for j in frames:
  var t:=float(j)/24000.
  var k:=r.randf_range(-1.,1.)
  var hiss:=(k-prior)*.232*exp(-225.*t)
  prior=k
  var q:=(sin(TAU*t*(547.-38.*t))*.18+sin(TAU*t*2807.)*.107)*exp(-64.*t)
  if not tap:q=sin(TAU*t*147.)*.2*exp(-56.*t)
  var amp:=(q+hiss)*clampf(t*1500.,0.,1.)*clampf((.13-t)*105.,0.,1.)
  buf.encode_s16(j*2,roundi(amp*28000.))
 wave.data=buf
 return wave
func install(game:Node3D)->void:
 g=game
 day=g.day16
 ui=g.dusk
 var ready17:=false
 for row:Dictionary in g.site14.scene_data.wells17:
  if row.kind=="terrace":
   entry=row.lip
   end=row.visible_end
   floor_y=row.height
   centre=row.axis
   ready17=true
   break
 if not ready17:
  push_error("Missing intended activity deck")
  return
 brush=StandardMaterial3D.new()
 brush.vertex_color_use_as_albedo=true
 brush.cull_mode=BaseMaterial3D.CULL_DISABLED
 brush.roughness=.74
 parked=Node3D.new()
 parked.name="ByTheDrain"
 parked.position=Vector3(centre-3.57,floor_y+.022,entry+1.87)
 add_child(parked)
 var rim:=model(false)
 var cork:=model(true)
 var a:=item(parked,rim,Vector3.ZERO)
 a.rotation.y=.42
 var b:=item(parked,cork,Vector3(.18,-.014,.09))
 b.rotation.z=-.106
 show=Node3D.new()
 show.name="CasualPractice"
 add_child(show)
 bat=item(show,rim,Vector3.ZERO)
 shuttle=item(show,cork,Vector3.ZERO)
 hit_sound=touch_sound(true)
 soft_sound=touch_sound(false)
 put_down()
func set_phase(value:String)->void:
 phase=value
func set_suspended(value:bool)->void:
 blocked=value
 if is_instance_valid(show):show.visible=not value and play_time>=0.
func before_travel()->void:put_down()
func put_down()->void:
 play_time=-1.
 pending_hit=false
 stroke_age=5.
 if is_instance_valid(show):show.hide()
 if is_instance_valid(parked):parked.show()
 set_process(false)
func inside(p:Vector3)->bool:
 return absf(p.y-floor_y)<1.23 and absf(p.x-centre)<3.477 and p.z>entry+.93 and p.z<end-.93
func prompt(p:Vector3)->String:
 if blocked or not inside(p) or not is_instance_valid(show):return ""
 if play_time<0.:
  if p.z>entry+7.21 or p.z<entry+1.11:return ""
  return "试试颠球"
 return "轻颠一下"
func interact()->void:
 if blocked or prompt(g.player.global_position).is_empty() or g.player.flying:return
 if play_time<0.:
  parked.hide()
  show.show()
  set_process(true)
  elapsed=0.
  strike(true)
  pose()
 elif stroke_age>.27:
  if play_time>arc-.13:strike(false)
  else:pending_hit=true
func strike(first:bool)->void:
 stroke_age=0.
 pending_hit=false
 near_foot=false
 play_time=0.
 arc=.617 if first else .613+sin(3.37*elapsed)*.068
 hand_tilt=sin(1.76*elapsed)
 offset=.053*hand_tilt
 day.sound(hit_sound,g.player.global_position+Vector3.UP*1.21,"［羽毛球落在拍线上］" if first else "",1.46,-3.6)
func pose()->void:
 var cam:Camera3D=g.player.cam
 show.global_transform=cam.global_transform
 var t:=clampf(play_time/arc,0.,1.)
 var amount:=sin(clampf(stroke_age/.193,0.,1.)*PI)
 var x:=.161+.033*sin(elapsed*1.54)
 bat.position=Vector3(x,-.262+amount*.095+.008*sin(elapsed*1.93),-.659)
 bat.rotation=Vector3(.075+.28*amount,.475+.08*hand_tilt,.026+offset)
 var loft:=1.95*t*(1.-t)
 shuttle.position=Vector3(x+offset*sin(t*PI),bat.position.y+.007+loft,-.661-.083*sin(PI*t))
 shuttle.rotation=Vector3(.065+.393*sin(t*PI),elapsed*4.,offset+sin(t*TAU)*.123)
func _process(dt:float)->void:
 if blocked or ui.modal:return
 if g.player.flying or g.player.locked or not inside(g.player.global_position):
  put_down()
  return
 elapsed+=dt
 play_time+=dt
 stroke_age+=dt
 if play_time>=arc:
  if pending_hit:strike(false)
  elif not near_foot:
   near_foot=true
   day.sound(soft_sound,g.player.global_position+Vector3.UP*1.236,"",.8,-7.)
 if play_time>arc+3.08:
  put_down()
  return
 pose()

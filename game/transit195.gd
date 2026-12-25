extends RefCounted
# Transient visual state only. One shell batch and one fleck batch for all actors.
const LIMIT:=8
const CHIPS:=15
const CRACK:=0
const OUT:=1
const IN:=2
var rings:=MultiMesh.new()
var bits:=MultiMesh.new()
var host
var waves:Array=[]
var serial:=0
var emitted:=PackedInt32Array([0,0,0])
func batch(mesh:PrimitiveMesh,shader:Shader,pool:MultiMesh,size:int):
 var screen:=ShaderMaterial.new()
 screen.shader=shader
 mesh.material=screen
 pool.transform_format=MultiMesh.TRANSFORM_3D
 pool.use_custom_data=true
 pool.mesh=mesh
 pool.instance_count=size
 pool.visible_instance_count=0
 var batch_node:=MultiMeshInstance3D.new()
 batch_node.name="Transit195" if pool==rings else "Dust195"
 batch_node.multimesh=pool
 batch_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 host.arena.add_child(batch_node)
func setup(h):
 host=h
 var shield:=SphereMesh.new()
 shield.radius=1.;shield.height=2.;shield.radial_segments=14;shield.rings=8
 batch(shield,preload("res://phase195.gdshader"),rings,LIMIT)
 batch(BoxMesh.new(),preload("res://flakes195.gdshader"),bits,LIMIT*CHIPS)
func clear():
 waves.clear()
 rings.visible_instance_count=0
 bits.visible_instance_count=0
func emit(i:int,kind:int):
 if i==host.local or not host.started or host.finished:return
 var loc:Vector3=host.positions[i]+Vector3.UP*.94
 var eye:Camera3D=host.get_viewport().get_camera_3d()
 if eye==null or eye.global_position.distance_squared_to(loc)>2704. or eye.is_position_behind(loc):return
 if host.mask_until[i]>host.elapsed and not host.friendly(i,host.local):return
 var colour:=Color("7bf4ff")
 if kind!=CRACK:
  if host.format_id==0:colour=host.Roles.glow(host.kit[i])
  else:colour=Color("43f3cd") if host.friendly(i,host.local) else Color("ff8153")
 for j in range(waves.size()-1,-1,-1):
  if waves[j][0]==i:waves.remove_at(j)
 if waves.size()>=LIMIT:waves.pop_front()
 emitted[kind]+=1
 serial+=1
 waves.append([i,kind,loc,float(host.elapsed),colour,.69*serial])
func draw_tick():
 if waves.is_empty():return
 var n:=0
 var count:=0
 for j in range(waves.size()-1,-1,-1):
  var record:Array=waves[j]
  var kind:int=record[1]
  var duration:float=[.36,.66,.62][kind]
  var age:float=(host.elapsed-record[3])/duration
  if age>=1.:
   waves.remove_at(j)
   continue
  age=clampf(age,0.,.998)
  var centre:Vector3=record[2]
  var hue:Color=record[4]
  var phase:float=record[5]
  var radius:=.71+.53*(1.-(1.-age)*(1.-age))
  if kind==OUT:radius=.67+.247*sin(PI*age)-.34*age
  if kind==IN:
   centre=host.previous189[record[0]]+Vector3.UP*.94
   radius=.725+.21*(1.-age)
  var dims:=Vector3(radius,.855+.104*sin(PI*age),radius)
  var shape:=Transform3D(Basis.from_scale(dims),centre)
  rings.set_instance_transform(n,shape)
  rings.set_instance_custom_data(n,Color(hue,(float(kind)+.011+.978*age)/3.))
  n+=1
  var total:=CHIPS if kind==OUT else 9
  for piece in total:
   var unit:=float(piece)/float(total)
   var theta:=phase+piece*2.39996
   var outward:=Vector3(cos(theta),0.,sin(theta))
   var aim:=sin(phase+piece*12.713)
   var point:=centre+outward*(.61+.558*age)
   var size:=(.067+.029*unit)*(1.-smoothstep(.35,1.,age))
   if kind==IN:
    point=centre+outward*(.68-.304*age)+Vector3.UP*(-.73+1.45*age+.093*aim)
   elif kind==OUT:
    point=centre+outward*(.21+age*(.52+.36*unit))
    point.y+=aim*.412+age*(1.31+.21*aim)-1.339*age*age
   else:
    point.y+=aim*.518+.73*age-.87*age*age
    size*=.7
   var axes:=Basis(Vector3.UP,theta+age*5.)*Basis(Vector3.RIGHT,aim+age*7.)
   bits.set_instance_transform(count,Transform3D(axes.scaled_local(Vector3(size*.55,size*1.48,size*.76)),point))
   bits.set_instance_custom_data(count,Color(hue,1.-age))
   count+=1
 rings.visible_instance_count=n
 bits.visible_instance_count=count

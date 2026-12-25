extends RefCounted
# Retain collision spaces and instance positions from the previous playable level.
var models:Array[ArrayMesh]=[]
var seats:Array[Vector3]=[]
var backs:Dictionary={}
var tables:Array[Vector3]=[]
var rings:Array[Vector3]=[]
var courts:Array[Vector3]=[]
var lines:=0
var ready:=false
var grouped:Dictionary={}
func prepare(_owner):
 var f:=FileAccess.open("res://assets/joinery193.bin",FileAccess.READ)
 if not f or f.get_32()!=193 or f.get_32()!=3:return
 var paint:=ShaderMaterial.new()
 paint.shader=preload("res://joinery193.gdshader")
 for i in 3:
  var model:ArrayMesh=preload("res://buffers194.gd").read_mesh(f,paint)
  if not model:return
  # Carry the baked pigments through independent UV channels, immune to instance tint.
  var a:=model.surface_get_arrays(0)
  var c:PackedColorArray=a[Mesh.ARRAY_COLOR]
  var rg:=PackedVector2Array()
  var ba:=PackedVector2Array()
  for v in c:
   rg.append(Vector2(v.r,v.g));ba.append(Vector2(v.b,v.a))
  a[Mesh.ARRAY_TEX_UV]=rg
  a[Mesh.ARRAY_TEX_UV2]=ba
  a[Mesh.ARRAY_COLOR]=null
  var repacked:=ArrayMesh.new()
  repacked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
  repacked.surface_set_material(0,paint)
  models.append(repacked)
 ready=true
func adapt(i:int,raw:PackedFloat32Array)->PackedFloat32Array:
 if not ready or i<261 or i>293:return raw
 var skip:=0
 var out:=PackedFloat32Array()
 for j in range(0,raw.size(),20):
  var a:=Vector3(raw[j+3],raw[j+7],raw[j+11])
  var s:=Vector3(raw[j],raw[j+5],raw[j+10])
  if a.x<67. or a.x>111. or a.z> -105. or a.z< -152.:continue
  if a.y>4.98 and a.y<5.85:
   if s.distance_squared_to(Vector3(.46,.058,.437))<.00001:
    seats.append(a)
   elif s.distance_squared_to(Vector3(.456,.36,.063))<.00001:
    backs[Vector2i(roundi(a.x*100.),roundi(a.z*100.))]=a.z
   elif s.distance_squared_to(Vector3(2.66,.079,1.02))<.00001:tables.append(a)
   elif not (s.distance_squared_to(Vector3(.049,.44,.36))<.00001 or s.distance_squared_to(Vector3(.096,.74,.096))<.00001 or s.distance_squared_to(Vector3(2.676,.044,1.032))<.00001):continue
  elif a.y>9.89 and a.y<14.:
   if s.distance_squared_to(Vector3(28.,.05,15.))<.0001:courts.append(a)
   elif s.distance_squared_to(Vector3(.12,1.14,1.90))<.0004:rings.append(a)
   elif absf(a.y-12.96)<.016 and s.x<.11 and s.y<.06 and s.z<.11:pass
   elif a.y>9.92 and a.y<9.97 and s.y<.02 and a.x>74. and a.x<104. and (absf(a.z+118.)<7.6 or absf(a.z+139.)<7.6):lines+=1
   else:continue
  else:continue
  if j>skip:out.append_array(raw.slice(skip,j))
  skip=j+20
 if skip==0:return raw
 if skip<raw.size():out.append_array(raw.slice(skip))
 return out
func exhibit(id:int,base:Vector3,turn:float):
 var key:=Vector3i(id,floori((base.x-67.)/22.),floori((base.z+151.)/23.))
 if id==2:key=Vector3i(2,0,0)
 if not grouped.has(key):grouped[key]=[]
 grouped[key].append(Transform3D(Basis(Vector3.UP,turn),base))
func mount(g:Node3D,h):
 if not ready:return
 var missing:=0
 for pos in seats:
  var turn:=0.
  var found:=false
  for i in [18,-18,17,-17,19,-19,20,-20]:
   var key:=Vector2i(roundi(pos.x*100.),roundi(pos.z*100.)+i)
   if not backs.has(key):continue
   if i<0:turn=PI
   found=true
   break
  if not found:missing+=1
  exhibit(0,pos-Vector3.UP*.469,turn)
 for pos in tables:exhibit(1,pos-Vector3.UP*.7695,0.)
 for pos in rings:
  var reverse:=pos.x>89.
  var dx:=1. if reverse else -1.
  exhibit(2,pos,PI if reverse else 0.)
  h.brace("Court193",pos+Vector3(1.345*dx,-1.421,0.),pos+Vector3(.135*dx,.034,0.),.098,"43545d")
  for j:float in [-1.,1.]:
   h.brace("Court193",pos+Vector3(1.319*dx,.045,0.),pos+Vector3(.061*dx,.347,.782*j),.051,"728b91")
  h.batch("Court193",pos.x+dx*1.337,10.79,pos.z,.35,1.72,.409,"146179",8.)
  h.batch("Court193",pos.x+dx*1.337,11.43,pos.z,.358,.055,.414,"f4d19a",0.)
 for key:Vector3i in grouped:
  var multi:=MultiMesh.new()
  multi.transform_format=MultiMesh.TRANSFORM_3D
  multi.use_custom_data=true
  multi.mesh=models[key.x]
  multi.instance_count=grouped[key].size()
  var n:=0
  for tx:Transform3D in grouped[key]:
   var kind:=absf(sin(tx.origin.x*11.722+tx.origin.z*.171))*.89
   multi.set_instance_transform(n,tx)
   multi.set_instance_custom_data(n,Color(key.x+1.,kind,0.,1.))
   n+=1
  var item:=MultiMeshInstance3D.new()
  item.name="Amenity193_"+str(key.x)+"_"+str(key.y)+"_"+str(key.z)
  item.multimesh=multi
  if key.x<2:item.set_meta("pieces196",grouped[key])
  item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  item.visibility_range_end=89. if key.x<2 else 145.
  item.visibility_range_end_margin=8.
  g.add_child(item)
 var flooring:=BoxMesh.new()
 flooring.size=Vector3(28.,.05,15.)
 var finish:=ShaderMaterial.new()
 finish.shader=preload("res://parquet193.gdshader")
 flooring.material=finish
 for i in courts.size():
  var floor_unit:=MeshInstance3D.new()
  floor_unit.mesh=flooring
  floor_unit.name="Parquet193_"+str(i)
  floor_unit.position=courts[i]
  floor_unit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  g.add_child(floor_unit)
 print("FIT193 chairs=",seats.size()," backs=",backs.size()," unmatched=",missing," tables=",tables.size()," baskets=",rings.size()," courts=",courts.size()," lines=",lines)


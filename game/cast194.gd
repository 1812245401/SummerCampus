extends RefCounted
# Each shared actor uses one surface. The compact version is for distant silhouettes.
const Buffer=preload("res://buffers194.gd")
var indices:=PackedInt32Array()
var cache:Dictionary={}
var paint:Dictionary={}
func material(faction:int)->ShaderMaterial:
 if not paint.has(faction):
  var gloss:=ShaderMaterial.new()
  gloss.shader=preload("res://cast194.gdshader")
  if faction==1 or faction==2:
   gloss.set_shader_parameter("stripe",Color("4af3ec") if faction==1 else Color("ff602b"))
   gloss.set_shader_parameter("team",1.)
  if faction==3:gloss.set_shader_parameter("portrait",1.)
  paint[faction]=gloss
 return paint[faction]
func load_index(src:FileAccess)->bool:
 if not src or src.get_32()!=19406 or src.get_32()!=6:return false
 var table:=PackedInt32Array()
 for k in 12:
  table.append(src.get_position())
  var vs:=src.get_32()
  var ids:=src.get_32()
  if vs>20000 or ids>60000 or ids%3!=0:return false
  var end_at:=src.get_position()+vs*40+ids*4
  if end_at>src.get_length():return false
  src.seek(end_at)
 if src.get_position()!=src.get_length():return false
 indices=table
 return true
func get_mesh(k:int,small:bool)->ArrayMesh:
 var key:=clampi(k,0,5)*2+int(small)
 if cache.has(key):return cache[key]
 var file:=FileAccess.open("res://assets/cast194.bin",FileAccess.READ)
 if file==null or (indices.is_empty() and not load_index(file)):return null
 file.seek(indices[key])
 var mesh:=Buffer.read_mesh(file,material(0))
 cache[key]=mesh
 return mesh
func outfit(body:MeshInstance3D,id:int,faction:int,small:=false):
 body.mesh=get_mesh(id,small)
 body.material_override=material(faction)
 body.scale=Vector3(.795,1.,.817)

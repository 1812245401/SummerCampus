extends RefCounted
var meshes:Dictionary={}
var shapes:Dictionary={}
func read_delta()->bool:
 var f:=FileAccess.open("res://art184/hall.bin",FileAccess.READ)
 if f==null or f.get_32()!=0x184acc:return false
 var visuals:=f.get_32()
 var physics:=f.get_32()
 for idx in visuals+physics:
  var key:=f.get_32()
  var size:=f.get_32()
  if size>1600000 or size%(80 if idx<visuals else 36)!=0:return false
  var data:=f.get_buffer(size)
  if data.size()!=size:return false
  if idx<visuals:meshes[key]=data.to_float32_array()
  else:shapes[key]=data.to_float32_array()
 return f.get_position()==f.get_length() and meshes.has(246) and shapes.has(92)
static func align_signs(rows:Array)->void:
 for i in range(rows.size()-1,-1,-1):
  var d:Array=rows[i]
  if absf(d[1]-245.83)<.02 and absf(d[3]+79.)<.02 and str(d[0]) in ["艺","术","中","心"]:
   d[1]=245.484
   d[3]=-77.12
   d[5]=.029
  elif str(d[0]).begins_with("电动车停放区") and d[1]==256:rows.remove_at(i)
  elif str(d[0])=="艺术中心" and d[1]==262.5:rows.remove_at(i)

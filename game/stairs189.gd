extends RefCounted
# Overlay on the original instance order only. Existing indices and collider data stay intact.
var patches:Dictionary={}
var widths:Dictionary={}
var soffits:=0
var treads:=0
func load_index(f:FileAccess,count:int)->bool:
 if f.get_length()!=18775772 or count!=530:return false
 var map:=FileAccess.open("res://assets/stairs189.bin",FileAccess.READ)
 if map==null:return false
 var groups:=map.get_32()
 if groups!=48:return false
 for _j in groups:
  var id:=map.get_32()
  widths[id]=map.get_32()*20
  var n:=map.get_32()
  if n>widths[id]/20:return false
  patches[id]=map.get_buffer(n*8).to_int32_array()
 return map.get_position()==map.get_length()
func finish(id:int,data:PackedFloat32Array)->PackedFloat32Array:
 if not patches.has(id):return data
 if data.size()!=widths[id]:
  push_error("Stair cell length changed")
  return data
 var patch:PackedInt32Array=patches[id]
 for j in range(0,patch.size(),2):
  var k:=patch[j]*20
  var tag:=patch[j+1]
  data[k+16]=tag
  if tag==-10 and absf(data[k]-.037)<.0008 and absf(data[k+5]-1.02)<.001:
   # Seat the vertical posts inside the slanted cap.
   data[k+5]-=.023
   data[k+7]-=.0115
  if tag!=-6:continue
  treads+=1
  # Middle tread per flight gives the centre line. Pair by actual mesh height.
  var x:=data[k+3]
  var z:=data[k+11]
  var y:=data[k+7]
  for run in preload("res://runs189.gd").RUNS:
   var dir:=1. if absf(x-run[0])<.005 else -1.
   if dir<0 and absf(x-run[1])>.005:continue
   var low:float=run[4] if dir>0 else run[5]
   if absf(y-(low+7.*3.85/26.-.1125))>.005:continue
   var slab:=Transform3D(Basis(Vector3.RIGHT,-dir*atan2(1.925,3.64)).scaled_local(Vector3(2.096,.158,4.103)),Vector3(x,y-.122,z))
   var b:=slab.basis
   var p:=slab.origin
   data.append_array(PackedFloat32Array([b.x.x,b.y.x,b.z.x,p.x,b.x.y,b.y.y,b.z.y,p.y,b.x.z,b.y.z,b.z.z,p.z,.65,.63,.61,1.,-9.,0.,0.,0.]))
   soffits+=1
   break
 return data


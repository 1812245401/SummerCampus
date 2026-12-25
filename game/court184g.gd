extends RefCounted
# SHA-256 of all expanded positions in index order. Last two digests are
# imported ArrayMesh and raw GLB with Godot winding, respectively.
const GROUPS := {
 "COL_SITE_+1_-1": [
  1728,
  0,
  12,
  "1d34b29977f8cc5d42d7b6f182a85a7df9da1fb156c4ad11407c93988c2b1f29",
  "a50f14d966e918f546154048eaed576e3b1d3b1a7b64a9b5173b4dcbb4f5cb79",
  "001a35becd2ca5c563eb0f3299f4bb5ad63066417ce24611eebbce0c2fd500da"
 ],
 "COL_SITE_+1_-2": [
  1179,
  0,
  60,
  "082126b887dc30d6b211254fd2f508a839bc8c6fee053114bb19067ce7840011",
  "c41dc63748215e8cadd052b08cd6c1a567f2e30e3d1f655ddcfa2e3b65214bd8",
  "9e58e6bb5477351aaaf8712013addb19c3e7ed2ccbdd5546d8bc526f999bbc01"
 ],
 "COL_SITE_+2_-1": [
  1596,
  178,
  48,
  "1185ab8584fdeb146b320b2d61c37f0e2b97847b00d044a97323e0164fc577c5",
  "a164b8ea68293b46fe56253ba918002c2abf1f836aec3086936d8f2c0aaf74aa",
  "34407232b101cd8a66179665c8c313d48c6e9ffd22e0a651b1fe5deaf88367dd"
 ],
 "COL_SITE_+2_-2": [
  1602,
  50,
  24,
  "7de8f221197a2fd43d73a0fbf58b34f3ec43e00bf430c6344d7bbe62c696a99a",
  "92984470edc6b4a498e5a5b0947a170f88f9618663dda73a351a3b2d4988e2a1",
  "5cc143f749cce29b766508cd885dba2a538e40c3965f02763f68a60f43894a51"
 ]
}
const DONE := &"court184g_applied"

static func digest(points:PackedVector3Array)->String:
 var ctx:=HashingContext.new()
 if ctx.start(HashingContext.HASH_SHA256)!=OK:return ""
 if ctx.update(points.to_byte_array())!=OK:return ""
 return ctx.finish().hex_encode()

static func proxy_matches(node:Node3D,points:PackedVector3Array,row:Array)->bool:
 var mi:=node as MeshInstance3D
 if mi==null or mi.mesh==null or mi.mesh.get_surface_count()!=1:return false
 var arrays:=mi.mesh.surface_get_arrays(0)
 var xyz:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 if ids.size()!=points.size():return false
 var ordered:=PackedVector3Array()
 ordered.resize(ids.size())
 for i in ids.size():
  if ids[i]<0 or ids[i]>=xyz.size():return false
  var src:=xyz[ids[i]]
  ordered[i]=src
  # create_trimesh_collision snaps positions to its triangle grid.
  var diff:=(points[i]-src).abs()
  if not diff.is_finite() or maxf(diff.x,maxf(diff.y,diff.z))>.000062:return false
 return digest(ordered) in [row[4],row[5]]

static func stage(slot:CollisionShape3D,cell:Node3D,baked:bool,row:Array)->ConcavePolygonShape3D:
 var shape:=slot.shape as ConcavePolygonShape3D
 if shape==null or slot.disabled:return null
 var pts:=shape.get_faces()
 if pts.size()!=row[0]:return null
 if baked:
  if digest(pts)!=row[3]:return null
 elif not proxy_matches(cell,pts,row):return null
 var lawn:=0
 var changed:=0
 var cell184:=String(cell.name)
 for k in pts.size():
  var v:=pts[k]
  if preload("res://yard184.gd").old_lawn(v):
   lawn+=1
   v.y-=1.0
  elif cell184.begins_with("COL_SITE_+1_"):continue
  elif (absf(v.x-235.08)<.002 or absf(v.x-244.02)<.002) and absf(v.z+74.83)<.002 and v.y<.41:
   v.z=-98.37
  elif (absf(v.x-235.14)<.002 or absf(v.x-243.96)<.002) and absf(v.z+74.925)<.002 and v.y<.35:
   v.z=-98.465
  elif absf(v.x-211.)<.002 and (absf(v.z+103.)<.002 or absf(v.z+81.)<.002) and v.y<.21:
   v.x=211.76
  elif absf(v.x-211.35)<.002 and v.z< -84. and v.z> -101. and v.y<.31:
   v.x=212.11
  elif absf(v.x-239.23)<.002 and v.z< -71.7 and v.z> -75.8 and v.y<.53:
   v.x=250.92
  elif absf(v.x-239.30)<.002 and v.z< -71.7 and v.z> -75.8 and v.y<.53:
   v.x=250.99
  elif (absf(v.x-244.055)<.002 or absf(v.x-244.09)<.002 or absf(v.x-248.145)<.002 or absf(v.x-248.11)<.002) and v.z< -71.1 and v.z> -75.8 and v.y<.41:
   v.y-=.59
  else:continue
  changed+=1
  pts[k]=v
 if changed-lawn!=row[1] or lawn!=row[2]:return null
 var copy:=shape.duplicate() as ConcavePolygonShape3D
 if copy==null or copy==shape:return null
 copy.set_faces(pts)
 if copy.get_faces()!=pts or copy.backface_collision!=shape.backface_collision:return null
 return copy

static func install(target:Node3D,source:String)->bool:
 if target==null or target.name!=&"OptimizedColliders" or target.has_meta(DONE):return false
 if source not in ["surface17","colliders09","raw09"]:return false
 if target.transform!=Transform3D.IDENTITY:return false
 var slots:Array[CollisionShape3D]=[]
 var staged:Array[ConcavePolygonShape3D]=[]
 for key:String in GROUPS:
  var found:=target.find_children(key,"Node3D",true,false)
  if found.size()!=1:return false
  var cell:=found[0] as Node3D
  if cell.get_parent()!=target or cell.transform!=Transform3D.IDENTITY:return false
  var nodes:=cell.find_children("*","CollisionShape3D",true,false)
  if nodes.size()!=1:return false
  var slot:=nodes[0] as CollisionShape3D
  var body:=slot.get_parent() as StaticBody3D
  if body==null or body.get_parent()!=cell:return false
  if body.transform!=Transform3D.IDENTITY or slot.transform!=Transform3D.IDENTITY:return false
  var replacement:=stage(slot,cell,source=="surface17",GROUPS[key])
  if replacement==null:
   push_error("COURT184G rejected "+source+" "+key)
   return false
  slots.append(slot)
  staged.append(replacement)
 if slots.size()!=4:return false
 for i in slots.size():slots[i].shape=staged[i]
 target.set_meta(DONE,true)
 print("COURT184G source=",source," groups=4 previous=228 lawn=144 total=372")
 return true


extends RefCounted
# Serialized by bake_collision_h6e.gd from the imported, filtered source
# and its runtime create_trimesh_collision() result, not from raw GLB order.
# Mesh buffers are never uploaded simply to read the same faces back.
const MODEL:="res://assets/surface17.bin"
const SCENE:="2902babaa9f1215152bbf7f69da498e9ba67dd9d18fe1a5a2b04bfb42eba015a"
const EXPECTED:="6bcd23492afc7bdb59fa1e8b6cd2611a1248c4e83d8488ebc3a0336b9e76de9c"
var count:=0
var vertices:=0
var prototype:ConcavePolygonShape3D
var classroom:=Vector3.ZERO
func create17(row:Array)->Node3D:
 var n:Node3D
 var tag:=int(row[0])
 if tag==3:
  var shape:=ConcavePolygonShape3D.new()
  shape.backface_collision=row[3]
  shape.set_faces(row[4])
  vertices+=row[4].size()
  count+=1
  var slot:=CollisionShape3D.new()
  slot.shape=shape
  n=slot
 elif tag==2:n=StaticBody3D.new()
 else:n=Node3D.new()
 n.name=row[1]
 n.transform=row[2]
 if tag==1:n.hide()
 if tag!=3:
  for item:Array in row[3]:n.add_child(create17(item))
 return n
func mount(g:Node3D)->bool:
 if not FileAccess.file_exists(MODEL) or not FileAccess.file_exists("res://09-integrated-asset-hashes.json"):return false
 var archive:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://09-integrated-asset-hashes.json"))
 if not archive is Dictionary or archive.get("colliders09.glb","")!=SCENE:return false
 if FileAccess.get_sha256(MODEL)!=EXPECTED:return false
 var raw:=FileAccess.open(MODEL,FileAccess.READ)
 if raw==null:return false
 var packet:Array=raw.get_var(false)
 if packet.size()!=5 or packet[0]!=0x1709CD01 or not packet[1] is Array:return false
 var target:=create17(packet[1])
 if count!=packet[2] or vertices!=packet[3] or count<1:
  target.free()
  return false
 prototype=ConcavePolygonShape3D.new()
 prototype.backface_collision=packet[4][1]
 prototype.set_faces(packet[4][2])
 classroom=packet[4][0]
 g.collision_count+=count
 g.add_child(target)
 print("FLOORS17 bodies=",count," faces=",vertices/3," room_faces=",packet[4][2].size()/3)
 return true

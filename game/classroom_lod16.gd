extends RefCounted
# Opaque slabs separate the five classrooms of an end stack. Only loose
# furniture and media-facing props carry an owner. Floor/wall/window, lights
# mounted to the shell, railing and collision remain live in every state.
var enabled:=true
var where:Array[Vector3]=[]
var by_cell:Dictionary={}
var records:Array=[]
var focused:=-1
var omitted:=0
var seen:=0
var all_props:=0

func load_schedule(data:Dictionary)->void:
 for entry:Dictionary in data.get("compact16",[]):
  var pt:Array=entry.position
  where.append(Vector3(pt[0],pt[1],pt[2]))
 for tag:Array in data.get("compact_groups16",[]):
  by_cell[int(tag[0])]=tag

func attach_cell(cell_index:int,node:MultiMeshInstance3D)->void:
 if not by_cell.has(cell_index):return
 var tag:Array=by_cell[cell_index]
 var room:=int(tag[1])
 assert(room>=0 and room<where.size())
 assert(int(tag[3])>=node.multimesh.instance_count)
 records.append([room,node,node.multimesh.instance_count,cell_index])
 all_props+=node.multimesh.instance_count

func classify(at:Vector3,air:bool)->int:
 if not enabled or air:return -1
 for k in where.size():
  var p:=at-where[k]
  if absf(p.x)<3.792 and p.y>-.085 and p.y<1.21 and p.z> -7.52 and p.z<7.17:
   return k
 return -1

func update_visible(at:Vector3,air:bool)->void:
 var k:=classify(at,air)
 if k==focused:return
 focused=k
 omitted=0
 seen=0
 for batch in records:
  var room:int=batch[0]
  # Keep even opposite-wing details when they can be seen through a window.
  var show:=k<0 or room==k or absf(where[room].x-where[k].x)>1.
  var geo:=batch[1] as MultiMeshInstance3D
  if geo.visible!=show:geo.visible=show
  if show:seen+=1
  else:omitted+=int(batch[2])


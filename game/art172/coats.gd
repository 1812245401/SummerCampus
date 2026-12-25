extends RefCounted
# Sparse per-cell instance -> material role. No world positions.
const ROLES := {"215":[0,-1,1,-1,2,-1,3,-1,4,-1,5,-1,6,-1,7,-1,8,-1,9,-1,10,-1,11,-1,12,-1,13,-1,14,-1,15,-1,25,-1,26,-1,27,-1,28,-1,29,-1,30,-1,31,-1,32,-1,33,-1,34,-1,35,-1,36,-1,37,-1,38,-1,39,-1,40,-1,41,-1,42,-1,52,-1,53,-1,54,-1,55,-1,56,-1,57,-1,58,-1,59,-1,60,-1,61,-1,62,-1,63,-1,64,-1,65,-1,66,-1,67,-1,68,-1,69,-1,79,-1,80,-1],"216":[0,-1,1,-2,2,-1,3,-2,4,-1,5,-2,6,-1,7,-2,24,-1,25,-2,26,-1,27,-2,28,-1,29,-2,30,-1,31,-2,32,-1,33,-2,34,-1,35,-2,52,-1,53,-2,54,-1,55,-2,56,-1,57,-2,58,-1,59,-2,60,-1,61,-2,62,-1,63,-2,80,-1,81,-2,82,-1,83,-2],"221":[0,-1,1,-1,2,-1,3,-1,4,-1,5,-1,6,-1,7,-1,8,-1,9,-1,10,-1,11,-1,12,-1,13,-1,14,-1,15,-1,25,-1,26,-1,27,-1,28,-1],"222":[0,-1,1,-2,2,-1,3,-2,4,-1,5,-2,6,-1,7,-2,24,-2,25,-2,26,-2,27,-2],"223":[1,-1,2,-1,3,-1],"225":[0,-2,1,-2,2,-2]}
static func apply(cell:int, buffer:PackedFloat32Array)->PackedFloat32Array:
 var ids:Array=ROLES.get(str(cell), [])
 for j in range(0,ids.size(),2):
  buffer[int(ids[j])*20+16]=float(ids[j+1])
 return buffer


# The room/route model is untouched. Attach shallow dark underside drip
# reveals to the retained artist-coded long coping pieces. The contours
# follow each parent transform rather than making a straight global strip.
static func accents(cell: int, source: PackedFloat32Array, parent: Node3D) -> int:
 var roles:Array=ROLES.get(str(cell),[])
 var parts:Array[Transform3D]=[]
 for j in range(0,roles.size(),2):
  if roles[j+1]!=-2:continue
  var k:=int(roles[j])*20
  var x:=Vector3(source[k],source[k+4],source[k+8])
  var y:=Vector3(source[k+1],source[k+5],source[k+9])
  var z:=Vector3(source[k+2],source[k+6],source[k+10])
  var t:=Transform3D(Basis(x,y,z),Vector3(source[k+3],source[k+7],source[k+11]))
  var ww:=t.basis.x.length()
  var hh:=t.basis.y.length()
  var dd:=t.basis.z.length()
  # Skip tiny end caps and any other object sharing this paint.
  if ww<.24 or hh>.14 or dd<.28:continue
  var rot:=t.basis.orthonormalized()
  for side:float in [-1.,1.]:
   var width:=minf(.016,dd*.035)
   var anchor:=t.origin+rot*Vector3(0.,-.5*hh-.004,side*(.5*dd-width*.9))
   var beams:=Basis(rot.x*(ww-.008),rot.y*.008,rot.z*width)
   parts.append(Transform3D(beams,anchor))
 if parts.is_empty():return 0
 var multi:=MultiMesh.new()
 multi.transform_format=MultiMesh.TRANSFORM_3D
 multi.mesh=preload("res://art172/reveal.tres")
 multi.instance_count=parts.size()
 for k in parts.size():multi.set_instance_transform(k,parts[k])
 var inst:=MultiMeshInstance3D.new()
 inst.name="CopingDrips";inst.multimesh=multi
 # Below a couple pixels at distance. Fade the dark accent before it
 # aliases, while the pre-existing physical cap remains at all ranges.
 inst.visibility_range_end=12.
 inst.visibility_range_end_margin=3.
 inst.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
 inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(inst)
 return parts.size()

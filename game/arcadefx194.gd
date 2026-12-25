extends Node3D
# Two instanced batches independent of player count. No hit tests or collisions on cosmetic elements.
const LIMIT:=20
var beams:=MultiMesh.new()
var marks:=MultiMesh.new()
var pieces:Array=[]
var timer:=0.
var h
var heights:=PackedFloat32Array()
var old_y:=PackedFloat32Array()
var last_mark:=0
var emitted:=0
func create_batch(target:MultiMesh,ink:Shader,total:int):
 target.transform_format=MultiMesh.TRANSFORM_3D
 target.use_custom_data=true
 var mesh:=QuadMesh.new()
 var mat:=ShaderMaterial.new()
 mat.shader=ink
 mesh.material=mat
 target.mesh=mesh
 target.instance_count=total
 target.visible_instance_count=0
 var batch:=MultiMeshInstance3D.new()
 batch.multimesh=target
 batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(batch)
func setup(owner_match):
 h=owner_match
 create_batch(beams,preload("res://afterglow194.gdshader"),LIMIT)
 create_batch(marks,preload("res://hover194.gdshader"),h.N)
 heights.resize(h.N);old_y.resize(h.N)
 old_y.fill(INF)
func pulse(i:int,start:Vector3,end:Vector3):
 if not is_instance_valid(h.p) or not start.is_finite() or not end.is_finite():return
 var cam:=get_viewport().get_camera_3d()
 if not cam:return
 var friendly:bool=h.friendly(i,h.local)
 var hue:Color=Color(.33,1.,.94) if friendly else Color(1.,.41,.19)
 if i==h.local:
  start=cam.to_global(Vector3(.118,-.097,-.395).lerp(Vector3(.022,-.062,-.409),h.zoom))
  hue=Color(.69,1.,.94)
 else:
  start+=Vector3(0,-.258,0)+(end-start).normalized()*.53
 var dist:=start.distance_to(end)
 if dist<.49:return
 var near:=Geometry3D.get_closest_point_to_segment(cam.global_position,start,end)
 if cam.global_position.distance_squared_to(near)>5680.:return
 var axis:=(end-start)/dist
 var cross:=(cam.global_position-near).cross(axis)
 if cross.length_squared()<.00002:cross=cam.global_basis.x
 cross=cross.normalized()
 var depth:=minf(dist,92.)
 var width:=clampf(.032+cam.global_position.distance_to(near)*.0021,.032,.103)
 if i==h.local:width=.018
 if pieces.size()>=LIMIT:pieces.pop_front()
 var basis:=Basis(cross*width,axis*depth,cross.cross(axis))
 pieces.append([Transform3D(basis,start+axis*(depth*.5)),hue,h.elapsed])
 emitted+=1
func tick():
 if not h.started or h.finished:return
 var n:=0
 for i in range(pieces.size()-1,-1,-1):
  var r:Array=pieces[i]
  var age:float=(h.elapsed-r[2])/.093
  if age>=1.:
   pieces.remove_at(i)
   continue
  var colour:Color=r[1]
  colour.a=maxf(0.,age)
  beams.set_instance_transform(n,r[0])
  beams.set_instance_custom_data(n,colour)
  n+=1
 beams.visible_instance_count=n
 var cam:=get_viewport().get_camera_3d()
 if not is_instance_valid(cam):return
 var count:=0
 last_mark=(last_mark+1)%9
 var space:=get_world_3d().direct_space_state
 for j in h.N:
  if not h.models[j].visible or j==h.local or h.hp[j]<=0:continue
  var at:Vector3=h.previous189[j]
  if at.distance_squared_to(cam.global_position)>1764. or cam.is_position_behind(at+Vector3.UP):continue
  if j%9==last_mark or absf(old_y[j]-at.y)>.185:
   var floor_check:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.35,at-Vector3.UP*1.84,1)
   var hit:=space.intersect_ray(floor_check)
   old_y[j]=at.y
   heights[j]=hit.position.y if hit and hit.normal.y>.95 else -INF
  var high:=at.y-heights[j]
  if high>1.24 or high< -.092:continue
  var color:Color=Color(.22,.99,.74) if h.friendly(j,h.local) else Color(.94,.45,.184)
  color.a=1.-clampf(high*.74,.0,1.)
  var scale:=1.52+.16*high
  var basis:=Basis(Vector3.RIGHT*scale,Vector3.FORWARD*scale,Vector3.UP)
  marks.set_instance_transform(count,Transform3D(basis,Vector3(at.x,heights[j]+.017,at.z)))
  marks.set_instance_custom_data(count,color)
  count+=1
 marks.visible_instance_count=count


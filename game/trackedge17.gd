extends StaticBody3D
# Physical and visible runoff for this exact 96-segment school oval. Each
# break is sampled from the preserved polygon, not a circle primitive. The
# low outer soil and angled footway are unchanged. Only grade the abrupt
# edge where a capsule could catch or lose support.
const R:=46.700
const C:=42.300
const N:=96
const LOC:="TrackApron17"
const GROUND:=.039
var geom:=PackedVector3Array()
var normals:=PackedVector3Array()
var tint:=PackedColorArray()
var body:=PackedVector3Array()
var ring_samples:=0
func install17()->void:
 name=LOC
 for s in [-1.,1.]:
  var first:=[]
  for j in N+1:
   var ang:=PI*float(j)/float(N)
   var dir:=Vector2(cos(ang),float(s)*sin(ang))
   if j in [0,N]:dir.y=0.
   var p:=Vector2(0.,float(s)*C)+R*dir
   var next:=band17(p,dir,s>0.)
   if not first.is_empty():place17(first,next,j)
   first=next
  for v in [[-C,-12.966],[12.966,C]] if s<0. else [[-C,C]]:
   var count:=ceili((v[1]-v[0])/2.0)
   first.clear()
   for j in count+1:
    var p:=Vector2(float(s)*R,lerpf(float(v[0]),float(v[1]),float(j)/float(count)))
    var next:=band17(p,Vector2(float(s),0.),false)
    if not first.is_empty():place17(first,next,j)
    first=next
 sand17()
 finish17()
func finish17()->void:
 var buffers:=[]
 buffers.resize(Mesh.ARRAY_MAX)
 buffers[Mesh.ARRAY_VERTEX]=geom
 buffers[Mesh.ARRAY_NORMAL]=normals
 buffers[Mesh.ARRAY_COLOR]=tint
 var surf:=ArrayMesh.new()
 surf.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buffers)
 var material:=StandardMaterial3D.new()
 material.vertex_color_use_as_albedo=true
 material.roughness=.88
 material.metallic_specular=.15
 surf.surface_set_material(0,material)
 var renderer:=MeshInstance3D.new()
 renderer.name="GutterAndSandApron"
 renderer.mesh=surf
 renderer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(renderer)
 var slab:=ConcavePolygonShape3D.new()
 slab.backface_collision=true
 slab.set_faces(body)
 var col:=CollisionShape3D.new()
 col.shape=slab
 add_child(col)
 print("APRON17 runs=",ring_samples," tris=",geom.size()/3," contact=",body.size()/3)
 geom.clear();normals.clear();tint.clear();body.clear()
func band17(p:Vector2,d:Vector2,south:bool)->Array:
 var width:=.725
 var y2:=-.164
 if south:
  # Inner edge of the existing angled perimeter walkway, these are
  # endpoints in the legacy model (the survey did not measure kerbs).
  var n:=Vector2(33.,81.).normalized()
  var den:=d.dot(n)
  if den>.15:
   var gap:=(Vector2(-18.,102.)-p).dot(n)-1.
   var reach:=gap/den
   if reach>.16 and reach<3.4:
    var f:=smoothstep(1.48,3.4,reach)
    width=lerpf(reach+.014,.725,f)
    y2=lerpf(.0014,-.164,f)
 var inner:=Vector3(p.x,GROUND,p.y)
 var dir:=Vector3(d.x,0.,d.y)
 return [inner,inner+.088*dir,inner+.115*dir+Vector3.DOWN*.002,inner+.159*dir+Vector3.DOWN*.004,Vector3(p.x,y2,p.y)+width*dir]
func place17(a:Array,b:Array,index:int)->void:
 ring_samples+=1
 var stone:=Color("afa99c" if index%4!=0 else "aaa497").srgb_to_linear()
 var joint:=Color("575e5b").srgb_to_linear()
 var soil:=Color("718060" if index%5!=1 else "727e61").srgb_to_linear()
 if a[4].y>-.04:soil=Color("a4a094").srgb_to_linear()
 tile17(a[0],a[1],b[1],b[0],stone,false)
 tile17(a[1],a[2],b[2],b[1],joint,false)
 tile17(a[2],a[3],b[3],b[2],stone,false)
 tile17(a[3],a[4],b[4],b[3],soil,true)
 contact17(a[0],a[3],b[3],b[0])
func sand17()->void:
 var centre:=Vector3(-21.2,0.,66.6)
 var rim:=Color("a09e93").srgb_to_linear()
 var run:=Color("a06754").srgb_to_linear()
 for side in [-1.,1.]:
  var s:=float(side)
  for sig in [-1.,1.]:
   var q:=float(sig)
   tile17(centre+Vector3(0.,.139,s*2.1025),centre+Vector3(4.2425*q,.139,s*2.1025),centre+Vector3(4.64*q,.039,s*2.50),centre+Vector3(0.,.039,s*2.50),rim,true)
   tile17(centre+Vector3(0.,.092,s*1.86),centre+Vector3(4.*q,.092,s*1.86),centre+Vector3(4.0575*q,.139,s*1.9175),centre+Vector3(0.,.139,s*1.9175),rim,true)
   tile17(centre+Vector3(4.*s,.092,0.),centre+Vector3(4.*s,.092,1.86*q),centre+Vector3(4.0575*s,.139,1.9175*q),centre+Vector3(4.0575*s,.139,0.),rim,true)
   var half:=.72 if s>0. else .0
   var foot:=.0774 if s>0. else .039
   tile17(centre+Vector3(4.2425*s,.139,half*q),centre+Vector3(4.2425*s,.139,2.1025*q),centre+Vector3(4.64*s,.039,2.50*q),centre+Vector3(4.64*s,foot,half*q),rim,true)
   if s>0.:
    tile17(centre+Vector3(4.2425,.139,0.),centre+Vector3(4.2425,.139,.72*q),centre+Vector3(4.64,foot,.72*q),centre+Vector3(4.64,foot,0.),run,true)
func contact17(a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
 body.append_array(PackedVector3Array([a,b,c,a,c,d]))
func tile17(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,hit:bool)->void:
 tri17(a,b,c,col);tri17(a,c,d,col)
 if hit:contact17(a,b,c,d)
func tri17(a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
 var n:=(b-a).cross(c-a).normalized()
 if n.y>0.:
  geom.append_array(PackedVector3Array([a,c,b]))
 else:
  n=-n
  geom.append_array(PackedVector3Array([a,b,c]))
 for _i in 3:
  normals.append(n)
  tint.append(col)

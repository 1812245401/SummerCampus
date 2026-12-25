extends Node3D
# Shared fan meshes. One draw per moving sheet, no per-fragment nodes or texture reads.
const CAP:=7
const INK=preload("res://fragments193.gdshader")
var plates:Array[MeshInstance3D]=[]
var phase:=PackedFloat32Array()
var templates:Array[ArrayMesh]=[]
var serial:=0
var elapsed_pieces:=0
var total_glass:=0
var total_wood:=0
var slices:=0
var peak:=0
var rng:=RandomNumberGenerator.new()
func _ready():
 name="FragmentSheets193"
 rng.seed=19387
 templates.append(pattern(false))
 templates.append(pattern(true))
 for i in CAP:
  var part:=MeshInstance3D.new()
  var mat:=ShaderMaterial.new()
  mat.shader=INK
  part.material_override=mat
  part.mesh=templates[0]
  part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  part.extra_cull_margin=5.
  part.hide()
  add_child(part)
  phase.append(2.)
  plates.append(part)
func emit_cell(tool:SurfaceTool,corners:Array):
 var mid:=Vector2.ZERO
 for pt:Vector2 in corners:mid+=pt
 mid/=corners.size()
 var token:=Color(rng.randf(),rng.randf(),rng.randf(),1.)
 for i in corners.size():
  var a:Vector2=corners[i]
  var b:Vector2=corners[(i+1)%corners.size()]
  if absf((a-mid).cross(b-mid))<.000001:continue
  for p:Vector2 in [mid,a,b]:
   tool.set_color(token)
   tool.set_uv2(mid)
   tool.set_uv(Vector2(1. if p==mid else 0.,0.))
   tool.set_normal(Vector3.BACK)
   tool.add_vertex(Vector3(p.x,p.y,.0))
 slices+=1
func pattern(timber:bool)->ArrayMesh:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 if timber:
  var last:Array=[]
  for r in 6:
   var row:Array=[]
   for i in 8:
    var x:float=float(i)/7.-.5+(0. if i==0 or i==7 else rng.randf_range(-.067,.067))
    var y:float=float(r)*.2-.5+(0. if r==0 or r==5 else rng.randf_range(-.087,.085))
    row.append(Vector2(x,y))
    if i>0 and r>0:emit_cell(st,[last[i-1],last[i],row[i],row[i-1]])
   last=row
 else:
  # Jagged radial fractures ending exactly at the square's four corners.
  var rays:Array=[]
  for edge in 4:
   for j in 5:
    var x:=float(j)/5.-.5+(rng.randf_range(-.078,.078) if j else 0.)
    var end:=Vector2(x,-.5).rotated(PI*.5*edge)
    var points:Array=[Vector2.ZERO]
    for root:float in [.057,.139,.254,.435,.687,.866]:
     var value:=root*rng.randf_range(.83,1.106)
     points.append(end.rotated(rng.randf_range(-.044,.044))*value)
    points.append(end)
    rays.append(points)
  for i in rays.size():
   var a:Array=rays[i]
   var b:Array=rays[(i+1)%rays.size()]
   emit_cell(st,[a[0],a[1],b[1]])
   for j in range(1,a.size()-1):
    if rng.randf()<.23:
     emit_cell(st,[a[j],a[j+1],b[j+1]])
     emit_cell(st,[a[j],b[j+1],b[j]])
    else:emit_cell(st,[a[j],a[j+1],b[j+1],b[j]])
 var result:=st.commit()
 return result
func fracture(point:Vector3,centre:Vector3,span:Vector3,dir:Vector3,mat_id:int,code:int):
 if plates.is_empty() or (mat_id==0 and span.y<.055):return
 var across:=span.x>span.z
 var b:=Basis.IDENTITY if across else Basis(Vector3.UP,PI*.5)
 var sz:=Vector2(maxf(span.x,span.z),span.y)
 var local_hit:=b.transposed()*(point-centre)
 var radial:=(Vector2(local_hit.x,local_hit.y)/sz).clamp(Vector2(-.433,-.433),Vector2(.433,.433))
 var ix:=serial%CAP
 var plate:=plates[ix]
 serial+=1
 if mat_id==1:total_wood+=1
 else:total_glass+=1
 var ink:ShaderMaterial=plate.material_override
 var push:float=signf(b.z.dot(dir))
 if is_zero_approx(push):push=-1. if code%2 else 1.
 plate.mesh=templates[1 if mat_id==1 else 0]
 plate.transform=Transform3D(b,centre)
 ink.set_shader_parameter("sheet_size",sz)
 ink.set_shader_parameter("origin",radial)
 ink.set_shader_parameter("push",push)
 ink.set_shader_parameter("seed",float(code%57)*.469)
 ink.set_shader_parameter("wood",1. if mat_id==1 else 0.)
 ink.set_shader_parameter("ice",1. if mat_id==2 else 0.)
 ink.set_shader_parameter("age",.008)
 var drop:=sz.y*.5+.76
 var space:=get_world_3d().direct_space_state
 var look:=centre+b.z*push*.167
 var q:=space.intersect_ray(PhysicsRayQueryParameters3D.create(look,look-Vector3.UP*3.2,1))
 if q:drop=maxf(sz.y*.5,look.y-q.position.y)
 ink.set_shader_parameter("drop",drop)
 phase[ix]=.008
 plate.show()
func _physics_process(dt:float):
 var used:=0
 for j in CAP:
  if phase[j]>=1.39:continue
  phase[j]+=dt
  if phase[j]>=1.39:
   plates[j].hide()
   continue
  plates[j].material_override.set_shader_parameter("age",phase[j])
  used+=1
  elapsed_pieces+=1
 peak=maxi(peak,used)


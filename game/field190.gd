extends RefCounted
# A round owns all of these visuals. The original walking mesh is never edited.
# Integer IDs are generated in the order of the exported art, independently on each peer.
const GLASS:=0
const WOOD:=1
const TILE:=5.
const REF:=Vector3(124.7,11.83,-22.)
var centres:=PackedVector3Array()
var spans:=PackedVector3Array()
var material:=PackedByteArray()
var health:=PackedByteArray()
var owners:Array=[]
var slots:=PackedInt32Array()
var chunks:Dictionary={}
var grid:Dictionary={}
var planes:Dictionary={}
var root:Node3D
var first_wood:=0
var first_panel:=0
var hit_parts:=0
var hit_left:=0
var hit_fade:=0.
func confirm196(id:int):
 if id<0 or material[id]<3:return
 hit_parts=furniture.life(material[id])
 hit_left=health[id]
 hit_fade=.53 if hit_left>0 else .24
func ticks196(canvas:CanvasItem,mid:Vector2,u:float):
 if hit_fade<=0. or hit_parts==0:return
 var alpha:=clampf(hit_fade*7.,0.,1.)
 var tint:=Color("ffd28a") if hit_left>0 else Color("8affe2")
 tint.a=alpha
 var bg:=Color(.03,.08,.1,.77*alpha)
 var empty:=Color(.66,.79,.81,.35*alpha)
 for i in hit_parts:
  var at:=mid+Vector2((i-(hit_parts-1)*.5)*10.,25.)*u
  canvas.draw_line(at-Vector2.RIGHT*4.6*u,at+Vector2.RIGHT*4.6*u,bg,5.*u,true)
  canvas.draw_line(at-Vector2.RIGHT*3.3*u,at+Vector2.RIGHT*3.3*u,tint if i<hit_left or hit_left==0 else empty,2.45*u,true)
var furniture:=preload("res://furniture196.gd").new()
var box_mesh:BoxMesh
var pane_mesh:QuadMesh
var wood_skin:ShaderMaterial
var broken:=0
var braces:Dictionary={}
var originals:Array[Node3D]=[]
var slot_top:=0
var barrier_ids:=PackedInt32Array()
func key(at:Vector3)->Vector3i:
 return Vector3i(floori(at.x/TILE),floori(at.y/TILE),floori(at.z/TILE))
func add_pane(at:Vector3,size:Vector3):
 var id:=centres.size()
 centres.append(at)
 spans.append(size)
 material.append(GLASS)
 health.append(1)
 var axis:=2 if size.x>size.z else 0
 var plane:=Vector2i(axis,roundi(at[axis]*1000.))
 planes[plane]=true
 var room:=Vector3i(floori(at.x/28.),floori(at.y/14.),floori(at.z/27.))
 if not chunks.has(room):chunks[room]=[]
 chunks[room].append(id)
 index_id(id)
func index_id(id:int):
 var extent:=spans[id]*.5+Vector3.ONE*.16
 var a:=key(centres[id]-extent)
 var b:=key(centres[id]+extent)
 for x in range(a.x,b.x+1):
  for y in range(a.y,b.y+1):
   for z in range(a.z,b.z+1):
    var cell:=Vector3i(x,y,z)
    if not grid.has(cell):grid[cell]=[]
    grid[cell].append(id)
func classroom(at:Vector3):
 for bay:float in [-2.63,2.63]:
  for i in 4:
   var x:=bay+(float(i)-1.5)*.9175
   add_pane(at+Vector3(x,1.7275,7.418 if i%2==0 else 7.442),Vector3(.8745,1.487,.047))
   add_pane(at+Vector3(x,2.7125,7.43),Vector3(.8745,.397,.047))
func asset_glass(row:Array):
 var size:=Vector3(row[3],row[4],row[5])
 var across:=0 if size.x>size.z else 2
 var width:=size[across]
 var cols:=maxi(1,roundi(width/1.10))
 var rows:=maxi(1,roundi(size.y/2.1))
 size[across]/=float(cols)
 size.y/=float(rows)
 for j in rows:
  for k in cols:
   var centre:=Vector3(row[0],row[1],row[2])
   centre[across]+=(k+.5-cols*.5)*size[across]
   centre.y+=(j+.5-rows*.5)*size.y
   add_pane(centre,size)
func setup(world:Node3D,host:Node3D):
 root=host
 var data:Dictionary
 var scene=world.get("site14")
 if scene!=null:data=scene.scene_data
 else:data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/v14.json"))
 if data.get("rooms",[]).size()!=60 or data.get("panes17",[]).size()!=773:
  push_error("FPS pane asset mismatch")
  return
 for rel:Array in data.rooms:
  classroom(REF+Vector3(rel[0],rel[1],rel[2]))
 for row:Array in data.panes17:asset_glass(row)
 first_wood=centres.size()
 owners.resize(first_wood)
 slots.resize(first_wood)
 var crystal:=ShaderMaterial.new()
 crystal.shader=preload("res://crystal190.gdshader")
 pane_mesh=QuadMesh.new()
 pane_mesh.size=Vector2.ONE
 pane_mesh.material=crystal
 for group in chunks.values():
  var mm:=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_custom_data=true
  mm.mesh=pane_mesh
  mm.instance_count=group.size()
  for j in group.size():
   var id:int=group[j]
   var extent:=spans[id]
   var width:=maxf(extent.x,extent.z)
   var basis:=Basis.IDENTITY if extent.x>extent.z else Basis(Vector3.UP,PI*.5)
   basis=basis*Basis.from_scale(Vector3(width,extent.y,1.))
   mm.set_instance_transform(j,Transform3D(basis,centres[id]))
   mm.set_instance_custom_data(j,Color(0.,width,extent.y,float(id%31)*.729))
   owners[id]=mm
   slots[id]=j
  var batch:=MultiMeshInstance3D.new()
  batch.name="BreakableGlass"
  batch.multimesh=mm
  batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  root.add_child(batch)
 if scene!=null:
  for original in scene.glazing17.surfaces:
   originals.append(original)
   original.hide()
  for original in world.find_children("Through17_J11_OutdoorViewGlass*","MultiMeshInstance3D",true,false):
   originals.append(original)
   original.hide()
 chunks.clear()
 box_mesh=BoxMesh.new()
 wood_skin=ShaderMaterial.new()
 wood_skin.shader=preload("res://timber190.gdshader")
 box_mesh.material=wood_skin
 root.add_child(furniture)
 furniture.install(world,self,data)
 first_panel=centres.size()
 print("FIELD190 panes=",first_wood," planes=",planes.size())
func planks(at:Vector3,along_x:bool):
 # Original freestanding match props. The two upper gaps are actual empty geometry.
 var start:=centres.size()
 var stand:=StaticBody3D.new()
 stand.position=at
 stand.collision_layer=1
 stand.collision_mask=0
 root.add_child(stand)
 var beam:=BoxMesh.new()
 var metal:=StandardMaterial3D.new()
 metal.albedo_color=Color("35444b")
 metal.metallic=.34
 metal.roughness=.46
 beam.material=metal
 for side in [-1.,1.]:
  var vec:=Vector3.RIGHT if along_x else Vector3.BACK
  var post:=MeshInstance3D.new()
  post.mesh=beam
  post.scale=Vector3(.072,1.59,.184) if along_x else Vector3(.184,1.59,.072)
  post.position=vec*.981*side+Vector3.UP*.805
  stand.add_child(post)
  var box:=BoxShape3D.new()
  box.size=post.scale
  var phy:=CollisionShape3D.new()
  phy.position=post.position
  phy.shape=box
  stand.add_child(phy)
  var foot:=MeshInstance3D.new()
  foot.mesh=beam
  foot.scale=Vector3(.161,.08,.473) if along_x else Vector3(.473,.08,.161)
  foot.position=vec*.965*side+Vector3.UP*.043
  stand.add_child(foot)
 for h:float in [.245,.572,1.062,1.454]:
  var loc:=at+Vector3.UP*h
  var dimensions:=Vector3(1.95,.294,.182) if along_x else Vector3(.182,.294,1.95)
  var id:=centres.size()
  centres.append(loc);spans.append(dimensions)
  health.append(2);material.append(WOOD)
  var piece:=StaticBody3D.new()
  piece.name="Veneer190"
  piece.collision_layer=1
  piece.collision_mask=0
  piece.set_meta("panel190",id)
  piece.position=loc
  var shape:=BoxShape3D.new()
  shape.size=dimensions
  var hit:=CollisionShape3D.new()
  hit.shape=shape
  piece.add_child(hit)
  var art:=MeshInstance3D.new()
  art.mesh=box_mesh
  art.scale=dimensions
  art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
  piece.add_child(art)
  root.add_child(piece)
  owners.append(piece)
  braces[id]=[stand,start]
  slots.append(-1)
  index_id(id)
func apply(id:int,remaining:int,point:=Vector3.INF)->bool:
 if id<0 or id>=health.size() or health[id]<=remaining or remaining<0:return false
 health[id]=remaining
 if remaining==0:broken+=1
 if material[id]>=3:
  furniture.wear(id,point)
  return true
 if material[id]==GLASS:
  var mm:MultiMesh=owners[id]
  mm.set_instance_custom_data(slots[id],Color(1.,maxf(spans[id].x,spans[id].z),spans[id].y,float(id%31)*.729))
 else:
  var board:StaticBody3D=owners[id]
  if remaining>0 and material[id]==2:
   var own:=board.get_child(1) as MeshInstance3D
   own.mesh.material.set_shader_parameter("wear",float(4-remaining)*.25)
  elif remaining>0:
   var splinter:=wood_skin.duplicate() as ShaderMaterial
   splinter.set_shader_parameter("worn",1.)
   board.get_child(1).material_override=splinter
  else:
   board.collision_layer=0
   board.hide()
   if braces.has(id):
    var first:int=braces[id][1]
    var stand:StaticBody3D=braces[id][0]
    if health.slice(first,first+4).count(0)==4:
     stand.collision_layer=0
     stand.hide()
 return true
func nearby(at:Vector3,r:float)->PackedInt32Array:
 var found:Dictionary={}
 var a:=key(at-Vector3.ONE*r)
 var b:=key(at+Vector3.ONE*r)
 for x in range(a.x,b.x+1):
  for y in range(a.y,b.y+1):
   for z in range(a.z,b.z+1):
    var cell:=Vector3i(x,y,z)
    if grid.has(cell):
     for id:int in grid[cell]:
      if health[id]>0 and at.distance_squared_to(centres[id])<=r*r:found[id]=true
 return PackedInt32Array(found.keys())
func match_pane(point:Vector3,dir:Vector3,normal:Vector3)->int:
 var cell:=key(point)
 if not grid.has(cell):return -1
 for id:int in grid[cell]:
  if id>=first_wood:continue
  var size:=spans[id]
  var k:=2 if size.x>size.z else 0
  if absf(normal[k])<.946 or absf(dir[k])<.02:continue
  var d:=point-centres[id]
  if absf(d[k])>maxf(.058,size[k]*.5+.019):continue
  var rel:=d-dir*(d[k]/dir[k])
  var j:=2-k
  if absf(rel[j])<size[j]*.5-.007 and absf(rel.y)<size.y*.5-.007:return id
 return -1
func first_sheet(a:Vector3,dir:Vector3,length:float)->int:
 # Some game windows have only a visual sheet. Test the sorted artwork planes too.
 var best:=length
 var selected:=-1
 for plane:Vector2i in planes:
  var k:=plane.x
  if absf(dir[k])<.02:continue
  var d:=(float(plane.y)*.001-a[k])/dir[k]
  if d<=.001 or d>best:continue
  var hit:=a+dir*d
  var cell:=key(hit)
  if not grid.has(cell):continue
  for id:int in grid[cell]:
   if id>=first_wood or health[id]==0 or absf(centres[id][k]-hit[k])>.002:continue
   var size:=spans[id]
   var j:=2-k
   if size[k]>=size[j] or absf(hit[j]-centres[id][j])>size[j]*.5-.007 or absf(hit.y-centres[id].y)>size.y*.5-.007:continue
   best=d
   selected=id
   break
 return selected
func impact(space:PhysicsDirectSpaceState3D,a:Vector3,dir:Vector3,dist:float,visual:=true)->Dictionary:
 var r:=space.intersect_ray(PhysicsRayQueryParameters3D.create(a,a+dir*dist,1))
 var limit:=dist
 var id:=-1
 if r:
  limit=a.distance_to(r.position)
  id=int(r.collider.get_meta("panel190",-1))
  if id<0:id=match_pane(r.position,dir,r.normal)
  if id<0:id=furniture.pick(r.collider,r.position,r.normal)
 if visual:
  var closer:=first_sheet(a,dir,limit)
  if closer>=0 and closer!=id:
   id=closer
   var axis:=2 if spans[id].x>spans[id].z else 0
   limit=(centres[id][axis]-a[axis])/dir[axis]
 if not r and id<0:return {}
 var hit:=a+dir*limit
 var skip:=limit
 if id>=0 and material[id]<3:
  var k:=2 if spans[id].x>spans[id].z else 0
  var margin:=.105 if id>=first_wood else maxf(.057,spans[id][k]*.5+.016)
  if absf(dir[k])<.045:id=-1
  else:skip=maxf(limit+.004,(centres[id][k]-a[k])/dir[k]+margin/absf(dir[k]))
 return {"id":id,"point":hit,"skip":skip}
func visible(space:PhysicsDirectSpaceState3D,a:Vector3,b:Vector3)->bool:
 var dir:=(b-a).normalized()
 for j in 6:
  var d:=a.distance_to(b)
  if d<.01:return true
  var r:=impact(space,a,dir,d,false)
  if not r:return true
  var id:int=r.id
  if id<0 or health[id]>0:return false
  if r.skip>=d:return true
  a+=dir*float(r.skip)
 return false


func restore():
 if is_instance_valid(furniture):furniture.detach()
 for original in originals:
  if is_instance_valid(original):original.show()
 originals.clear()
func barrier(at:Vector3,along_x:bool):
 var id:=centres.size()
 barrier_ids.append(id)
 var size:=Vector3(2.19,1.802,.144) if along_x else Vector3(.144,1.802,2.19)
 var pos:=at+Vector3.UP*.917
 centres.append(pos);spans.append(size)
 health.append(4);material.append(2)
 var obj:=StaticBody3D.new()
 obj.name="PrismWall190"
 obj.set_meta("panel190",id)
 obj.collision_layer=1
 obj.collision_mask=0
 obj.position=pos
 var col:=CollisionShape3D.new()
 var shape:=BoxShape3D.new()
 shape.size=size
 col.shape=shape
 obj.add_child(col)
 var wall:=MeshInstance3D.new()
 var panel:=BoxMesh.new()
 var paint:=ShaderMaterial.new()
 paint.shader=preload("res://prism192.gdshader")
 panel.size=size
 panel.material=paint
 wall.mesh=panel
 wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 obj.add_child(wall)
 root.add_child(obj)
 owners.append(obj)
 slots.append(-1)
 index_id(id)
 return id

func restore_round192():
 hit_fade=0.
 furniture.reset()
 for i in health.size():
  if material[i]>=3:health[i]=furniture.life(material[i])
  elif material[i]==GLASS:
   if health[i]==0:
    var mm:MultiMesh=owners[i]
    mm.set_instance_custom_data(slots[i],Color(0.,maxf(spans[i].x,spans[i].z),spans[i].y,float(i%31)*.729))
   health[i]=1
  elif material[i]==WOOD:
   var piece:StaticBody3D=owners[i]
   piece.get_child(1).material_override=null
   piece.show()
   piece.collision_layer=1
   var post:StaticBody3D=braces[i][0]
   post.collision_layer=1
   post.show()
   health[i]=2
  elif health[i]>0:apply(i,0)
 broken=0

func unindex192(id:int):
 var extent:=spans[id]*.5+Vector3.ONE*.16
 var a:=key(centres[id]-extent)
 var b:=key(centres[id]+extent)
 for x in range(a.x,b.x+1):
  for y in range(a.y,b.y+1):
   for z in range(a.z,b.z+1):
    var cell:=Vector3i(x,y,z)
    if not grid.has(cell):continue
    grid[cell].erase(id)
    if grid[cell].is_empty():grid.erase(cell)
func relocate192(id:int,at:Vector3,across:bool):
 var wood:=material[id]==WOOD
 var base:=centres[id]-Vector3.UP*(.245 if wood else .917)
 var rotate:=(spans[id].x>spans[id].z)!=across
 if wood:
  var parent:StaticBody3D=braces[id][0]
  parent.position=at
  if rotate:parent.rotation.y+=PI*.5
  parent.collision_layer=1
  parent.show()
 for j in range(id,id+(4 if wood else 1)):
  unindex192(j)
  var obj:StaticBody3D=owners[j]
  obj.position=at+Vector3.UP*(centres[j].y-base.y)
  centres[j]=obj.position
  if rotate:
   obj.rotation.y+=PI*.5
   spans[j]=Vector3(spans[j].z,spans[j].y,spans[j].x)
  obj.collision_layer=1
  obj.show()
  if wood:obj.get_child(1).material_override=null
  else:obj.get_child(1).mesh.material.set_shader_parameter("wear",0.)
  health[j]=2 if wood else 4
  index_id(j)

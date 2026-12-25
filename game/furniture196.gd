extends Node3D
# A round owns these links. No topology or resource belonging to the level is edited in place.
const DESK:=3
const TABLE:=4
const CHAIR:=5
const HANDS:=48
const EMPTY:=Transform3D(Basis(Vector3(.0001,0,0),Vector3(0,.0001,0),Vector3(0,0,.0001)),Vector3(0,-60,0))
var field
var site
var first:=0
var cafe:=0
var binding:Dictionary={}
var groups:Dictionary={}
var fixtures:Dictionary={}
var masks:Dictionary={}
var row_models:Dictionary={}
var surfaces:Dictionary={}
var far_source:Dictionary={}
var live_rows:Dictionary={}
var assigned:Dictionary={}
var menu:Array=[]
var menu_id:=-1
var dirty:Dictionary={}
var room_ao:ImageTexture
var cafe_ao:ImageTexture
var clear_cafe:Dictionary={}
var refresh_cost:=Vector3i.ZERO
# A small per-slot mask removes only the baked furniture footprints. Keep the tile
# texture, normals, grout, neighboring contact shadows and all original floor meshes.
func imprint(layer:Image,center:Vector2,half:Vector2):
 var corner:=(center-half).round()
 var extent:=Vector2i((center+half).round()-corner)
 var area:=Rect2i(Vector2i(corner),extent)
 layer.fill_rect(area,Color.WHITE)
func shade_rooms():
 if site.stone196==null:return
 var any:=false
 for room in site.prior:
  if masks.has(room):any=true;break
 site.stone196.set_shader_parameter("clear_room196",any)
 if not any:return
 var layer:=Image.create(160,800,false,Image.FORMAT_L8)
 layer.fill(Color.BLACK)
 for j in site.prior.size():
  var block:int=site.prior[j]
  if not masks.has(block):continue
  for k in HANDS:
   if not (int(masks[block])&(1<<k)):continue
   var pt:Vector3=field.centres[first+k]-site.origin-site.offsets[0]
   imprint(layer,Vector2(pt.x+.181,pt.z)*10.+Vector2(80.,80.+160.*j),Vector2(5.47,3.93))
 if room_ao:room_ao.update(layer)
 else:
  room_ao=ImageTexture.create_from_image(layer)
  site.stone196.set_shader_parameter("clear196",room_ao)
func shade_cafe():
 if site.floor196==null:return
 site.floor196.set_shader_parameter("clear_dining196",not clear_cafe.is_empty())
 if clear_cafe.is_empty():return
 var layer:=Image.create(240,240,false,Image.FORMAT_L8)
 layer.fill(Color.BLACK)
 for id:int in clear_cafe:
  var pt:Vector3=field.centres[id]
  var half:=Vector2(7.27,3.2) if field.material[id]==TABLE else Vector2(1.95,1.94)
  imprint(layer,(Vector2(pt.x,pt.z)-Vector2(66.,-152.))*5.,half)
 if cafe_ao:cafe_ao.update(layer)
 else:
  cafe_ao=ImageTexture.create_from_image(layer)
  site.floor196.set_shader_parameter("clear196",cafe_ao)
var waiting:=false
var active:=false
var reset_count:=0
var rebind_count:=0
var max_cost:=0
var scars:Dictionary={}
var scar_mesh:ArrayMesh
const PARTS=preload("res://splinters196.gd")
func wear(id:int,point:Vector3):
 if not active:return
 if field.health[id]==0:
  if scars.has(id):scars[id].free();scars.erase(id)
  mark(id)
  return
 if scar_mesh==null:scar_mesh=PARTS.fracture()
 var kind:int=field.material[id]
 var at:Vector3=field.centres[id]
 var rel:Vector3=point-at if point.is_finite() else Vector3.ZERO
 if kind==DESK:
  at+=Vector3(clampf(rel.x,-.097,.097),.379,clampf(rel.z,-.153,.153))
 elif kind==TABLE:
  at+=Vector3(clampf(rel.x,-1.14,1.14),.0345,clampf(rel.z,-.314,.314))
 else:at.y+=.024
 var spot:MeshInstance3D
 if scars.has(id):spot=scars[id]
 else:
  if scars.size()>=44:
   var old:int=scars.keys()[0]
   spot=scars[old]
   scars.erase(old)
  else:
   spot=MeshInstance3D.new()
   spot.mesh=scar_mesh
   spot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   spot.visibility_range_end=16.
   add_child(spot)
  scars[id]=spot
  spot.position=at
  spot.rotation.y=float(id%13)*.703
 spot.scale=Vector3.ONE*(.47+.53*float(life(kind)-field.health[id])/float(life(kind)-1))
func to_pos(t:Array)->Vector3:return Vector3(t[0],t[1],t[2])
func life(kind:int)->int:return 2 if kind==CHAIR else (4 if kind==TABLE else 3)
func record(at:Vector3,dims:Vector3,kind:int):
 var i:int=field.centres.size()
 field.centres.append(at)
 field.spans.append(dims)
 field.health.append(life(kind))
 field.material.append(kind)
 field.owners.append(null)
 field.slots.append(-1)
 field.index_id(i)
func install(w:Node3D,f,data:Dictionary):
 field=f
 site=w.get("site14")
 name="Furniture196"
 var catalog:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/furnish196.bin"))
 if catalog.get("version")!=196 or catalog.desk.size()!=HANDS or catalog.lunch.size()!=409 or catalog.surface.size()!=138:
  push_error("Furniture196 asset mismatch")
  return
 first=field.centres.size()
 surfaces=catalog.surface
 for rel:Array in data.rooms:
  var offset:Vector3=field.REF+to_pos(rel)
  for item:Array in catalog.desk:record(offset+to_pos(item),Vector3(1.2,.94,.68),DESK)
 cafe=field.centres.size()
 for i in catalog.lunch.size():
  var at:=to_pos(catalog.lunch[i])
  var kind:=TABLE if i<90 else CHAIR
  record(at,Vector3(2.66,.079,1.02) if kind==TABLE else Vector3(.46,.94,.46),kind)
  assigned[Vector3i(roundi(at.x*100.),kind,roundi(at.z*100.))]=cafe+i
 # A state-only remote peer uses the same IDs even when it does not render this level.
 if site==null:return
 if site.room_hits196.size()!=data.rooms.size() or not bind_rooms() or not bind_cafe(catalog.groups,w):
  binding.clear()
  groups.clear()
  push_error("Furniture196 level binding refused")
  return
 active=true
 site.furniture196=self
 print("FURNITURE196 stations=",cafe-first," dining=",fixtures.size()," meals=",site.meals196.size()," service=",menu.size()," bodies=",binding.size())
func bind_rooms()->bool:
 var source:ConcavePolygonShape3D=site.room_hits196[0].shape
 if source==null:return refused(72)
 var raw:=source.get_faces()
 if raw.size()!=165*36:return refused(74)
 var box_ranges:Array=[]
 for i in HANDS:
  var begin:=(18+i*3)*36
  box_ranges.append([i,begin,begin+108])
  var local:Vector3=field.centres[first+i]-site.room_hits196[0].global_position
  for k in 3:
   var centre:Vector3=local+[Vector3.ZERO,Vector3(.397,-.155,0),Vector3(.565,.285,0)][k]
   var half:Vector3=[Vector3(.2295,.375,.311),Vector3(.157,.22,.181),Vector3(.023,.18,.181)][k]
   for j in 36:
    if ((raw[begin+k*36+j]-centre).abs()-half).length_squared()>.000005:return refused(84)
 for i in site.room_hits196.size():
  var shape:CollisionShape3D=site.room_hits196[i]
  if not is_same(shape.shape,source) or (shape.global_position-site.room_hits196[0].global_position-(site.offsets[i]-site.offsets[0])).length_squared()>.00001:return refused(87)
  binding[shape.get_parent()]=i
  groups[i]=[shape,source,raw,box_ranges,first+i*HANDS]
 for batch in site.near_batches:
  var key:String=batch[2]
  if not surfaces.has(key):continue
  var row:int=int(surfaces[key][0])
  if not row_models.has(row):row_models[row]=[]
  if not valid_mesh(batch[0].mesh,surfaces[key]):return refused(95)
  row_models[row].append(batch)
 for j in 3:
  if not valid_mesh(site.distant17.SHELL[j],surfaces["mid"+str(j)]):return refused(98)
 return row_models.size()==6
func valid_mesh(mesh:Mesh,desc:Array)->bool:
 return mesh!=null and mesh.get_surface_count()==1 and mesh.surface_get_array_len(0)==int(desc[1]) and mesh.surface_get_array_index_len(0)==int(desc[2])
func bind_cafe(mapping:Dictionary,w:Node3D)->bool:
 for key:String in mapping:
  var cell:=int(key)
  if not site.cafe_hits196.has(cell):return refused(105)
  var n:CollisionShape3D=site.cafe_hits196[cell]
  var sh:ConcavePolygonShape3D=n.shape
  var pts:=sh.get_faces()
  if pts.size()!=int(mapping[key][0])*36:return refused(109)
  var boxes:Array=[]
  for e:Array in mapping[key][1]:
   var local:=int(e[0])
   var i:=cafe+local
   var begin:=int(e[1])*36
   var kind:=int(e[2])
   var c:Vector3=field.centres[i]
   var half:Vector3=[Vector3(1.33,.0395,.51),Vector3(.224,.26,.21),Vector3(.2195,.165,.0265)][kind]
   if kind==1:c.y-=.209
   if kind==2:
    c.y+=.216
    c.z+=.178*signf(pts[begin].z-c.z)
   for j in 36:
    if ((pts[begin+j]-c).abs()-half).length_squared()>.000005:return refused(123)
   boxes.append([local,begin,begin+36])
   if not fixtures.has(i):fixtures[i]=[cell,[],[]]
   if fixtures[i][0]!=cell:return refused(126)
   fixtures[i][1].append([c,half])
  binding[n.get_parent()]=cell
  groups[cell]=[n,sh,pts,boxes,cafe]
 for obj:MultiMeshInstance3D in w.find_children("Amenity193_*","MultiMeshInstance3D",true,false):
  if not obj.has_meta("pieces196"):continue
  var bases:Array=obj.get_meta("pieces196")
  var kind:=CHAIR if String(obj.name).begins_with("Amenity193_0_") else TABLE
  for j in bases.size():
   var p:Vector3=bases[j].origin
   var match_id:int=assigned.get(Vector3i(roundi(p.x*100.),kind,roundi(p.z*100.)),-1)
   if match_id<0 or not fixtures.has(match_id):return refused(137)
   fixtures[match_id][2].append([obj.multimesh,j,bases[j]])
 if fixtures.size()!=409:return refused(139)
 for i in fixtures:
  if fixtures[i][2].size()!=1:return refused(141)
 for piece in site.meals196:
  var p:Vector3=piece[2].origin
  for i in range(cafe,cafe+90):
   var delta:Vector3=(p-field.centres[i]).abs()
   if delta.x<1.33 and delta.z<.51:
    fixtures[i][2].append(piece)
    break
 menu_id=assigned.get(Vector3i(9116,TABLE,-11382),-1)
 for obj:MeshInstance3D in w.find_children("Lunch16_table*","MeshInstance3D",true,false):
  menu.append([obj,obj.transform])
 assigned.clear()
 return true

func on_box(point:Vector3,half:Vector3,axis:int)->bool:
 var delta:=point.abs()-half
 return absf(delta[axis])<.006 and maxf(delta.x,maxf(delta.y,delta.z))<.007
func pick(body:Object,pt:Vector3,normal:Vector3)->int:
 if not active or not binding.has(body):return -1
 var block:int=binding[body]
 var axis:=normal.abs().max_axis_index()
 if absf(normal[axis])<.98:return -1
 var tile:Vector3i=field.key(pt)
 if not field.grid.has(tile):return -1
 for id:int in field.grid[tile]:
  if id<first or id>=field.first_panel or field.health[id]==0:continue
  if id<cafe:
   if (id-first)/HANDS!=block:continue
   var offset:Vector3=pt-field.centres[id]
   if on_box(offset,Vector3(.2295,.375,.311),axis) or on_box(offset-Vector3(.397,-.155,0),Vector3(.157,.22,.181),axis) or on_box(offset-Vector3(.565,.285,0),Vector3(.023,.18,.181),axis):return id
  elif fixtures[id][0]==block:
   for box in fixtures[id][1]:
    if on_box(pt-box[0],box[1],axis):return id
 return -1

func mark(id:int):
 if not active:return
 var block:int
 if id<cafe:
  block=(id-first)/HANDS
  var local:=(id-first)%HANDS
  masks[block]=int(masks.get(block,0))|(1<<local)
  dirty[block]=int(dirty.get(block,0))|(1<<(local/8))
 else:
  block=fixtures[id][0]
  dirty[block]=1
  clear_cafe[id]=true
  switch_dining(id,false)
 # Coalesce a burst or an area effect into one shape upload per touched body.
 if not waiting:
  waiting=true
  flush.call_deferred()
func switch_dining(id:int,restored:bool):
 for part in fixtures[id][2]:part[0].set_instance_transform(part[1],part[2] if restored else EMPTY)
 if id==menu_id:
  for part in menu:part[0].transform=part[1] if restored else EMPTY
func flush():
 waiting=false
 if not active or dirty.is_empty():return
 var t:=Time.get_ticks_usec()
 var cafe_dirty:=false
 var floor_dirty:=false
 var timing:=Vector3i.ZERO
 for block:int in dirty:
  var stamp:=Time.get_ticks_usec()
  var rec:Array=groups[block]
  var src:PackedVector3Array=rec[2]
  var fresh:=PackedVector3Array()
  var last:=0
  for run in rec[3]:
   if field.health[rec[4]+run[0]]>0:continue
   if last<run[1]:fresh.append_array(src.slice(last,run[1]))
   last=run[2]
  if last<src.size():fresh.append_array(src.slice(last))
  var shape:=ConcavePolygonShape3D.new()
  shape.backface_collision=rec[1].backface_collision
  shape.set_faces(fresh)
  rec[0].shape=shape
  rebind_count+=1
  timing.x+=Time.get_ticks_usec()-stamp
  if block>=site.offsets.size():cafe_dirty=true;continue
  stamp=Time.get_ticks_usec()
  update_far(block)
  timing.y+=Time.get_ticks_usec()-stamp
  var slot:int=site.prior.find(block)
  if slot<0:continue
  floor_dirty=true
  stamp=Time.get_ticks_usec()
  for row in 6:
   if int(dirty[block])&(1<<row):update_row(slot,block,row)
  timing.z+=Time.get_ticks_usec()-stamp
 if floor_dirty:shade_rooms()
 if cafe_dirty:shade_cafe()
 if Time.get_ticks_usec()-t>max_cost:refresh_cost=timing
 dirty.clear()
 max_cost=maxi(max_cost,Time.get_ticks_usec()-t)

func trimmed(source:Mesh,profile:Array,cut:int)->Mesh:
 # Keep the exact GPU vertex stream, UVs and packed tangents. Only repack index ranges.
 # Cache each source once across all 60 rooms. Never mutate a shared source mesh.
 var ranges:=PackedInt32Array()
 var last:=0
 var start:=0
 for seg in profile[3]:
  var end:=int(seg[1])
  if seg[0]>=0 and (cut&(1<<int(seg[0])))!=0:
   if last<start:ranges.append(last);ranges.append(start)
   last=end
  start=end
 if last==0:return source
 if last<start:ranges.append(last);ranges.append(start)
 if ranges.is_empty():return null
 var temp:=ArrayMesh.new()
 var surf:Dictionary=site.template196.get(source,{}).duplicate()
 if not surf.is_empty() and surf.get("index_count",0)==start:
  var idx:PackedByteArray=surf.index_data
  var step:=idx.size()/start
  if step in [2,4] and idx.size()==step*start:
   var bytes:=PackedByteArray()
   for i in range(0,ranges.size(),2):
    bytes.append_array(idx.slice(ranges[i]*step,ranges[i+1]*step))
   surf.index_count=bytes.size()/step
   surf.index_data=bytes
   temp.set("_surfaces",[surf])
   if temp.get_surface_count()==1 and temp.surface_get_array_index_len(0)==surf.index_count:return temp
 # Portable fallback for renderers that don't expose native surface streams.
 var arrays:=source.surface_get_arrays(0)
 var index:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 var reduced:=PackedInt32Array()
 for i in range(0,ranges.size(),2):reduced.append_array(index.slice(ranges[i],ranges[i+1]))
 arrays[Mesh.ARRAY_INDEX]=reduced
 temp=ArrayMesh.new()
 temp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 temp.surface_set_material(0,source.surface_get_material(0))
 return temp
func update_far(room:int):
 var head:MeshInstance3D=site.distant17.roots[room]
 if not far_source.has(room):far_source[room]=head.mesh
 var mesh:Mesh=far_source[room]
 var profile:Array=surfaces["mid"+str(site.distant17.SHELL.find(mesh))]
 head.mesh=trimmed(mesh,profile,masks[room])
func retire_row(tag:int,restore:bool):
 if not live_rows.has(tag):return
 for item in live_rows[tag]:
  if restore:item[0].set_instance_transform(item[1],item[2])
  if is_instance_valid(item[3]):item[3].free()
 live_rows.erase(tag)
func clear_near(restore:bool):
 for tag:int in live_rows.keys():retire_row(tag,restore)
func refresh_near():
 if not active or masks.is_empty():return
 shade_rooms()
 for slot in site.prior.size():
  var room:int=site.prior[slot]
  if not masks.has(room):continue
  for row in 6:
   if int(masks[room])&(255<<(row*8)):update_row(slot,room,row)
func update_row(slot:int,room:int,row:int):
 var tag:=room*6+row
 retire_row(tag,true)
 var cut:int=masks[room]
 var list:Array=[]
 for pack in row_models[row]:
  var mm:MultiMesh=pack[0]
  var key:String=pack[2]
  var change:=trimmed(mm.mesh,surfaces[key],cut)
  if is_same(change,mm.mesh):continue
  var t:Transform3D=pack[1]
  t.origin+=site.offsets[room]
  if "Daily" in key and "Book" in key:t.origin.x+=.04*(room%3-1)
  mm.set_instance_transform(slot,EMPTY)
  var sub:MeshInstance3D
  if change:
   sub=MeshInstance3D.new()
   sub.mesh=change
   sub.material_override=pack[3]
   sub.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   sub.transform=t
   add_child(sub)
  list.append([mm,slot,t,sub])
 live_rows[tag]=list
func reset():
 if not active:return
 dirty.clear()
 for spot in scars.values():spot.free()
 scars.clear()
 clear_near(true)
 for rec in groups.values():
  if not is_same(rec[0].shape,rec[1]):rec[0].shape=rec[1]
 for i in far_source:site.distant17.roots[i].mesh=far_source[i]
 for id in fixtures:
  if field.health[id]==0:switch_dining(id,true)
 masks.clear()
 clear_cafe.clear()
 shade_rooms()
 shade_cafe()
 far_source.clear()
 reset_count+=1
func detach():
 if active:
  reset()
  if site.stone196:site.stone196.set_shader_parameter("clear196",null)
  if site.floor196:site.floor196.set_shader_parameter("clear196",null)
  if site.furniture196==self:site.furniture196=null
 active=false
 field=null
 site=null
func refused(tag:int)->bool:
 print("BIND196 guard ",tag," rows=",row_models.size()," groups=",groups.size()," tables=",fixtures.size())
 return false

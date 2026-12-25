extends Node3D
# One set of reusable detailed furniture for the nearest class. Routing and
# collisions are always in the original school scene; no new interaction boxes.
const PATH:="res://assets/furnish16.bin"
const SIZES:={"station":40,"book":100,"pen":40,"bag":12,"bottle":40,"basket":12,"handle":96,"clock":1,"hour":1,"minute":1,"panel":96,"drape":2,"rail":1}
const BOOKS:=["c49f52","447f79","d1d8b6","4a627c","bd7775","856764","6b7c6b","7a637c"]
const BAGS:=["273540","853f40","363641","1e3545","494754","314235"]
const BOTTLES:=["b46d68","e3d9b6","698581","87a7b2","92958a"]
const PENS:=["32333b","324d63","7c343b"]
var meshes:Dictionary={}
const DIAL_CENTRE:=Vector3(-3.699,2.952,0.)
var batches:Dictionary={}
var contact_proxy:MultiMeshInstance3D
var cast_near:=false
var loaded_index:=-1
var fill_total:=0
var cache_hits:=0
var made:Dictionary={}
var proxy_map:Dictionary={}
var host_mask:RefCounted
var clock_mount:Node3D
var clock_class:=-1
var tick_source:AudioStreamWAV
var rewind_t:=-1.
var rewind_start:=0.
var rewind_played:=0
var far_rooms:=PackedByteArray()
var focus_guard:=true
var allow_far_trim:=true
var entries:Array=[]
var active:=-1
var enabled:=true
var full:Node3D
var base:MeshInstance3D
var fixups:=0
var minute_mark:=-1
var dial_arms:=[0.,0.]
var active_triangles:=0
var build_usec:=0
var last_fit_usec:=0
var fit_total:=0
var material:ShaderMaterial

func read_assets()->bool:
 var fd:=FileAccess.open(PATH,FileAccess.READ)
 if not fd or fd.get_length()<64 or fd.get_length()>750000:return false
 if fd.get_buffer(4).get_string_from_ascii()!="DK16":return false
 var count:=fd.get_32()
 if count!=SIZES.size():return false
 for model in count:
  var id:=fd.get_buffer(16)
  var name16:=id.slice(0,id.find(0)).get_string_from_ascii()
  if not SIZES.has(name16) or meshes.has(name16):return false
  var n:=fd.get_32()
  var m:=fd.get_32()
  if n<3 or n>12500 or m%3!=0 or m<3 or m>30000:return false
  var packed:=fd.get_buffer(44*n).to_float32_array()
  var indices:=fd.get_buffer(m*4).to_int32_array()
  if packed.size()!=11*n or indices.size()!=m:return false
  var xyz:=PackedVector3Array()
  var norms:=PackedVector3Array()
  var colours:=PackedColorArray()
  var flags:=PackedVector2Array()
  xyz.resize(n)
  norms.resize(n)
  colours.resize(n)
  flags.resize(n)
  for q in n:
   var i:=q*11
   xyz[q]=Vector3(packed[i],packed[i+1],packed[i+2])
   norms[q]=Vector3(packed[i+3],packed[i+4],packed[i+5])
   colours[q]=Color(packed[i+6],packed[i+7],packed[i+8])
   flags[q]=Vector2(packed[i+9],packed[i+10])
  var arrays:Array=[]
  arrays.resize(Mesh.ARRAY_MAX)
  arrays[Mesh.ARRAY_VERTEX]=xyz
  arrays[Mesh.ARRAY_NORMAL]=norms
  arrays[Mesh.ARRAY_COLOR]=colours
  arrays[Mesh.ARRAY_TEX_UV]=flags
  arrays[Mesh.ARRAY_INDEX]=indices
  var mesh:=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  mesh.set_meta("faces16",m/3)
  meshes[name16]=mesh
 fd.close()
 return true

func install(data:Dictionary,mask:RefCounted)->bool:
 name="NearestFurnishings"
 hide()
 var start:=Time.get_ticks_usec()
 host_mask=mask
 entries=data.get("compact16",[])
 var rr:Array=data.get("desk_proxy16",[])
 if entries.size()!=15 or rr.size()!=30 or not read_assets():
  enabled=false
  return false
 for k in entries.size():
  if entries[k].get("seated16",[]).size()!=40:
   enabled=false
   return false
 for record:Array in rr:proxy_map[int(record[0])]=record
 far_rooms.resize(entries.size())
 clock_mount=Node3D.new()
 clock_mount.name="ClockInDaylight"
 get_parent().add_child(clock_mount)
 clock_mount.hide()
 var clock_bytes:=FileAccess.get_file_as_bytes("res://assets/clock16.bin")
 if clock_bytes.size()==135360:
  tick_source=AudioStreamWAV.new()
  tick_source.format=AudioStreamWAV.FORMAT_16_BITS
  tick_source.mix_rate=24000
  tick_source.stereo=false
  tick_source.data=clock_bytes
 set_process(false)
 full=Node3D.new()
 full.name="MoldedDesk"
 add_child(full)
 material=ShaderMaterial.new()
 material.shader=preload("res://furniture16.gdshader")
 for key:String in SIZES:
  var mm:=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_custom_data=true
  # Keep the separate vertex colour stream, including rig labels in alpha.
  mm.use_colors=RenderingServer.get_current_rendering_method()=="gl_compatibility"
  mm.mesh=meshes[key]
  mm.instance_count=SIZES[key]
  if mm.use_colors:
   for _white17 in mm.instance_count:mm.set_instance_color(_white17,Color.WHITE)
  mm.visible_instance_count=0
  var geo:=MultiMeshInstance3D.new()
  geo.name=key
  geo.multimesh=mm
  geo.material_override=material
  geo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if key in ["clock","hour","minute"]:clock_mount.add_child(geo)
  else:full.add_child(geo)
  batches[key]=geo
 # Two thin shadow casters per station, a single draw group. Keep all
 # 40 full-detail meshes out of shadow passes. No extra physics nodes.
 var boxes:=MultiMesh.new()
 boxes.transform_format=MultiMesh.TRANSFORM_3D
 var cube:=BoxMesh.new()
 cube.size=Vector3.ONE
 boxes.mesh=cube
 boxes.instance_count=80
 contact_proxy=MultiMeshInstance3D.new()
 contact_proxy.name="NearTableShadow"
 contact_proxy.multimesh=boxes
 contact_proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
 contact_proxy.hide()
 full.add_child(contact_proxy)
 # A tied floor skin avoids the former preparation room's desk AO texture.
 var plane:=PlaneMesh.new()
 plane.size=Vector2(7.505,14.635)
 var tiles:=ShaderMaterial.new()
 tiles.shader=preload("res://deskfloor16.gdshader")
 tiles.set_shader_parameter("stone",preload("res://assets/revision111/maps/terrazzo10-albedo.jpg"))
 base=MeshInstance3D.new()
 base.name="ContactTile"
 base.mesh=plane
 base.position=Vector3(0,.0024,0)
 base.material_override=tiles
 base.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 full.add_child(base)
 var dial:=DIAL_CENTRE
 add("clock",dial)
 add("hour",dial+Vector3(.026,0,0))
 add("minute",dial+Vector3(.031,0,0))
 for key in ["clock","hour","minute"]:batches[key].multimesh.visible_instance_count=1
 build_usec=Time.get_ticks_usec()-start
 print("DESK16 READY ",meshes.size()," components / load ",build_usec," us")
 return true

func add(key:String,at:Vector3,data:=Color(1.,1.,1.,.5),basis:=Basis.IDENTITY)->void:
 var n:=int(made.get(key,0))
 assert(n<SIZES[key])
 var batch:MultiMesh=batches[key].multimesh
 batch.set_instance_transform(n,Transform3D(basis,at))
 batch.set_instance_custom_data(n,data)
 made[key]=n+1

func dye(code:String,tone:float)->Color:
 var tint:=Color(code).srgb_to_linear()
 tint.a=tone
 return tint

func fill(k:int)->void:
 var entry:Dictionary=entries[k]
 var rows:Array=entry.seated16
 made={"clock":1,"hour":1,"minute":1}
 var basket_count:=0
 for j in 40:
  var row:Array=rows[j]
  var station:=Vector3(float(row[0])-28.755,0.,float(row[1]))
  var q:=int(row[2])
  var seed:=(k+3)*443+j*31+q*7
  var tone:=float((seed*13)%97)/96.
  var yaw:=.075*(tone-.5)
  contact_proxy.multimesh.set_instance_transform(j*2,Transform3D(Basis.IDENTITY.scaled(Vector3(.461,.026,.678)),station+Vector3(0,.765,0)))
  contact_proxy.multimesh.set_instance_transform(j*2+1,Transform3D(Basis.IDENTITY.scaled(Vector3(.314,.035,.348)),station+Vector3(.419,.428,0)))
  add("station",station,Color(1.,1. if q>=3 else 0.,1. if q>0 else 0.,tone))
  if q>0:
   for t in (2 if q>5 else 1):
    add("book",station+Vector3(-.047,.782+.0255*t,-.142+.003*t),dye(BOOKS[(seed+t*3)%BOOKS.size()],tone),Basis(Vector3.UP,yaw*(1. if t==0 else -1.)))
  if q in [1,3,6,9]:
   add("book",station+Vector3(-.012,.5555,tone*.151-.085),dye(BOOKS[(seed+3)%BOOKS.size()],tone),Basis(Vector3.UP,yaw*5.))
  if q>=3:
   add("pen",station+Vector3(.042,.783,.226),dye(PENS[seed%3],tone),Basis(Vector3.UP,yaw*4.))
  if q<3 and basket_count<4 and (seed%3==1 or j>=33):
   add("basket",station+Vector3(-.068,.783,.155))
   basket_count+=1
  elif q in [2,4,7,10] and seed%4!=1:
   add("bottle",station+Vector3(-.154,.783,.273),dye(BOTTLES[seed%BOTTLES.size()],tone))
  if int(row[3])==1:
   add("bag",station+Vector3(.69,-.003,yaw*.85),dye(BAGS[seed%BAGS.size()],tone),Basis(Vector3.UP,yaw*1.5).scaled(Vector3(.785,1.,.94)))
 for col in 8:
  var cx:=28.803-28.755+(col-3.5)*.469+(.168 if col%2==0 else -.168)
  for level in 4:
   add("panel",Vector3(.048+(col-3.5)*.469,.278+.389*level,-7.0597),dye(["d2a26e","c89764","ce9b66"][(col+level+k)%3],float((col*7+level*3+k)%24)/24.),Basis(Vector3.UP,-PI*.5).scaled_local(Vector3(1.,.376,.456)))
   add("handle",Vector3(cx,.281+.389*level,-7.056),Color.WHITE,Basis(Vector3.UP,-PI*.5))
 for col in 16:
  var cz:=-5.26+.72*col+(.288 if col%2==0 else -.288)
  for level in 4:
   add("panel",Vector3(3.308,.248+.363*level,-5.26+.72*col),dye(["ca9661","cf9b63","c89360"][(col+level+k)%3],float((col*3+level*5+k)%28)/28.),Basis(Vector3.UP,PI).scaled_local(Vector3(1.,.352,.709)))
   add("handle",Vector3(3.3065,.2495+.363*level,cz),Color.WHITE,Basis(Vector3.UP,PI))
 var first_width:=.68+.087*(k%5)
 var last_width:=.86+.092*((k+4)%5)
 add("rail",Vector3.ZERO)
 add("drape",Vector3(-3.665+first_width*.5,0.,7.192),dye("edeced",float(k)/15.),Basis.IDENTITY.scaled(Vector3(first_width,1.,1.)))
 add("drape",Vector3(3.665-last_width*.5,0.,7.192),dye("f6f3f4",float(k+3)/15.),Basis.IDENTITY.scaled(Vector3(last_width,1.,1.)))
 active_triangles=2
 for key:String in batches:
  var total:=int(made.get(key,0))
  var b:MultiMesh=batches[key].multimesh
  b.visible_instance_count=total
  active_triangles+=int(meshes[key].get_meta("faces16"))*total

func tell_time(phase:String,answer:bool)->void:
 if clock_class<0:return
 var when:=int({"morning":433,"day":733,"dusk":1093,"night":1153}.get(phase,733))
 if answer:when=when-when%60+34
 if minute_mark==when:return
 stop_rewind()
 minute_mark=when
 set_hands(0.)

func set_hands(back:float)->void:
 dial_arms[0]=-TAU*(float(minute_mark%720)-back)/720.
 dial_arms[1]=-TAU*(float(minute_mark%60)-back)/60.
 for k in 2:
  var mm:MultiMesh=batches["hour" if k==0 else "minute"].multimesh
  # Never read a buffer back from hardware merely to rotate two clock hands.
  var pivot:=DIAL_CENTRE+Vector3(.026 if k==0 else .031,0.,0.)
  mm.set_instance_transform(0,Transform3D(Basis(Vector3.RIGHT,float(dial_arms[k])),pivot))

func start_rewind()->bool:
 if clock_class<0 or rewind_t>=0. or minute_mark<0 or minute_mark%60!=34:return false
 rewind_played+=1
 rewind_t=0.
 rewind_start=float(minute_mark)
 set_process(true)
 return true

func stop_rewind()->void:
 if rewind_t<0.:return
 rewind_t=-1.
 set_hands(0.)
 set_process(false)

func _process(delta:float)->void:
 if rewind_t<0.:return
 rewind_t+=delta
 if rewind_t>=2.82:
  stop_rewind()
  return
 var back:=21.
 if rewind_t<1.60:
  back=roundf(10.5*(1.-cos(PI*rewind_t/1.6)))
 elif rewind_t>2.45:
  back*=1.-smoothstep(2.45,2.82,rewind_t)
 set_hands(back)

func swap_lowcost(room:int,detailed:bool)->void:
 if room<0:return
 for pack in host_mask.records:
  if int(pack[0])!=room:continue
  var geo:=pack[1] as MultiMeshInstance3D
  var cell:=int(pack[3])
  if not proxy_map.has(cell):continue
  var trim_distant:=far_rooms[room]==1 and geo.visibility_range_end==0.
  var visible_count:=int(proxy_map[cell][1]) if detailed or trim_distant else -1
  # Only full rooms use this path. Local camera checks keep each whole compact group.
  if geo.multimesh.instance_count!=int(proxy_map[cell][1])+int(proxy_map[cell][2]):continue
  geo.multimesh.visible_instance_count=visible_count
  fixups+=1

func within_sight(q:Vector3,view:Vector3)->bool:
 # Never occupy a staircase with an unseen classroom's hero objects.
 # The solid end walls carry no door. Both actual doors face the gallery;
 # approach the outer windows from the opposite side.
 if q.z>= -7.415 and q.z<=7.39:return absf(q.x)<3.86
 if view.length_squared()<.005:return absf(q.x)<3.86
 if q.z>7.39:return view.z< -.145 and absf(q.x)<4.65
 if view.z<.16:return false
 var t:=(-7.44-q.z)/view.z
 var x:=q.x+view.x*t
 var reach:=1.105+clampf(t*.32,0.,1.1)
 return minf(absf(x+2.595),absf(x-2.695))<reach

func refresh(index:int,at:Vector3,tier:int,view:=Vector3.ZERO)->void:
 var next:=-1
 var reading:=-1
 if not enabled and far_rooms.is_empty():return
 for i in far_rooms.size():
  var d:float=at.distance_squared_to(host_mask.where[i])
  var off:=allow_far_trim and enabled and d>(72.*72. if far_rooms[i]==1 else 83.*83.)
  if off!=(far_rooms[i]==1):
   far_rooms[i]=1 if off else 0
   swap_lowcost(i,i==active)
 if enabled and index>=0:
  var q:Vector3=at-host_mask.where[index]
  var pad:=.34 if active==index else 0.
  if absf(q.x)<7.1+pad and q.z> -10.45-pad and q.z<8.9+pad and q.y> -.38-pad and q.y<2.37+pad and (not focus_guard or within_sight(q,view)):
   reading=index
   if tier<3:next=index
 if reading!=clock_class:
  stop_rewind()
  clock_class=reading
  minute_mark=-1
  clock_mount.visible=clock_class>=0
  if clock_class>=0:clock_mount.position=host_mask.where[clock_class]
 var needs_cast:=next>=0 and tier<=1
 if cast_near!=needs_cast:
  cast_near=needs_cast
  contact_proxy.visible=cast_near
  batches.drape.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_near else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if next==active:return
 var tick:=Time.get_ticks_usec()
 swap_lowcost(active,false)
 active=next
 if next<0:
  hide()
  return
 position=host_mask.where[next]
 # Inventory and color are deterministic, snapshots for each class stay
 # read-only. Time and written replies are updated separately on each visit.
 if loaded_index!=next:
  fill(next)
  fill_total+=1
  loaded_index=next
 else:
  cache_hits+=1
 swap_lowcost(active,true)
 show()
 fit_total+=1
 last_fit_usec=Time.get_ticks_usec()-tick

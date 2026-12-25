extends RefCounted
var land17=preload("res://surface17.gd").new()
var cell_faces16:=6
var cell_count16:=0
var box_total16:=0

var offsets:Array[Vector3]=[]
var near_batches:Array=[]
# References only. Exploration keeps the authored shapes and draw batches unchanged.
var room_hits196:Array[CollisionShape3D]=[]
var cafe_hits196:Dictionary={}
var meals196:Array=[]
var furniture196:Node
var floor196:ShaderMaterial
var stone196:ShaderMaterial
var template196:Dictionary={}
# Read packed, shared desk buffers once before any of these surfaces enter a frame.
# Asking the renderer for them during a hit forces GPU readback on OpenGL.
func remember196(source:Mesh):
 if template196.has(source):return
 var data=source.get("_surfaces")
 var raw:Dictionary=data[0].duplicate() if data and data.size()==1 and data[0].has("index_data") else {}
 raw.erase("lods")
 template196[source]=raw
var prior:Array=[]
var floor_light:Node3D
var scene_data:Dictionary
var detail_roots:Array=[]
var fine_set:Array[MultiMeshInstance3D]=[]
var item_labels:Array[Label3D]=[]
var active_budget:=-1
var decks17:Node3D
var admin17:Node3D
var glazing17:Node3D
var distant17:Node3D
var separate_floors:=true
func apply_budget(tier:int)->void:
 # Pressure tiers only trim tiny distant props, not the structural shell or interactive paper.
 if active_budget==tier:return
 active_budget=tier
 if is_instance_valid(admin17):admin17.apply_budget(tier)
 if is_instance_valid(decks17):decks17.apply_budget(tier)
 if is_instance_valid(glazing17):glazing17.adjust(tier)
 if is_instance_valid(distant17):distant17.adjust(tier)
 for cell in fine_set:
  cell.visibility_range_end=[26.,26.,24.,21.5,19.][tier]
  cell.visibility_range_end_margin=1.75
 for tag in item_labels:
  tag.visibility_range_end=[52.,50.,44.,39.,34.][tier]
  tag.visibility_range_end_margin=1.8

var origin:=Vector3(124.7,11.83,-22)
func retire(obj:Node)->void:
 obj.get_parent().remove_child(obj)
 obj.queue_free()
func trim_colliders(branch:Node)->void:
 for n in branch.find_children("*","MeshInstance3D",true,false):
  var key:=String(n.name)
  if key.begins_with("COL_IN_") or key.begins_with("COL_TEACH_") or key.begins_with("COL_08_LAB") or key in ["COL_ART","COL_BRIDGES","COL_HERO_LOW","COL_HERO_L1","COL_HERO_L2","COL_HERO_L3","COL_HERO_J","COL_HERO_H","COL_HERO_H2","COL_HERO_G","COL_HERO_E"]:
   retire(n)
func clean(g:Node3D)->void:
 for m in g.model_world.find_children("*","MeshInstance3D",true,false):
  var k:=String(m.name)
  if k in ["IN_HERO_A","IN_HERO_OFFICE_A"]:continue
  if k.begins_with("IN_") or k.begins_with("OUT_EDU") or k in ["OUT_ART","OUT_BRIDGE","OUT_G","OUT_J","OUT_E","OUT_SIGNS"]:retire(m)
 if not g.has_node("EvidenceRefinements08"):return
 for m in g.get_node("EvidenceRefinements08").find_children("*","MeshInstance3D",true,false):
  if String(m.name).begins_with("COR08") or String(m.name).begins_with("R08") or String(m.name).begins_with("LAB08"):retire(m)
func build(g:Node3D)->bool:
 return build_cells17(g) and build_classes17(g)
func build_cells17(g:Node3D)->bool:
 if scene_data.is_empty() or item_labels.is_empty():
  var sign_set:=preload("res://words17.gd").new()
  if not sign_set.mount17(g):return false
  scene_data=sign_set.scene_data
  item_labels=sign_set.item_labels
 var f:=FileAccess.open("res://assets/v14.bin",FileAccess.READ)
 if f==null:return false
 var cells:=f.get_32()
 var stair_finish:=preload("res://stairs189.gd").new()
 if not stair_finish.load_index(f,cells):return false
 var shader:=ShaderMaterial.new()
 floor196=shader
 var unit:Mesh=preload("res://facet_build16.gd").build(shader,f.get_length(),cells,g.sun)
 cell_faces16=3 if unit is ArrayMesh else 6
 cell_count16=cells
 shader.set_shader_parameter("brick",preload("res://assets/evidence08_red_bricks_04-diff.jpg"))
 shader.set_shader_parameter("brick_relief17",preload("res://assets/evidence08_red_bricks_04-nor_gl.jpg"))
 shader.set_shader_parameter("stone",preload("res://assets/revision111/maps/terrazzo10-albedo.jpg"))
 shader.set_shader_parameter("paving",preload("res://assets/evidence08_concrete_pavement_02-diff.jpg"))
 shader.set_shader_parameter("shadow_map",preload("res://assets/indirect14.png"))
 room_mask16.load_schedule(scene_data)
 var finish190:=preload("res://finish190.gd").new()
 finish190.prepare()
 var hall184:=preload("res://art184/fit.gd").new()
 if not hall184.read_delta():return false
 for i in cells:
  var count:=f.get_32()
  box_total16+=count
  var fine:=f.get_32()
  var mm:=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.use_custom_data=true
  mm.mesh=unit
  mm.instance_count=count
  var surface_buffer:=preload("res://art172/coats.gd").apply(i,f.get_buffer(count*80).to_float32_array())
  surface_buffer=preload("res://art172/finish172.gd").paint(i,surface_buffer)
  surface_buffer=preload("res://art173/finish.gd").fit(i,surface_buffer)
  surface_buffer=preload("res://art174/fit.gd").fit(i,surface_buffer)
  surface_buffer=hall184.meshes.get(i,surface_buffer)
  if i in [309,310,335,340]:surface_buffer=preload("res://gym184.gd").screen(i,surface_buffer)
  surface_buffer=stair_finish.finish(i,surface_buffer)
  surface_buffer=finish190.style(i,surface_buffer)
  if surface_buffer.is_empty():continue
  if surface_buffer.size() != count * 20:
   mm.instance_count = int(surface_buffer.size() / 20.)
  mm.buffer=surface_buffer
  if i in [269,270,271,275,276,277,278,288]:
   for n in mm.instance_count:
    var j:int=n*20
    if surface_buffer[j+7]<5.739 or surface_buffer[j+7]>5.87:continue
    var dims:=Vector3i(roundi(surface_buffer[j]*1000.),roundi(surface_buffer[j+5]*1000.),roundi(surface_buffer[j+10]*1000.))
    if dims not in [Vector3i(480,23,338),Vector3i(425,4,282),Vector3i(18,9,201),Vector3i(278,2,142),Vector3i(9,8,253),Vector3i(320,4,180)]:continue
    var local:=Vector3(surface_buffer[j+3],surface_buffer[j+7],surface_buffer[j+11])
    var t:=Transform3D(Basis(Vector3(surface_buffer[j],surface_buffer[j+4],surface_buffer[j+8]),Vector3(surface_buffer[j+1],surface_buffer[j+5],surface_buffer[j+9]),Vector3(surface_buffer[j+2],surface_buffer[j+6],surface_buffer[j+10])),local)
    meals196.append([mm,n,t])
  var v:=MultiMeshInstance3D.new()
  v.multimesh=mm
  v.name="Block14_"+str(i)
  if not hall184.meshes.has(i):preload("res://art172/coats.gd").accents(i,surface_buffer,v)
  room_mask16.attach_cell(i,v)
  if fine:
   fine_set.append(v)
   v.visibility_range_end=26
   v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  g.add_child(v)

 finish190.mount(g,unit)
 preload("res://art173/cantilever.gd").mount(g)
 preload("res://art174/court.gd").mount(g)
 preload("res://gym184.gd").folded_roof(g)

 print("STAIRS189 ",stair_finish.treads," treads / ",stair_finish.soffits," soffits")
 print("CELL16 groups=",cell_count16," boxes=",box_total16," faces=",cell_faces16)
 g.record_boot16("meta_cells")
 var sets:=f.get_32()
 for i in sets:
  var length:=f.get_32()
  var raw:=f.get_buffer(length*12).to_float32_array()
  if hall184.shapes.has(i):
   raw=hall184.shapes[i]
   length=raw.size()/3
   if length==0:continue
  var pts:=PackedVector3Array()
  pts.resize(length)
  for k in length:pts[k]=Vector3(raw[k*3],raw[k*3+1],raw[k*3+2])
  var shape:=ConcavePolygonShape3D.new()
  shape.backface_collision=true
  shape.set_faces(pts)
  cafe_hits196[i]=add_shape(g,shape,Vector3.ZERO)
 if f.get_position()!=f.get_length():return false
 var apron17:=preload("res://trackedge17.gd").new()
 g.add_child(apron17)
 apron17.install17()
 var yard_apron17:=preload("res://courtyard_apron17.gd").new()
 g.add_child(yard_apron17)
 yard_apron17.install17()
 g.record_boot16("collision_cells")
 glazing17=preload("res://glazing17.gd").new()
 g.add_child(glazing17)
 if not glazing17.install(g,scene_data):return false
 var beds:=preload("res://beds17.gd").new()
 g.add_child(beds)
 beds.install(scene_data)
 decks17=preload("res://deck17.gd").new()
 g.add_child(decks17)
 if not decks17.install(scene_data):return false
 admin17=preload("res://a09rooms17.gd").new()
 g.add_child(admin17)
 if not admin17.install(scene_data):return false
 g.record_boot16("labels")
 return true
func build_classes17(g:Node3D)->bool:
 var cfg:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/revision111/input11.json"))
 for row in cfg.visual:
  if row.label in ["C13_KeptVisual","C13_KeptCorridorFixture"]:continue
  var v:Node3D=g.revision111.import_checked(row.path,row.sha256)
  v.name=row.label
  v.hide()
  g.revision111.clean_filters(v)
  g.add_child(v)
  detail_roots.append(v)
  g.record_boot16("class_"+row.label)
 var at_classroom:Vector3=land17.classroom
 var collider:Shape3D=land17.prototype
 if collider==null:
  var proxy:Node3D=g.revision111.import_checked(cfg.collision.path,cfg.collision.sha256)
  var src:=proxy.find_child("COL_11_CLASSROOM",true,false) as MeshInstance3D
  collider=src.mesh.create_trimesh_shape()
  at_classroom=src.position
  proxy.free()
 for pos in scene_data.rooms:
  var delta:=Vector3(pos[0],pos[1],pos[2])
  offsets.append(delta)
  room_hits196.append(add_shape(g,collider,delta+at_classroom))
 g.record_boot16("room_colliders")
 print("SITE15 bridges=",scene_data.bridges.size()," cells=",cell_count16," collision sets=",scene_data.get("collision_sets",g.collision_count-offsets.size())," classrooms=",offsets.size())
 if scene_data.get("lifts16",[]).size()!=3:return false
 arm_lobbies(g)
 if not valid_schedule16():return false
 style16=preload("res://style16.gd").new()
 g.add_child(style16)
 style16.install(scene_data)
 g.record_boot16("style_init")
 style16.furnish(scene_data,room_mask16)
 return true
func add_shape(g:Node3D,shape:Shape3D,at:Vector3)->CollisionShape3D:
 var body:=StaticBody3D.new()
 var hit:=CollisionShape3D.new()
 hit.shape=shape
 body.position=at
 body.add_child(hit)
 g.add_child(body)
 g.collision_count+=1
 return hit
func prepare_lights(g:Node3D)->void:
 floor_light=Node3D.new()
 g.add_child(floor_light)
 for x in [121.5,127.8]:
  for z in [-18.2,-25.6]:
   var l:=SpotLight3D.new()
   l.position=Vector3(x,14.73,z)
   l.rotation_degrees.x=-90
   l.spot_range=7.8
   l.spot_angle=71.
   l.spot_angle_attenuation=.72
   l.spot_attenuation=.86
   l.light_color=Color("fff8f1")
   l.light_energy=1.68
   floor_light.add_child(l)
func classrooms(g:Node3D)->void:
 var apertures:=preload("res://aperture17.gd").new()
 distant17=preload("res://mid17.gd").new()
 g.add_child(distant17)
 distant17.build(offsets,origin)
 for obj in g.get_children():
  if obj is OmniLight3D and obj!=g.window_bounce:obj.reparent(floor_light)
 for parent in detail_roots:
  for mesh:MeshInstance3D in parent.find_children("*","MeshInstance3D",true,false):
   var key:=String(mesh.name)
   if parent.name=="Fictional_Student_Bulletin_A":
    if not (key.begins_with("R11_Bulletin_DarkMount") or key.begins_with("R11_Bulletin_GreenWriting") or key.begins_with("R11_Capped_") or key.begins_with("R11_Chalk_Tray") or key.begins_with("R11_Chalkboard_Cloth") or key.begins_with("R11_Remnant_Chalk")):continue
   if key=="J11_Room__FloorJoint":continue
   var shell:=key.begins_with("J13_") or "Glass" in key or "Clerestory" in key
   var mm:=MultiMesh.new()
   mm.transform_format=MultiMesh.TRANSFORM_3D
   if key=="J11_Room__Floor":
    mm.mesh=apertures.paved()
   elif key=="J11_OutdoorViewGlass__ExteriorClearGlass":
    mm.mesh=apertures.glazing()
   else:mm.mesh=mesh.mesh
   mm.instance_count=offsets.size() if shell else 5
   var item:=MultiMeshInstance3D.new()
   item.multimesh=mm
   item.material_override=mesh.material_override
   glazing17.classroom(key,item)
   if key=="J11_Room__Floor":stone196=item.material_override
   if shell:
    for i in offsets.size():
     var t:=mesh.global_transform
     t.origin+=offsets[i]
     if "Curtain" in key:t.origin.x+=.09*(i%3-1)
     mm.set_instance_transform(i,t)
   else:
    near_batches.append([mm,mesh.global_transform,key,item.material_override])
    item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   g.add_child(item)
  parent.hide()
 # One opaque batch replaces the superseded 20-strip FloorJoint draw.
 # It follows the same at-most-three nearest rooms as the actual desks.
 var detail:=MultiMeshInstance3D.new()
 var frames:=MultiMesh.new()
 frames.transform_format=MultiMesh.TRANSFORM_3D
 frames.mesh=apertures.joinery()
 frames.instance_count=5
 detail.name="SillLines17"
 detail.multimesh=frames
 detail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 near_batches.append([frames,Transform3D.IDENTITY,"SillLines17"])
 g.add_child(detail)
 classroom178=preload("res://art178/room.gd").new()
 g.add_child(classroom178)
 classroom178.mount(origin,offsets)
 var begin196:=Time.get_ticks_usec()
 for pack in near_batches:
  var label196:String=pack[2]
  if label196.begins_with("J11_Row") or (label196.begins_with("J11_Daily") and not label196.begins_with("J11_DailyEnds")):remember196(pack[0].mesh)
 for model196 in distant17.SHELL:remember196(model196)
 print("BUFFER196 ",template196.size()," templates / ",Time.get_ticks_usec()-begin196," us")
 refresh(g,Vector3(205.3485,7.98,-60.18))
func refresh(g:Node3D,at:Vector3)->void:
 if is_instance_valid(style16):
  var view:=Vector3.ZERO
  var camera:=g.get_viewport().get_camera_3d()
  if is_instance_valid(camera):view=-camera.global_basis.z
  style16.refresh(at,active_budget,view)
 room_mask16.update_visible(at,not is_instance_valid(g.player) or g.player.flying or g.player.landing)
 var hits:Array=[]
 for i in offsets.size():
  var delta:=at-(origin+offsets[i]+Vector3.UP*1.45)
  delta.y*=3.
  if delta.length_squared()<455.:hits.append([delta.length_squared(),i])
 hits.sort_custom(func(a,b):return a[0]<b[0])
 var chosen:Array=[]
 for i in mini(3,hits.size()):chosen.append(hits[i][1])
 # The same three classroom proxies used to include full props both above
 # and below the player's slab, submitted together in every draw. Only cull
 # those co-located rooms; never cull the exterior, windows or doorway.
 if separate_floors and chosen.size()>1 and is_instance_valid(g.player) and not g.player.flying and not g.player.landing:
  var base:Vector3=offsets[chosen[0]]
  var local:=at-origin-base
  if absf(local.x)<6.25 and local.z> -9.87 and local.z<7.34 and local.y> -.085 and local.y<1.15:
   for j in range(chosen.size()-1,0,-1):
    var above:Vector3=offsets[chosen[j]]-base
    if absf(above.y)>3.4 and absf(above.x)<.05 and absf(above.z)<.05:chosen.remove_at(j)
 if is_instance_valid(classroom178):classroom178.observe(chosen)
 if chosen==prior:return
 if is_instance_valid(furniture196):furniture196.clear_near(false)
 prior=chosen
 if is_instance_valid(distant17):distant17.observe(chosen)
 floor_light.visible=not chosen.is_empty()
 if floor_light.visible:floor_light.position=offsets[chosen[0]]
 for pack in near_batches:
  var mm:MultiMesh=pack[0]
  var limit:=mini(1,chosen.size()) if "hero_school" in pack[2] else chosen.size()
  mm.visible_instance_count=limit
  for i in limit:
   var tr:Transform3D=pack[1]
   tr.origin+=offsets[chosen[i]]
   if is_instance_valid(classroom178) and classroom178.replaces(chosen[i],pack[2]):
    tr=classroom178.quiet_old_fixture()
   if "Curtain" in pack[2]:tr.origin.x+=preload("res://aperture17.gd").gather(pack[2],chosen[i])
   if "Daily" in pack[2] and "Book" in pack[2]:tr.origin.x+=.04*(chosen[i]%3-1)
   mm.set_instance_transform(i,tr)
   if pack[2]=="ChalkA15" or pack[2]=="ChalkB15":
    style16.chalk.fill_batch(mm,i,chosen[i],0 if pack[2]=="ChalkA15" else 1)
 if is_instance_valid(furniture196):furniture196.refresh_near()

var style16:Node3D
var classroom178:Node3D
var room_mask16:=preload("res://classroom_lod16.gd").new()
var lift_guards:Array=[]
func arm_lobbies(g:Node3D)->void:
 # Fail closed even in a geometry-only inspection or a missing day module.
 var steel:=StandardMaterial3D.new()
 steel.albedo_color=Color("939896")
 var door:=BoxMesh.new()
 door.size=Vector3(.066,2.24,1.287)
 door.material=steel
 for site:Dictionary in scene_data.lifts16:
  var gates:Array=[]
  var body:=StaticBody3D.new()
  body.name="LiftBulkhead"+str(int(site.wing))
  body.collision_layer=1
  body.collision_mask=0
  g.add_child(body)
  for y in site.floor_points:
   var poly:=BoxShape3D.new()
   poly.size=Vector3(.162,2.282,1.334)
   var col:=CollisionShape3D.new()
   col.shape=poly
   col.position=Vector3(site.x+.104,float(y)+1.137,site.z)
   body.add_child(col)
   var vis:=MeshInstance3D.new()
   vis.mesh=door
   vis.position=col.position
   body.add_child(vis)
   gates.append({"shape":col,"back":vis})
  lift_guards.append(gates)

func valid_schedule16()->bool:
 var floor_rows:Array=scene_data.get("schedule16",[])
 var compact:Array=scene_data.get("compact16",[])
 if floor_rows.size()!=18 or compact.size()!=15 or scene_data.bridges.size()!=4:return false
 var seen_floors:Dictionary={}
 var used_regular:Dictionary={}
 var used_compact:Dictionary={}
 var records:Dictionary={}
 for r:Dictionary in compact:
  if records.has(r.id) or r.get("type","")!="compact" or r.entry_x.size()!=2:return false
  records[r.id]=r
 var totals:=0
 var special:=0
 for level:Dictionary in floor_rows:
  var floor_id:="%d/%d"%[int(level.wing),int(level.level)]
  if seen_floors.has(floor_id) or not int(level.wing) in [1,2,3] or not int(level.level) in [1,2,3,4,5,6]:return false
  seen_floors[floor_id]=true
  if level.designation=="estimated_special":
   if not level.rooms.is_empty():return false
   special+=1
   continue
  if level.designation!="ordinary" or level.rooms.size()!=5 or level.left_office!=false:return false
  if int(level.right_end.offices)!=1 or int(level.right_end.platforms)!=1 or int(level.right_end.toilet_zones)!=1 or int(level.right_end.nonconnecting_toilet_entries)!=2:return false
  var compact_on_floor:=0
  for unit:Dictionary in level.rooms:
   if unit.type=="compact":
    if not records.has(unit.id) or used_compact.has(unit.id):return false
    used_compact[unit.id]=true
    compact_on_floor+=1
   elif unit.type=="direct":
    var key:=int(unit.offset_key)
    if key<0 or key>=offsets.size() or used_regular.has(key):return false
    if (origin+offsets[key]).distance_to(Vector3(unit.position[0],unit.position[1],unit.position[2]))>.02:return false
    used_regular[key]=true
   else:return false
   totals+=1
  if compact_on_floor!=1:return false
 return special==3 and totals==75 and used_regular.size()==offsets.size() and used_compact.size()==compact.size()

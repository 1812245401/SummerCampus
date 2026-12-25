extends Node3D
# Authored in game-world metres. Existing physical barriers and frames
# remain; only panes and the upper filaments use blended geometry.
var flat:ShaderMaterial
var volume:ShaderMaterial
var dark:ShaderMaterial
var weave:ShaderMaterial
var pane_count:=0
var wires_count:=0
var original_classes:=0
var legacy_faces:Dictionary={}
var surfaces:Array[MeshInstance3D]=[]
var meshes:Array[MeshInstance3D]=[]

func _init()->void:
 name="CampusGlass17"
 flat=ShaderMaterial.new()
 flat.shader=preload("res://window17.gdshader")
 volume=flat.duplicate() as ShaderMaterial
 volume.set_shader_parameter("optical_depth",.064)
 dark=flat.duplicate() as ShaderMaterial
 dark.set_shader_parameter("optical_depth",.093)
 dark.set_shader_parameter("tint",Color("758b91"))
 dark.set_shader_parameter("surface_roughness",.295)
 weave=ShaderMaterial.new()
 weave.shader=preload("res://wire17.gdshader")

func install(host:Node3D,scene:Dictionary)->bool:
 if scene.get("mirrors17",[]).size()!=72:return false
 var panels:Array=scene.get("panes17",[])
 var nets:Array=scene.get("wires17",[])
 if panels.size()<700 or nets.size()!=4:return false
 pane_count=panels.size()
 wires_count=nets.size()
 assemble(panels,false)
 assemble(nets,true)
 # Corresponds one-to-one to the eight crossing wire grids. Only replace
 # the 792 fine strands on the four approach panels, never a waist rail.
 var span:=weave
 weave=ShaderMaterial.new()
 weave.shader=preload("res://approach_net17.gdshader")
 var approaches:Array=[[173.252,17.291,-50.355,0.0,2.922,13.714],[176.748,17.291,-50.355,0.0,2.922,13.714],[120.252,17.291,-21.355,0.0,2.922,13.714],[123.748,17.291,-21.355,0.0,2.922,13.714]]
 assemble(approaches,true)
 wires_count+=approaches.size()
 weave=span
 for branch_name:String in ["CampusGeometry","A09_HeroSegment"]:
  var root:Node=host.get_node_or_null(NodePath(branch_name))
  if is_instance_valid(root):replace_legacy(root)
 print("GLAZING17 flat=",pane_count," wires=",wires_count," batches=",surfaces.size()," backed=72 legacy=",legacy_faces.size())
 return true

func adjust(tier:int)->void:
 # A pane in front of the viewer must never disappear because a budget
 # changed. Only tiny filaments beyond their useful angular size recede.
 for m in meshes:
  m.visibility_range_end=[55.,53.,49.,45.,42.][tier]
  m.visibility_range_end_margin=2.7

func assemble(items:Array,nets:bool)->void:
 var groups:Dictionary={}
 for i in items.size():
  var row:Array=items[i]
  var v:=Vector3(row[0],row[1],row[2])
  var key:=Vector3i(i,0,0) if nets else Vector3i(floori(v.x/26.),floori(v.y/11.6),floori(v.z/24.))
  if not groups.has(key):groups[key]=[]
  groups[key].append(row)
 for key in groups:
  var verts:=PackedVector3Array()
  var norms:=PackedVector3Array()
  var uv:=PackedVector2Array()
  var indices:=PackedInt32Array()
  for row:Array in groups[key]:
   var index:=verts.size()
   var center:=Vector3(row[0],row[1],row[2])
   var r:Vector3=Vector3.RIGHT if row[3]>row[5] else Vector3.BACK
   var n:Vector3=r.cross(Vector3.UP)
   var w:=maxf(row[3],row[5])
   var h:=float(row[4])
   for pt:Vector2 in [Vector2.ZERO,Vector2.UP*-1.,Vector2.ONE,Vector2.RIGHT]:
    verts.append(center+r*(pt.x-.5)*w+Vector3.UP*(pt.y-.5)*h)
    norms.append(n)
    uv.append(pt*Vector2(w,h))
   indices.append_array(PackedInt32Array([index,index+1,index+2,index,index+2,index+3]))
  var arrays:Array=[]
  arrays.resize(Mesh.ARRAY_MAX)
  arrays[Mesh.ARRAY_VERTEX]=verts
  arrays[Mesh.ARRAY_NORMAL]=norms
  arrays[Mesh.ARRAY_TEX_UV]=uv
  arrays[Mesh.ARRAY_INDEX]=indices
  var model:=ArrayMesh.new()
  model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  model.surface_set_material(0,weave if nets else flat)
  var node:=MeshInstance3D.new()
  node.name=("BridgeWeave_" if nets else "Panes_")+str(get_child_count())
  node.mesh=model
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
  if nets:meshes.append(node)
  else:surfaces.append(node)
  add_child(node)
 
func replace_legacy(root:Node)->void:
 for node:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
  var tag:=String(node.name)
  if not node.mesh:continue
  if tag=="A09_Facade__Shade_DeepCavity":
   # The real east and west study rooms now back all twelve old painted dark slots.
   # Glass and mullions keep their own mesh; walkers still meet the solid perimeter.
   node.visible=false
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  elif tag.begins_with("A09_Facade__Glass_Laminated_"):
   for i in node.mesh.get_surface_count():
    node.set_surface_override_material(i,dark)
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   legacy_faces[tag]=node.mesh.get_surface_count()
  elif tag=="OUT_N" or tag=="OUT_S" or tag.begins_with("OUT_SITE_"):
   for i in node.mesh.get_surface_count():
    var mat:=node.mesh.surface_get_material(i)
    if mat and mat.resource_name.to_lower().contains("blue glazing"):
     node.set_surface_override_material(i,volume)
     legacy_faces[tag]=int(legacy_faces.get(tag,0))+1

func classroom(tag:String,item:MultiMeshInstance3D)->void:
 if tag.begins_with("J13_DirectLeaves__Glass_Observation") or tag.begins_with("J11_OutdoorViewGlass__ExteriorClearGlass") or tag.begins_with("J13_DirectLeaves__HighGlass"):
  item.name="Through17_"+tag
  item.material_override=flat if tag=="J11_OutdoorViewGlass__ExteriorClearGlass" else volume
  item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  original_classes+=1

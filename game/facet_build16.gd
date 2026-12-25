extends RefCounted
# Opaque rectangular solids with positive scales, as authored by site16e.
# Keep the three positive faces verbatim. In the vertex pass each flips to
# the visible side. No controller/collision data is changed by this class.
static func unit_mesh(surface:ShaderMaterial)->ArrayMesh:
 var source:=BoxMesh.new().get_mesh_arrays()
 var p:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
 var n:PackedVector3Array=source[Mesh.ARRAY_NORMAL]
 var triangles:PackedInt32Array=source[Mesh.ARRAY_INDEX]
 if p.size()!=24 or n.size()!=24 or triangles.size()!=36:return null
 var next_p:=PackedVector3Array()
 var next_n:=PackedVector3Array()
 var next_tri:=PackedInt32Array()
 var remap:={}
 for j in p.size():
  if n[j].dot(Vector3.ONE)<.9:continue
  remap[j]=next_p.size()
  next_p.append(p[j])
  next_n.append(n[j].round())
 for j in triangles:
  if remap.has(j):next_tri.append(remap[j])
 if next_p.size()!=12 or next_n.size()!=12 or next_tri.size()!=18:return null
 var arrays:Array=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=next_p
 arrays[Mesh.ARRAY_NORMAL]=next_n
 arrays[Mesh.ARRAY_INDEX]=next_tri
 var output:=ArrayMesh.new()
 output.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 output.surface_set_material(0,surface)
 return output
# This allowlist belongs only to the audited OPAQUE v14.bin layout.
# Other classroom GLBs, effects, labels, elevators and collision do not use it.
# Offline builder binds the source SHA and verifies orthogonal positive bases.
const SCENE_SHA:="ad77bec27e3218a87c8fc10e865f48ece852dd2418e678f56cbf89506d0b2d29"
const FACES_PATH:="res://facet16.gdshader"
const ORIGINAL_PATH:="res://surfaces14.gdshader"

static func eligible(bytes:int,groups:int,driver:String,renderer:String,inverted:bool,legacy:bool)->bool:
 if legacy or inverted or bytes!=18775772 or groups!=530:return false
 # Support the mobile Vulkan path and a no-display structural regression run.
 # Any unsupported renderer gets the original six-face mesh.
 return (driver=="vulkan" and renderer=="mobile") or driver=="dummy"

static func build(surface:ShaderMaterial,bytes:int,groups:int,sun:DirectionalLight3D,legacy:=false)->Mesh:
 var api:=RenderingServer.get_current_rendering_driver_name().to_lower()
 var renderer:=RenderingServer.get_current_rendering_method().to_lower()
 if DisplayServer.get_name()=="headless":api="dummy"
 var inverted:=not is_instance_valid(sun) or sun.shadow_reverse_cull_face
 if eligible(bytes,groups,api,renderer,inverted,legacy or "--campus-six-faces" in OS.get_cmdline_user_args()):
  surface.shader=preload("res://facet16.gdshader")
  var candidate:=unit_mesh(surface)
  if candidate!=null and candidate.get_aabb().is_equal_approx(AABB(Vector3(-.5,-.5,-.5),Vector3.ONE)):
   return candidate
 surface.shader=preload("res://surfaces14.gdshader")
 var classic:=BoxMesh.new()
 classic.material=surface
 return classic

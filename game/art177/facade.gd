extends RefCounted
static func mount(target:Node3D)->MeshInstance3D:
 var f:=FileAccess.open("res://art177/terracotta.bin",FileAccess.READ)
 if f==null or f.get_buffer(4).get_string_from_ascii()!="CF17":
  push_error("Art177 facade missing or incompatible")
  return null
 var n:=f.get_32();var ix:=f.get_32()
 if n!=3028 or ix!=4542 or f.get_length()!=12+n*32+ix*2:
  push_error("Art177 facade rejected malformed payload")
  return null
 var src:=f.get_buffer(n*32)
 var interleaved:=src.to_float32_array()
 var ids:=f.get_buffer(ix*2)
 var v:=PackedVector3Array();v.resize(n)
 var normal:=PackedVector3Array();normal.resize(n)
 var col:=PackedColorArray();col.resize(n)
 var uv:=PackedVector2Array();uv.resize(n)
 var index:=PackedInt32Array();index.resize(ix)
 for j in n:
  var k:=j*8
  v[j]=Vector3(interleaved[k],interleaved[k+1],interleaved[k+2])
  normal[j]=Vector3(interleaved[k+3],interleaved[k+4],interleaved[k+5])
  uv[j]=Vector2(interleaved[k+6],0.)
  col[j]=Color(src[k*4+28]/255.,src[k*4+29]/255.,src[k*4+30]/255.,1.)
 for j in ix:index[j]=ids.decode_u16(j*2)
 var a:Array=[];a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=v;a[Mesh.ARRAY_NORMAL]=normal;a[Mesh.ARRAY_COLOR]=col
 a[Mesh.ARRAY_TEX_UV]=uv;a[Mesh.ARRAY_INDEX]=index
 var mesh:=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 var face:=ShaderMaterial.new()
 face.shader=preload("res://art177/facade.gdshader")
 face.set_shader_parameter("mineral",preload("res://assets/revision111/maps/terrazzo10-albedo.jpg"))
 mesh.surface_set_material(0,face)
 var scene:=MeshInstance3D.new();scene.name="FiredClayRaisedFacade177";scene.mesh=mesh
 # Local soffit and depth occlusion are in the material, with no extra
 # dynamic shadow batch. The old native collision and shade remain.
 scene.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 target.add_child(scene)
 return scene

extends RefCounted
static func mount(target: Node3D) -> MeshInstance3D:
 var f:=FileAccess.open("res://art173/cantilever.bin",FileAccess.READ)
 if f==null or f.get_buffer(4).get_string_from_ascii()!="PS17" or f.get_32()!=132 or f.get_length()!=3704:
  push_error("Art173 rejected incompatible local panel")
  return null
 var raw:=f.get_buffer(3696).to_float32_array()
 var points:=PackedVector3Array();points.resize(132)
 var norm:=PackedVector3Array();norm.resize(132)
 var category:=PackedVector2Array();category.resize(132)
 for j in 132:
  var k:=j*7
  points[j]=Vector3(raw[k],raw[k+1],raw[k+2])
  norm[j]=Vector3(raw[k+3],raw[k+4],raw[k+5])
  category[j]=Vector2(raw[k+6],0.)
 var a:Array=[];a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=points;a[Mesh.ARRAY_NORMAL]=norm;a[Mesh.ARRAY_TEX_UV]=category
 var top:=ArrayMesh.new();top.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 var m:=ShaderMaterial.new()
 m.shader=preload("res://art173/cantilever.gdshader")
 m.set_shader_parameter("mineral",preload("res://assets/revision111/maps/terrazzo10-albedo.jpg"))
 m.set_shader_parameter("fired",preload("res://assets/evidence08_red_bricks_04-diff.jpg"))
 top.surface_set_material(0,m)
 var profile:=MeshInstance3D.new();profile.name="ShapedConcourseEdge173";profile.mesh=top
 profile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 target.add_child(profile)
 return profile

extends RefCounted
# Original cladding detail for legacy art hall; no collision/network data.
static func mesh(material: ShaderMaterial) -> ArrayMesh:
 var f:=FileAccess.open("res://art172/profile.bin", FileAccess.READ)
 if f==null or f.get_buffer(4).get_string_from_ascii()!="AH17": return null
 var count:=f.get_32()
 if count!=1188 or f.get_length()!=8+count*28: return null
 var v:=PackedVector3Array(); v.resize(count)
 var n:=PackedVector3Array(); n.resize(count)
 var u:=PackedVector2Array(); u.resize(count)
 var raw:=f.get_buffer(count*28).to_float32_array()
 for j in count:
  var k:=j*7
  v[j]=Vector3(raw[k],raw[k+1],raw[k+2])
  n[j]=Vector3(raw[k+3],raw[k+4],raw[k+5])
  u[j]=Vector2(raw[k+6],0.)
 var a:Array=[];a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=v;a[Mesh.ARRAY_NORMAL]=n;a[Mesh.ARRAY_TEX_UV]=u
 var output:=ArrayMesh.new()
 output.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 output.surface_set_material(0,material)
 return output
static func mount(target: Node3D) -> MeshInstance3D:
 var material:=ShaderMaterial.new()
 material.shader=preload("res://art172/profile.gdshader")
 material.set_shader_parameter("mineral",preload("res://assets/revision111/maps/terrazzo10-albedo.jpg"))
 var design:=mesh(material)
 if design==null:
  push_error("Art172 scenic cladding refused unexpected geometry")
  return null
 var visual:=MeshInstance3D.new()
 visual.name="ArtHallContinuousProfile"
 visual.mesh=design
 # Mesh is physically right outside existing solids and needs no extra shadow.
 visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 target.add_child(visual)
 return visual

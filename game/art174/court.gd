extends RefCounted
static func mount(target:Node3D)->MeshInstance3D:
 var f:=FileAccess.open("res://art174/recess.bin",FileAccess.READ)
 if f==null or f.get_buffer(4).get_string_from_ascii()!="RC17":
  push_error("Art174 missing courtyard vignette")
  return null
 var count:=f.get_32();var index_count:=f.get_32()
 if count!=8344 or index_count!=19884 or f.get_length()!=12+count*32+index_count*2:
  push_error("Art174 rejected incompatible scenic model")
  return null
 var src:=f.get_buffer(count*32)
 var wire:=src.to_float32_array()
 var ids:=f.get_buffer(index_count*2)
 var verts:=PackedVector3Array();verts.resize(count)
 var norm:=PackedVector3Array();norm.resize(count)
 var paint:=PackedColorArray();paint.resize(count)
 var uv:=PackedVector2Array();uv.resize(count)
 var order:=PackedInt32Array();order.resize(index_count)
 for j in count:
  var k:=j*8
  verts[j]=Vector3(wire[k],wire[k+1],wire[k+2])
  norm[j]=Vector3(wire[k+3],wire[k+4],wire[k+5])
  uv[j]=Vector2(wire[k+6],0.)
  paint[j]=Color(src[k*4+28]/255.,src[k*4+29]/255.,src[k*4+30]/255.,1.)
 for j in index_count:order[j]=ids.decode_u16(j*2)
 var slots:Array=[];slots.resize(Mesh.ARRAY_MAX)
 slots[Mesh.ARRAY_VERTEX]=verts;slots[Mesh.ARRAY_NORMAL]=norm;slots[Mesh.ARRAY_COLOR]=paint
 slots[Mesh.ARRAY_TEX_UV]=uv;slots[Mesh.ARRAY_INDEX]=order
 var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,slots)
 var material:=ShaderMaterial.new()
 material.shader=preload("res://art174/court.gdshader")
 material.set_shader_parameter("mineral",preload("res://assets/revision111/maps/terrazzo10-albedo.jpg"))
 material.set_shader_parameter("front_face_x",101.412)
 mesh.surface_set_material(0,material)
 var scene:=MeshInstance3D.new();scene.name="OriginalBrickRecess174";scene.mesh=mesh
 # Backing and plaster repaint the same original wall section, no extra
 # dynamic shadows, hidden navigation, rigid bodies or new physics.
 scene.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 target.add_child(scene)
 return scene

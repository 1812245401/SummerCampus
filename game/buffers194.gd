extends RefCounted
static func read_mesh(f:FileAccess,paint:Material,pigments:=true)->ArrayMesh:
 var n:=f.get_32()
 var nids:=f.get_32()
 if n<1 or n>50000 or nids>150000:return null
 var raw:=f.get_buffer(n*12)
 var normals:=f.get_buffer(n*12)
 var cols:=f.get_buffer(n*16)
 var ids:=f.get_buffer(nids*4)
 if ids.size()!=nids*4:return null
 var arrays:=[]
 arrays.resize(Mesh.ARRAY_MAX)
 # PackedVector3Array and PackedColorArray store IEEE-754 little endian floats.
 var vs:=PackedVector3Array()
 var ns:=PackedVector3Array()
 var cs:=PackedColorArray()
 var a:=raw.to_float32_array()
 var b:=normals.to_float32_array()
 var c:=cols.to_float32_array()
 vs.resize(n);ns.resize(n);cs.resize(n)
 for j in n:
  vs[j]=Vector3(a[j*3],a[j*3+1],a[j*3+2])
  ns[j]=Vector3(b[j*3],b[j*3+1],b[j*3+2])
  cs[j]=Color(c[j*4],c[j*4+1],c[j*4+2],c[j*4+3] if pigments else 1.)
 arrays[Mesh.ARRAY_VERTEX]=vs
 arrays[Mesh.ARRAY_NORMAL]=ns
 arrays[Mesh.ARRAY_COLOR]=cs
 arrays[Mesh.ARRAY_INDEX]=ids.to_int32_array()
 var green:=ArrayMesh.new()
 green.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 green.surface_set_material(0,paint)
 return green

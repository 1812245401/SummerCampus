extends RefCounted
# Two surviving outdoor meshes only. Preserve original V14 stair and visible plaza.
# 184f: bury only the obsolete lawn and isolated two-part plinth below the intact plaza.
static func old_lawn(v:Vector3)->bool:
 var dx:=absf(v.x-192.0)
 var dz:=absf(v.z+90.0)
 if absf(dx-7.5)<.009 and absf(dz-10.0)<.009:
  return absf(v.y-.02)<.009 or absf(v.y-.29)<.009
 if absf(dx-7.225)<.009 and absf(dz-9.725)<.009:
  return absf(v.y-.29)<.009 or absf(v.y-.36)<.009
 if absf(absf(v.x-187.0)-1.75)<.009 and absf(absf(v.z+99.0)-1.0)<.009:
  return absf(v.y-.06)<.009 or absf(v.y-.39)<.009
 if absf(absf(v.x-187.0)-1.675)<.009 and absf(absf(v.z+99.0)-.945)<.009:
  return absf(v.y-.39)<.009 or absf(v.y-.80)<.009
 return false
static func adjust(v:Vector3)->Vector3:
 if v.y< -.01 or v.y>.81:return v
 if old_lawn(v):
  v.y-=1.0
 elif v.y>.38:return v
 elif (absf(v.x-204.)<.01 and (absf(v.z+86.)<.01 or absf(v.z+74.)<.01)) or (absf(v.x-204.275)<.01 and (absf(v.z+85.725)<.01 or absf(v.z+74.275)<.01)):
  v.y-=.45
 elif absf(v.x-211.)<.01 and (absf(v.z+103.)<.01 or absf(v.z+81.)<.01) and v.y<.21:
  v.x=211.76
 elif absf(v.x-211.35)<.01 and v.z< -84. and v.z> -101. and v.y<.31:
  v.x=212.11
 return v
static func fix(world:Node3D)->int:
 var count:=0
 for key in ["OUT_SITE_p1_n1","OUT_SITE_p2_n1"]:
  var part:=world.find_child(key,true,false) as MeshInstance3D
  if part==null or not part.mesh is ArrayMesh:continue
  var src:=part.mesh as ArrayMesh
  var mesh:=ArrayMesh.new()
  var moves:=0
  for j in src.get_surface_count():
   var arrays:=src.surface_get_arrays(j)
   var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
   for k in v.size():
    var pt:=adjust(v[k])
    if pt!=v[k]:
     v[k]=pt
     moves+=1
   arrays[Mesh.ARRAY_VERTEX]=v
   mesh.add_surface_from_arrays(src.surface_get_primitive_type(j),arrays)
   mesh.surface_set_material(j,src.surface_get_material(j))
   mesh.surface_set_name(j,src.surface_get_name(j))
  if moves>0 and mesh.get_surface_count()==src.get_surface_count():
   part.mesh=mesh
   count+=moves
 print("COURT184E vertices=",count)
 return count

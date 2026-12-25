@tool
extends EditorScenePostImport
# Statically retired by site14.clean or the compiled portal replacement;
# these were loaded and materialised, then hidden before any visible frame.
# Ground level of A has actual COL_HERO_A and COL_HERO_OFFICE_A collisions.
const RETAIN_IN=["IN_HERO_A","IN_HERO_OFFICE_A"]
const REPLACED=["OUT_G","OUT_A","OUT_ART","OUT_BRIDGE","OUT_E","OUT_J","OUT_SIGNS"]

func _post_import(scene:Node)->Object:
 var keep:=0
 var drop:=0
 var required:=["IN_HERO_A","IN_HERO_OFFICE_A","OUT_N","OUT_S"]
 for mesh:MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
  var k:=String(mesh.name)
  if k in required:required.erase(k)
  if k.begins_with("OUT_EDU") or k in REPLACED or (k.begins_with("IN_") and not k in RETAIN_IN):
   if mesh.get_child_count()!=0:
    push_error("Re-audit campus GLB: retired node now has children")
    return null
   mesh.get_parent().remove_child(mesh)
   mesh.free()
   drop+=1
  else:
   keep+=1
 if not required.is_empty() or drop<20 or keep<10:
  push_error("Retired GLB changed, kept=%s drop=%s missing=%s"%[keep,drop,required])
  return null
 scene.set_meta("cold_trim17",drop)
 print("COLD17 retained=",keep," retired=",drop)
 return scene

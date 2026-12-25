extends Node3D
# Precompiled independent, single-surface meshes. No per-frame script.
# LOD never touches the physical shape, the window or the horizon.
const LIB:=preload("res://assets/decks17.res")
const LENS:=preload("res://deck17.gdshader")
var meshes:Array[MeshInstance3D]=[]
var faces:=0
var budget:=-1
func install(meta:Dictionary)->bool:
 name="GalleryObjects17"
 if not meta.has("props17") or meta.props17.size()!=18 or LIB.get_item_list().size()!=18:return false
 var mat:=ShaderMaterial.new()
 mat.shader=LENS
 for k in 18:
  var zone:Dictionary=meta.ends16[k]
  var row:Dictionary=meta.props17[k]
  if row.key!=LIB.get_item_name(k) or row.wing!=zone.wing or row.level!=zone.level:return false
  var deck:=MeshInstance3D.new()
  deck.name="Deck_"+str(row.key)
  deck.mesh=LIB.get_item_mesh(k)
  if not is_instance_valid(deck.mesh) or int(deck.mesh.get_meta("faces17",-1))!=int(row.triangles):return false
  var origin:Array=zone.datum
  deck.position=Vector3(origin[0],origin[1],origin[2])
  deck.material_override=mat
  deck.set_meta("patio17",row.title)
  deck.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
  deck.visibility_range_end_margin=2.4
  deck.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
  add_child(deck)
  meshes.append(deck)
  faces+=int(row.triangles)
 apply_budget(0)
 print("PATIO17 ",meshes.size()," props; triangles ",faces)
 return true

func apply_budget(tier:int)->void:
 var next:=clampi(tier,0,4)
 if next==budget:return
 budget=next
 for deck in meshes:
  deck.visibility_range_end=[68.,63.,58.,50.,45.][next]
  deck.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if next>=3 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


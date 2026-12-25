extends Node3D
# One surface and one model per occupied classroom floor seen at a distance.
# Transforms are measured from J11_Row*_DeskCore and ...Seat* in the authored
# direct classroom. These proxies are visual only and are always replaced
# atomically when that classroom's actual near furniture is visible.
const SHELL:=[preload("res://assets/classroom_mid17_0.res"),preload("res://assets/classroom_mid17_1.res"),preload("res://assets/classroom_mid17_2.res")]
var roots:Array[MeshInstance3D]=[]
var prior:Array=[]
var clock_phase:="morning"
var surface:ShaderMaterial
func build(centres:Array[Vector3],shift:Vector3)->void:
 name="FurnishedDistance17"
 surface=ShaderMaterial.new()
 surface.shader=preload("res://mid17.gdshader")
 for i in centres.size():
  var room:=MeshInstance3D.new()
  room.mesh=SHELL[(i+i/4)%3]
  room.material_override=surface
  room.position=centres[i]+shift
  room.name="Occupied17_"+str(i)
  room.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  room.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
  room.visibility_range_end=114.
  room.visibility_range_end_margin=8.
  add_child(room)
  roots.append(room)
func observe(near:Array)->void:
 for i in prior:
  if not near.has(i):roots[i].visible=true
 for i in near:roots[i].visible=false
 prior=near.duplicate()
func adjust(tier:int)->void:
 for m in roots:m.visibility_range_end=[151.,144.,140.,124.,112.][tier]
func set_phase(phase:String)->void:
 clock_phase=phase
 surface.set_shader_parameter("lamp_level",.98 if phase=="night" else (.075 if phase=="after_study" else .62))
 surface.set_shader_parameter("quiet_hours",phase in ["night","after_study"])

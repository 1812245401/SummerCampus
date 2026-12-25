extends Node3D
# Control and shape are confined to one already authored standard room.
const SLOT:=31
const PANEL:=Vector3(-4.55,1.31,-7.355)
const ROTORS:=[Vector2(-2.73,2.53),Vector2(-2.73,-.8),Vector2(.86,2.53),Vector2(.86,-.8),Vector2(3.66,2.53),Vector2(3.66,-.8)]
const OLD:=[&"J11_Fixtures__Fan",&"J11_Fixtures__FanCenter",&"J11_Fixtures__Diffuser"]
var fixture_available:=false
var lamps:=true
var fan:=false
var spin:=0.
var fixed_mat:ShaderMaterial
var spinning_mat:ShaderMaterial
var task_light:SpotLight3D

func mesh_from(loc:String,n:int,ix:int)->ArrayMesh:
 var f:=FileAccess.open(loc,FileAccess.READ)
 if f==null or f.get_buffer(4).get_string_from_ascii()!="CC18" or f.get_32()!=n or f.get_32()!=ix or f.get_length()!=12+n*32+ix*2:
  push_error("Classroom ceiling asset failed validation")
  return null
 var src:=f.get_buffer(n*32)
 var raw:=src.to_float32_array()
 var ids:=f.get_buffer(ix*2)
 var v:=PackedVector3Array();v.resize(n)
 var normals:=PackedVector3Array();normals.resize(n)
 var tint:=PackedColorArray();tint.resize(n)
 var uv:=PackedVector2Array();uv.resize(n)
 var idx:=PackedInt32Array();idx.resize(ix)
 for j in n:
  var k:=j*8
  v[j]=Vector3(raw[k],raw[k+1],raw[k+2])
  normals[j]=Vector3(raw[k+3],raw[k+4],raw[k+5])
  uv[j]=Vector2(raw[k+6],0.)
  tint[j]=Color(src[k*4+28]/255.,src[k*4+29]/255.,src[k*4+30]/255.,1.)
 for j in ix:idx[j]=ids.decode_u16(j*2)
 var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=v;arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_COLOR]=tint;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_INDEX]=idx
 var result:=ArrayMesh.new()
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return result

func mount(at:Vector3,placements:Array[Vector3])->void:
 name="RepresentativeRoomCeiling178"
 hide();set_process(false)
 if placements.size()<=SLOT:return
 var frame:=mesh_from("res://art178/ceiling.bin",5148,10080)
 var rotor:=mesh_from("res://art178/rotor.bin",276,660)
 if frame==null or rotor==null:return
 position=at+placements[SLOT]
 fixed_mat=ShaderMaterial.new()
 fixed_mat.shader=preload("res://art178/ceiling.gdshader")
 var hood:=MeshInstance3D.new()
 hood.name="SuspendedTrayLamps"
 hood.mesh=frame;hood.material_override=fixed_mat
 hood.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(hood)
 spinning_mat=ShaderMaterial.new();spinning_mat.shader=fixed_mat.shader
 spinning_mat.set_shader_parameter("blade_animation",true)
 var batch:=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.mesh=rotor;batch.instance_count=ROTORS.size()
 for j in ROTORS.size():
  var p:Vector2=ROTORS[j]
  batch.set_instance_transform(j,Transform3D(Basis(Vector3.UP,j*.422),Vector3(p.x,2.961,p.y)))
 var wings:=MultiMeshInstance3D.new()
 wings.name="ThreeBladeSet";wings.multimesh=batch;wings.material_override=spinning_mat
 wings.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(wings)
 # One downward pool only, with short range wholly inside this sample room.
 # No shadow map or changes to the other rooms' regular light.
 task_light=SpotLight3D.new()
 task_light.name="CeilingLocalWash";task_light.position=Vector3(-.4,3.012,.75)
 task_light.rotation_degrees.x=-90.
 task_light.spot_range=4.08;task_light.spot_angle=53.;task_light.spot_angle_attenuation=.9
 task_light.light_color=Color("fff6e7");task_light.light_energy=.51
 task_light.shadow_enabled=false
 add_child(task_light)
 fixture_available=true
 reflect_power()

func replaces(index:int,visual:String)->bool:
 return fixture_available and index==SLOT and OLD.has(StringName(visual))

func quiet_old_fixture()->Transform3D:
 return Transform3D(Basis.from_scale(Vector3.ONE*.00005),position+Vector3(0.,3.54,0.))

func observe(near:Array)->void:
 if not fixture_available:return
 var next:=near.has(SLOT)
 if next!=visible:
  visible=next
  reflect_power()

func reflect_power()->void:
 if not fixture_available:return
 fixed_mat.set_shader_parameter("lamp_power",1.0 if lamps else 0.0)
 task_light.visible=visible and lamps
 set_process(visible and fan)

func set_lamps(on:bool)->void:
 lamps=on
 reflect_power()

func set_fan(on:bool)->void:
 fan=on
 reflect_power()

func near_panel(at:Vector3)->bool:
 var p:=at-position
 return fixture_available and visible and p.y>-.18 and p.y<.85 and p.z>PANEL.z+.08 and Vector2(p.x-PANEL.x,p.z-PANEL.z).length_squared()<1.48

func _process(dt:float)->void:
 spin=fposmod(spin+minf(dt,.05)*2.4,TAU)
 spinning_mat.set_shader_parameter("spin_phase",spin)

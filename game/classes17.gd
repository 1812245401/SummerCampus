extends Node3D
# Stable geometry IDs are NOT public classroom numbers. Only this floor
# is named from a first-hand report; all other floors keep their game IDs.
var fixtures:Array=[]
var face:FontVariation
func install(data:Dictionary,font:FontVariation)->void:
 name="ClassLabels17"
 face=font
 var bank:={}
 for label:Dictionary in data.get("confirmed_class17",[]):
  bank[label.id]=true
  var x:float=label.x
  var y:float=label.y
  var z:float=label.z
  var room_title:=str(label.name)
  var ident:=str(label.id)+"_"+str(label.entry)
  # The earlier compact door already has a welded enamel plaque.
  if not label.exists:plate(Vector3(x,y,z+.03),false)
  letters(ident,room_title,Vector3(x,y,z),true)
  var inner:=Vector3(x,y,z+.326)
  plate(inner-Vector3(0,0,.03),true)
  letters(ident+"_in",room_title,inner,false)
 assert(bank.size()==5 and fixtures.size()==20)

func letters(ident:String,title:String,p:Vector3,outside:bool)->void:
 var t:=Label3D.new()
 t.name="Class17_"+ident
 t.text=title
 t.font=face
 t.font_size=52
 t.pixel_size=.00299 if title.length()>6 else .0032
 t.position=p
 t.rotation.y=PI if outside else 0.
 t.modulate=Color("fffbec")
 t.outline_size=1
 t.outline_modulate=Color("53504d")
 t.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 t.visibility_range_end=32.
 t.visibility_range_end_margin=2.
 fixtures.append(t)
 add_child(t)

var enamel:StandardMaterial3D
var edge:StandardMaterial3D
var plate_mesh:BoxMesh
func plate(p:Vector3,inside:bool)->void:
 if not is_instance_valid(enamel):
  enamel=StandardMaterial3D.new()
  enamel.albedo_color=Color("92433b")
  enamel.roughness=.67
  edge=StandardMaterial3D.new()
  edge.albedo_color=Color("d8c7a5")
  edge.metallic=.31
  edge.roughness=.57
  plate_mesh=BoxMesh.new()
 for rim in [false,true]:
  var item:=MeshInstance3D.new()
  item.mesh=plate_mesh
  item.material_override=edge if rim else enamel
  item.position=p+Vector3(0,0,(-1 if inside else 1)*(.025 if rim else 0.))
  item.scale=Vector3(1.203,.333,.021) if rim else Vector3(1.176,.306,.043)
  item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  item.visibility_range_end=35.
  item.visibility_range_end_margin=2.
  add_child(item)


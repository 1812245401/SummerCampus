extends RefCounted
# South courtyard elevation, R09. Game coordinates follow the retained GLB,
# not measurements of the school. Keep all openings and circulation clear.
var batch:=SurfaceTool.new()
var cube:=BoxMesh.new().surface_get_arrays(0)
func box(center:Vector3,size:Vector3,tint:Color):
 var vertices:PackedVector3Array=cube[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=cube[Mesh.ARRAY_NORMAL]
 for i in cube[Mesh.ARRAY_INDEX]:
  var n:=normals[i]
  var k:=1. if n.y>.5 else (.57 if n.y<-.5 else (.75 if absf(n.x)>.5 else .93))
  batch.set_color(Color(tint.r*k,tint.g*k,tint.b*k))
  batch.set_normal(n)
  batch.add_vertex(center+vertices[i]*size)
func install(game:Node3D)->bool:
 var source:=game.find_child("R09_A_Preserved_South_Wings_Core*",true,false) as MeshInstance3D
 if not source or not source.mesh:return false
 var bounds:=source.mesh.get_aabb()
 if absf(bounds.position.x-118.45)>.1 or absf(bounds.end.z+95.89)>.1:return false
 for index in source.mesh.get_surface_count():
  var old:=source.get_active_material(index) as StandardMaterial3D
  if not old:continue
  var mat:=ShaderMaterial.new()
  if old.resource_name in ["b25b47","984537"] and old.albedo_texture:
   mat.shader=preload("res://terracotta188.gdshader")
   mat.set_shader_parameter("kiln",old.albedo_texture)
  elif old.resource_name in ["7191a2","567289","476579","415d6b"]:
   mat.shader=preload("res://skyglass188.gdshader")
   mat.set_shader_parameter("tint",old.albedo_color)
  elif old.resource_name in ["a6a7a0","f6ead7"]:
   var dim:=old.duplicate() as StandardMaterial3D
   dim.albedo_color=Color("a9a79e") if old.resource_name=="a6a7a0" else Color("dbd4c9")
   dim.roughness=.85
   source.set_surface_override_material(index,dim)
   continue
  else:continue
  source.set_surface_override_material(index,mat)
 batch.begin(Mesh.PRIMITIVE_TRIANGLES)
 var edge:=Color("e2d6c0")
 var slate:=Color("424347")
 var brick:=Color("9f5742")
 var reveal:=Color("723e34")
 # Undersides and drip edges of the two already existing long pale bands.
 for y in [11.55,22.39]:
  var front:float=-104.625 if y<15 else -104.665
  var width:float=56.65 if y<15 else 55.51
  box(Vector3(148,y+.057,front+.033),Vector3(width,.114,.085),edge)
  box(Vector3(148,y-.025,front-.142),Vector3(width-.09,.05,.19),Color("655e55"))
 # Recessed paired jambs and caps aligned to the actual 12 bays.
 for j in 12:
  var x:=126.77+j*3.86
  for row in 3:
   var low:=12.91+row*3.45
   var high:float=15.55+row*3.45 if row<2 else 22.38
   for side in [-1,1]:
    box(Vector3(x+side*1.597,(low+high)*.5,-105.663),Vector3(.046,high-low,1.185),reveal)
   box(Vector3(x,high-.046,-105.675),Vector3(3.16,.092,1.22),Color("492f2b"))
   box(Vector3(x,low+.036,-105.585),Vector3(3.16,.072,1.315),Color("834839"))
   if row<2:
    box(Vector3(x,low+.079,-106.225),Vector3(3.09,.088,.072),slate)
   else:
    box(Vector3(x,20.59,-105.099),Vector3(3.21,.047,.106),edge)
 # Wings: the old glazing lay against the wall with no masonry returns.
 for side in [-1,1]:
  for j in 3:
   var x:float=148+side*(14+j*4)
   for row in 2:
    var y:=5.1+row*4
    for s in [-1,1]:
     box(Vector3(x+s*1.738,y+1.16,-106.228),Vector3(.13,2.32,.556),reveal)
    box(Vector3(x,y-.064,-106.21),Vector3(3.62,.128,.59),brick)
    box(Vector3(x,y+2.338,-106.204),Vector3(3.62,.106,.6),reveal)
    box(Vector3(x,y+2.267,-106.255),Vector3(3.36,.037,.471),slate)
    box(Vector3(x,y+.029,-106.197),Vector3(3.35,.058,.58),Color("b28b73"))
 # Beam depth at the inner portal, no traversable volumes changed.
 for i in 3:
  box(Vector3(148,11.33,-106.72-3.51*i),Vector3(23.94,.44,.42),Color("b6ab9b"))
  box(Vector3(148,11.08,-106.69-3.51*i),Vector3(23.88,.06,.33),Color("665e54"))
 # Retain the 24 game treads; highlight the front arris without adding a raised step.
 for j in 24:
  var y:float=(24-j)*4.4/24.
  var z:float=-105.78+j*.43
  box(Vector3(148,y-.026,z+.004),Vector3(17.992,.048,.014),Color("a7a197"))
  box(Vector3(148,y-.062,z+.004),Vector3(17.992,.021,.011),Color("716d65"))
  for x in [143.5,148.,152.5]:
   box(Vector3(x,y+.002,z-.212),Vector3(.017,.004,.421),Color("777570"))
 batch.index()
 var surface:=StandardMaterial3D.new()
 surface.vertex_color_use_as_albedo=true
 surface.vertex_color_is_srgb=true
 surface.roughness=.84
 batch.set_material(surface)
 var obj:=MeshInstance3D.new()
 obj.name="CourtyardElevation188"
 obj.mesh=batch.commit()
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 game.add_child(obj)
 var sign:=Label3D.new()
 sign.name="SouthSign188"
 sign.text="综\n合\n楼"
 var font:=FontVariation.new()
 font.base_font=preload("res://assets/ui_zh.ttf")
 font.variation_opentype={0x77676874:635}
 font.variation_embolden=.26
 sign.font=font
 sign.font_size=92
 sign.pixel_size=.014
 sign.line_spacing=3
 sign.modulate=Color("fff2d7")
 sign.outline_modulate=Color("50382d")
 sign.outline_size=5
 sign.double_sided=false
 sign.position=Vector3(173.28,17.17,-105.286)
 obj.add_child(sign)
 print("COURT188 rear geometry ",obj.mesh.get_surface_count()," surface, ",obj.mesh.surface_get_array_index_len(0)/3," triangles")
 return true




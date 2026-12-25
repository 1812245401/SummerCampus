extends RefCounted
# Make the dynamic school placards BEFORE loading world textures. The
# instance/face order, text, class names and materials remain unchanged.
# The glyph cache work is paid once, not on the first glance into a room.
var scene_data:Dictionary={}
var item_labels:Array[Label3D]=[]
func mount17(g:Node3D)->bool:
 var parser:=JSON.new()
 if parser.parse(FileAccess.get_file_as_string("res://assets/v14.json"))!=OK:return false
 if not parser.data is Dictionary:return false
 scene_data=parser.data
 if not scene_data.has("labels") or scene_data.labels.is_empty():return false
 var signage_font:=FontVariation.new()
 signage_font.base_font=preload("res://assets/ui_zh.ttf")
 signage_font.variation_opentype={0x77676874:525}
 # Rasterize each distinct size/outline once before attaching signs. With
 # a live Label3D on the atlas, per-glyph invalidations can force a fresh
 # upload of its whole page for every new character during the same frame.
 preload("res://art184/fit.gd").align_signs(scene_data.labels)
 prime_signs17(signage_font,scene_data.labels)
 g.record_boot16("sign_glyphs")
 for d:Array in scene_data.labels:
  var marker:=Label3D.new()
  marker.text=d[0]
  marker.font=signage_font
  marker.font_size=44
  marker.outline_size=2
  marker.pixel_size=d[5]
  marker.position=Vector3(d[1],d[2],d[3])
  marker.rotation_degrees.y=d[4]
  marker.visibility_range_end=52 if d[5]<.01 else 200
  marker.modulate=Color("fff5de")
  if str(d[0]).replace(" ","")=="晴川校园":
   marker.font_size=84
   marker.pixel_size=d[5]*(44./84.)
   marker.outline_size=4
   marker.modulate=Color("ffe8ae")
   marker.name="CampusGateFace%d"%int(round(d[3]*100))
  if d[5]<.01:item_labels.append(marker)
  g.add_child(marker)
 var titles17:=preload("res://classes17.gd").new()
 g.add_child(titles17)
 titles17.install(scene_data,signage_font)

 g.record_boot16("sign_nodes")
 return true

func prime_signs17(signage_font:FontVariation,jobs:Array)->void:
 var faces:={}
 for d:Array in jobs:
  var sz:=84 if str(d[0]).replace(" ","")=="晴川校园" else 44
  if not faces.has(sz):faces[sz]={}
  for letter in str(d[0]):
   faces[sz][letter.unicode_at(0)]=true
 if signage_font.get_rids().is_empty():return
 var rid:RID=signage_font.get_rids()[0]
 var t:=TextServerManager.get_primary_interface()
 for sz:int in faces:
  for side in [0,4 if sz==84 else 2]:
   for scalar:int in faces[sz]:
    var glyph:=t.font_get_glyph_index(rid,sz,scalar,0)
    if glyph!=0:t.font_render_glyph(rid,Vector2i(sz,side),glyph)

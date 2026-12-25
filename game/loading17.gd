extends CanvasLayer
class Plaque:
 extends Control
 var group:=0
 var font:=FontVariation.new()
 var status:=""
 var art
 var match_mode:=false
 func _ready()->void:
  font.base_font=preload("res://assets/ui_zh.ttf")
  font.variation_opentype={0x77676874:580}
  mouse_filter=Control.MOUSE_FILTER_STOP
  set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  match_mode=get_tree().has_meta("match185")
  art=get_tree().get_meta("art190") if get_tree().has_meta("art190") else preload("res://postcard190.gd").new()
 func _draw()->void:
  art.paint(self)
  var k:=minf(size.x/1440.,size.y/960.)
  var x:=size.x*.077
  var y:=size.y*.54
  art.plane(self,Vector2(x,y-211*k),1.37*k)
  var heading:="星火竞技" if match_mode else "自由探索"
  var tip:="移动时也能拖动开火键调整视角" if match_mode else "左手移动，右手转向。飞行时可升降。"
  draw_string(font,Vector2(x,y-81*k),heading,HORIZONTAL_ALIGNMENT_LEFT,-1,int(66*k),Color("fff9ec"))
  draw_string(font,Vector2(x,y-17*k),status,HORIZONTAL_ALIGNMENT_LEFT,-1,int(29*k),Color("fff1d4"))
  for i in 6:
   var tone:=Color("ffd589") if i<group else Color("e8f6ff52")
   draw_rect(Rect2(Vector2(x+84*k*i,y+19*k),Vector2(77,7)*k),tone)
  draw_string(font,Vector2(x,y+97*k),tip,HORIZONTAL_ALIGNMENT_LEFT,-1,int(24*k),Color("deedf2"))
var sheet:Plaque
var stage:=0
func _ready()->void:
 layer=120
 name="Arrival17"
 sheet=Plaque.new()
 add_child(sheet)
 if get_tree().has_meta("art190") and get_parent() is Node3D:get_tree().remove_meta("art190")
func paint(message:String)->void:
 stage=mini(6,stage+1)
 sheet.group=stage
 sheet.status=message
 sheet.queue_redraw()


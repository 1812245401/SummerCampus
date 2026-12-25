extends Control
const Roles=preload("res://roles192.gd")
var index:=0
var t:=0.
func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
func _draw():
 var tone:=Roles.colour(index)
 var light:=Roles.glow(index)
 var ink:=Color("102537")
 draw_set_transform(size*.5,0.,Vector2.ONE*minf(size.y,size.x)/112.)
 for s in [-1.,1.]:
  var p:=Vector2(32.*s,-39.)
  match index:
   0,3:
    draw_line(Vector2(23.*s,-17.),p,ink,7.,true)
    draw_circle(p,8.,tone,true,-1.,true)
    draw_circle(p-Vector2(1.5,1.5),4.,light,true,-1.,true)
   1:
    draw_colored_polygon(PackedVector2Array([Vector2(s*37,-6),Vector2(s*46,-32),Vector2(s*29,-35),Vector2(s*21,-4)]),tone)
   2,5:
    draw_colored_polygon(PackedVector2Array([Vector2(s*18,-23),Vector2(s*48,-42),Vector2(s*34,-4)]),light)
    draw_colored_polygon(PackedVector2Array([Vector2(s*23,-13),Vector2(s*45,-33),Vector2(s*30,4)]),tone)
   4:
    draw_circle(p,7.,light,true,-1.,true)
    draw_circle(p,4.,ink,true,-1.,true)
  draw_line(Vector2(s*11.,22.),Vector2(s*17.,41.),tone.darkened(.17),8.,true)
  draw_circle(Vector2(s*38.,10.),9.,tone.darkened(.23),true,-1.,true)
 draw_circle(Vector2.ZERO,35.,tone.darkened(.27),true,-1.,true)
 draw_circle(Vector2(0,-4),33.,tone,true,-1.,true)
 draw_arc(Vector2(0,-5),28.,3.65,5.05,12,light,3.6,true)
 draw_set_transform(size*.5,0.,Vector2(1.,.595)*minf(size.y,size.x)/112.)
 draw_circle(Vector2(0,-1),30.,ink,true,-1.,true)
 draw_set_transform(size*.5,0.,Vector2.ONE*minf(size.y,size.x)/112.)
 var eyes:=[0] if index in [0,4,5] else [-11,11]
 for x in eyes:
  draw_circle(Vector2(x,-2),10. if x==0 else 6.8,light,true,-1.,true)
  draw_circle(Vector2(x+1,-2),5. if x==0 else 3.6,ink,true,-1.,true)
  draw_circle(Vector2(x+3,-5),2.15,Color.WHITE,true,-1.,true)
 draw_arc(Vector2(0,-17),43.,1.04,2.10,16,ink,7.,true)
 draw_arc(Vector2(0,-17),43.,1.06,2.08,16,light,2.6,true)
 draw_set_transform(Vector2.ZERO)

extends RefCounted
# Shared only across the title -> first frame transition. Release when play begins.
var cover:Texture2D
var shade:GradientTexture2D
func _init():
 var image:=Image.new()
 if image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/spring190.bin"))==OK:
  cover=ImageTexture.create_from_image(image)
 shade=GradientTexture2D.new()
 shade.gradient=Gradient.new()
 shade.fill_from=Vector2.ZERO
 shade.fill_to=Vector2.RIGHT
 shade.width=512
 shade.height=2
 shade.gradient.offsets=PackedFloat32Array([0.,.19,.33,.53,.73,1.])
 shade.gradient.colors=PackedColorArray([Color("021c2bcb"),Color("031f29bb"),Color("0829389f"),Color("14293842"),Color("12273305"),Color("13273400")])
func paint(node:Control):
 var s:=node.size
 if cover!=null:
  var tex:=cover.get_size()
  var fitted:=tex*maxf(s.x/tex.x,s.y/tex.y)
  node.draw_texture_rect(cover,Rect2((s-fitted)*Vector2(.54,.51),fitted),false)
 else:node.draw_rect(Rect2(Vector2.ZERO,s),Color("123948"))
 node.draw_texture_rect(shade,Rect2(Vector2.ZERO,Vector2(maxf(s.x,s.y*1.72),s.y)),false)
func plane(node:Control,p:Vector2,k:float):
 var a:=p+Vector2(48,-14)*k
 var b:=p+Vector2(16,8)*k
 var c:=p+Vector2(31,22)*k
 node.draw_colored_polygon(PackedVector2Array([p,a,b]),Color("fff3c4"))
 node.draw_colored_polygon(PackedVector2Array([b,a,c]),Color("ffca71"))
 node.draw_colored_polygon(PackedVector2Array([b,p+Vector2(17,20)*k,p+Vector2(23,14)*k]),Color("df9c50"))


extends Control
# A native, scale-independent ticket keeps visual cues usable with sound off.
var face:Font
var subject:=""
var fold:=0
var stamp:=0
var band:=Color("235e6b")
var pal:=[Color("27677a"),Color("885b42"),Color("a24535"),Color("247163")]
const RED=Color("ac5137")
const INK=Color("2e4c4b")
const PAPER=Color("f2e1b9")
const SHADOW=Color("97775b")
const LIGHT=Color("d3bb8d")

func setup(font:Font,content:String,mark:int,offset:int,w:float)->void:
	face=font
	subject=content
	stamp=mark
	fold=offset
	if stamp in [0,1,2,3]:band=pal[stamp]
	custom_minimum_size=Vector2(w,152)
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func write(p:Vector2,t:String,sz:int,c:Color)->void:
	draw_string(face,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func _draw()->void:
	var w:=size.x
	var seal:=Vector2(w-84,76)
	var mid:=Vector2(w*.575,76)
	draw_rect(Rect2(2,7,w-3,143),Color("83593c"))
	draw_rect(Rect2(0,3,w,142),PAPER)
	draw_rect(Rect2(0,3,12,142),band)
	var edge:=Color("131d27")
	for y in range(15,140,15):
		draw_circle(Vector2(0,y),3.3,edge)
		draw_circle(Vector2(w,y),3.3,edge)
	for j in range(1,12):draw_line(Vector2(w-165,12*j),Vector2(w-165,12*j+6),SHADOW,1.45,true)
	draw_line(Vector2(28,105),Vector2(w-186,105),LIGHT,1.5)
	write(Vector2(30,38),"午  间  存  根    /    12 : 17",19,RED)
	write(Vector2(30,84),subject,32,INK)
	write(Vector2(30,130),"只留座，不计价。",18,INK)
	# The clipped corners line up with the fish body when the player slides the slip.
	var q:=mid+Vector2(58,fold*27)
	draw_colored_polygon(PackedVector2Array([mid+Vector2(-63,0),mid+Vector2(-14,-29),mid+Vector2(34,0),mid+Vector2(-14,29)]),band)
	draw_colored_polygon(PackedVector2Array([mid+Vector2(-63,0),mid+Vector2(-14,-29),mid+Vector2(34,0)]),band.lightened(.21))
	draw_circle(mid+Vector2(-30,-3),3.7,PAPER)
	draw_colored_polygon(PackedVector2Array([q+Vector2(-24,0),q+Vector2(20,-24),q+Vector2(20,24)]),RED if fold else band)
	draw_line(mid+Vector2(35,-49),mid+Vector2(35,45),LIGHT,1.35,true)
	draw_arc(seal,51,0.,TAU,62,RED,2.5,true)
	draw_arc(seal,46,0.,TAU,62,RED,1.,true)
	write(seal+Vector2(-25,1),"留 座",22,RED)
	write(seal+Vector2(-19,24),("0"+str(stamp+1)) if stamp>=0 else "05",22,RED)


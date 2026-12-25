extends Control
# A tiny original desktop wallpaper. Draw at canvas resolution: only the student's
# artwork is a dot matrix. Redraw on a changed beat; no per-frame viewport or shader.
var sheet:="desk"
var grid:=""
var phrase:=""
var twilight:=false
var index:=-1
var face:Font
var after:=false
const NAMES:=["留白","勺响","甩绳","翻页","雨滴"]
const INK:=["eae3c7","328276","be782a","c35b51"]
const NOTES:=["8da8a6","c8794a","498c81","836c99","437c9e"]

func configure(what:String,w:float,h:float,letters:Font,pattern:String,dots:String,dark:bool,again:bool)->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	custom_minimum_size=Vector2(w,h)
	face=letters
	sheet=what
	phrase=pattern
	grid=dots
	twilight=dark
	after=again
	queue_redraw()

func dots(p:Vector2,step:float,mirror:bool=false)->void:
	for k in 64:
		var col:=k%8
		if mirror:col=7-col
		var v:=Color(INK[int(grid[k])])
		draw_rect(Rect2(p+Vector2(col,int(k/8))*step,Vector2.ONE*step),v)

func label(t:String,p:Vector2,pt:int,c:String,w:float,al:=HORIZONTAL_ALIGNMENT_CENTER)->void:
	draw_string(face,p,t,al,w,pt,Color(c))

func skyline()->void:
	var w:=size.x;var h:=size.y
	for j in 12:
		var tone:=(Color("25364d") if twilight else Color("4f9396")).lerp(Color("dd927d") if twilight else Color("e8c886"),float(j)/11.)
		draw_rect(Rect2(0,h*j/12.,w,h/12.+1.),tone)
	draw_circle(Vector2(w*.71,h*.38),h*.21,Color("f7d1a2" if twilight else "f9ecc1"))
	for k in 2:
		var points:=PackedVector2Array([Vector2(0,h)])
		for j in 39:
			points.append(Vector2(w*j/38.,h*(.56+.12*k+.06*sin(j*.82+k)+.047*cos(j*1.36-k))))
		points.append(Vector2(w,h))
		draw_colored_polygon(points,Color(["535372","47425b"][k]) if twilight else Color(["7e9d90","4d8178"][k]))
	for k in 3:
		var a:=w*(.37+.22*k);var y:=h*(.52+.087*(k%2))
		var fill:=Color("37344c" if twilight else "966354")
		draw_rect(Rect2(a,y,w*.215,h-y),fill)
		for row in 3:
			draw_rect(Rect2(a-3,y+row*h*.143,w*.215+6,4),Color("c39482" if twilight else "efcfa3"))
			for col in 8:
				var lit:=(row+col+k)%5==0 or (after and row==0 and col==7)
				draw_rect(Rect2(a+7+col*w*.026,y+9+row*h*.143,w*.017,h*.069),Color("ffd08d" if twilight and lit else ("252e43" if twilight else "425e61")))
	var line:=Color("363848" if twilight else "324e4a")
	draw_line(Vector2(w*.32,h),Vector2(w*.32,h*.17),line,5.)
	draw_line(Vector2(w*.288,h*.22),Vector2(w*.35,h*.22),line,4.)
	for j in 2:
		var wire:=PackedVector2Array()
		for i in 24:
			var f:=float(i)/23.
			wire.append(Vector2(w*(.32+.68*f),h*(.22+j*.04+.068*sin(PI*f)-.153*f)))
		draw_polyline(wire,line,1.65,true)
	for row in 2:
		draw_rect(Rect2(0,h*(.89+.09*row),w,4),line)
	for i in 28:draw_rect(Rect2(w*i/27.,h*.9,2,h*.09),line)
	var tag:=Vector2(19,15)
	draw_rect(Rect2(tag+Vector2(5,5),Vector2(176,h-30)),Color("2638478f"))
	draw_rect(Rect2(tag,Vector2(176,h-30)),Color("eae3c7"))
	var side:=floorf(minf(12.,(h-69.)/8.))
	dots(Vector2(107.-side*4.,19.),side)
	label("第 24 号机",Vector2(18,h-24),21,"37615c",176.)
	if twilight:
		for star in [Vector2(.62,.13),Vector2(.85,.28),Vector2(.46,.26),Vector2(.94,.14),Vector2(.255,.34)]:
			draw_circle(star*size,1.55,Color("fff3d6"))

func receipt()->void:
	var w:=size.x;var h:=size.y
	draw_rect(Rect2(Vector2.ZERO,size),Color("eae3c7"))
	for i in int((h-6.)/16.):
		for x in [11.,w-11.]:draw_circle(Vector2(x,12.+16.*i),4.2,Color("3c5353"))
	for x in [24.,w-24.]:draw_dashed_line(Vector2(x,2.),Vector2(x,h-2.),Color("8d9881"),1.5,4.)
	var side:=floorf((h-58.)/8.)
	dots(Vector2(53.,17.),side)
	draw_rect(Rect2(Vector2(52.,16.),Vector2.ONE*(8*side+2)),Color("8c947d"),false,1.5)
	label("原稿",Vector2(52.,h-11.),19,"405650",8*side)
	if after:
		dots(Vector2(w-53.-8*side,17.),side,true)
		draw_rect(Rect2(Vector2(w-54.-8*side,16.),Vector2.ONE*(8*side+2)),Color("8c947d"),false,1.5)
		label("复写",Vector2(w-53.-8*side,h-11.),19,"405650",8*side)
	var start:=75.+8*side
	var right:=w-start if after else w-48.
	label("课间广播    /    24",Vector2(start,h*.29),26,"405650",right-start)
	draw_dashed_line(Vector2(start,h*.40),Vector2(right,h*.40),Color("8d9881"),1.5,4.)
	if phrase.length()==3:
		label("  ·  ".join([NAMES[int(phrase[0])],NAMES[int(phrase[1])],NAMES[int(phrase[2])]]),Vector2(start,h*.68),24,"3c605a",right-start)
	else:label("今 天 留 白",Vector2(start,h*.68),24,"3c605a",right-start)
	label("已打印  2 / 1" if after else "已打印  1 / 1",Vector2(start,h*.89),19,"865742",right-start)

func waves()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("0c252d"))
	for i in 3:
		var n:=int(phrase[i])
		var span:=size.x/3.
		var cx:=span*(i+.5)
		var p:=Vector2(cx,size.y*.53)
		var c:=Color("ffe5a5" if index==i else "96d8bc")
		draw_rect(Rect2(i*span+4.,5.,span-8.,size.y-10.),Color("31505a" if i==index else "14343b"))
		draw_line(p-Vector2(span*.4,0),p+Vector2(span*.4,0),Color("52726e"),1.)
		for j in range(-18,19):
			var x:=float(j)/18.
			var u:=float(j+18)/36.
			var e:float=[.04,exp(-u*4.5),exp(-pow((x+.14)*3.,2.)),.85*exp(-pow((x+.58)*6.,2.))+.58*exp(-pow((x-.21)*4.,2.)),.84*exp(-u*4.)+.61*exp(-pow((x-.16)*6.,2.))][n]
			var t:=maxf(1.,e*(.36+.6*absf(cos(j*(1.15+.09*n))))*size.y*.39)
			var pos:=p+Vector2(span*.40*x,0)
			draw_line(pos-Vector2(0,t),pos+Vector2(0,t),c,3.)
		if index==i:draw_rect(Rect2(i*span+4.,5.,span-8.,size.y-10.),c,false,3.)

func _draw()->void:
	if not face:return
	match sheet:
		"paper":receipt()
		"sound":waves()
		_:skyline()

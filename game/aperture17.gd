extends RefCounted
# Dimensions are for THIS game. The 120 window bays are defined by v14.bin's
# brick reveals, fixed dividers, metal transom and safety collision, not by the
# older classroom GLB. Small extrusions, latches and clamps are original art.
# No body or collider is created, moved or removed by this file.
const REF:=Vector3(124.7,11.83,-22.)
const COLUMNS:=4
const PITCH:=.9175
const HALF_BAR:=.0225
const INSIDE:=7.385
const OUTSIDE:=7.475
var verts:=PackedVector3Array()
var norms:=PackedVector3Array()
var indices:=PackedInt32Array()
var hues:=PackedColorArray()
var rubber:=Color("343939").srgb_to_linear()
var aged:=Color("696f6d").srgb_to_linear()
var steel:=Color("88918e").srgb_to_linear()
var lip:=Color("a9b0ab").srgb_to_linear()
var light:=Color("c6c7ba").srgb_to_linear()
var pale:=Color("a69e8d").srgb_to_linear()
var shade:=Color("555b5b").srgb_to_linear()
func quad(o:Vector3,u:Vector3,v:Vector3,c:Color)->void:
 var n:=u.cross(v).normalized()
 var a:=verts.size()
 var q:=o+REF
 var x:=u*.5
 var y:=v*.5
 verts.append(q-x-y)
 verts.append(q-x+y)
 verts.append(q+x+y)
 verts.append(q+x-y)
 for j in 4:
  norms.append(n)
  hues.append(c)
 indices.append_array(PackedInt32Array([a,a+1,a+2,a,a+2,a+3]))
func bar(x:float,y:float,z:float,sx:float,sy:float,sz:float,t:Color)->void:
 var o:=Vector3(x,y,z)
 var a:=Vector3.RIGHT*sx
 var b:=Vector3.UP*sy
 var c:=Vector3.BACK*sz
 quad(o+.5*a,-c,b,t)
 quad(o-.5*a,c,b,t)
 quad(o+.5*b,a,-c,t)
 quad(o-.5*b,a,c,t.darkened(.18))
 quad(o+.5*c,a,b,t)
 quad(o-.5*c,-a,b,t)
func mesh(label:String,metal:bool=false)->ArrayMesh:
 var a:=[]
 a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=verts
 a[Mesh.ARRAY_NORMAL]=norms
 a[Mesh.ARRAY_INDEX]=indices
 if metal:a[Mesh.ARRAY_COLOR]=hues
 var out:=ArrayMesh.new()
 out.resource_name=label
 out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 if metal:
  var m:=StandardMaterial3D.new()
  m.vertex_color_use_as_albedo=true
  m.metallic=.165
  m.roughness=.54
  out.surface_set_material(0,m)
 verts=PackedVector3Array()
 norms=PackedVector3Array()
 indices=PackedInt32Array()
 hues=PackedColorArray()
 return out

func glazing()->ArrayMesh:
 for bay:float in [-2.63,2.63]:
  for i in COLUMNS:
   var x:=bay+(float(i)-1.5)*PITCH
   # Two slid tracks below the upper lights. The clear faces meet the
   # divider edges under the rubber lip; the cull-disabled shader draws
   # exactly ONE sheet seen both from the desk and across the air well.
   var width:=PITCH-2.*HALF_BAR+.002
   var z:=7.418 if i%2==0 else 7.442
   quad(Vector3(x,1.7275,z),Vector3.RIGHT*width,Vector3.UP*1.487,Color.WHITE)
   quad(Vector3(x,2.7125,7.43),Vector3.RIGHT*width,Vector3.UP*.397,Color.WHITE)
 return mesh("Two bays × four lower + four transom")
func paved()->ArrayMesh:
 # Original visible limits of J11_Room__Floor, including its cut row.
 # The slab below it and all the separate player collision stay intact.
 quad(Vector3(.0017025,.0056,-.05375),Vector3.RIGHT*12.066597,Vector3.FORWARD*14.6125,Color.WHITE)
 return mesh("Room finish only")
func horizontal(lo:float,hi:float,ya:float,za:float,yb:float,zb:float,t:Color)->void:
 # Cross section traversed in the positive-X extrusion direction.
 quad(Vector3((lo+hi)*.5,(ya+yb)*.5,(za+zb)*.5),Vector3.RIGHT*(hi-lo),Vector3(0.,yb-ya,zb-za),t)
func stay(x:float,dir:float)->void:
 # Sliding sash catch. Faceplate, recessed channel, standoffs, returned
 # handle, narrow lock tab and two slotted screws borne by the plate.
 bar(x,1.464,7.373,.045,.183,.026,aged)
 bar(x,1.465,7.359,.027,.118,.004,rubber)
 for y:float in [1.416,1.513]:
  bar(x,y,7.341,.016,.014,.034,steel)
  bar(x+dir*.012,y,7.315,.036,.014,.021,lip)
 bar(x+dir*.023,1.464,7.306,.017,.111,.015,steel)
 bar(x+dir*.017,1.560,7.363,.048,.011,.016,shade)
 for y:float in [1.389,1.541]:
  bar(x,y,7.359,.009,.009,.003,lip)
  bar(x,y,7.357,.008,.0014,.0018,shade)
func bay_edge(b:float)->void:
 var l:=b-1.835
 var r:=b+1.835
 # Projected granite sill: lower drip, narrow eased edge, light top.
 # It does not extend into the 1.7m walking volume.
 bar(b,.963,7.28,3.67,.035,.035,pale)
 horizontal(l,r,.986,7.295,.986,7.27,light)
 horizontal(l,r,.986,7.27,.979,7.261,light)
 horizontal(l,r,.979,7.261,.947,7.261,pale)
 horizontal(l,r,.947,7.261,.943,7.267,aged)
 horizontal(l,r,.943,7.267,.943,7.30,shade)
 bar(b,.962,7.578,3.67,.037,.041,pale)
 horizontal(l,r,.981,7.599,.986,7.565,light)
 horizontal(l,r,.976,7.602,.981,7.599,lip)
 # Profiles of the two bottom tracks and the head of the opening.
 bar(b,.991,7.43,3.67,.012,.108,aged)
 for z:float in [7.390,7.43,7.470]:
  bar(b,1.004,z,3.67,.014,.009,lip)
 bar(b,2.899,7.43,3.67,.026,.103,aged)
 bar(b,2.482,7.378,3.67,.028,.016,steel)
 bar(b,2.507,7.376,3.67,.019,.019,shade)
 bar(b,2.488,7.482,3.67,.032,.016,steel)
 for i in COLUMNS+1:
  var x:=b+(float(i)-2.)*PITCH
  for bounds:Vector2 in [Vector2(1.006,2.467),Vector2(2.518,2.886)]:
   var y:=(bounds.x+bounds.y)*.5
   var h:=bounds.y-bounds.x
   # Leave the original dark aluminium structural member in place.
   # A narrower, lightly oxidised cap, lip and seal sit on each face.
   bar(x,y,7.382,.036,h,.009,aged)
   bar(x-.013,y,7.376,.005,h,.004,lip)
   bar(x,y,7.479,.036,h,.010,aged)
   bar(x+.013,y,7.485,.005,h,.004,lip)
   for d:float in [-1.,1.]:
    if (i==0 and d<0) or (i==4 and d>0):continue
    bar(x+d*.0245,y,7.43,.006,h,.067,rubber)
 for i in COLUMNS:
  var x:=b+(float(i)-1.5)*PITCH
  # Hinged upper light clips and strike plates.
  for d:float in [-1.,1.]:
   bar(x+.313*d,2.875,7.386,.081,.044,.019,steel)
   bar(x+.313*d,2.889,7.372,.066,.012,.014,shade)
  bar(x,2.522,7.389,.115,.028,.028,shade)
  bar(x,2.513,7.359,.059,.012,.038,lip)
  bar(x,2.494,7.348,.052,.026,.013,steel)
  # Face of each lower sash rests in its matching runner.
  bar(x,1.012,7.418 if i%2==0 else 7.442,PITCH-.044,.033,.024,steel)
 stay(b-PITCH,1.)
 stay(b+PITCH,-1.)
func pole_supports()->void:
 for x:float in [-4.775,0.,4.775]:
  bar(x,3.105,7.302,.070,.142,.022,aged)
  bar(x,3.118,7.103,.033,.034,.382,steel)
  bar(x,3.086,6.933,.043,.069,.045,aged)
  bar(x,3.057,6.927,.056,.052,.052,steel)
func front()->void:
 # Transom sill over the passage dado, a shadow reveal, a small bead
 # on the existing interior-facing sill and two end shoes by the doors.
 var a:=-4.443
 var b:=4.495
 var w:=b-a
 var x:=(a+b)*.5
 bar(x,1.846,-7.546,w,.035,.037,pale)
 horizontal(a,b,1.867,-7.537,1.867,-7.557,light)
 horizontal(a,b,1.867,-7.557,1.862,-7.565,light)
 bar(x,1.823,-7.540,w,.010,.021,shade)
 for u:float in [-4.468,4.519]:
  bar(u,.961,-7.54,.027,1.772,.026,aged)
  bar(u+.005,.961,-7.555,.006,1.768,.006,lip)
  bar(u,.127,-7.548,.039,.100,.036,shade)
 # Zinc latch rails on the row of pivoting clerestory windows. Do not
 # fill these openings with blue opaque sheets or additional glass.
 for i in 13:
  var cx:=-4.415+.68315*(float(i)+.5)
  for d:float in [-1.,1.]:
   bar(cx+.268*d,2.343,-7.525,.064,.019,.019,steel)
   bar(cx+.268*d,2.345,-7.539,.035,.008,.012,aged)
func joinery()->ArrayMesh:
 for x:float in [-2.63,2.63]:bay_edge(x)
 pole_supports()
 front()
 return mesh("Anodised window sections, stone nosings and stays",true)
static func gather(tag:String,id:int)->float:
 # Match the new bay's inner jamb, keeping the original pleated fabric.
 # Drapes used to be centred on a 2.21 m opening 0.72 m away.
 var phase:=.035*float((id*7+(id >> 2)*3+2)%9)
 if tag.ends_with("CurtainAlt"):return -1.175+phase
 if tag.ends_with("CurtainMid"):return .98-phase
 if tag.ends_with("CurtainPale"):return .105-.44*phase
 if tag.ends_with("CurtainDeep"):return -.075+.4*phase
 return 0.


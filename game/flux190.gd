extends RefCounted
# Original sci-fi arcade prop. All hard surfaces share one draw and one material.
const INK:="203145"
const RIM:="4a6574"
const VOID:="101d2a"
const JADE:="117966"
const GREEN:="154f50"
const BRASS:="d6a661"
const WHITE:="beded5"
const LIGHT:="3dffdb"
var builder:=SurfaceTool.new()
var paint:=ShaderMaterial.new()
var slide:=false
func tone(code:String,material:float)->Color:
 var c:=Color(code).srgb_to_linear()
 c.a=.96 if slide else material
 return c
func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color):
 var n:=(b-a).cross(c-a).normalized()
 for v:Vector3 in [a,c,b,a,d,c]:
  builder.set_normal(n)
  builder.set_color(col)
  builder.add_vertex(v)
func profile(point:Vector3,w:float,h:float,f:float,rot:Basis)->PackedVector3Array:
 var q:=minf(w,h)*f
 var row:=PackedVector3Array()
 for v:Vector2 in [Vector2(-w+q,-h),Vector2(w-q,-h),Vector2(w,-h+q),Vector2(w,h-q),Vector2(w-q,h),Vector2(-w+q,h),Vector2(-w,h-q),Vector2(-w,-h+q)]:
  row.append(point+rot*Vector3(v.x,v.y,0.))
 return row
func plate(at:Vector3,dims:Vector3,hue:String,f:=.35,rot:=Vector3.ZERO,id:=.22):
 var b:=Basis.from_euler(rot)
 var w:=dims.x*.5
 var h:=dims.y*.5
 var d:=dims.z*.5
 var e:=minf(.0034,minf(minf(w,h)*.21,d*.27))
 var col:=tone(hue, .4 if hue==JADE else (.55 if hue==BRASS else id))
 var prev:=PackedVector3Array()
 for r in 4:
  var edge:=r==0 or r==3
  var inset:=e if edge else 0.
  var z:float=[-d,-d+e,d-e,d][r]
  var axis:=at+b*Vector3(0.,0.,z)
  var next:=profile(axis,w-inset,h-inset,f,b)
  for j in 8:
   var k:=(j+1)%8
   if r>0:quad(prev[j],prev[k],next[k],next[j],col)
   if edge:
    var n:=b.z*(-1. if r==0 else 1.)
    for v:Vector3 in ([axis,next[j],next[k]] if r==0 else [axis,next[k],next[j]]):
     builder.set_normal(n);builder.set_color(col);builder.add_vertex(v)
  prev=next
func build()->MeshInstance3D:
 builder.begin(Mesh.PRIMITIVE_TRIANGLES)
 # Floating top spine, separate fluted green shroud and inset energy vanes.
 plate(Vector3(0,.004,-.091),Vector3(.099,.102,.43),INK,.46)
 plate(Vector3(0,-.005,-.373),Vector3(.073,.078,.271),VOID,.51)
 plate(Vector3(0,.001,-.513),Vector3(.084,.082,.061),RIM,.57)
 plate(Vector3(0,.001,-.541),Vector3(.093,.093,.029),INK,.57)
 plate(Vector3(0,.001,-.52),Vector3(.093,.093,.005),BRASS,.57)
 plate(Vector3(0,.001,-.578),Vector3(.062,.064,.062),VOID,.57)
 plate(Vector3(0,.001,-.569),Vector3(.066,.066,.008),LIGHT,.57,Vector3.ZERO,.74)
 for j in 4:
  plate(Vector3(0,.002,-.33-.045*j),Vector3(.093,.093,.027),GREEN if j%2 else JADE,.54)
  plate(Vector3(0,.002,-.339-.045*j),Vector3(.095,.096,.005),BRASS if j==0 else RIM,.54)
 plate(Vector3(0,.001,-.108),Vector3(.114,.09,.313),JADE,.43)
 plate(Vector3(0,-.019,.087),Vector3(.093,.081,.115),VOID,.53)
 plate(Vector3(0,.044,-.131),Vector3(.071,.029,.377),BRASS,.22)
 plate(Vector3(0,.057,-.114),Vector3(.066,.029,.403),VOID,.31)
 plate(Vector3(0,.067,-.141),Vector3(.042,.019,.345),GREEN,.30)
 for j in 11:
  plate(Vector3(0,.076,-.001-j*.027),Vector3(.052,.011,.014),RIM if j in [0,10] else INK,.28)
 for s in [-1.,1.]:
  var x:float=s*.056
  plate(Vector3(x,.006,-.099),Vector3(.008,.046,.271),GREEN,.32)
  plate(Vector3(x,.026,-.082),Vector3(.009,.005,.24),BRASS,.16)
  plate(Vector3(x,-.009,-.099),Vector3(.011,.013,.231),INK,.25)
  plate(Vector3(x,.012,-.086),Vector3(.010,.012,.22),VOID,.2)
  for j in 10:
   plate(Vector3(x*1.085,.012,.012-.021*j),Vector3(.005,.009,.012),LIGHT,.22,Vector3(.28,0.,0.),.84)
  for j in 5:
   plate(Vector3(x,.004,-.208-.019*j),Vector3(.013,.064,.008),BRASS if j==0 else INK,.3,Vector3(.32,0.,0.))
  plate(Vector3(x*.89,-.001,.07),Vector3(.02,.079,.092),INK,.47)
  plate(Vector3(x*1.073,.001,.07),Vector3(.006,.049,.066),JADE,.47)
  for j in 2:
   plate(Vector3(x*1.14,.001,.05+j*.039),Vector3(.004,.012,.012),BRASS,.5)
 # Rear instrument, aiming window and luminous reticle. No opaque geometry above centre.
 plate(Vector3(0,.008,.134),Vector3(.088,.088,.031),RIM,.45)
 plate(Vector3(0,.008,.15),Vector3(.084,.084,.012),INK,.45)
 plate(Vector3(0,.008,.157),Vector3(.067,.063,.005),GREEN,.36)
 plate(Vector3(0,.009,.16),Vector3(.032,.032,.004),BRASS,.09,Vector3(0.,0.,PI*.25))
 plate(Vector3(0,.009,.163),Vector3(.021,.021,.003),VOID,.09,Vector3(0.,0.,PI*.25))
 plate(Vector3(0,.009,.166),Vector3(.01,.01,.003),LIGHT,.09,Vector3(0.,0.,PI*.25),.74)
 plate(Vector3(0,.064,.061),Vector3(.092,.043,.076),INK,.26)
 plate(Vector3(0,.082,.044),Vector3(.093,.015,.036),BRASS,.31)
 for s in [-1.,1.]:
  plate(Vector3(s*.0375,.104,.042),Vector3(.015,.051,.037),VOID,.4,Vector3(0.,0.,s*.147))
  plate(Vector3(s*.035,.12,.062),Vector3(.007,.01,.005),LIGHT,.39,Vector3.ZERO,.74)
 plate(Vector3(0,.09,-.315),Vector3(.011,.049,.021),INK,.38)
 plate(Vector3(0,.117,-.315),Vector3(.008,.011,.017),LIGHT,.39,Vector3.ZERO,.74)
 # Swappable cell and forearm on a synthetic avatar.
 slide=true
 plate(Vector3(0,-.117,-.096),Vector3(.077,.18,.087),GREEN,.34,Vector3(.18,0.,0.))
 for j in 4:
  plate(Vector3(0,-.098-.031*j,-.094-.006*j),Vector3(.08,.014,.098),BRASS if j==2 else INK,.28,Vector3(.18,0.,0.))
 slide=false
 plate(Vector3(0,-.099,.082),Vector3(.068,.144,.071),VOID,.42,Vector3(-.18,0.,0.))
 plate(Vector3(-.118,-.207,-.195),Vector3(.124,.133,.46),INK,.52,Vector3(.74,-.46,-.19))
 plate(Vector3(-.079,-.13,-.276),Vector3(.137,.145,.041),RIM,.57,Vector3(.74,-.46,-.19))
 plate(Vector3(-.067,-.108,-.298),Vector3(.134,.142,.018),BRASS,.57,Vector3(.74,-.46,-.19))
 plate(Vector3(-.017,-.062,-.341),Vector3(.142,.085,.121),VOID,.46)
 for j in 4:
  plate(Vector3(-.063,-.026,-.305-.026*j),Vector3(.039,.081-.005*j,.024),INK,.39,Vector3(.04,0.,.23))
  plate(Vector3(-.079,-.033,-.305-.026*j),Vector3(.015,.032,.022),RIM,.4,Vector3(.04,0.,.23))
 plate(Vector3(-.063,-.029,-.249),Vector3(.037,.04,.105),INK,.51,Vector3(-.25,.29,.15))
 plate(Vector3(-.072,-.021,-.244),Vector3(.025,.035,.06),JADE,.39,Vector3(-.25,.29,.15))
 paint.shader=preload("res://flux190.gdshader")
 builder.set_material(paint)
 builder.index()
 var m:=MeshInstance3D.new()
 m.name="Flux190"
 m.mesh=builder.commit()
 m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return m

func launcher()->MeshInstance3D:
 builder.begin(Mesh.PRIMITIVE_TRIANGLES)
 var shell:="d76534"
 var light:="ffbd5a"
 plate(Vector3(0,-.022,-.145),Vector3(.161,.16,.547),INK,.59)
 plate(Vector3(0,-.024,-.438),Vector3(.174,.169,.168),GREEN,.58)
 plate(Vector3(0,-.023,-.532),Vector3(.197,.194,.043),RIM,.59)
 for j in 5:
  plate(Vector3(0,-.022,-.045-.089*j),Vector3(.18,.175,.064),shell if j in [0,1,4] else JADE,.59)
  plate(Vector3(0,-.022,-.084-.089*j),Vector3(.181,.178,.011),light,.59,Vector3.ZERO,.74)
 for s in [-1.,1.]:
  plate(Vector3(s*.089,.015,-.175),Vector3(.014,.044,.443),INK,.56)
  plate(Vector3(s*.097,.014,-.17),Vector3(.006,.013,.351),light,.56,Vector3.ZERO,.74)
  plate(Vector3(s*.046,.102,.036),Vector3(.014,.049,.052),VOID,.5,Vector3(0.,0.,s*.18))
  plate(Vector3(s*.044,.119,.066),Vector3(.009,.009,.005),light,.5,Vector3.ZERO,.74)
 plate(Vector3(0,.076,.029),Vector3(.118,.027,.086),BRASS,.33)
 plate(Vector3(0,.088,-.378),Vector3(.012,.06,.025),INK,.34)
 plate(Vector3(0,.119,-.378),Vector3(.009,.011,.018),light,.39,Vector3.ZERO,.74)
 plate(Vector3(0,-.016,.12),Vector3(.148,.135,.091),VOID,.57)
 plate(Vector3(0,-.016,.17),Vector3(.134,.128,.021),RIM,.58)
 plate(Vector3(0,-.016,.182),Vector3(.119,.115,.01),INK,.58)
 for j in 6:
  var v:=Vector3(.032*cos(j*PI/3.),.032*sin(j*PI/3.)-.016,.194)
  plate(v,Vector3(.009,.029,.009),light,.39,Vector3(0.,0.,j*PI/3.),.74)
 plate(Vector3(0,-.016,.191),Vector3(.029,.029,.013),BRASS,.58)
 plate(Vector3(-.125,-.239,-.201),Vector3(.121,.137,.452),INK,.52,Vector3(.74,-.46,-.19))
 plate(Vector3(-.086,-.155,-.284),Vector3(.132,.148,.037),BRASS,.57,Vector3(.74,-.46,-.19))
 plate(Vector3(-.067,-.1,-.321),Vector3(.102,.081,.129),VOID,.43)
 for j in 4:
  plate(Vector3(-.093,-.065,-.279-.027*j),Vector3(.035,.096-.006*j,.024),RIM,.39,Vector3(.04,0.,.23))
 paint.shader=preload("res://flux190.gdshader")
 builder.set_material(paint)
 builder.index()
 var m:=MeshInstance3D.new()
 m.name="Aurora190"
 m.mesh=builder.commit()
 m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return m

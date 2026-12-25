extends RefCounted
# Small shared, original meshes. These visual chips use the existing finite rigid body pool.
static func surface()->SurfaceTool:
 var t:=SurfaceTool.new()
 t.begin(Mesh.PRIMITIVE_TRIANGLES)
 return t
static func tone(t:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color):
 t.set_color(col)
 t.set_normal((c-a).cross(b-a).normalized())
 t.add_vertex(a)
 t.add_vertex(b)
 t.add_vertex(c)
static func strip(t:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color):
 tone(t,a,b,c,col)
 tone(t,c,d,a,col)
static func finish(t:SurfaceTool,metal:=0.)->ArrayMesh:
 var m:=StandardMaterial3D.new()
 m.vertex_color_use_as_albedo=true
 m.vertex_color_is_srgb=true
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 m.roughness=.77 if metal==0. else .38
 m.metallic=metal
 t.set_material(m)
 return t.commit()
static func plane(a:Vector2,h:=0.)->Vector3:return Vector3(a.x,h,a.y)
static func chip(a:Vector2,b:Vector2,t:SurfaceTool,width:float,ink:Color,h:float):
 var v:=(b-a).orthogonal().normalized()*width
 strip(t,plane(a+v,h),plane(b+v*.68,h),plane(b-v*.68,h),plane(a-v,h),ink)
static func fracture()->ArrayMesh:
 var t:=surface()
 var rng:=RandomNumberGenerator.new()
 rng.seed=196043
 var line:=Color("45261b")
 var rim:=Color("f8cb86")
 var last:=Vector2(0.022,0)
 for i in range(1,15):
  var next:=Vector2.RIGHT.rotated(TAU*i/14.)*(rng.randf_range(.016,.031) if i<14 else .022)
  tone(t,Vector3.ZERO,plane(last),plane(next),Color("654129") if i%3==1 else line)
  tone(t,plane(next),plane(last),plane((last+next)*.67,.001),rim)
  last=next
 for i in 7:
  var axis:=Vector2.RIGHT.rotated(float(i)*.899+rng.randf_range(-.18,.18))
  var origin:=axis*.015
  for j in 4:
   var dest:=origin+axis.rotated(rng.randf_range(-.53,.53))*rng.randf_range(.018,.042)
   var width:=.0038*(1.-j*.205)
   chip(origin,dest,t,width*1.64,rim,.0002)
   chip(origin,dest,t,width,line,.0006)
   if j==1:chip(dest,dest+axis.rotated(-.74)*.03,t,.0013,line,.0005)
   origin=dest
 return finish(t)
static func wood()->ArrayMesh:
 var t:=surface()
 var path:=[Vector2(-.118,-.044),Vector2(.143,-.041),Vector2(.1,-.012),Vector2(.154,.008),Vector2(.075,.018),Vector2(.125,.042),Vector2(-.146,.048),Vector2(-.095,.023),Vector2(-.135,.005)]
 for i in path.size():
  var a:Vector2=path[i]
  var b:Vector2=path[(i+1)%path.size()]
  tone(t,Vector3.ZERO,plane(a),plane(b),Color("d79d63"))
  tone(t,Vector3.DOWN*.023,plane(b,-.023),plane(a,-.023),Color("96603f"))
  strip(t,plane(a),plane(a,-.023),plane(b,-.023),plane(b),Color("f7dba7") if i!=0 and i!=5 else Color("a26740"))
 for j in 5:
  var off:=(j-2.)*.014
  chip(Vector2(-.081,off),Vector2(.082-.004*j,off+.002),t,.00075,Color("b6804b"),.00065)
 return finish(t)
static func page()->ArrayMesh:
 var t:=surface()
 var a:=Vector3(-.092,.014,-.067)
 var b:=Vector3(.087,.007,-.067)
 var c:=Vector3(.087,-.003,.068)
 var d:=Vector3(-.092,.006,.068)
 var l:=Vector3(-.085,-.011,0)
 var r:=Vector3(.085,-.011,0)
 strip(t,a,b,r,l,Color("fff1d4"))
 strip(t,l,r,c,d,Color("e6e7da"))
 for j in 5:
  var u:=.14+.17*j
  strip(t,a.lerp(l,u),b.lerp(r,u),b.lerp(r,u+.022),a.lerp(l,u+.022),Color("7192ad"))
 return finish(t)
static func steel()->CylinderMesh:
 var leg:=CylinderMesh.new()
 leg.radial_segments=8
 leg.rings=1
 leg.top_radius=.014
 leg.bottom_radius=.016
 leg.height=.27
 var m:=StandardMaterial3D.new()
 m.albedo_color=Color("6a818c")
 m.metallic=.6
 m.roughness=.38
 leg.material=m
 return leg
static func seat()->ArrayMesh:
 var t:=surface()
 var ink:=Color("658ea8")
 strip(t,Vector3(-.125,-.02,.021),Vector3(.087,-.026,-.037),Vector3(.13,.026,-.045),Vector3(-.1,.041,.034),ink)
 strip(t,Vector3(-.1,.041,.034),Vector3(.13,.026,-.045),Vector3(.108,.036,-.052),Vector3(-.063,.048,.017),Color("8eb1c4"))
 return finish(t)

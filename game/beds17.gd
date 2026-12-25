extends Node3D
# Actual folded foliage in the ground of the open school wells. The ground
# and planter rim have independent baked collision. Per-vertex breeze is only
# a few millimetres, with a firm root. Never a sprite facing a camera.
var counts:=0
var segments:=0
var air:ShaderMaterial
var authored:Array=[]
var rng:=RandomNumberGenerator.new()
func install(meta:Dictionary)->void:
 name="CourtPlanting17"
 air=ShaderMaterial.new()
 air.shader=preload("res://sedge17.gdshader")
 for well:Dictionary in meta.wells17:
  if well.level!=1:continue
  var wing:=int(well.wing)
  for j in well.beds.size():plant(wing,j,well.beds[j])
 if counts!=6:push_error("Missing court planters")
 print("COURTYARD17 ",counts," beds / ",segments," blades")
func tip(dst:SurfaceTool,p:Vector3,c:Color,a:float,u:float)->void:
 dst.set_color(c)
 dst.set_uv(Vector2(u,a))
 dst.set_normal(Vector3.UP)
 dst.add_vertex(p)
func plant(wing:int,id:int,d:Array)->void:
 var root:=Vector3(d[0],d[1],d[2])
 var w:=float(d[3])
 var depth:=float(d[4])
 rng.seed=173112+37*wing+4*id
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var local_height:=0.
 var total:=0
 var cols:=int(floor(w/.416))
 var rows:=int(floor(depth/.423))
 var hues:=[Color("48683a"),Color("63824b"),Color("7e914f"),Color("728d50"),Color("58693a")]
 for r in rows:
  for col in cols:
   var x:=(col+.49+rng.randf_range(-.23,.23))*w/cols-w*.5
   var z:=(r+.5+rng.randf_range(-.27,.27))*depth/rows-depth*.5
   var at:=Vector3(x,-.003,z)
   var height:=rng.randf_range(.294,.606)*(.88 if r==0 else 1.04)
   var k:Color=hues[rng.randi_range(0,hues.size()-1)].srgb_to_linear()
   var pre:=0
   for j in 8:
    var angle:=j*2.396+rng.randf_range(-.55,.55)
    var out:=Vector3(cos(angle),0.,sin(angle))
    var side:=Vector3(-out.z,0.,out.x)
    var extent:=height*(.63 if j<3 else .29)*rng.randf_range(.71,1.31)
    var h:=height*(.66 if j<3 else .98)*rng.randf_range(.62,1.27)
    var span:=rng.randf_range(.026,.069)
    var mid:=at+out*extent*.42+Vector3.UP*h*.72
    var peak:=at+out*extent+Vector3.UP*h
    var spine:=mid+Vector3.UP*.017-out*.01
    var low:Color=k.darkened(.33)
    var edge:=k.lightened(.030)
    var high:=k.lightened(.074)
    for sign_id in [-1.,1.]:
     var side_pt:Vector3=mid+side*float(sign_id)*span
     if sign_id<0.:
      tip(st,at,low,0.,.5);tip(st,spine,edge,.55,.5);tip(st,side_pt,k,.56,.02)
      tip(st,side_pt,k,.56,.02);tip(st,spine,edge,.55,.5);tip(st,peak,high,1.,.5)
     else:
      tip(st,at,low,0.,.5);tip(st,side_pt,k,.56,.98);tip(st,spine,edge,.55,.5)
      tip(st,side_pt,k,.56,.98);tip(st,peak,high,1.,.5);tip(st,spine,edge,.55,.5)
    local_height=maxf(local_height,h)
    pre+=1
   total+=pre
 var obj:=MeshInstance3D.new()
 st.index()
 obj.mesh=st.commit()
 obj.material_override=air
 obj.name="WellPlant_%d_%d"%[wing,id]
 obj.position=root
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 obj.visibility_range_end=58.
 obj.visibility_range_end_margin=2.36
 obj.extra_cull_margin=.03
 add_child(obj)
 counts+=1
 segments+=total
 authored.append({"id":obj.name,"height":local_height,"n":total,"centre":root,"bounds":obj.get_aabb()})

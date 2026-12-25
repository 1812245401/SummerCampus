extends RefCounted
# Visual-only dressing on the audited 189 meshes. No colliders or route tables.
var layers:={}
var shrubs:ArrayMesh
var crowns:ArrayMesh
var screens:=0
var lab_bays:=0
var rear_bays:=0
var context_count:=0
func batch(k:String,x:float,y:float,z:float,w:float,h:float,d:float,colour:String,role:float):
 if not layers.has(k):layers[k]=[]
 layers[k].append([Transform3D(Basis.from_scale(Vector3(w,h,d)),Vector3(x,y,z)),Color(colour).srgb_to_linear(),Color(role,0,0,0)])
func read_bush(f:FileAccess,paint:Material)->ArrayMesh:
 return preload("res://buffers194.gd").read_mesh(f,paint,false)
var furniture193:=preload("res://amenities193.gd").new()
func prepare():
 furniture193.prepare(self)
 var file:=FileAccess.open("res://assets/garden190.bin",FileAccess.READ)
 if file==null or file.get_length()!=3645396 or file.get_buffer(4).get_string_from_ascii()!="G190":return
 var paint:=ShaderMaterial.new()
 paint.shader=preload("res://branches190.gdshader")
 paint.set_shader_parameter("leaf",preload("res://assets/campus07-mobile_grass_ground.jpg"))
 shrubs=read_bush(file,paint)
 crowns=read_bush(file,paint)
func style(i:int,data:PackedFloat32Array)->PackedFloat32Array:
 if i>=261 and i<=293:data=furniture193.adapt(i,data)
 if i in [273,306,307,309]:court_trim194(i,data)
 # Sills repeat in each original classroom. Keep the clear opening unaltered.
 if i<210:
  for j in range(0,data.size(),20):
   if absf(data[j]-3.67)>.016 or absf(data[j+5]-.070)>.007 or absf(data[j+10]-.27)>.012:continue
   var z:=data[j+11]
   if minf(absf(z+43.57),minf(absf(z+14.57),absf(z-15.43)))>.035:continue
   var x:=data[j+3];var y:=data[j+7]
   var group:="Rear"+str(roundi(z))
   batch(group,x,y-.016,z+.155,3.86,.093,.241,"c1b39d",-2.)
   batch(group,x,y-.099,z+.118,3.788,.063,.083,"654a3e",8.)
   batch(group,x,y+1.987,z+.132,3.839,.151,.203,"8c4737",1.)
   batch(group,x,y+1.906,z+.149,3.691,.045,.115,"51392f",0.)
   for h in [-1.,1.]:
    batch(group,x+1.873*h,y+.961,z+.13,.121,1.857,.156,"9e5745",1.)
    batch(group,x+1.789*h,y+.965,z+.083,.039,1.887,.093,"473d39",8.)
   rear_bays+=1
 if i in [225,231,234,236,239,240]:data=seat_detail(i,data)
 if i==221 and shrubs!=null and data.size()==1223*20:
  # Keep all stone rims and soil, exchange the old 5 x 78 stems and cubes.
  var filtered:=data.slice(0,768*20)
  for j in 5:
   var a:=(768+j*91)*20
   filtered.append_array(data.slice(a,a+13*20))
  data=filtered
 if i in [217,221]:data=single_course194(i,data)
 if i==246 and data.size()==347*20:
  for j in range(50,173):
   if j<128 or j>=133:data[j*20+16]=-12.;screens+=1
  data[29*20+16]=-14.
  for j in range(173,347):
   var a:=j*20
   if absf(data[a+5]-3.81)<.01 and data[a+10]>.8:data[a+16]=-13.
  for j in range(31,48):
   if data[j*20+5]>4.5 and data[j*20+10]<1.:data[j*20+16]=-13.
 if i==249:
  for j in range(0,data.size(),20):
   if absf(data[j+5]-3.844)<.01 and data[j]>3.:data[j+16]=-13.
 if i in [516,517]:
  for j in range(0,data.size(),20):
   if data[j+7]>1.:data[j+16]=-15.
   elif data[j]>3. and data[j+10]>3.:data[j+16]=-16.
 if i in [364,365,366,381,382,383,397,398,399]:
  # Align cast-stone sills with the model's own crossbars rather than hardcoding a floor count.
  for j in range(0,data.size(),20):
   if absf(data[j+11]+121.5)>.018 or absf(data[j]-3.88)>.016 or absf(data[j+5]-.07)>.01:continue
   var x:=data[j+3]
   var y:=data[j+7]
   var trim:="lab"+str(i%3)
   batch(trim,x,y-.04,-121.30,3.875,.103,.26,"a69889",-2.)
   batch(trim,x,y-.11,-121.32,3.865,.044,.185,"46362e",8.)
   batch(trim,x,y+2.004,-121.277,3.874,.07,.326,"6f4037",1.)
   batch(trim,x-1.94,y+.972,-121.264,.235,2.059,.38,"a75845",1.)
   batch(trim,x-1.807,y+.977,-121.385,.042,1.93,.18,"462c2a",0.)
   lab_bays+=1
 if i in [472,476]:
  for j in range(0,data.size(),20):
   if data[j+5]>2.9 and maxf(data[j],data[j+10])>2. and absf(data[j+16])<.01:data[j+16]=-17.
 return data
func detail():
 # Fitted exterior cap, mullion returns and exposed timber lining behind the retained deep shade.
 var k:="Arts"
 batch(k,245.15,18.412,-101.75,.208,.093,54.10,"b6a78e",-2.)
 batch(k,245.178,18.337,-101.75,.12,.058,54.06,"5a4439",8.)
 batch(k,245.096,9.13,-101.75,.186,.071,54.03,"d6bfa1",-2.)
 batch(k,245.077,8.232,-101.75,.11,.081,54.05,"716357",8.)
 for j in 17:
  batch(k,245.106,8.694,-127.3+j*3.18,.032,.792,.013,"908372",0.)
  batch(k,245.28,18.956,-127.3+j*3.18,.035,.83,.014,"aaa091",0.)
 for j in 9:
  var z:=-122.9+5.4*j
  if absf(z+101.75)<2.4:continue
  batch(k,245.737,6.45,z,.082,3.5,.506,"a75a49",1.)
  batch(k,245.692,4.74,z,.105,.13,.546,"844333",1.)
  for s in [-1,1]:batch(k,245.877,6.46,z+s*.263,.208,3.61,.045,"492f28",8.)
 for p in [Vector2(-128.42,-103.78),Vector2(-99.728,-75.1)]:
  var z:float=(p.x+p.y)*.5
  batch(k,245.841,4.886,z,.354,.068,p.y-p.x,"978975",-2.)
  batch(k,245.848,4.818,z,.243,.056,p.y-p.x,"5c4742",0.)
  batch(k,245.793,8.067,z,.36,.137,p.y-p.x,"272e32",8.)
 for s in [-1,1]:
  batch(k,245.797,5.807,-101.754+s*2.05,.412,3.276,.101,"313b3c",8.)
  batch(k,245.58,5.83,-101.754+s*2.05,.054,3.23,.049,"ab987a",8.)
 batch(k,245.704,7.392,-101.751,.531,.127,4.16,"303331",8.)
 batch(k,245.78,7.33,-101.751,.097,.024,3.758,"edd6ac",7.)
 for j in 18:
  batch(k,245.655,7.796,-103.65+.224*j,.101,.664,.054,"855840",6.)
 # Reflected light within the undercroft. No new columns, barriers, or occupied parking bays.
 k="Arcade"
 for z in [-72.,-79.,-86.,-93.]:
  for x in [238.75,243.4]:
   batch(k,x,3.603,z,.182,.129,1.695,"464d51",8.)
   batch(k,x,3.53,z,.134,.028,1.613,"e1d9be",7.)
 for x in [238.08,241.85,245.69]:
  batch(k,x,1.028,-67.391,.584,.069,.041,"60615f",-2.)
 batch(k,240.71,2.628,-67.374,10.518,.083,.063,"333230",8.)
 batch(k,240.71,2.674,-67.386,10.517,.020,.052,"65615e",8.)
 # Clad the flat outward walls, preserve the existing opening and its width.
 for row in [[141.036,9.308,-107.16],[155.,9.,-107.518]]:
  var x:float=row[0];var width:float=row[1];var z:float=row[2]
  k="Court"
  batch(k,x,5.014,z+.048,width,1.146,.083,"555653",-1.)
  batch(k,x,5.579,z+.068,width+.04,.083,.152,"998e7d",-2.)
  batch(k,x,7.72,z+.012,width+.06,.227,.375,"cdbfa7",-2.)
  batch(k,x,7.542,z+.058,width,.125,.201,"4b403a",8.)
  batch(k,x,6.572,z+.058,width-.15,1.873,.081,"743f33",1.)
  for j in 4:
   var cx:float=x+(j-1.5)*width*.245
   batch(k,cx,6.572,z+.121,width*.223,1.598,.064,"343d41",8.)
   batch(k,cx,6.568,z+.158,width*.205,1.438,.042,"5c7378",-13.)
   for s in [-1,0,1]:
    batch(k,cx+s*width*.097,6.574,z+.208,.055,1.473,.056,"323c42",8.)
   batch(k,cx,6.919,z+.209,width*.205,.047,.06,"324047",8.)
   batch(k,cx,5.743,z+.23,width*.226,.079,.22,"ab9e8b",-2.)
  for s in [-1,1]:
   batch(k,x+s*(width*.5-.08),6.006,z+.099,.15,3.238,.292,"a25843",1.)
  # Vertical terracotta surround ties the rooms into the high soffit without blocking the corridor.
  for j in 24:
   batch(k,x+(j-11.5)*width/24.,9.487,z-.345,.12,3.373,.23,"934e3f",1.)
  batch(k,x,11.153,z-.34,width,.09,.274,"58473b",0.)
 batch(k,148.,4.439,-111.4,4.81,.022,10.51,"a59f94",3.)
 for side in [-1,1]:
  batch(k,148.+side*2.183,4.453,-111.4,.113,.006,10.51,"474f4c",8.)
  batch(k,148.+side*2.026,4.453,-111.4,.018,.006,10.51,"65645d",0.)
func mount(g:Node3D,unit:Mesh):
 detail()
 wings194(g)
 gym_return()
 furniture193.mount(g,self)
 venue193(g)
 auditorium(g)
 print("HALL190 ",seats," ",seatbacks)
 var pitch:=ShaderMaterial.new()
 pitch.shader=preload("res://running194.gdshader")
 pitch.set_shader_parameter("aggregate",preload("res://assets/campus07-mobile_asphalt_02.jpg"))
 pitch.set_shader_parameter("lawn",preload("res://assets/campus07-mobile_grass_ground.jpg"))
 var fields:=0
 for site:MeshInstance3D in g.model_world.find_children("OUT_SITE_*","MeshInstance3D",true,false):
  if not site.name in ["OUT_SITE_n1_n1","OUT_SITE_n1_p0","OUT_SITE_p0_n1","OUT_SITE_p0_p0"]:continue
  if not site.mesh or site.mesh.get_surface_count()==0:continue
  var matte:=site.get_active_material(0) as StandardMaterial3D
  if matte and matte.vertex_color_use_as_albedo and "matte opaque" in matte.resource_name and matte.albedo_texture==null:
   site.set_surface_override_material(0,pitch)
   fields+=1
 print("PITCH194 batches=",fields)
 var distance190:=ShaderMaterial.new()
 distance190.shader=preload("res://context190.gdshader")
 for old:MeshInstance3D in g.model_world.find_children("OUT_CTX_*","MeshInstance3D",true,false):
  for j in old.mesh.get_surface_count():
   var paint:=old.get_active_material(j) as StandardMaterial3D
   if paint and paint.vertex_color_use_as_albedo and "matte opaque" in paint.resource_name and paint.albedo_texture==null:
    old.set_surface_override_material(j,distance190)
    context_count+=1
 for key in layers:
  var mm:=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true;mm.use_custom_data=true
  mm.mesh=unit
  mm.instance_count=layers[key].size()
  var j:=0
  for rec in layers[key]:
   mm.set_instance_transform(j,rec[0])
   mm.set_instance_color(j,rec[1])
   mm.set_instance_custom_data(j,rec[2])
   j+=1
  var item:=MultiMeshInstance3D.new()
  item.name="Finish190"+str(key)
  if str(key).begins_with("Arm"):item.visibility_range_end=72.
  item.multimesh=mm
  item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  g.add_child(item)
 for mesh in [shrubs,crowns]:
  if mesh==null:continue
  var plant:=MeshInstance3D.new()
  plant.name="ArtPlanters190" if mesh==shrubs else "PlazaTrees190"
  plant.mesh=mesh
  plant.visibility_range_end=178
  plant.visibility_range_end_margin=6
  g.add_child(plant)
 print("FINISH190 ceramic=",screens," lab=",lab_bays," rear=",rear_bays," context=",context_count," batches=",layers.size()," planted=",shrubs!=null and crowns!=null)

var seats:=0
var seatbacks:=0
func seat_detail(i:int,a:PackedFloat32Array)->PackedFloat32Array:
 # The 286 seat positions, armrests and backs stay inside the existing seat rows.
 if i==231:
  a[16]=-21.
 for j in range(0,a.size(),20):
  if absf(a[j]-.73)>.005:continue
  var x:=a[j+3];var z:=a[j+11]
  if absf(a[j+5]-.43)<.003 and absf(a[j+10]-.66)<.005 and absf(a[j+7]-4.39)<.005:
   seats+=1
   a[j]=.649;a[j+5]=.151;a[j+7]=4.537;a[j+10]=.61
   a[j+16]=-18.
   var k:="Arm"+str(int(x>262.))
   batch(k,x,4.424,z,.689,.081,.585,"4f3430",-19.)
   batch(k,x,4.27,z,.136,.22,.37,"353437",8.)
   batch(k,x,4.188,z,.51,.038,.406,"343639",8.)
   for side in [-1.,1.]:
    batch(k,x+side*.346,4.569,z+.05,.051,.323,.283,"533e39",-19.)
    batch(k,x+side*.348,4.742,z+.037,.068,.051,.485,"a77351",-19.)
   batch(k,x,4.921,z+.381,.604,.489,.038,"663b30",-19.)
   batch(k,x,5.168,z+.35,.54,.042,.085,"8b4942",-18.)
  elif absf(a[j+5]-.63)<.006 and absf(a[j+10]-.12)<.005 and absf(a[j+7]-4.89)<.008:
   seatbacks+=1
   a[j]=.673;a[j+16]=-18.
 return a
func auditorium(g:Node3D):
 var k:="Auditorium"
 # Divide the existing entrance at its actual central post rather than drawing one open aperture.
 batch(k,245.695,5.791,-101.3,.122,3.222,.493,"283636",8.)
 batch(k,245.621,5.8,-101.30,.034,3.212,.398,"84553e",-19.)
 for side in [-1.,1.]:
  batch(k,245.575,5.815,-101.30+side*.174,.038,3.15,.027,"dfb874",8.)
  batch(k,245.792,5.798,-101.30+side*.255,.481,3.262,.039,"343739",8.)
 batch(k,245.566,5.966,-101.3,.053,.851,.104,"f6d399",7.)
 batch(k,245.641,4.27,-101.3,.224,.202,.50,"47403a",8.)
 for e in [[-102.66,2.064],[-100.425,1.091]]:
  batch(k,245.835,7.127,e[0],.09,.344,e[1],"2a4146",-13.)
  batch(k,245.808,6.936,e[0],.168,.046,e[1],"977152",8.)
  batch(k,245.368,4.175,e[0],1.043,.010,e[1],"434a48",8.)
  batch(k,246.159,4.174,e[0],.112,.011,e[1],"ab9271",8.)
 for side in [-1.,1.]:
  var x:float=262.5+side*11.1
  batch(k,x,9.185,-127.211,4.784,8.054,.29,"67313a",-20.)
  for j in 17:
   var dx:float=x+(j-8)*.267
   batch(k,dx,9.213,-126.983,.176,8.12,.222,"78202d",-20.)
  batch(k,262.5+side*8.58,9.188,-127.011,.181,8.045,.381,"ad7756",-19.)
  batch(k,262.5+side*8.52,9.267,-126.797,.03,7.617,.028,"e8b96c",7.)
  batch(k,262.5+side*7.093,9.344,-127.121,.161,6.315,.182,"333139",8.)
 for y in [6.25,12.43]:
  batch(k,262.5,y,-127.13,14.205,.166,.223,"292d32",8.)
 batch(k,262.50,13.458,-127.,27.12,.617,1.275,"71452f",-19.)
 batch(k,262.50,13.187,-126.34,26.86,.069,.119,"d7ac6c",7.)
 batch(k,262.50,4.752,-118.975,26.96,.702,.096,"6e4837",-19.)
 for j in 48:
  batch(k,249.353+j*.5585,4.739,-118.909,.027,.614,.049,"493b37",0.)
 batch(k,262.50,5.083,-118.917,26.98,.049,.117,"f2d297",7.)
 for j in range(7):
  var z:float=-84.5-5.0*j
  for side in [-1.,1.]:
   var x:float=262.5+side*15.89
   batch(k,x,11.876,z,.16,5.7,4.82,"a06d4d",-19.)
   for h in 11:
    batch(k,x-side*.146,11.833,z+(h-5)*.412,.13,5.642,.104,"734531",-19.)
   batch(k,x-side*.116,9.128,z,.087,.065,4.792,"fed7a3",7.)
  for b in 3:
   var cx:float=251.+11.*b
   batch(k,cx,16.035,z,9.95,.195,3.282,"ba987a",-19.)
   batch(k,cx,15.935,z+1.565,9.953,.096,.162,"775438",-19.)
   batch(k,cx,15.864,z+1.57,8.958,.061,.072,"eed5af",7.)
   for dx in [-4.1,4.1]:
    batch(k,cx+dx,17.301,z,.039,2.481,.039,"514c43",8.)
 var screen:=MeshInstance3D.new()
 screen.name="ArtFestival190"
 var canvas:=QuadMesh.new()
 canvas.size=Vector2(13.99,5.997)
 var cover:=ShaderMaterial.new()
 cover.shader=preload("res://festival190.gdshader")
 canvas.material=cover
 screen.mesh=canvas
 screen.position=Vector3(262.5,9.34,-127.182)
 screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 g.add_child(screen)
 for row in [["春 日 手 记",9.76,94,.0122],["校 园 艺 术 节",8.76,54,.009]]:
  var l:=Label3D.new()
  l.font=preload("res://assets/ui_zh.ttf")
  l.name="Festival190"
  l.text=row[0]
  l.font_size=row[2]
  l.pixel_size=row[3]
  l.outline_size=3
  l.double_sided=false
  l.modulate=Color("ffe3a8")
  l.outline_modulate=Color("204647")
  l.position=Vector3(261.9,row[1],-127.128)
  l.visibility_range_end=69.
  g.add_child(l)


func brace(k:String,a:Vector3,b:Vector3,width:float,hue:String):
 if not layers.has(k):layers[k]=[]
 var delta:=b-a
 var axis:=delta.normalized()
 var up:=Vector3.UP
 if absf(axis.dot(up))>.98:up=Vector3.FORWARD
 var cross_axis:=axis.cross(up).normalized()
 var q:=Basis(axis*delta.length(),cross_axis.cross(axis)*width,cross_axis*width)
 layers[k].append([Transform3D(q,(a+b)*.5),Color(hue).srgb_to_linear(),Color(8.,0,0,0)])
func gym_return():
 # Game adaptation. The upper shell used to terminate in free space.
 # Join the high lintel to the stepped wing roof. Do not occupy the public lower passage.
 var k:="GymReturn"
 batch(k,117.59,12.309,-103.529,15.963,.52,4.077,"695d53",-2.)
 batch(k,117.59,12.147,-101.421,15.919,.201,.194,"b5a890",-2.)
 batch(k,117.59,12.486,-101.36,15.91,.087,.093,"514537",8.)
 batch(k,117.55,12.053,-103.592,15.62,.106,3.953,"6b4937",-19.)
 for x in [119.58,122.09,124.97]:
  batch(k,x,12.164,-105.875,.49,.675,7.916,"6e6057",-2.)
  batch(k,x,12.516,-105.871,.52,.107,7.937,"c8b89e",-2.)
  if x>121.:
   batch(k,x,9.927,-107.776,.643,4.311,1.169,"9e5040",1.)
   batch(k,x,8.164,-107.692,.718,.769,1.423,"66625c",-2.)
   batch(k,x,11.223,-107.31,.571,1.738,.855,"814230",1.)
   brace(k,Vector3(x,9.361,-107.268),Vector3(x,11.991,-102.201),.28,"555054")
 # A light-coloured box beam with a recessed folded fascia, exposed diagonals and returns.
 for z in [-101.672,-104.927]:
  batch(k,117.661,10.91,z,14.597,.294,.295,"645d57",8.)
  batch(k,117.661,10.748,z,14.621,.049,.391,"b6aa98",-2.)
  batch(k,117.684,11.509,z-.187,14.636,.995,.116,"3d4240",8.)
  for j in 10:
   var x:=110.41+j*1.449
   brace(k,Vector3(x,10.944 if j%2==0 else 12.052,z+.038),Vector3(x+1.459,12.052 if j%2==0 else 10.944,z+.038),.144,"a69a84")
 for j in 12:
  batch(k,111.3+1.182*j,11.204,-103.291,.079,.081,3.249,"554d46",8.)
 for j in 4:
  batch(k,112.6+3.61*j,11.109,-103.247,.704,.058,.113,"ffdfb5",7.)
 for x in [115.66,119.455,123.245]:
  for y in [14.164,17.558,20.266]:
   batch(k,x,y,-101.558,3.181,.077,.361,"bc9b81",-2.)
   batch(k,x,y-.065,-101.562,3.167,.06,.201,"59362e",0.)
  for y in [15.16,18.605,22.07]:
   var z:float=-102.014 if y<20. else -101.635
   for dx in [-1.01,.0,1.01]:
    batch(k,x+dx,y,z,.029,1.893,.039,"1f2f36",8.)
 # The original roofing has one bright featureless band. Edge trim outlines the fold.
 batch(k,88.6,21.157,-97.802,41.611,.106,.135,"596469",8.)
 batch(k,88.6,20.986,-97.742,41.613,.054,.122,"cec5b3",-2.)
 batch(k,88.6,19.858,-97.784,41.615,.061,.114,"896e5a",-2.)
 for j in 16:
  batch(k,69.03+2.585*j,20.454,-97.806,.027,1.065,.091,"a49481",-2.)

func venue193(g:Node3D):
 # Lobby header, slim metal trim and a warm backlit transom in the original opening.
 var k:="Lintel193"
 batch(k,245.51,7.155,-101.75,.465,.416,4.53,"4b362b",-19.)
 batch(k,245.29,7.29,-101.75,.105,.063,4.711,"a77e56",8.)
 batch(k,245.291,6.994,-101.75,.128,.048,4.672,"cfaa75",7.)
 for dir:float in [-1.,1.]:
  var z:float=-101.75+dir*2.19
  batch(k,245.502,5.561,z,.279,2.795,.144,"785141",-19.)
  batch(k,245.345,5.571,z,.039,2.798,.046,"dca46e",8.)
  batch(k,245.303,7.145,-101.75+dir*1.497,.041,.019,.885,"a88054",8.)
 var card:=Label3D.new()
 card.font=preload("res://assets/ui_zh.ttf")
 card.name="HallTitle193";card.font_size=66;card.pixel_size=.00248
 card.position=Vector3(245.26,7.146,-101.75);card.rotation.y=-PI*.5
 card.text="艺  术  中  心   ·   礼  堂"
 card.modulate=Color("ffdfa1")
 card.outline_size=3
 card.outline_modulate=Color("30241e")
 card.visibility_range_end=43.
 g.add_child(card)
 for side:float in [-1.,1.]:
  for j in 2:
   var x:float=89.+side*18.83
   var z:float=-139.+21.*j
   batch("GymFurniture193",x,10.384,z,.51,.107,5.72,"be8f64",6.)
   for p:float in [-1.,0.,1.]:
    batch("GymFurniture193",x,10.136,z+2.55*p,.29,.49,.087,"45555d",8.)
   batch("GymFurniture193",x+.226*side,10.642,z,.047,.447,5.694,"306379",8.)

# Cope stones, rails, seats and wall boxes remain intact. Replace just the duplicate
# <1 cm decoration on two source groups with mip-filtered mortar in surfaces14.
func single_course194(i:int,a:PackedFloat32Array)->PackedFloat32Array:
 var packed:=PackedFloat32Array()
 packed.resize(a.size())
 var size:=0
 for off in range(0,a.size(),20):
  var omit:=false
  if a[off+16]==0.:
   var depth:=a[off+10]
   if i==217:
    omit=a[off+12]<.081 and depth>.42 and depth<.5 and (a[off]<.01 or a[off+5]<.01)
   elif off<768*20:
    omit=a[off+12]<.041 and depth<.018 and a[off+11]>-68.6 and a[off+11]<-67.
  if omit:continue
  for v in 20:packed[size+v]=a[off+v]
  size+=20
 if a.size()-size!=(528 if i==217 else 583)*20:return a
 packed.resize(size)
 print("STONE194 ",i," ornaments reduced ",(a.size()-size)/20)
 return packed

# End balconies on the retained A09 mesh. All six original openings, parapets
# and floor slabs stay in place. Materials and brackets are game art.
func wings194(g:Node3D):
 var wing:=g.get_node_or_null("A09_HeroSegment")
 if not wing or not wing.find_child("R09_A_Preserved_South_Wings_Core",true,false):return
 for side in [-1.,1.]:
  var k:="Balcony194"+str(side)
  var lip:float=148.+29.55*side
  var back:float=lip-side*1.59
  for y in [0.,4.,8.,12.20,15.62,19.04]:
   var level:float=y
   batch(k,lip+side*.031,level+.817,-121.,.146,.994,6.096,"a55a48",1.)
   batch(k,lip+side*.022,level+.207,-121.,.111,.242,6.127,"5e6262",-2.)
   batch(k,lip+side*.051,level+.338,-121.,.164,.062,6.152,"493935",8.)
   batch(k,lip+side*.012,level+1.376,-121.,.296,.092,6.207,"c0b69f",-2.)
   batch(k,lip+side*.067,level+1.287,-121.,.101,.031,6.125,"412d28",8.)
   for end in [-1.,1.]:
    var z:float=-121.+end*3.046
    batch(k,lip-.782*side,level+.214,z+.018*end,1.651,.229,.091,"786f68",-2.)
    batch(k,lip-.075*side,level+.816,z+.031*end,.294,1.013,.07,"944b39",1.)
    batch(k,lip+side*.097,level+.806,z-.108*end,.04,.934,.094,"65382f",1.)
   for j in 6:
    batch(k,lip+side*.114,level+.816,-123.46+.985*j,.051,.881,.048,"8a483b",1.)
   if level>.1:
    batch(k,lip-.792*side,level-.035,-121.,1.582,.091,6.166,"74655b",-2.)
    for z in [-123.59,-121.,-118.41]:
     batch(k,lip-.803*side,level-.165,z,1.668,.261,.214,"61564a",8.)
     brace(k,Vector3(back,level-.808,z),Vector3(lip-.43*side,level-.243,z),.167,"63574b")
  # Frames attach to the narrow glazing already in R09, without placing a pane
  # in the empty section of any room or shifting the opening.
  var levels:=[0.,4.,8.,12.2,15.62,19.04]
  for floor_id in levels.size():
   var sill:float=levels[floor_id]+.95
   var out:float=148.+side*(28.106 if floor_id<3 else 27.756)
   var z:=-110.84
   batch(k,out+.034*side,sill-.064,z,.377,.131,1.468,"ada391",-2.)
   batch(k,out+.013*side,sill-.157,z,.261,.059,1.346,"674236",1.)
   batch(k,out+.048*side,sill+2.061,z,.293,.209,1.457,"97513d",1.)
   batch(k,out+.114*side,sill+1.969,z,.132,.043,1.326,"5c463b",8.)
   for rz in [-1.,1.]:
    batch(k,out+.037*side,sill+.971,z+.621*rz,.207,1.97,.148,"99513b",1.)
    batch(k,out+.056*side,sill+.976,z+.528*rz,.083,1.955,.054,"313c42",8.)
   batch(k,out+.049*side,sill+1.415,z,.092,.051,1.081,"374449",8.)
   batch(k,out+.049*side,sill+.712,z,.096,1.424,.043,"34434b",8.)
  print("BALCONY194 dressed ",side)
func court_trim194(i:int,a:PackedFloat32Array):
 var rail:="Courtside194"
 var rows:={}
 for j in range(0,a.size(),20):
  var x:=a[j+3];var z:=a[j+11]
  if x<68. or x>105.1 or z< -105.1 or z> -88.:continue
  var w:=a[j];var h:=a[j+5];var d:=a[j+10]
  var y:=a[j+7]+h*.5
  if absf(a[j+16]-2.)<.01:
   if absf(w-.34)<.004 and absf(d-.25)<.004 and h>.6:
    var key:=roundi(100.*z)
    if not rows.has(key):rows[key]=[]
    rows[key].append(Vector3(x,y,z))
    batch(rail,x,y+.024,z,.342,.048,.292,"b8b0a1",-2.)
   elif i==273 and absf(x-82.75)<.01 and absf(d-.611)<.004:
    batch(rail,x,y+.022,z,.224,.054,.61,"b8b0a0",-2.)
    batch(rail,x-.079,y-.061,z,.038,.089,.608,"6c645d",8.)
   else:continue
   a[j+12]=.167;a[j+13]=.182;a[j+14]=.196
  elif absf(a[j+16]-4.)<.01 and absf(h-.24)<.007 and (absf(d-6.10)<.01 or absf(d-4.76)<.01):
   batch(rail,x-w*.5+.053,y+.004,z,.036,.008,d-.265,"867868",-2.)
 for row in rows.values():
  row.sort_custom(func(l:Vector3,r:Vector3):return l.x<r.x)
  for j in row.size():
   var p:Vector3=row[j]
   if j==0 or j%3==0 or j==row.size()-1 or (j>0 and p.distance_to(row[j-1])>.88):
    batch(rail,p.x,p.y+.185,p.z,.039,.294,.04,"403d3c",8.)
   if j==0:continue
   var from:Vector3=row[j-1]
   if p.distance_to(from)<2.18:
    brace(rail,from+Vector3.UP*.332,p+Vector3.UP*.332,.059,"4c4542")

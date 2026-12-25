extends Node3D
# Reuse one reading rig: a sign, two competition notes, the class paper,
# chalk display and desk pages. Only the nearest compact classroom gets
# text geometry. Other classrooms retain their structure and real windows.
const FONT=preload("res://assets/ui_zh.ttf")
var chalk:=preload("res://chalk17.gd").new()
var question_ink:Array[ShaderMaterial]=[]
const NOTICE=preload("res://assets/study15/notices.png")
const GREETING=preload("res://assets/day16/signs.png")
const NOTES=preload("res://assets/day16/notebook.png")
# Composed for the game. No real student handwriting or person is used.
const PAPERS:=[
 ["春困广播站","校广播暂停一天。","谁把麻雀的叫声接上了？","窗台上有三根绒毛。"],
 ["晴天储蓄罐","上午收了一瓶阳光，","中午打算分一半给后排。","别让瓶盖丢了。"],
 ["雨天值日表","记得关窗，记得倒水，","记得给那把蓝伞留条缝。","最后一项别打勾。"],
 ["从前的看台","多排了一个空位，","放下书包，等下一声哨。","今天没有人替补。"],
 ["连桥听写","上楼时，一阵风。","下楼时，两阵风。","剩下那阵在桥上等我。"],
 ["明天的饭票","两份热饭，一张票，","最靠窗的座位暂时保留。","还没来的人也算上。"],
 ["借来的中午","提前十分钟排好队，","把最后一根筷子还给明天。","下一位，还是你。"],
 ["篮球记忆法","今天球在地上弹了三次，","最后一下特别远。","它认得投篮的人。"],
 ["迟到的照片","冲洗的时候别关灯，","相纸上会多出一只纸飞机。","弯折处露出灰白底。"],
 ["风里的班会","点名时窗户答了一声，","全班都忍住了，只有粉笔笑。","今天到齐。"],
 ["失物招领处","捡到一张没写完的纸条。","能说出下半句的人请来认领。","上半句：你有没有听见…"],
 ["空白磁带","录下雨落在窗台的声音，","按回放，却听见了翻书。","这次先别倒带。"],
 ["机房的夏天","下课前保存好今天，","别让下一个人把蝉鸣覆盖了。","文件名：下午三点。"],
 ["没有铃的课","最后一页不必抄了。","把那句话留到回家的路上说。","有人替你听着。"],
 ["毕业前一天","请把愿望贴到有风的地方，","把名字写小一点。","给明年的人留块地方。"]]
var papers:Array=[]
var reader:Node3D
var active_index:=-1
var responses:Array=[]
var notes:=PackedInt32Array()
var dim:=false
var captions:Array[Label3D]=[]
var detail_mesh:MeshInstance3D
var sign_ink:StandardMaterial3D
var leaf_ink:StandardMaterial3D
var glass:StandardMaterial3D
var face:FontVariation
var leaves:Dictionary={}
var centres:Array[Vector3]=[]
var soft_blue:Array[Node3D]=[]
var fused_window_count:=0
var light_period:="day"
var desk_rig:Node3D

func furnish(meta:Dictionary,mask:RefCounted)->void:
 desk_rig=preload("res://desk16.gd").new()
 add_child(desk_rig)
 if not desk_rig.install(meta,mask):
  print("DESK16 static fallback")

func install(meta:Dictionary)->void:
 name="CompactLook16"
 chalk.install(meta)
 face=FontVariation.new()
 face.base_font=FONT
 face.variation_opentype={0x77676874:535}
 glass=StandardMaterial3D.new()
 glass.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 glass.cull_mode=BaseMaterial3D.CULL_DISABLED
 glass.albedo_color=Color(.30,.48,.56,.118)
 papers=meta.get("compact16",[])
 if papers.size()!=PAPERS.size():
  push_error("No classroom media without a complete schedule")
  return
 for entry in papers:
  var loc:Array=entry.position
  var centre:=Vector3(loc[0],loc[1],loc[2])
  centres.append(centre)
  glazing(entry,centre)
 reader=Node3D.new()
 reader.name="ClassPaper"
 add_child(reader)
 reader.hide()
 var mural17:=flat(reader,"RearMural",Vector3(3.679,2.337,-.22),Vector2(4.64,1.143),chalk.mural)
 mural17.rotation_degrees.y=-90.
 for k in 2:
  var z:=2.108 if k==1 else -2.108
  var sheet:=flat(reader,"Competition"+str(k),Vector3(-3.665,1.683,z),Vector2(1.588,1.024),chalk.atlas)
  var slate:=chalk.surface(false)
  sheet.material_override=slate
  question_ink.append(slate)
  sheet.rotation_degrees.y=90
 var notices:=flat(reader,"WallNotice",Vector3(-3.766,1.671,-3.43),Vector2(.711,.288),NOTICE)
 notices.rotation_degrees.y=90.
 var dots:=notices.material_override as StandardMaterial3D
 dots.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
 dots.alpha_scissor_threshold=.33
 var greeting:=flat(reader,"ClassSign",Vector3(.0,3.153,-7.321),Vector2(3.252,.531),GREETING)
 greeting.rotation_degrees.y=0.
 sign_ink=greeting.material_override
 sign_ink.uv1_scale=Vector3(.997,.122,1.)
 detail_mesh=MeshInstance3D.new()
 detail_mesh.name="FolioPages"
 detail_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 leaf_ink=ink(NOTES)
 leaf_ink.cull_mode=BaseMaterial3D.CULL_DISABLED
 detail_mesh.material_override=leaf_ink
 reader.add_child(detail_mesh)
 captions.append(words("Title",Vector3(3.691,2.727,-.18),Color("ffe7a1"),.00584))
 captions.append(words("Thought",Vector3(3.691,2.437,-.214),Color("eff3ee"),.00407))
 captions.append(words("ThoughtNext",Vector3(3.691,2.206,-.214),Color("eff3ee"),.00407))
 captions.append(words("Aside",Vector3(3.691,1.923,.36),Color("bddde1"),.00344))
 var line:=words("Issue",Vector3(3.691,1.919,-1.874),Color("f1b5ab"),.00325)
 captions.append(line)
 for caption in captions:caption.hide()
 print("STYLE16 READY ",papers.size()," classes ",fused_window_count," panes")

func ink(texture:Texture2D)->StandardMaterial3D:
 var paint:=StandardMaterial3D.new()
 paint.albedo_texture=texture
 paint.roughness=.92
 paint.metallic_specular=.11
 paint.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 # Multiplicative emission keeps ink dark under the evening lighting.
 paint.emission_enabled=true
 paint.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
 paint.emission_texture=texture
 paint.emission=Color("fff4eb")
 paint.emission_energy_multiplier=.142
 return paint

func words(title:String,point:Vector3,shade:Color,scale:float)->Label3D:
 var item:=Label3D.new()
 item.name=title
 item.font=face
 item.font_size=42
 item.pixel_size=scale
 item.outline_size=0
 item.position=point
 item.rotation_degrees.y=-90.
 item.modulate=shade
 item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 reader.add_child(item)
 return item

func flat(target:Node3D,title:String,at:Vector3,extent:Vector2,texture:Texture2D)->MeshInstance3D:
 var item:=MeshInstance3D.new()
 var q:=QuadMesh.new()
 q.size=extent
 item.mesh=q
 item.name=title
 item.material_override=ink(texture)
 item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 item.position=at
 target.add_child(item)
 return item

func array_builder()->Array:
 return [PackedVector3Array(),PackedVector2Array(),PackedInt32Array(),PackedVector3Array()]

func append_quad(group:Array,centre:Vector3,right:Vector3,up:Vector3,start:Vector2,span:Vector2)->void:
 var vertices:PackedVector3Array=group[0]
 var uvs:PackedVector2Array=group[1]
 var indices:PackedInt32Array=group[2]
 var normals:PackedVector3Array=group[3]
 var v0:=vertices.size()
 var normal:=right.cross(up).normalized()
 for corner in [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
  vertices.append(centre+right*corner.x*.5+up*corner.y*.5)
  normals.append(normal)
  uvs.append(start+span*Vector2((corner.x+1.)*.5,(1.-corner.y)*.5))
 for n in [0,1,2,0,2,3]:indices.append(v0+n)
 group[0]=vertices
 group[1]=uvs
 group[2]=indices
 group[3]=normals

func finish(group:Array)->ArrayMesh:
 var arrays:Array=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=group[0]
 arrays[Mesh.ARRAY_TEX_UV]=group[1]
 arrays[Mesh.ARRAY_INDEX]=group[2]
 arrays[Mesh.ARRAY_NORMAL]=group[3]
 var m:=ArrayMesh.new()
 m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return m

func glazing(entry:Dictionary,centre:Vector3)->void:
 var matrices:Array=entry.get("windows",[])
 if matrices.is_empty():return
 var group:=array_builder()
 for pane in matrices:
  var base:=Vector3(pane[0]-28.755,pane[1],pane[2])
  var axis:=Vector3(0,cos(pane[5]),sin(pane[5]))
  append_quad(group,base,Vector3.RIGHT*pane[3],axis*pane[4],Vector2.ZERO,Vector2.ONE)
  fused_window_count+=1
 var block:=MeshInstance3D.new()
 block.name="Sashes_"+entry.id
 block.position=centre
 block.mesh=finish(group)
 block.material_override=glass
 block.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 block.visibility_range_end=48.
 block.visibility_range_end_margin=3.
 add_child(block)
 soft_blue.append(block)

func page_bundle(k:int)->ArrayMesh:
 if leaves.has(k):return leaves[k]
 var group:=array_builder()
 var n:=0
 for desk in papers[k].get("pages",[]):
  var loc:=Vector3(desk[0]-28.755,.7966,desk[1])
  var angle:=.033*sin(7*k+n*.766)
  var facing:=Vector3.FORWARD.rotated(Vector3.UP,angle)
  var top:=Vector3.LEFT.rotated(Vector3.UP,angle)
  append_quad(group,loc,facing*.177,top*.275,Vector2(.012 if (n+k)%2==0 else .515,.006),Vector2(.471,.988))
  n+=1
 leaves[k]=finish(group)
 return leaves[k]

func refresh(p:Vector3,budget:int=0,view:=Vector3.ZERO)->void:
 var winner:=-1
 var score:=100000.
 for i in centres.size():
  var q:=p-centres[i]
  if absf(q.x)>9.3 or q.z< -12.9 or q.z>11.3 or q.y< -1.28 or q.y>3.82:continue
  q.y*=2.
  if q.length_squared()<score:
   winner=i
   score=q.length_squared()
 if is_instance_valid(desk_rig):
  desk_rig.refresh(winner,p,budget,view)
  desk_rig.tell_time(light_period,is_answer(winner))
 if winner==active_index:return
 active_index=winner
 if winner<0:
  reader.hide()
  return
 reader.position=centres[winner]
 var entry:Dictionary=papers[winner]
 for k in 2:question_ink[k].set_shader_parameter("region",chalk.offset(entry.id,k))
 for n in 4:captions[n].text=PAPERS[winner][n]
 captions[4].text=class_name17(winner)+"  班刊"
 sign_ink.uv1_offset=Vector3(.0015,.125*float((winner+1)%2)+.0015,0)
 update_chalk()
 detail_mesh.mesh=page_bundle(winner)
 reader.show()

func is_answer(k:int)->bool:
 return k>=0 and k<notes.size() and notes[k]>0 and (notes[k]>2)!=dim

func last_caption(k:int)->String:
 if k<0 or k>=PAPERS.size():return ""
 if k>=responses.size() or k>=notes.size() or notes[k]==0:return PAPERS[k][3]
 var i:=(notes[k]-1)%2
 return responses[k][i+(2 if is_answer(k) else 0)]

func update_chalk()->void:
 if active_index<0 or captions.size()<5:return
 var answered:=is_answer(active_index)
 for sheet in question_ink:sheet.set_shader_parameter("night",.218 if dim else .14)
 if is_instance_valid(desk_rig):desk_rig.tell_time(light_period,answered)
 captions[3].text=last_caption(active_index)
 captions[3].modulate=Color("ffe7a1") if answered else Color("bddde1")
 var notice:=class_name17(active_index)+"  班刊"
 captions[4].text="回音" if answered else ("留字" if active_index<notes.size() and notes[active_index]>0 else notice)


func class_name17(k:int)->String:
 return str(papers[k].get("display_name", str(papers[k].id).right(3)+" 班"))

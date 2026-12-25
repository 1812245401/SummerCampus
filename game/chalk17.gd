extends RefCounted
# One monochrome, fully pre-mipped native atlas, shared by the 75 physical
# classroom pairs and the optional inspection pages. No solution strings,
# headings, captions or story decals are composited onto the exercise area.
const WIDTH=1280
const HEIGHT=800
var mural:Texture2D
static func surface_image(asset:String)->Texture2D:
 var im:=Image.new()
 if im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/"+asset+".bin"))!=OK:
  push_error("Unreadable chalk asset "+asset)
  return null
 im.generate_mipmaps()
 return ImageTexture.create_from_image(im)
var atlas:Texture2D
var pairs:Dictionary={}
var direct:Array[String]=[]
var pages:Array=[]
var zooms:Array[AtlasTexture]=[]
func install(meta:Dictionary)->void:
 mural=surface_image("rear17")
 var f:=FileAccess.open("res://assets/chalk17.bin",FileAccess.READ)
 if f==null or f.get_length()!=20479950 or f.get_32()!=0x17314357:
  push_error("Missing native white-chalk field")
  return
 var size:=Vector2i(f.get_32(),f.get_32())
 var length:=f.get_32()
 if size!=Vector2i(WIDTH*3,HEIGHT*5) or length!=15:
  push_error("Invalid chalk dimensions")
  return
 var image:=Image.create_from_data(size.x,size.y,true,Image.FORMAT_L8,f.get_buffer(f.get_length()-16))
 f.close()
 if image.is_empty() or not image.has_mipmaps():push_error("No board data");return
 atlas=ImageTexture.create_from_image(image)
 var records:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/chalk17.json"))
 pages=records.pages
 pairs=records.rooms
 direct.resize(meta.rooms.size())
 for floor17:Dictionary in meta.schedule16:
  for room:Dictionary in floor17.rooms:
   if room.type=="direct":direct[int(room.offset_key)]=room.id
 if pages.size()!=15 or pairs.size()!=75 or direct.has(""):
  push_error("Incomplete chalk schedule")
  return
 for j in pages.size():
  var t:=AtlasTexture.new()
  t.atlas=atlas
  t.region=Rect2((j%3)*WIDTH,int(j/3)*HEIGHT,WIDTH,HEIGHT)
  t.filter_clip=true
  zooms.append(t)
 print("CHALK17 ",pages.size()," leaf plates / ",pairs.size()," pairs / ",direct.size()," direct")

func slot(id:String,side:int)->int:
 return int(pairs[id][side])

func detail(id:String,side:int)->AtlasTexture:
 return zooms[slot(id,side)]

func offset(id:String,side:int)->Vector2:
 var q:=slot(id,side)
 return Vector2(float(q%3)/3.,float(int(q/3))/5.)

func fill_batch(copy:MultiMesh,k:int,room:int,side:int)->void:
 var xy:=offset(direct[room],side)
 copy.set_instance_custom_data(k,Color(xy.x,xy.y,0.,1.))

func surface(is_batch:bool)->ShaderMaterial:
 var shader:=ShaderMaterial.new()
 shader.shader=preload("res://exercise17.gdshader")
 shader.set_shader_parameter("atlas17",atlas)
 shader.set_shader_parameter("use_instance",is_batch)
 shader.set_shader_parameter("night",.0 if is_batch else .136)
 return shader


extends Control
const PREF=preload("res://prefs183.gd")
const SCENE:="res://campus.tscn"
const LEVELS:=["流畅","均衡","高清","自动"]
const CREAM:=Color("fff9e9")
const GOLD:=Color("ffda93")
const SEA:=Color("0b3540")
const MIST:=Color("def2f5")
var options:Dictionary={}
var page:="title"
var display194
var pending:=false
var box:VBoxContainer
var panel:PanelContainer
var notice:Label
var font:=FontVariation.new()
var bold:=FontVariation.new()
var setting_note:=""
var address185:LineEdit
var art:=preload("res://postcard190.gd").new()
var saved_address:=""
var input_hint:Label
const Track=preload("res://sound192.gd")
var prelude:AudioStreamPlayer
var tick192:AudioStreamPlayer
func music192():
 Track.headroom()
 prelude=Track.clip(self,Track.prelude(),-19.)
 prelude.volume_db=-60.
 prelude.play()
 create_tween().tween_property(prelude,"volume_db",-18.8,.78).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
 tick192=Track.clip(self,Track.bank().get("menu"),-17.5,2)
func _ready()->void:
 music192()
 get_tree().quit_on_go_back=false
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 Engine.max_fps=30
 font.base_font=preload("res://assets/ui_zh.ttf")
 font.variation_opentype={0x77676874:520}
 bold.base_font=font.base_font
 bold.variation_opentype={0x77676874:790}
 var own:=Theme.new()
 own.default_font=font
 theme=own
 role=clampi(int(get_tree().get_meta("role192",0)),0,5)
 format192=clampi(int(get_tree().get_meta("format192",0)),0,3)
 options=PREF.read()
 resized.connect(relayout)
 redraw_page("title")
func skin(bg:Color,edge:Color,r:int=14)->StyleBoxFlat:
 var s:=StyleBoxFlat.new()
 s.bg_color=bg
 s.border_color=edge
 s.set_border_width_all(2)
 s.set_corner_radius_all(r)
 s.content_margin_left=24
 s.content_margin_right=24
 return s
func text_line(t:String,n:int,c:Color=CREAM)->Label:
 var q:=Label.new()
 q.text=t
 q.add_theme_font_size_override("font_size",n)
 q.add_theme_color_override("font_color",c)
 q.add_theme_color_override("font_shadow_color",Color("061b26ae"))
 q.add_theme_constant_override("shadow_offset_y",3)
 if n>40:q.add_theme_font_override("font",bold)
 box.add_child(q)
 return q
func action(id:String,t:String,act:Callable,highlight:=false)->Button:
 var q:=Button.new()
 q.name=id
 q.text=t
 q.alignment=HORIZONTAL_ALIGNMENT_LEFT
 q.custom_minimum_size=Vector2(500,88)
 q.add_theme_font_size_override("font_size",32)
 q.add_theme_font_override("font",bold)
 q.add_theme_color_override("font_color",SEA if highlight else CREAM)
 q.add_theme_color_override("font_focus_color",SEA if highlight else CREAM)
 q.add_theme_color_override("font_hover_color",SEA if highlight else CREAM)
 q.add_theme_color_override("font_pressed_color",SEA)
 q.add_theme_stylebox_override("normal",skin(GOLD if highlight else Color("092839e2"),Color("ffe8ab") if highlight else Color("e3f5ff69")))
 q.add_theme_stylebox_override("hover",skin(Color("ffebb8") if highlight else Color("164856ef"),GOLD))
 q.add_theme_stylebox_override("pressed",skin(Color("fff1cf"),GOLD))
 q.add_theme_stylebox_override("focus",skin(Color.TRANSPARENT,Color("fff4d8")))
 q.pressed.connect(func():
  if not pending and q.is_inside_tree():
   tick192.play()
   act.call())
 var arrow:=Label.new()
 arrow.text="›" if not id.begins_with("Quality") else ("✓" if highlight else "")
 arrow.add_theme_color_override("font_color",SEA if highlight else Color("ffe4a2"))
 arrow.add_theme_font_size_override("font_size",36)
 arrow.mouse_filter=MOUSE_FILTER_IGNORE
 arrow.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 arrow.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 q.add_child(arrow)
 arrow.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
 arrow.offset_left=-78.
 arrow.offset_right=-10.
 box.add_child(q)
 return q
func redraw_page(which:String)->void:
 if pending:return
 page=which
 if page!="arena" and is_instance_valid(display194):
  remove_child(display194)
  display194.queue_free()
  display194=null
 if is_instance_valid(panel):
  remove_child(panel)
  panel.queue_free()
 panel=PanelContainer.new()
 panel.name="TitlePanel183"
 panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
 add_child(panel)
 box=VBoxContainer.new()
 box.add_theme_constant_override("separation",17)
 panel.add_child(box)
 match page:
  "arena":roles192()
  "lan":
   text_line("局域网联机",55)
   text_line("同一版本与 Wi-Fi  ·  2 至 16 人  ·  空位补人机",23,MIST)
   action("Host","创建房间",launch185.bind("host"),true)
   address185=LineEdit.new()
   address185.name="RoomAddress"
   address185.placeholder_text="房主 IP 和五位房间码，空格分隔"
   address185.custom_minimum_size=Vector2(510,88)
   address185.add_theme_font_size_override("font_size",26)
   address185.add_theme_stylebox_override("normal",skin(Color("041827ed"),Color("92c4cace")))
   address185.add_theme_stylebox_override("focus",skin(Color.TRANSPARENT,GOLD))
   address185.add_theme_color_override("font_placeholder_color",Color("d9e4e8"))
   address185.max_length=46
   address185.text=saved_address
   address185.text_submitted.connect(func(_s):launch185("join"))
   box.add_child(address185)
   action("Join","加入房间",launch185.bind("join"))
   action("ReturnArena","返回",redraw_page.bind("arena"))
  "settings":
   text_line("画质",58)
   for index in 4:
    var selected:=int(options.get("quality",3))==index
    action("Quality"+str(index),LEVELS[index],save_option.bind("quality",index),selected)
   action("TitleReturn","返回",back_to_title)
  _:
   text_line("晴川校园",92)
   var area:=text_line("昌 南 校 区     /     春 日 手 记",24,GOLD)
   area.custom_minimum_size.y=66
   area.vertical_alignment=VERTICAL_ALIGNMENT_TOP
   action("TitleStart","自由探索",enter.bind("explore"),true)
   action("TitleFPS","星火竞技    FPS",redraw_page.bind("arena"))
   action("TitleSettings","画质",open_settings)
 notice=text_line(setting_note,23,GOLD)
 notice.visible=not setting_note.is_empty()
 relayout.call_deferred()
 queue_redraw()
func relayout()->void:
 if not is_instance_valid(panel) or size.y<=0.:return
 var nominal:=panel.get_combined_minimum_size()
 if nominal.x<1. or nominal.y<1.:return
 var sc:=minf(1.13,minf(size.x*(.57 if page=="arena" else .45)/nominal.x,size.y*(.785 if page=="arena" else .73)/nominal.y))
 panel.size=nominal
 panel.scale=Vector2.ONE*sc
 panel.position=Vector2(size.x*.077,(size.y-nominal.y*sc)*.49)
 if page=="arena" and is_instance_valid(display194):
  var right:=maxf(panel.position.x+nominal.x*sc+18.,size.x*.484)
  display194.fit(Rect2(right,size.y*.027,size.x*.964-right,size.y*.918))
 queue_redraw()
func _draw()->void:
 if size.x<=0. or size.y<=0.:return
 art.paint(self)
 var k:=minf(size.x/1440.,size.y/960.)
 var x:=size.x*.077
 art.plane(self,Vector2(x,size.y*.091),k)
 draw_line(Vector2(x+68*k,size.y*.095),Vector2(x+215*k,size.y*.095),Color("ffe5ab9f"),2.*k)
 var v:="V "+str(ProjectSettings.get_setting("application/config/version"))+"   ·   196"
 draw_string(font,Vector2(x,size.y*.937),v,HORIZONTAL_ALIGNMENT_LEFT,-1,int(23*k),MIST)
func save_option(key:String,val:Variant)->void:
 if PREF.write({key:val}):
  options=PREF.read()
  setting_note=""
 else:setting_note="画质未保存，请重试"
 redraw_page("settings")
func back_to_title()->void:
 setting_note=""
 redraw_page("title")
func open_settings()->void:redraw_page("settings")
func enter(mode:String)->void:
 if pending:return
 pending=true
 prelude.volume_db=-32.
 var tree:=get_tree()
 tree.set_meta("campus183_launch",mode)
 tree.set_meta("art190",art)
 panel.hide()
 if is_instance_valid(display194):display194.hide()
 var plaque:=preload("res://loading17.gd").new()
 add_child(plaque)
 plaque.paint("正在进入校园")
 if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
 await tree.process_frame
 var err:=tree.change_scene_to_file(SCENE)
 if err!=OK:
  pending=false
  plaque.queue_free()
  for k in ["campus183_launch","match185","art190"]:
   if tree.has_meta(k):tree.remove_meta(k)
  setting_note="未能打开校园，请重试"
  redraw_page("title")
func back_action()->void:
 if pending:return
 if page=="title":finish_title192()
 elif page=="lan":redraw_page("arena")
 else:back_to_title()
func _unhandled_key_input(event:InputEvent)->void:
 if event.is_action_pressed("ui_cancel"):
  back_action()
  get_viewport().set_input_as_handled()
func _notification(what:int)->void:
 if is_instance_valid(prelude):
  if what==NOTIFICATION_APPLICATION_FOCUS_OUT:prelude.stream_paused=true
  if what==NOTIFICATION_APPLICATION_FOCUS_IN:prelude.stream_paused=false
 if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(panel):back_action()
func launch185(kind:String)->void:
 if pending:return
 var data:={"kind":kind,"role":role,"format":format192}
 if kind=="join":
  saved_address=address185.text
  var t:=saved_address.strip_edges().replace("　"," ").replace("。",".").replace("："," ").replace(":"," ").replace("\t"," ")
  var pair:=t.split(" ",false)
  if pair.size()!=2 or not preload("res://arena185.gd").local_ip(pair[0]) or pair[1].length()!=5 or not pair[1].is_valid_int() or str(int(pair[1]))!=pair[1] or int(pair[1])<10000:
   notice.text="格式示例    192.168.1.8  12345"
   notice.show()
   relayout.call_deferred()
   return
  data["ip"]=pair[0]
  data["code"]=pair[1]
 get_tree().set_meta("match185",data)
 enter("arena")

const Roles=preload("res://roles192.gd")
var role:=0
var format192:=0
func choose192(i:int):
 if pending:return
 tick192.play()
 format192=i
 get_tree().set_meta("format192",i)
 redraw_page("arena")
func pick192(i:int):
 if pending or role==i:return
 tick192.play()
 role=i
 get_tree().set_meta("role192",i)
 redraw_page("arena")
func roles192():
 if not is_instance_valid(display194):
  display194=preload("res://portrait194.gd").new()
  add_child(display194)
  display194.switch_to.connect(pick192)
 display194.set_actor(role,bold)
 box.add_theme_constant_override("separation",12)
 text_line("星火竞技",57)
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",9)
 box.add_child(row)
 for j in 4:
  var chosen:=format192==j
  var mode:=Button.new()
  mode.name="Mode"+str(j)
  mode.text=["个人战","团队战","歼灭战","占领战"][j]
  mode.custom_minimum_size=Vector2(138,65)
  mode.add_theme_font_size_override("font_size",25)
  mode.add_theme_font_override("font",bold)
  for key in ["normal","hover","pressed","focus"]:mode.add_theme_stylebox_override(key,skin(Color("146d65") if chosen else Color("092839e2"),Color("90f3df") if chosen else Color("f5f8ff60"),12))
  mode.add_theme_color_override("font_color",CREAM)
  mode.pressed.connect(choose192.bind(j))
  row.add_child(mode)
 text_line(preload("res://arena185.gd").FORMAT_INFO[format192],22,MIST)
 var grid:=GridContainer.new()
 grid.columns=3
 grid.add_theme_constant_override("h_separation",10)
 grid.add_theme_constant_override("v_separation",9)
 box.add_child(grid)
 for i in Roles.NAMES.size():
  var b:=Button.new()
  var on:=i==role
  b.name="Role"+str(i)
  b.custom_minimum_size=Vector2(187,83)
  b.text=Roles.title(i)
  b.alignment=HORIZONTAL_ALIGNMENT_RIGHT
  b.add_theme_font_size_override("font_size",28)
  b.add_theme_font_override("font",bold)
  for key in ["normal","hover","pressed","focus"]:
   var bg:=GOLD if on else (Color("0b2b3de8") if key=="normal" else Color("16495c"))
   b.add_theme_stylebox_override(key,skin(bg,GOLD if on else Color("e9f9f880"),15))
  for key in ["font_color","font_pressed_color","font_hover_color","font_focus_color"]:b.add_theme_color_override(key,SEA if on else CREAM)
  var icon:=preload("res://icon192.gd").new()
  icon.index=i
  b.add_child(icon)
  icon.position=Vector2(7,2)
  icon.size=Vector2(80,79)
  b.pressed.connect(pick192.bind(i))
  grid.add_child(b)
 var card:=PanelContainer.new()
 var plate:=skin(Color("041b28df"),Color("e4f7ee48"))
 plate.content_margin_bottom=13
 plate.content_margin_top=12
 card.add_theme_stylebox_override("panel",plate)
 var details:=VBoxContainer.new()
 details.add_theme_constant_override("separation",6)
 card.add_child(details)
 box.add_child(card)
 for j in 4:
  var l:=Label.new()
  l.text=("%s     /     生命 %d    护盾 %d"%[Roles.title(role),Roles.HP[role],Roles.GUARD[role]]) if j==0 else Roles.SUMMARY[role][j-1]
  l.add_theme_font_size_override("font_size",23 if j==0 else 21)
  l.add_theme_font_override("font",bold if j==0 else font)
  l.add_theme_color_override("font_color",Roles.glow(role) if j==0 else (GOLD if j==3 else MIST))
  details.add_child(l)
 var duo:=HBoxContainer.new()
 duo.add_theme_constant_override("separation",10)
 box.add_child(duo)
 for j in 2:
  var b:=action("Solo" if j==0 else "Network","人机对战" if j==0 else "局域网",launch185.bind("solo") if j==0 else redraw_page.bind("lan"),j==0)
  box.remove_child(b)
  b.custom_minimum_size=Vector2(285,83)
  b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  b.add_theme_font_size_override("font_size",29)
  duo.add_child(b)
 var back:=action("ReturnHome","返回首页",back_to_title)
 back.custom_minimum_size.y=66
 back.add_theme_font_size_override("font_size",24)

func stop_audio192():
 if is_instance_valid(prelude):prelude.stop()
 if is_instance_valid(tick192):tick192.stop()
func _exit_tree():
 stop_audio192()
func finish_title192():
 if pending:return
 pending=true
 stop_audio192()
 await get_tree().create_timer(.07,true,false,true).timeout
 get_tree().quit()

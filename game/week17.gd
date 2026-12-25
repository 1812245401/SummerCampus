extends Node3D
# A rotating scrap pinned to one classroom door. No retained item or state.
const STORY:=[
 ["黑板擦又跑哪去了？","手指在门边擦了一下，留了道白印。"],
 ["教室钥匙放老地方。","讲台角落压着两张合照。前排有个人闭眼了。"],
 ["抽屉里的原子笔，谁的？","瓶盖上的油墨洗不掉，蓝得跟夏天的校服一样。"],
 ["墙边那盆绿萝，替我浇一次。","水壶上还贴着顺手写下的星期三。"],
 ["我带球，你别又穿皮鞋。","球衣干在窗边，号码朝里。"],
 ["不发卷子了，今天自己看。","格子本最后还剩两页，写了一句：今天居然没拖堂。"],
 ["你看到一把蓝色的伞了吗？","谁在下面又添了一笔：上周就挂在窗边了。"],
 ["借把长尺，画完就还。","门框上有个人悄悄比了次身高，最上头那道歪了。"],
 ["今天谁值日？","一张铅笔写的调班表，改得像张公交线路图。"],
 ["油条给我留一截。","纸边上蹭了点豆浆，透明了一块。"],
 ["下午别忘了把窗留条缝。","风从讲台那头过来，先吹翻了前排的语文书。"],
 ["那盘磁带，拿错了。","盒子背面写着：第三首好听。"],
 ["雨停了，场地还没干。","纸上用小圆点标出两个有积水的角落。"],
 ["我知道放假是星期几。","旁边挤着一行更小的字：我倒着数了三遍。"]]
const BASE:=Vector3(205.3485,7.98,-58.61)
var g:Node3D
var day:Node
var poster:Node3D
var strip:Label3D
var count_label:Label3D
var index:=-1
var present:=true



func note(body:Node3D,at:Vector3,text:String,c:String,scale:float,angle:=PI)->Label3D:
 var t:=Label3D.new()
 t.font=day.ui.heading_font
 t.font_size=46
 t.outline_size=0
 t.modulate=Color(c)
 t.text=text
 t.pixel_size=scale
 t.position=at
 t.rotation.y=angle
 t.visibility_range_end=16.
 t.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 body.add_child(t)
 return t

func install(game:Node3D)->void:
 g=game
 day=game.day16
 poster=Node3D.new()
 add_child(poster)
 poster.position=BASE+Vector3(-1.082,1.527,0.)
 var m=day.ui.world
 # On the outside of the wall beside the front door, NOT the blackboard.
 # At +Z from the corridor the viewer's right is -X.
 m.slab(poster,Vector3(0.,0.,.066),Vector3(.426,.338,.132),"715745",0.)
 m.slab(poster,Vector3.ZERO,Vector3(.496,.383,.014),"ad956e",0.)
 m.slab(poster,Vector3(0,0,-.012),Vector3(.466,.351,.009),"fff5d9",0.)
 m.slab(poster,Vector3(.003,.176,-.017),Vector3(.105,.056,.009),"c8bc95",0.)
 count_label=note(poster,Vector3(0,.079,-.019),"","8b382e",.00108)
 strip=note(poster,Vector3(0,-.045,-.019),"","28383b",.000594)
 set_clock(day.day_index,day.minute_of_day,true)
func set_suspended(value:bool)->void:present=not value
func set_clock(day_index:int,_minute:float,forced:bool)->void:
 var next:=posmod(day_index-1,STORY.size())
 if index==next and not forced:return
 index=next
 count_label.text="门 边 留 言"
 strip.text=STORY[index][0]
func prompt(p:Vector3)->String:
 if not present or g.player.flying or g.player.locked or absf(p.y-BASE.y)>.26:return ""
 if p.z>=BASE.z+.08 or p.z<BASE.z-1.76:return ""
 var eye:Vector3=g.player.cam.global_position
 var gap:Vector3=poster.global_position-eye
 if gap.length_squared()>2.19:return ""
 if gap.normalized().dot(-g.player.cam.global_basis.z)<.51:return ""
 return "看门边的小条"
func interact()->void:
 if prompt(g.player.global_position).is_empty():return
 var slip:Array=STORY[index]
 day.ui.page("week17","高三（8）班   /   门边留言",slip[0],813.)
 day.ui.world.paper()
 day.ui.words(slip[1],25)
 day.ui.btn(day.ui.row(),"PutBack17","合上",day.ui.close,203.,true)

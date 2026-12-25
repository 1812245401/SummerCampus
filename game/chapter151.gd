extends RefCounted

# Stable IDs, spatial anchors and narrative actions are separate from the
# building meshes. A chapter can change light and memory without touching
# actual school circulation or importing any person's identity.
const STORY_ID = "last_study"
const START = Vector3(119.5685,15.76,-31.12)
const FACE = Vector3(119.5685,17.18,-23.9)
const PROLOGUE_ONLY = true
const MARKS = [
	{"id":"note","label":"讲台边的纸条","action":"展开纸条","bit":1,
		"floor":15.68,"range":2.50,"point":Vector3(119.5685,15.68,-26.3),
		"prop":Vector3(118.824,17.19,-25.46),"yaw":90.,"ink":"13",
		"stem":"纸是从后排传来的。笔尖划穿了最后一个字。","where":"二教五楼 · 门内黑板旁，失物招领下",
		"word":"你也听见两次下课铃了吗？   别看讲台上的钟。","trail":"出门往右，沿走廊找那扇透着橘光的门。"},
	{"id":"copies","label":"连桥边的两本作业","action":"翻开作业","bit":2,
		"floor":15.68,"range":2.68,"point":Vector3(136.2,15.68,-16.4),
		"prop":Vector3(134.72,17.02,-14.756),"yaw":180.,"ink":"34",
		"stem":"两个人抄错了同一个字。最后一行却不一样。","where":"二教五楼 · 通往三教的连桥前",
		"word":"两本都抄着：「明天记得带跳绳，别在忘了。」\n甲：放学等我。\n乙：我已经等过你了。","trail":"走过这座桥。尽头有台亮着的旧录音机。"},
	{"id":"receipt","label":"蓝伞下的回执","action":"取下回执","bit":4,
		"floor":15.68,"range":2.15,"point":Vector3(137,15.68,-.8),
		"prop":Vector3(138.92,16.91,-1.20),"yaw":-90.,"ink":"轨 | 拍",
		"stem":"伞是干的，夹在伞里的回执却还在滴水。","where":"三教五楼 · 连桥尽头的录音机",
		"word":"先读轨，再读拍。合上两页，按印章选带。","trail":"把三张纸叠起来。"}
]
# Data hooks, not claims of playable scenes. A prologue flag cannot unlock
# a crowd or be used as a true ending. Each chapter will require an
# independent traversal, clue, revisit change and save migration test.
const DISTRICTS = [
	{"key":"study","name":"教学楼","period":"19:13","beats":["note","copies"],"revisit":"合上的错题本","playable":true},
	{"key":"bridge","name":"连桥","period":"19:34","beats":["receipt","tape"],"revisit":"亮起的四盏灯","playable":true},
	{"key":"lunch","name":"食堂","period":"12:17","beats":["两张饭票","空餐盘"],"revisit":"多出一双筷子","playable":false},
	{"key":"sport","name":"操场","period":"14:10","beats":["哨声","接力棒"],"revisit":"倒走的跑表","playable":false},
	{"key":"exam","name":"考场","period":"16:46","beats":["旧答题卡","传来的纸条"],"revisit":"座次改变","playable":false},
	{"key":"outing","name":"艺术空间","period":"17:30","beats":["蓝伞","校外写生"],"revisit":"没有画完的树影","playable":false}
]
const NOTES = [1,18,2,0,5,13,3]
const TRACKS = ["13 | 25","13 | 34","34 | 13"]
const ROUTE_TIPS = [
	["有一张折过三次的纸，压在讲台边。","五楼，门里那排失物招领下面。","回到二教五楼的第一间教室，走进前门约四步，点「展开纸条」。"],
	["有两本作业，被风一起翻开了。","沿外廊找到通往三教的横向大厅。","从刚才的教室正门出来右转，走到开阔的过厅再右转，沿暖灯到桥前，点「翻开作业」。"],
	["还有一把没有人认领的蓝伞。","顺着灰色的钢架连桥，一直走。","从二教五楼过桥，到三教这一端停下，点「取下回执」。"],
	["把三张纸叠起来。","回执上是顺序，纸条和作业上是印章。","到三教桥头，点「放入磁带」，选和印章一样的 13 | 34。"]
]
static func first_missing(bits:int)->int:
	for i in MARKS.size():
		if (bits & int(MARKS[i].bit))==0:return i
	return 3
static func close_to(at:Vector3)->int:
	for i in MARKS.size():
		var m:Dictionary=MARKS[i]
		if absf(at.y-float(m.floor))>.57:continue
		var p:Vector3=m.point
		if Vector2(p.x-at.x,p.z-at.z).length()<float(m.range):return i
	return -1
static func code_from(sequence:Array)->String:
	if sequence.size()!=4:return ""
	var old:=1
	var next:=1
	var prev_index:=-1
	for i in sequence:
		if i<=prev_index or i>=NOTES.size() or i<0:return ""
		prev_index=i
		if int(NOTES[i])!=next:return ""
		var last:=old
		old=next
		next=3*next-last
	return "%d | %d" % [old,next]

extends Node
var g:Node3D
var rig:Node3D
func install(game:Node3D)->void:
 g=game
 rig=g.site14.classroom178

func prompt(at:Vector3)->String:
 return "教室开关" if is_instance_valid(rig) and rig.near_panel(at) else ""

func interact()->void:
 if prompt(g.player.global_position).is_empty():return
 page()

func page()->void:
 var ui=g.day16.ui
 ui.page("ceiling178","教室开关","这里的灯与风扇只控制当前教室。当你离开时，可以继续自由探索。",680.)
 var row:HBoxContainer=ui.row()
 ui.btn(row,"RoomLight178","关灯" if rig.lamps else "开灯",light,180.)
 ui.btn(row,"RoomFan178","关风扇" if rig.fan else "开风扇",fan,180.)
 ui.btn(row,"RoomDone178","继续探索",ui.close,190.,true)

func light()->void:
 if not rig.near_panel(g.player.global_position):g.day16.ui.close();return
 rig.set_lamps(not rig.lamps)
 page()

func fan()->void:
 if not rig.near_panel(g.player.global_position):g.day16.ui.close();return
 rig.set_fan(not rig.fan)
 page()

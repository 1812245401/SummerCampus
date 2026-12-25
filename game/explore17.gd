extends Node
# Dedicated exploration UI. No chapter, quest, scoring or collectibles.
const INK=Color("f4ecdc")
const QUIET=Color("c6c6b8")
const GOLD=Color("edbf86")
const DARK=Color("161f2b")
const SAVE="user://explore17.cfg"
var g:Node3D
var world:Node3D
var active:=false
var modal:=false
var screen:="roam"
var density:=1
var quality_setting:=-1
var volume:=1
var captions:=true
var journal_panel:PanelContainer
var layer:CanvasLayer
var root_ui:Control
var hud:Control
var backplate:ColorRect
var game_before:Dictionary={}
var locks:Dictionary={}
var taps:Dictionary={}
# DayUse is reused across choices. Pressing C and looking over to D
# before releasing must not play D, even after the prompt refreshed.
var press_targets17:Dictionary={}
func press_target17(btn17:Button)->String:
	if is_instance_valid(g.day16) and btn17==g.day16.use:
		return str(g.day16.selected)+"|"+btn17.text
	return ""
var wide:=850.
var body:VBoxContainer
var heading_font:FontVariation
var text_font:FontVariation

func restore()->void:
	if OS.get_name()!="Android" and OS.get_environment("DUSK151_SAVE_TEST")!="yes":return
	var cfg:=ConfigFile.new()
	if cfg.load(SAVE)!=OK:return
	var v:Variant=cfg.get_value("audio","level",1)
	if v is int:volume=clampi(v,0,2)
	var c:Variant=cfg.get_value("audio","captions",true)
	if c is bool:captions=c
	var people:Variant=cfg.get_value("scene","people",1)
	if people is int:density=clampi(people,0,3)
	var quality:Variant=cfg.get_value("scene","quality",-1)
	if quality is int:quality_setting=clampi(quality,-1,3)
func save()->void:
	if preload("res://prefs183.gd").enabled(get_tree()):
		var opts:Dictionary={"volume":volume,"captions":captions}
		if quality_setting>=0:opts["quality"]=quality_setting
		if not preload("res://prefs183.gd").write(opts):push_warning("Launch settings could not save")
	if is_instance_valid(g.day16) and is_instance_valid(g.day16.calendar):
		g.day16.calendar.checkpoint()
		return
	if OS.get_name()!="Android" and OS.get_environment("DUSK151_SAVE_TEST")!="yes":return
	var cfg:=ConfigFile.new()
	cfg.set_value("audio","level",volume)
	cfg.set_value("audio","captions",captions)
	cfg.set_value("scene","people",density)
	cfg.set_value("scene","quality",quality_setting)
	cfg.save(SAVE)

func install(game:Node3D)->void:
	g=game
	world=preload("res://ambient17.gd").new()
	world.name="SoundObjects17"
	g.add_child(world)
	world.install(g)
	restore()
	if preload("res://prefs183.gd").enabled(get_tree()):
		var opts:=preload("res://prefs183.gd").read()
		volume=int(opts.get("volume",volume))
		captions=bool(opts.get("captions",captions))
		quality_setting=int(opts.get("quality",quality_setting))
	world.set_level(volume)
	if quality_setting>=0:g.apply_quality(quality_setting)
	layer=CanvasLayer.new()
	layer.name="ExploreLayer"
	layer.layer=31
	add_child(layer)
	root_ui=Control.new()
	root_ui.name="ExploreUi"
	root_ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	text_font=FontVariation.new()
	text_font.base_font=preload("res://assets/ui_zh.ttf")
	text_font.variation_opentype={0x77676874:405}
	heading_font=FontVariation.new()
	heading_font.base_font=text_font.base_font
	heading_font.variation_opentype={0x77676874:560}
	var story_theme:=Theme.new()
	story_theme.default_font=text_font
	root_ui.theme=story_theme
	g.controls.theme=story_theme
	layer.add_child(root_ui)
	full(root_ui)
	hud=Control.new()
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root_ui.add_child(hud)
	full(hud)
	backplate=ColorRect.new()
	backplate.mouse_filter=Control.MOUSE_FILTER_STOP
	backplate.color=Color("07101e9a")
	root_ui.add_child(backplate)
	full(backplate)
	backplate.hide()
	root_ui.resized.connect(arrange)
	arrange()
	arrange.call_deferred()
	print("EXPLORE17 free roam / map, light, sound and settings only")
func full(v:Control)->void:
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func arrange()->void:
	if is_instance_valid(journal_panel):reflow()
func reflow()->void:
	# The full sheet fits phones and small landscape tablets without requiring
	# a side scroll or shrinking the actual 3D rendering surface.
	var avail:Vector2=root_ui.size-Vector2(46,34)
	if avail.x<10. or avail.y<10.:return
	journal_panel.reset_size()
	var box:Vector2=journal_panel.get_combined_minimum_size()
	journal_panel.size=box
	var sc:=minf(1.,minf(avail.x/box.x,avail.y/box.y))
	journal_panel.scale=Vector2.ONE*sc
	journal_panel.position=(root_ui.size-box*sc)*.5

func btn(parent:Control,id:String,text:String,action:Callable,w:float=160.,hot:bool=false)->Button:
	var b:Button=g.button(text,w,67.)
	b.name=id
	b.add_theme_font_size_override("font_size",24)
	b.add_theme_font_override("font",heading_font if hot else text_font)
	var ink:=DARK if hot else INK
	var fill:=GOLD if hot else Color("243444f0")
	b.add_theme_color_override("font_color",ink)
	b.add_theme_color_override("font_hover_color",ink)
	b.add_theme_color_override("font_pressed_color",DARK)
	b.add_theme_stylebox_override("normal",g.style(fill,Color("efcc9c66"),9))
	b.add_theme_stylebox_override("hover",g.style(fill.lightened(.1),Color("efcc9cdd"),9))
	b.add_theme_stylebox_override("pressed",g.style(Color("fff0cc"),GOLD,9))
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func row()->HBoxContainer:
	var r:=HBoxContainer.new()
	r.alignment=BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation",13)
	body.add_child(r)
	return r

func words(text:String,size:int=25,color:Color=INK,align:int=HORIZONTAL_ALIGNMENT_LEFT)->Label:
	var t:Label=g.small(text,size,color)
	t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x=wide
	t.add_theme_font_override("font",heading_font if size>=30 else text_font)
	t.horizontal_alignment=align
	t.add_theme_constant_override("line_spacing",5)
	body.add_child(t)
	return t

func hr()->void:
	var line2:=ColorRect.new()
	line2.custom_minimum_size=Vector2(wide,1)
	line2.color=Color("f2d2a24a")
	body.add_child(line2)

func centre_image(texture:Texture2D,width:float,height:float)->TextureRect:
	var holder:=CenterContainer.new()
	body.add_child(holder)
	var img:=TextureRect.new()
	img.texture=texture
	img.custom_minimum_size=Vector2(width,height)
	img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	holder.add_child(img)
	return img

func page(id:String,eyebrow:String,title:String,width:float=850.)->void:
	screen=id
	if not modal:
		modal=true
		locks={"lock":g.player.locked,"controls":g.controls.visible}
		g.player.locked=true
		reset_input()
		g.controls.hide()
		var touch:Variant=g.get("motion_hud_17")
		if is_instance_valid(touch):touch.set_suspended(true)
	hud.hide()
	backplate.show()
	taps.clear();press_targets17.clear()
	if is_instance_valid(journal_panel):
		journal_panel.get_parent().remove_child(journal_panel)
		journal_panel.queue_free()
	journal_panel=PanelContainer.new()
	journal_panel.name="AmbientPane"
	var m:StyleBoxFlat=g.style(Color("131d27fb"),Color("977e60aa"),19)
	m.content_margin_left=37
	m.content_margin_right=37
	m.content_margin_top=25
	m.content_margin_bottom=31
	m.shadow_size=12
	m.shadow_color=Color("0b111a88")
	journal_panel.add_theme_stylebox_override("panel",m)
	backplate.add_child(journal_panel)
	body=VBoxContainer.new()
	body.add_theme_constant_override("separation",14)
	journal_panel.add_child(body)
	wide=width
	if not eyebrow.is_empty():words(eyebrow,19,GOLD)
	if not title.is_empty():words(title,37)
	if not title.is_empty() or not eyebrow.is_empty():hr()
	reflow.call_deferred()

func reset_input()->void:
	g.motion_fingers_13.clear()
	g.joystick_id=-1
	g.look_id=-1
	g.mouse_look=false
	g.player.clear_transient_input_13()
	g.left_joy.queue_redraw()

func close()->void:
	if screen=="lift16_ride":return
	if not modal:return
	modal=false
	taps.clear();press_targets17.clear()
	g.player.locked=bool(locks.get("lock",false))
	reset_input()
	g.controls.visible=bool(locks.get("controls",true))
	var touch:Variant=g.get("motion_hud_17")
	if is_instance_valid(touch):touch.set_suspended(false)
	backplate.hide()
	hud.show()
	screen="play" if active else "roam"
	if is_instance_valid(g.day16):g.day16.ticker=0.

func under(node:Node,xy:Vector2)->Button:
	for i in range(node.get_child_count()-1,-1,-1):
		var c:=node.get_child(i) as Control
		if c==null or not c.is_visible_in_tree():continue
		var p:=c.get_global_transform_with_canvas().affine_inverse()*xy
		if c is Button and not c.disabled and Rect2(Vector2.ZERO,c.size).has_point(p):return c
		var found:=under(c,xy)
		if found:return found
	return null

func route_input(e:InputEvent)->bool:
	if not is_instance_valid(root_ui):return false
	var viewport:=g.get_viewport() as Viewport
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_ESCAPE,KEY_TAB] and modal:
			close()
			viewport.set_input_as_handled()
			return true
		if e.keycode==KEY_M and not modal and is_instance_valid(g.day16):
			g.day16.journal()
			viewport.set_input_as_handled()
			return true
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			var hit:=under(root_ui,e.position)
			if hit:
				taps[e.index]=hit
				press_targets17[e.index]=press_target17(hit)
				hit.modulate=Color("f5d2a7")
				viewport.set_input_as_handled()
				return true
		elif taps.has(e.index):
			var hit:Button=taps[e.index]
			taps.erase(e.index)
			var target17:String=press_targets17.get(e.index,"")
			press_targets17.erase(e.index)
			if is_instance_valid(hit):
				hit.modulate=Color.WHITE
				if not e.canceled and hit==under(root_ui,e.position) and target17==press_target17(hit):
					hit.pressed.emit()
			viewport.set_input_as_handled()
			return true
		if modal:
			viewport.set_input_as_handled()
			return true
	if e is InputEventScreenDrag and (taps.has(e.index) or modal):
		viewport.set_input_as_handled()
		return true
	# Native buttons process desktop mouse input; allow GUI dispatch but
	# withhold gameplay if a page is open.
	return modal

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		for b in taps.values():
			if is_instance_valid(b):b.modulate=Color.WHITE
		taps.clear();press_targets17.clear()

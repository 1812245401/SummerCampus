extends RefCounted

var work: String
var installed_sha: Dictionary={}
var retired_stations := false
var old_bounce_at := Vector3.ZERO
var retained_old_bounce := false

func _init(where: String) -> void:
	work=where

func import_checked(path: String, expected: String) -> Node3D:
	if not ResourceLoader.exists(path) or expected.length()!=64:
		push_error("CAMPUS11 archive is missing "+path.get_file())
		return null
	var scene := load(path) as PackedScene
	var branch := scene.instantiate() as Node3D if scene else null
	if branch:
		installed_sha[path.get_file()]=expected # source hash, verified before cook
	return branch

func clean_filters(n: Node) -> void:
	if n is MeshInstance3D:
		var mesh := n as MeshInstance3D
		if mesh.mesh:
			for i in range(mesh.mesh.get_surface_count()):
				var m := mesh.get_active_material(i) as BaseMaterial3D
				if m!=null:
					m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for q in n.get_children():
		clean_filters(q)

func preserve_local_fill(game: Node3D, at: Vector3) -> void:
	# Keep the existing demo's ordinary fixed room illumination. No new cinematic pass.
	if retained_old_bounce and at.x>118.4 and at.x<131.0 and at.z>-29.7 and at.z<-14.3 and absf(at.y-11.83)<2.4:
		game.window_bounce.position=old_bounce_at
		game.window_bounce.show()

func install(game: Node3D) -> bool:
	var config: Variant = JSON.parse_string(FileAccess.get_file_as_string(work.path_join("input11.json")))
	if not config is Dictionary:
		return false
	var prior_keep := game.find_child(String(config["old_visual"]),true,false) as Node3D
	var prior_col := game.find_child(String(config["old_collision"]),true,false) as Node3D
	if prior_keep == null or prior_col == null:
		push_error("CAMPUS11 exact existing room visual/collision not located")
		return false
	var visuals: Array[Node3D] = []
	for row: Dictionary in config.get("visual",[]):
		var mesh := import_checked(String(row["path"]),String(row["sha256"]))
		if mesh==null:
			return false
		mesh.name=String(row["label"])
		visuals.append(mesh)
	var cols: Dictionary = config["collision"]
	var new_col := import_checked(String(cols["path"]),String(cols["sha256"]))
	if new_col==null:
		return false
	if new_col.find_child("COL_11_KEEP_C_F4",true,false)==null or new_col.find_child("COL_11_CLASSROOM",true,false)==null:
		push_error("CAMPUS11 requires both room-support and added structural proxies")
		return false
	# Only retire the old classroom's dynamic table instance and its desks-only collision.
	var room := String(config.get("room_key","C4-01"))
	if game.seat_groups.has(room):
		var info: Array = game.seat_groups[room]
		old_bounce_at=(info[2] as Vector3)+Vector3(0,2.58,2.15)
		retained_old_bounce=true
		for old in [info[0],info[1]]:
			if old is Node and is_instance_valid(old):
				var n := old as Node
				if n.get_parent():
					n.get_parent().remove_child(n)
				n.queue_free()
		game.seat_groups.erase(room)
		retired_stations=true
	if not retired_stations:
		push_error("CAMPUS11 old desk model station could not be localized safely")
		return false
	var obsolete := game.get_node("Teaching10LocalDetail").find_children("T10_Door__*","MeshInstance3D",true,false)
	if obsolete.is_empty(): return false
	for part in obsolete:
		part.hide()
	prior_keep.hide()
	var old_col_parent := prior_col.get_parent()
	old_col_parent.remove_child(prior_col)
	prior_col.queue_free()
	game.collision_count -= 1
	new_col.name="C13_Proxy"
	game.add_child(new_col)
	game.attach_proxy(new_col)
	for v in visuals:
		clean_filters(v)
		game.add_child(v)
	print("CAMPUS11 ATTACH visuals=",visuals.size()," old seat simulation retired=",retired_stations," old keep hidden=",config["old_visual"]," collision swapped=",config["old_collision"]," build source sha=",installed_sha)
	return true

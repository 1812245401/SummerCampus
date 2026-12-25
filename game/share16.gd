@tool
extends EditorScenePostImport
# The map is generated offline only for byte-identical imported textures,
# including mip levels. Neither source photography nor geometry is changed.
const SHARE={
 "res://assets/hero09_red_bricks_04-nor_gl.jpg": "res://assets/evidence08_red_bricks_04-nor_gl.jpg",
 "res://assets/hero09_red_bricks_04-diff.jpg": "res://assets/evidence08_red_bricks_04-diff.jpg",
 "res://assets/evidence08_concrete_pavement_02-nor_gl.jpg": "res://assets/campus07-mobile_concrete_pavement_02-normal-2k.jpg",
 "res://assets/hero09_concrete_pavement_02-nor_gl.jpg": "res://assets/campus07-mobile_concrete_pavement_02-normal-2k.jpg",
 "res://assets/hero09_red_bricks_04-rough.png": "res://assets/evidence08_red_bricks_04-rough.png",
 "res://assets/revision111/teaching10-detail_mineral-stair-nor_gl.png": "res://assets/hero09_mineral-stair-nor_gl.png",
 "res://assets/hero09_concrete_pavement_02-diff.jpg": "res://assets/evidence08_concrete_pavement_02-diff.jpg",
 "res://assets/hero09_red_bricks_04.jpg": "res://assets/evidence08_red_bricks_04.jpg",
 "res://assets/hero_school_backpack_normal.jpg": "res://assets/revision111/classroom13-direct_normal.jpg",
 "res://assets/hero_school_backpack_diffuse.jpg": "res://assets/revision111/classroom13-direct_diffuse.jpg",
 "res://assets/hero_school_backpack_orm.jpg": "res://assets/revision111/classroom13-direct_orm.jpg",
 "res://assets/hero09_concrete_pavement_02-rough.png": "res://assets/evidence08_concrete_pavement_02-rough.png",
 "res://assets/revision111/teaching10-detail_mineral-stair-diff.png": "res://assets/hero09_mineral-stair-diff.png",
 "res://assets/hero09_concrete_pavement_02.jpg": "res://assets/evidence08_concrete_pavement_02.jpg",
 "res://assets/revision111/teaching10-detail_mineral-stair-rough.png": "res://assets/hero09_mineral-stair-rough.png",
 "res://assets/hero_school_textbook_orm.jpg": "res://assets/revision111/classroom13-direct_orm_5.jpg",
 "res://assets/hero_school_textbook_diffuse.jpg": "res://assets/revision111/classroom13-direct_diffuse_4.jpg",
 "res://assets/hero_school_textbook_normal.jpg": "res://assets/revision111/classroom13-direct_normal_3.jpg"
}

var seen:Dictionary={}
var changed:int=0
func _post_import(scene:Node)->Object:
	for entry in scene.find_children("*","MeshInstance3D",true,false):
		var mi:=entry as MeshInstance3D
		if mi.mesh==null:continue
		visit_material(mi.material_override)
		for k in mi.mesh.get_surface_count():
			visit_material(mi.mesh.surface_get_material(k))
			visit_material(mi.get_surface_override_material(k))
	print("SHARE16 ",get_source_file()," materials=",seen.size()," slots=",changed)
	return scene
func visit_material(m:Material)->void:
	if m==null or seen.has(m):return
	seen[m]=true
	for p in m.get_property_list():
		if p.type!=TYPE_OBJECT:continue
		var texture:=m.get(p.name) as Texture2D
		if not texture or not SHARE.has(texture.resource_path):continue
		var wanted:String=SHARE[texture.resource_path]
		var keep:=load(wanted) as Texture2D
		if keep==null or keep.get_size()!=texture.get_size():
			push_error("No exact texture replacement: "+wanted)
			continue
		m.set(p.name,keep)
		changed+=1

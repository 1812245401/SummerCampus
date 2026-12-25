extends RefCounted
# Only trim the visual of a game retaining block; retain the original physics.
static func fit(cell: int, values: PackedFloat32Array) -> PackedFloat32Array:
 if cell == 350:
  var extra:=values.slice(0*20,0*20+20)
  extra[10]=6.429997482
  extra[11]=-60.825001259
  values[0*20+10]=2.830002975
  values[0*20+11]=-70.715001488
  values.append_array(extra)
 return values

extends "res://trackedge17.gd"
# Narrow cut-stone bevel on the planting bed and a flush scupper between
# the courtyard tiles and the sunken soil. Existing ground is untouched.
# Seen top surfaces are exactly the triangles the capsule contacts.
func install17()->void:
 name="GalleryScuppers17"
 # Keep the break in the east jamb clear of the low pedestrian cut under T1.
 row17(140.,167.21,-42.223,.362,-42.50,.293,-43.018,.008,2)
 # The two old square ground meshes overlap west of x=143. Do not skin them.
 row17(143.,193.452,-13.513,.013,-13.433,.008,-13.124,-.163,3)
 finish17()
func row17(lo:float,hi:float,z0:float,y0:float,z1:float,y1:float,z2:float,y2:float,n:int)->void:
 var warm:=[Color("989888").srgb_to_linear(),Color("939686").srgb_to_linear(),Color("949787").srgb_to_linear()]
 var face:=[Color("757b70").srgb_to_linear(),Color("70786f").srgb_to_linear(),Color("737a73").srgb_to_linear()]
 var cut:=Color("565e57").srgb_to_linear()
 var cnt:=ceili((hi-lo)/.795)
 # Physics is one uninterrupted plane per profile break, including joints.
 for j in 2:
  var z:float=z0 if j==0 else z1
  var z_end:float=z1 if j==0 else z2
  var y:float=y0 if j==0 else y1
  var y_end:float=y1 if j==0 else y2
  contact17(Vector3(lo,y,z),Vector3(hi,y,z),Vector3(hi,y_end,z_end),Vector3(lo,y_end,z_end))
  for i in cnt:
   var x0:=lerpf(lo,hi,float(i)/cnt)
   var x2:=lerpf(lo,hi,float(i+1)/cnt)
   var x1:=x2-.006
   var a:=(i*7+i/3+n)%3
   var col:Color=warm[a] if j==0 else face[a]
   tile17(Vector3(x0,y,z),Vector3(x1,y,z),Vector3(x1,y_end,z_end),Vector3(x0,y_end,z_end),col,false)
   tile17(Vector3(x1,y,z),Vector3(x2,y,z),Vector3(x2,y_end,z_end),Vector3(x1,y_end,z_end),cut,false)
 ring_samples+=cnt

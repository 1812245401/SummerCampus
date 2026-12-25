extends Node3D
# Sound and geometry conveniences only. No narrative controller is loaded.
const SOUNDS={
	"midday":preload("res://assets/dusk151/midday151.wav"),
	"chalk":preload("res://assets/foley16/chalk16.wav"),
	"clap":preload("res://assets/dusk151/clap151.wav"),
	"buzz":preload("res://assets/dusk151/buzz151.wav"),
	"room":preload("res://assets/dusk151/hall151.wav"),
	"fold":preload("res://assets/dusk151/fold151.wav"),
	"break":preload("res://assets/dusk151/break151.wav"),
	"bell":preload("res://assets/dusk151/bell151.wav"),
	"chair":preload("res://assets/dusk151/chair151.wav"),
	"left":preload("res://assets/dusk151/sole0151.wav"),
	"right":preload("res://assets/dusk151/sole1151.wav")
}
var g:Node3D
var level:=1
func install(host:Node3D)->void:
	g=host
func set_level(n:int)->void:
	level=clampi(n,0,2)
func paper()->void:
	if is_instance_valid(g.day16):g.day16.sound(preload("res://assets/foley16/page16.wav"),g.player.global_position+Vector3.UP*1.28,"",.3,-7.)
func mesh(parent:Node3D,item:Mesh,at:Vector3,ink:String,glow:float=0.)->MeshInstance3D:
	var o:=MeshInstance3D.new()
	o.mesh=item
	# Only narrative props, never structural meshes. The visibility band
	# leaves supporting shadows on a table but not its 22 grille slats.
	o.visibility_range_end=27.
	o.visibility_range_end_margin=3.
	if item is BoxMesh and item.size.length()<.31:
		o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.position=at
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(ink)
	m.roughness=.74
	if glow>.0:
		m.emission_enabled=true
		m.emission=Color(ink)
		m.emission_energy_multiplier=glow
		o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.material_override=m
	parent.add_child(o)
	return o

func slab(parent:Node3D,at:Vector3,span:Vector3,c:String,glow:float=0.)->MeshInstance3D:
	var q:=BoxMesh.new()
	q.size=span
	return mesh(parent,q,at,c,glow)

func bulb(at:Vector3,col:String,r:float,amount:float)->OmniLight3D:
	var l:=OmniLight3D.new()
	l.position=at
	l.omni_range=r
	l.omni_attenuation=.79
	l.light_color=Color(col)
	l.light_energy=amount
	l.distance_fade_enabled=true
	l.distance_fade_begin=10.+r
	l.distance_fade_length=6.
	l.shadow_enabled=false
	add_child(l)
	return l


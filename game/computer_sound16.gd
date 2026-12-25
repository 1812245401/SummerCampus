extends AudioStreamPlayer3D
# Local one-shots, authored from oscillators/noise; never touch the bus or speaker settings.
# A note is at most .48 s.  Silence is represented by slot 0 (no stream).
const RATE:=16000
var samples:Dictionary={}
var hits:=0
func _ready()->void:
	unit_size=2.8
	max_distance=6.5
	attenuation_filter_cutoff_hz=6100.
	doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED

func strike(code:int,level:int)->void:
	stop()
	if level<=0 or code<1 or code>6:return
	if not samples.has(code):samples[code]=synthesize(code)
	stream=samples[code]
	volume_db=-6. if level==1 else -1.
	play()
	hits+=1

static func synthesize(code:int)->AudioStreamWAV:
	var wav:=AudioStreamWAV.new()
	wav.mix_rate=RATE
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.stereo=false
	var count:=int(float([0.,.42,.39,.39,.48,.16,.44][code])*RATE)
	var raw:=PackedByteArray()
	raw.resize(count*2)
	var r:=RandomNumberGenerator.new()
	r.seed=24567+code
	var slow:=0.
	var prev:=0.
	for n in count:
		var t:=float(n)/RATE
		var a:=TAU*t
		var noise:=r.randf_range(-1.,1.)
		slow+=.21*(noise-slow)
		var v:=0.
		match code:
			1: # The rim of an enamel bowl.
				v=.27*sin(a*1211.)*exp(-13.*t)+.15*sin(a*2041.)*exp(-19.*t)+.13*sin(a*754.)*exp(-24.*t)+.12*noise*exp(-180.*t)
			2: # A rope sweeping past and striking the ground.
				var sweep:=exp(-pow((t-.148)/.074,2.))
				v=slow*.59*sweep+noise*.065*sweep
				if t>.236:v+=(slow*.42+.26*sin(a*183.))*exp(-48.*(t-.236))
			3: # Two edge catches as a workbook page turns.
				var fold:=.55*exp(-pow((t-.062)/.026,2.))+.72*exp(-pow((t-.21)/.062,2.))
				v=(.42*(noise-prev)+slow*.39)*fold*(.71+.24*sin(a*37.))
			4: # Raindrop and its small echo in an aluminium window channel.
				v=.31*sin(a*(776.+398.*t))*exp(-17.*t)+.11*slow*exp(-26.*t)
				if t>.15:v+=.16*sin(a*1319.)*exp(-16.*(t-.15))
			5: # Mechanical key bottoming out.
				v=(.31*noise+.22*sin(a*445.))*exp(-76.*t)
				if t>.056:v+=.23*slow*exp(-53.*(t-.056))
			6: # A short carriage advance.
				v=(sin(a*172.)*.11+sin(a*344.)*.05+noise*.26)*(.6+.4*sin(a*27.))
				if t>.342:v*=exp(-36.*(t-.342))
		prev=noise
		var fade:=minf(1.,minf(t*800.,float(count-n-1)*.006))
		raw.encode_s16(n*2,roundi(clampf(v*fade,-.72,.72)*32767.))
	wav.data=raw
	return wav

extends RefCounted
# Wall-clock samples represent delivered frames, not the physics tick or
# Godot's capped delta. The only changing scale is 3D: HUD, text, clue
# enlargements, texture dimensions and collision never change with pressure.
const TARGET_FPS:=30
const FRAME_COUNT:=66
var target_fps:int=TARGET_FPS
var window_size:int=FRAME_COUNT
var window_start:int=0
const COOL_WARMUP:=6_000_000
const SWITCH_GUARD:=2_250_000
const MAX_LEVEL:=4
var profile:="standard"
var steps:Array=[]
var tier:=0
var bad:=0
var good:=0
var penalties:=0
var frames:Array[float]=[]
var p50:=0.
var p90:=0.
var p95:=0.
var blocked_until:int=0
var last_us:int=0
var last_raise:int=0
var lock_upgrade_until:int=0
var enabled:=false
var sampling:=false
var changes:=0
var paused:=false
var view_size:=Vector2i()
var windows:=0
var gpu:=""
var stage_reason:="start"

func identify(device:String,resolution:Vector2i)->String:
	var name:=device.to_lower()
	if "adreno" in name and "750" in name:return "ace5-class"
	if "adreno" in name and "732" in name:return "pad7-class"
	return "wide" if resolution.x*resolution.y>=4800000 else "standard"

func set_target(frame_cap:int,now:int)->void:
	var next:=60 if frame_cap==60 else 30
	if next==target_fps:return
	target_fps=next
	window_size=132 if next==60 else FRAME_COUNT
	p50=0.
	p90=0.
	p95=0.
	penalties=0
	lock_upgrade_until=0
	last_raise=0
	# A 33 ms sample means something quite different under the two ceilings.
	# Never merge these windows or translate an OS refresh rate into a promise.
	stage_reason="cap"
	reset_samples(now,COOL_WARMUP)

func start(device:String,resolution:Vector2i,now:int)->void:
	profile=identify(device,resolution)
	view_size=resolution
	gpu=device
	# Keep the stable-surface budget first; reduce distant shadows before
	# any resolution change. Entry values are estimates, not device claims.
	match profile:
		"ace5-class":steps=[[.97,102,2],[.97,76,2],[.91,68,2],[.85,54,2],[.80,46,0]]
		"pad7-class":steps=[[.84,86,2],[.84,62,2],[.79,54,2],[.74,48,2],[.72,42,0]]
		"wide":steps=[[.82,80,2],[.82,62,2],[.77,51,2],[.73,46,2],[.71,41,0]]
		_:steps=[[.92,88,2],[.92,66,2],[.86,58,2],[.80,50,2],[.76,44,0]]
	tier=0
	changes=0
	penalties=0
	last_raise=0
	lock_upgrade_until=0
	windows=0
	p50=0.
	p90=0.
	p95=0.
	paused=false
	enabled=true
	stage_reason="warmup"
	reset_samples(now,COOL_WARMUP)

func reset_samples(now:int,hold:int=SWITCH_GUARD)->void:
	last_us=now
	window_start=0
	blocked_until=now+hold
	good=0
	bad=0
	sampling=false
	frames.clear()

func stop()->void:
	enabled=false
	paused=false
	reset_samples(0,0)

func choose_stability(now:int,median:float,slow:float)->bool:
	# Sparse spikes do not trigger reallocation. Recovery is deliberately
	# slower; a failed upgrade is held back on the next attempt.
	var high:=target_fps==60
	if median>(21.5 if high else 38.5) or slow>(25. if high else 43.):
		bad+=1
		good=0
	elif median<(17.65 if high else 34.55) and slow<(18.78 if high else 35.7):
		good+=1
		bad=0
	else:
		bad=0
		good=0
	if tier<MAX_LEVEL and bad>=2:
		if last_raise>0 and now-last_raise<18000000:
			penalties=mini(4,penalties+1)
		else:penalties=maxi(0,penalties-1)
		tier+=1
		stage_reason="pressure"
		lock_upgrade_until=now+18000000+24000000*penalties
	elif tier>0 and good>=5 and now>=lock_upgrade_until:
		tier-=1
		stage_reason="recovery"
		last_raise=now
	else:return false
	changes+=1
	reset_samples(now)
	return true

func tick(now:int,blocked:bool)->bool:
	if not enabled:return false
	if blocked:
		if not paused:reset_samples(now)
		paused=true
		return false
	if paused or now<last_us or now-last_us>600000:
		paused=false
		reset_samples(now)
		return false
	var elapsed:=now-last_us
	last_us=now
	if now<blocked_until or elapsed<=0:return false
	sampling=true
	if frames.is_empty():window_start=now-elapsed
	frames.append(float(elapsed)*.001)
	# At 60 cap, don't take twice as long to recognise an overloaded 30 fps view.
	var n:=frames.size()
	if n<window_size and (n<36 or now-window_start<2_400_000):return false
	frames.sort()
	p50=frames[n/2]
	p90=frames[int(ceil(.90*n))-1]
	p95=frames[int(ceil(.95*n))-1]
	frames.clear()
	windows+=1
	return choose_stability(now,p50,p90)

func apply(view:Viewport,sun:DirectionalLight3D)->void:
	if not enabled:return
	var params:Array=steps[tier]
	var resolution:float=params[0]
	var aa:=Viewport.MSAA_2X if int(params[2])==2 else Viewport.MSAA_DISABLED
	if not is_equal_approx(view.scaling_3d_scale,resolution):view.scaling_3d_scale=resolution
	if view.msaa_3d!=aa:view.msaa_3d=aa
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=float(params[1])
	print("PACE151 ",profile," cap=",target_fps," step=",tier," reason=",stage_reason," view=",view_size," 3D=",resolution," AA=",params[2]," shadows=",params[1]," p50=",snappedf(p50,.1)," p90=",snappedf(p90,.1)," p95=",snappedf(p95,.1))

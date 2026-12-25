extends RefCounted
# Only when the player explicitly opens the local performance overlay.
# Reports engine work, not external temperatures or another app's data.
# Pause gaps are separated from in-focus stutters; capped frame time is not
# mislabelled as GPU duration. Render timing can be absent on mobile drivers.
const MAX_SECONDS:=900
const TIMING_STEP:=6
const FILE:="user://campus16-local-perf.json"
var active:=false
var ended:=false
var suspended:=false
var timed:=false
var view:Viewport
var last_us:=0
var active_us:=0
var gap_count:=0
var prior_minute:=0
var from_idx:=0
var prior_changes:=0
var prior_budget:=-99
var prior_cap17:=-99
var switches:=[ ]
var sectors:={}
var frames:=PackedFloat32Array()
var cpu:=PackedFloat32Array()
var gpu:=PackedFloat32Array()
var physics:=PackedFloat32Array()
var process:=PackedFloat32Array()
var draws:=PackedFloat32Array()
var prim:=PackedFloat32Array()
var history:Array=[]
var meta:Dictionary={}
var last_profile:=""
var result:Dictionary={}
var current_cpu:=-1.
var current_gpu:=-1.
var saving:=false

func start(g:Node3D,now_us:int,write_file:bool)->void:
	if active:return
	active=true
	ended=false
	suspended=false
	saving=write_file
	last_us=now_us
	active_us=0
	gap_count=0
	last_profile=""
	prior_minute=0
	from_idx=0
	prior_changes=0
	prior_budget=-99
	prior_cap17=-99
	switches=[]
	sectors={}
	history=[]
	frames.clear()
	cpu.clear()
	gpu.clear()
	physics.clear()
	process.clear()
	draws.clear()
	prim.clear()
	result={}
	current_cpu=-1.
	current_gpu=-1.
	view=g.get_viewport()
	timed=DisplayServer.get_name()!="headless"
	if timed:RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(),true)
	meta={"renderer":RenderingServer.get_current_rendering_method(),"driver":RenderingServer.get_current_rendering_driver_name(),"view":str(view.get_visible_rect().size),"device_class":g.pacing.identify(RenderingServer.get_video_adapter_name(),DisplayServer.window_get_size()),"os":OS.get_name(),"boot_ms":g.boot16.duplicate(),"cadence":"linear percentiles and inclusive >= thresholds on raw process interval; CPU/GPU sampled every sixth frame; null if unavailable"}
	print("PERF16_BEGIN ",JSON.stringify(meta))

func note_focus(out:bool,now_us:int)->void:
	if not active:return
	if suspended!=out and out:gap_count+=1
	suspended=out
	last_us=now_us

func quantile(sorted:PackedFloat32Array,fraction:float)->float:
	var offset:=float(sorted.size()-1)*fraction
	var lo:=floori(offset)
	var hi:=mini(sorted.size()-1,lo+1)
	return snappedf(lerpf(sorted[lo],sorted[hi],offset-float(lo)),.01)
func statistic(data:PackedFloat32Array)->Variant:
	if data.is_empty():return null
	var n:=data.size()
	var a:=data.duplicate()
	a.sort()
	return {"n":n,"median":quantile(a,.5),"p95":quantile(a,.95),"p99":quantile(a,.99),"max":snappedf(a[n-1],.01)}
func window(data:PackedFloat32Array)->Dictionary:
	if data.is_empty():return {"n":0}
	var summary:Dictionary=statistic(data)
	var total:=0.
	var late:=0
	var severe:=0
	var very_long:=0
	for ms in data:
		total+=ms
		if ms>=50.:late+=1
		if ms>=100.:severe+=1
		if ms>=250.:very_long+=1
	summary["elapsed_s"]=snappedf(total*.001,.001)
	summary["avg_fps"]=snappedf(1000.*data.size()/maxf(.001,total),.01)
	summary["ge_50_pct"]=snappedf(100.*late/data.size(),.001)
	summary["ge_100_pct"]=snappedf(100.*severe/data.size(),.001)
	summary["ge_250_count"]=very_long
	return summary
func append_window()->void:
	if from_idx>=frames.size():return
	var s:=window(frames.slice(from_idx))
	s["end_s"]=snappedf(active_us*.000001,.01)
	s["quality"]=last_profile
	var effective:=maxi(0,switches.size()-1)
	s["changes_in_window"]=effective-prior_changes
	prior_changes=effective
	history.append(s)
	from_idx=frames.size()
	print("PERF16_MINUTE ",JSON.stringify(s))
func update(g:Node3D,now_us:int)->void:
	if not active or suspended:return
	var dt:=now_us-last_us
	last_us=now_us
	if dt<=0:return
	active_us+=dt
	var ms:=float(dt)*.001
	frames.append(ms)
	var slot:="walk"
	if is_instance_valid(g.dusk):
		if g.dusk.modal:slot="reading"
		elif g.dusk.active:slot="story/"+str(g.dusk.world.mix.zone)
		elif is_instance_valid(g.day16):slot="free/"+str(g.day16.tone.zone)
	if not sectors.has(slot):sectors[slot]=[]
	sectors[slot].append(ms)
	if frames.size()%TIMING_STEP==1:
		if timed and is_instance_valid(view):
			var rid:=view.get_viewport_rid()
			current_gpu=RenderingServer.viewport_get_measured_render_time_gpu(rid)
			current_cpu=RenderingServer.viewport_get_measured_render_time_cpu(rid)
			if current_cpu>0. and is_finite(current_cpu):cpu.append(current_cpu)
			if current_gpu>0. and is_finite(current_gpu):gpu.append(current_gpu)
			draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			prim.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		var ph:=Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.
		var pr:=Performance.get_monitor(Performance.TIME_PROCESS)*1000.
		if ph>0.:physics.append(ph)
		if pr>0.:process.append(pr)
	var budget:int=g.pacing.tier if g.preset_quality==3 else -int(g.preset_quality)-1
	if prior_cap17!=Engine.max_fps or prior_budget!=budget or frames.size()%TIMING_STEP==1:
		prior_budget=budget
		prior_cap17=Engine.max_fps
		var preset:="AUTO%d"%g.pacing.tier if g.preset_quality==3 else "FIXED%d"%g.preset_quality
		var desc:="%s %.2f %dm cap%d"%[preset,view.scaling_3d_scale,int(g.sun.directional_shadow_max_distance),Engine.max_fps]
		if desc!=last_profile:
			switches.append([snappedf(active_us*.000001,.01),desc])
			last_profile=desc
	if active_us>=60000000*(prior_minute+1):
		append_window()
		prior_minute=int(active_us/60000000.)
	if active_us>=MAX_SECONDS*1000000:finish()
func finish()->Dictionary:
	if not active:return result
	active=false
	ended=true
	if timed and is_instance_valid(view):RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(),false)
	append_window()
	var whole:=window(frames)
	var drift:Variant=null
	# One full minute against the last full minute. Ignore the incomplete
	# end of a manual run; do not project the first seconds into a trend.
	var full:=history.filter(func(a):return a.elapsed_s>=59. and a.elapsed_s<=62.)
	if full.size()>=3:
		drift={"last_minus_first_median_ms":snappedf(full[-1].median-full[0].median,.01),"last_minus_first_p95_ms":snappedf(full[-1].p95-full[0].p95,.01),"matched_profile":full[-1].quality==full[0].quality and switches.size()<=1}
	for slot in sectors:
		sectors[slot]=window(PackedFloat32Array(sectors[slot]))
	var totals:={"frame_ms":whole,"render_cpu_ms":statistic(cpu),"render_gpu_ms":statistic(gpu),"physics_ms":statistic(physics),"process_ms":statistic(process),"draw":statistic(draws),"tri_or_other_prims":statistic(prim),"focus_gaps_excluded":gap_count,"changes":switches.size()-1 if not switches.is_empty() else 0,"first_last":drift}
	result={"setup":meta,"summary":totals,"quality_transitions":switches,"windows":history,"zones":sectors}
	print("PERF16_END ",JSON.stringify(totals))
	if saving and not frames.is_empty():
		var f:=FileAccess.open(FILE,FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(result,"  "))
			f.close()
	return result
func label()->String:
	var cpu_part:="%4.1f"%current_cpu if current_cpu>.0 else "—"
	var gpu_part:="%4.1f"%current_gpu if current_gpu>.0 else "—"
	return "渲染 CPU %s / GPU %s ms\n本地统计 %02d:%02d%s"%[cpu_part,gpu_part,int(active_us/60000000.),int(active_us/1000000.)%60," · 已记下" if ended else ""]

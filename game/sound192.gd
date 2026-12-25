extends RefCounted
# Mono, 16-bit PCM effects. Title music streams from a separate interleaved loop.
const BANK:="res://assets/tones190.bin"
const SONG:="res://assets/prelude190.bin"
static var tones:Dictionary={}
static func pcm(bytes:PackedByteArray,rate:int,two:=false,cycle:=false)->AudioStreamWAV:
 var clip:=AudioStreamWAV.new()
 clip.format=AudioStreamWAV.FORMAT_16_BITS
 clip.mix_rate=rate
 clip.stereo=two
 clip.data=bytes
 if cycle:
  clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
  clip.loop_end=bytes.size()/(4 if two else 2)
 return clip
static func prelude()->AudioStreamWAV:
 return pcm(FileAccess.get_file_as_bytes(SONG),24000,true,true)
static func bank()->Dictionary:
 if not tones.is_empty():return tones
 var file:=FileAccess.open(BANK,FileAccess.READ)
 if file==null or file.get_buffer(4).get_string_from_ascii()!="S190":return {}
 var count:=file.get_32()
 var rate:=file.get_32()
 if count!=20 or rate!=32000:return {}
 var sounds:={}
 for i in count:
  var span:=file.get_32()
  var n:=file.get_32()
  if n<1 or n>rate*5 or span<1 or span>32:return {}
  var key:=file.get_buffer(span).get_string_from_ascii()
  var data:=file.get_buffer(n*2)
  if data.size()!=n*2:return {}
  sounds[key]=pcm(data,rate)
 var fx:=FileAccess.open("res://assets/foley196.bin",FileAccess.READ)
 if fx and fx.get_length()==87040:
  for key in ["snap","rattle"]:sounds[key]=pcm(fx.get_buffer(43520),rate)
 tones=sounds
 return tones
static func clip(parent:Node,source:AudioStream,level:float,poly:=1)->AudioStreamPlayer:
 var player:=AudioStreamPlayer.new()
 player.stream=source
 player.volume_db=level
 player.max_polyphony=poly
 parent.add_child(player)
 return player
static func headroom():
 if AudioServer.get_bus_effect_count(0)>0:return
 var lim:=AudioEffectLimiter.new()
 lim.ceiling_db=-1.0
 lim.threshold_db=-1.0
 AudioServer.add_bus_effect(0,lim)


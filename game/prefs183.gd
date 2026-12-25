extends RefCounted
# Application settings are independent of a saved position and clock.
const PATH:="user://launch-options-183.cfg"
static func read()->Dictionary:
 var cfg:=ConfigFile.new()
 if cfg.load(PATH)!=OK or cfg.get_value("options","schema",0)!=1:return {}
 var out:={}
 for key in ["quality","volume"]:
  if not cfg.has_section_key("options",key):continue
  var val:Variant=cfg.get_value("options",key,-1)
  var limit:int=3 if key=="quality" else 2
  if val is int and val>=0 and val<=limit:out[key]=val
 if cfg.has_section_key("options","captions"):
  var captions:Variant=cfg.get_value("options","captions",true)
  if captions is bool:out["captions"]=captions
 return out
static func write(changes:Dictionary)->bool:
 var vals:=read()
 vals.merge(changes,true)
 var cfg:=ConfigFile.new()
 cfg.set_value("options","schema",1)
 for key: String in vals:
  cfg.set_value("options",key,vals[key])
 return cfg.save(PATH)==OK
static func enabled(tree:SceneTree)->bool:
 return OS.get_name()=="Android" or tree.has_meta("campus183_launch") or OS.get_environment("EXPLORE17_QA_ALLOW_SAVE")=="yes"

class_name PetDialogue
extends RefCounted
static var cache={}
static var last={}
static func line(topic: String,stats: Dictionary={}) -> String:
 if topic not in ["greetings","happiness","sadness","boredom","sleep","exercise","eating","working","slacking","affection","curiosity","complaints","random_thoughts"]:return ""
 if not cache.has(topic):
  var parser=JSON.new();var path="res://personality/local_dialogue/"+topic+".json"
  var external=OS.get_executable_path().get_base_dir()+"/personality/local_dialogue/"+topic+".json"
  if FileAccess.file_exists(external):path=external
  if parser.parse(FileAccess.get_file_as_string(path))!=OK or not parser.data is Array:return ""
  cache[topic]=parser.data.filter(func(value):return value is String and value.length()<160)
 var lines=cache[topic]
 if lines.is_empty():return ""
 var choices=[]
 for i in range(lines.size()):
  if i!=int(last.get(topic,-1)):choices.append(i)
 var chosen=choices.pick_random() if not choices.is_empty() else 0;last[topic]=chosen
 if topic=="exercise" and float(stats.get("energy",100))<30:return "今天的体力先留一点，休息好了再活动。"
 return str(lines[chosen])
static func touch(kind: String,stats: Dictionary,sleeping=false) -> String:
 if sleeping:return "耳朵听见啦……再让我缓一小会儿。"
 if stats.pet.fatigue>60:return "摸摸收到啦，我先歇一会儿。"
 if kind=="tail" and stats.bond<30:return "尾巴会有点痒，轻一点就好。"
 if kind=="chin":return ["下巴轻轻抬起来了。","嗯，这里也很舒服。"].pick_random()
 if kind=="belly":return "肚子也要轻轻摸，别挠太快。"
 if kind=="brush":return "梳顺了，毛茸茸的地方都整齐了。"
 if kind=="hug":return "靠一会儿吧，不用说话也可以。"
 if kind in ["head","pet","body","soothe"]:return line("affection",stats)
 return ""

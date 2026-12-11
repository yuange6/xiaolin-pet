extends Node
const Stream=preload("res://scripts/chat_stream.gd")
var done=false
var error=""
var chunks=[]
var response={}
func _ready():call_deferred("run")
func run():
 var port=8779
 for argument in OS.get_cmdline_user_args():
  if argument.begins_with("--stream-port="):port=int(argument.get_slice("=",1))
 var stream=Stream.new()
 stream.delta.connect(func(value):chunks.append(value))
 stream.completed.connect(func(data):response=data;done=true)
 stream.failed.connect(func(value):error=value;done=true)
 stream.start({"message":"测试","history":[],"state":{}},port)
 var start=Time.get_ticks_msec()
 while not done and Time.get_ticks_msec()-start<6000:
  stream.step(.01);await get_tree().process_frame
 var ok=error=="" and done and "".join(chunks)=="先说一句。" and response.get("action")=="rest"
 print("STREAM_RESULT "+str(ok)+" chunks="+str(chunks.size())+" error="+error)
 get_tree().quit(0 if ok else 1)

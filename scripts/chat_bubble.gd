class_name PetChatBubble
extends Window
const Stream=preload("res://scripts/chat_stream.gd")
var stream
var bridge_port=8766
var pending_message=""
var auto_hide_seconds=90.0
var expanded=false
signal action_requested(action: String)
signal emotion_requested(emotion: String)
signal memory_proposed(text: String)
signal turn_completed(message: String,reply: String)
var local_reply: Callable
var context_provider: Callable
var history: Array=[]
var input: LineEdit
var output: RichTextLabel
var status: Label
var request: HTTPRequest
var generation=0
var busy=false
var full_reply=""
var shown=0.0
var paused=false
var idle=0.0
func _init():
 title="和小凛说话";size=Vector2i(320,330);borderless=true;unresizable=true;always_on_top=true;transient=false;transparent=true;transparent_bg=true
func _ready():
 var panel=PanelContainer.new();panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(panel)
 var background=StyleBoxFlat.new();background.bg_color=Color("102b40");background.border_color=Color("78b6cb");background.set_border_width_all(1);background.set_corner_radius_all(14);background.set_content_margin_all(12);panel.add_theme_stylebox_override("panel",background)
 var box=VBoxContainer.new();box.add_theme_constant_override("separation",8);panel.add_child(box)
 status=Label.new();status.text="直接和桌面上的小凛聊聊";box.add_child(status)
 output=RichTextLabel.new();output.custom_minimum_size=Vector2(270,132);output.size_flags_vertical=Control.SIZE_EXPAND_FILL;output.selection_enabled=true;output.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;output.scroll_following=true;box.add_child(output)
 var row=HBoxContainer.new();box.add_child(row)
 input=LineEdit.new();input.placeholder_text="输入消息…";input.max_length=4000;input.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(input);input.text_submitted.connect(func(_text):send())
 var send_button=Button.new();send_button.text="发送";send_button.pressed.connect(send);row.add_child(send_button)
 var tools=HFlowContainer.new();box.add_child(tools)
 for pair in [["复制",func():DisplayServer.clipboard_set(full_reply)],["暂停 / 继续",toggle_pause],["取消请求",cancel],["展开 / 收起",toggle_expanded],["关闭",dismiss]]:
  var button=Button.new();button.text=pair[0];button.pressed.connect(pair[1]);tools.add_child(button)
 close_requested.connect(dismiss)
func dismiss():
 cancel();hide()
func cancel():
 if busy:Save.data.usage.cancelled+=1
 generation+=1;busy=false
 if stream!=null:
  var id=str(stream.request_id);stream.stop();stream=null
  if id!="":
   var cancel_request=HTTPRequest.new();cancel_request.timeout=3;add_child(cancel_request)
   cancel_request.request_completed.connect(func(_result,_code,_headers,_body):cancel_request.queue_free())
   var error=cancel_request.request("http://127.0.0.1:%d/cancel"%bridge_port,["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify({"request_id":id}))
   if error!=OK:cancel_request.queue_free()
 if is_instance_valid(request):request.cancel_request();request.queue_free()
 if is_instance_valid(status):status.text="已取消，可继续对话"
func follow(pet_position: Vector2,scale_factor: float,area: Rect2):
 var point=pet_position+Vector2(108*scale_factor-size.x*.5,-size.y-6)
 if point.y<area.position.y: point.y=pet_position.y+70*scale_factor
 position=Vector2i(Vector2(clampf(point.x,area.position.x,maxf(area.position.x,area.end.x-size.x)),clampf(point.y,area.position.y,maxf(area.position.y,area.end.y-size.y))))
func send():
 if busy: return
 var message=input.text.strip_edges()
 if message.is_empty():return
 input.clear();idle=0;paused=false;status.text="小凛正在思考…"
 output.text="你："+message+"\n\n";full_reply="";shown=0
 var local=str(local_reply.call(message)) if local_reply.is_valid() else ""
 if local!="": finish(message,local);status.text="离线回应";return
 if Save.Memory.sensitive_text(message):
  input.text=message;status.text="可能含敏感信息，请删去后重试";return
 if Save.data.chat_settings.local_only:
  input.text=message;status.text="仅本地模式，未发送";return
 Save.data.usage.requests+=1
 busy=true;generation+=1;var expected=generation;pending_message=message
 output.append_text("小凛：");output.visible_characters=-1
 stream=Stream.new()
 stream.delta.connect(func(text):
  if generation!=expected:return
  full_reply=(full_reply+text).substr(0,12000);render_stream()
 )
 stream.completed.connect(func(data):
  if generation!=expected:return
  if data.get("tokens") is float or data.get("tokens") is int:Save.data.usage.tokens+=maxi(0,int(data.tokens))
  else:Save.data.usage.missing+=1
  busy=false;stream=null;full_reply=str(data.reply).substr(0,12000);shown=full_reply.length();render_stream();remember_turn(message,full_reply)
  status.text="小凛在听 · Esc 关闭";idle=0
  var action=str(data.get("action",""))
  if action!="":action_requested.emit(action)
  var emotion=str(data.get("emotion",""))
  if emotion in ["joy","comfort"]:emotion_requested.emit(emotion)
  var candidate=str(data.get("memory_candidate",""))
  if not candidate.strip_edges().is_empty():memory_proposed.emit(candidate.substr(0,1000))
 )
 stream.failed.connect(func(error):
  if generation!=expected:return
  Save.data.usage.failures+=1
  busy=false;stream=null;status.text=error
  if input.text.is_empty():input.text=message
 )
 var state=context_provider.call(message) if context_provider.is_valid() else {}
 var turns=history.slice(-4) if Save.data.chat_settings.economy else history
 if stream.start({"message":message,"history":turns,"state":state},bridge_port)!=OK and busy:
  Save.data.usage.failures+=1;busy=false;cancel();input.text=message;status.text="聊天桥接未启动，基础互动仍可使用。"
func render_stream():
 var visible_count=output.visible_characters
 output.text="你："+pending_message+"\n\n小凛："+full_reply
 if paused:output.visible_characters=visible_count
 else:output.visible_characters=-1
func remember_turn(message: String,reply: String):
 history.append({"role":"user","content":message});history.append({"role":"assistant","content":reply.substr(0,4000)});history=history.slice(-12)
 turn_completed.emit(message,reply)
func toggle_expanded():
 expanded=not expanded;size=Vector2i(320,430) if expanded else Vector2i(320,330)
func finish(message: String,reply: String):
 full_reply=reply.substr(0,12000);shown=0
 output.append_text("小凛："+full_reply);output.visible_characters=output.get_total_character_count()-full_reply.length()
 remember_turn(message,full_reply)
 status.text="小凛在听 · Esc 关闭"
func _process(dt):
 if stream!=null:stream.step(dt)
 if not visible:return
 idle+=dt
 if auto_hide_seconds>0 and idle>auto_hide_seconds and not busy and input.text.is_empty() and not has_focus():dismiss();return
 if not busy and not paused and not full_reply.is_empty():
  shown=minf(full_reply.length(),shown+dt*36)
  output.visible_characters=output.get_total_character_count()-full_reply.length()+int(shown)
func _unhandled_key_input(event):
 if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:dismiss()

func toggle_pause():
 paused=not paused
 if paused and output.visible_characters<0:output.visible_characters=output.get_total_character_count()
 elif not paused and busy:output.visible_characters=-1

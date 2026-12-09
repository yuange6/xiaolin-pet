class_name PetChatBubble
extends Window
signal action_requested(action: String)
signal emotion_requested(emotion: String)
signal memory_proposed(text: String)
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
func _ready():
 title="和小凛说话";size=Vector2i(400,280);borderless=true;unresizable=true;always_on_top=true;transient=false
 var panel=PanelContainer.new();panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(panel)
 var background=StyleBoxFlat.new();background.bg_color=Color("102b40");background.border_color=Color("78b6cb");background.set_border_width_all(1);background.set_corner_radius_all(14);background.set_content_margin_all(12);panel.add_theme_stylebox_override("panel",background)
 var box=VBoxContainer.new();box.add_theme_constant_override("separation",8);panel.add_child(box)
 status=Label.new();status.text="直接和桌面上的小凛聊聊";box.add_child(status)
 output=RichTextLabel.new();output.custom_minimum_size=Vector2(340,145);output.size_flags_vertical=Control.SIZE_EXPAND_FILL;output.selection_enabled=true;output.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;output.scroll_following=true;box.add_child(output)
 var row=HBoxContainer.new();box.add_child(row)
 input=LineEdit.new();input.placeholder_text="输入消息…";input.max_length=4000;input.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(input);input.text_submitted.connect(func(_text):send())
 var send_button=Button.new();send_button.text="发送";send_button.pressed.connect(send);row.add_child(send_button)
 var tools=HBoxContainer.new();box.add_child(tools)
 for pair in [["复制",func():DisplayServer.clipboard_set(full_reply)],["暂停 / 继续",func():paused=not paused],["取消请求",cancel],["关闭",dismiss]]:
  var button=Button.new();button.text=pair[0];button.pressed.connect(pair[1]);tools.add_child(button)
 close_requested.connect(dismiss)
func dismiss():
 cancel();hide()
func cancel():
 generation+=1;busy=false
 if is_instance_valid(request):request.cancel_request();request.queue_free()
 status.text="已取消，可继续对话"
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
 busy=true;generation+=1;var expected=generation
 request=HTTPRequest.new();request.timeout=75;add_child(request)
 request.request_completed.connect(func(result,code,_headers,body):
  if expected!=generation:return
  busy=false;request.queue_free()
  var data=JSON.parse_string(body.get_string_from_utf8())
  if result!=HTTPRequest.RESULT_SUCCESS or code!=200 or not data is Dictionary:
   status.text="连接暂时不可用，桌宠仍能正常活动。";return
  finish(message,str(data.get("reply","")))
  var action=str(data.get("action",""))
  if action!="":action_requested.emit(action)
  var emotion=str(data.get("emotion",""))
  if emotion in ["joy","comfort"]:emotion_requested.emit(emotion)
  var candidate=str(data.get("memory_candidate",""))
  if not candidate.strip_edges().is_empty():memory_proposed.emit(candidate.substr(0,1000))
 )
 var state=context_provider.call(message) if context_provider.is_valid() else {}
 var error=request.request("http://127.0.0.1:8766/chat",["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify({"message":message,"history":history,"state":state}))
 if error!=OK:cancel();status.text="聊天桥接未启动，基础互动仍可使用。"
func finish(message: String,reply: String):
 full_reply=reply.substr(0,12000);shown=0
 output.append_text("小凛："+full_reply);output.visible_characters=output.get_total_character_count()-full_reply.length()
 history.append({"role":"user","content":message});history.append({"role":"assistant","content":full_reply.substr(0,4000)});history=history.slice(-12)
 status.text="小凛在听 · Esc 关闭"
func _process(dt):
 if not visible:return
 idle+=dt
 if not paused and not full_reply.is_empty():
  shown=minf(full_reply.length(),shown+dt*36)
  output.visible_characters=output.get_total_character_count()-full_reply.length()+int(shown)
func _unhandled_key_input(event):
 if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:dismiss()

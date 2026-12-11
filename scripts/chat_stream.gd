class_name PetChatStream
extends RefCounted
signal delta(text: String)
signal completed(data: Dictionary)
signal failed(message: String)
var client=HTTPClient.new()
var active=false
var requested=false
var headers_seen=false
var elapsed=0.0
var buffer=PackedByteArray()
var payload=""
var request_id=""
func start(data: Dictionary,port=8766) -> Error:
 request_id=Crypto.new().generate_random_bytes(16).hex_encode()
 var body=data.duplicate(true);body.stream=true;body.request_id=request_id
 payload=JSON.stringify(body);active=true;requested=false;headers_seen=false;elapsed=0;buffer.clear()
 var error=client.connect_to_host("127.0.0.1",port)
 if error!=OK:stop();return error
 return OK
func stop():
 active=false;client.close();buffer.clear()
func fail(message: String):
 stop();failed.emit(message)
func step(dt: float):
 if not active:return
 elapsed+=dt
 if elapsed>80:fail("等待回复超时，可以重新发送。");return
 var error=client.poll()
 if error!=OK:fail("连接中断，基础桌宠仍可使用。");return
 var status=client.get_status()
 if status==HTTPClient.STATUS_CONNECTED and not requested:
  requested=true
  error=client.request(HTTPClient.METHOD_POST,"/chat",["Content-Type: application/json"],payload)
  if error!=OK:fail("无法发送消息，请检查本机聊天桥接。")
  return
 if client.has_response() and not headers_seen:
  headers_seen=true
  if client.get_response_code()!=200:fail("聊天服务暂时不可用，请稍后再试。");return
 if status==HTTPClient.STATUS_BODY:
  var chunk=client.read_response_body_chunk()
  if not chunk.is_empty():feed(chunk)
 elif requested and status in [HTTPClient.STATUS_DISCONNECTED,HTTPClient.STATUS_CONNECTION_ERROR,HTTPClient.STATUS_CANT_CONNECT,HTTPClient.STATUS_CANT_RESOLVE]:
  fail("回复未完整到达，可以重新发送。")
func feed(chunk: PackedByteArray):
 buffer.append_array(chunk)
 if buffer.size()>262144:fail("回复超出安全长度。");return
 while active:
  var end=buffer.find(10)
  if end<0:return
  var line=buffer.slice(0,end).get_string_from_utf8();buffer=buffer.slice(end+1)
  var parser=JSON.new()
  if parser.parse(line)!=OK or not parser.data is Dictionary:fail("回复格式有误。");return
  var event=parser.data
  match str(event.get("type","")):
   "start":pass
   "delta":
    if event.get("text") is String:delta.emit(event.text)
   "done":
    if not event.get("reply") is String:fail("回复缺少正文。");return
    stop();completed.emit(event);return
   "error":fail(str(event.get("error","模型暂时不可用")));return
   "cancelled":stop();return

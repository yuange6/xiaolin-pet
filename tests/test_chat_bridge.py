import importlib.util
import json
from pathlib import Path
import threading
import unittest
import urllib.request
import urllib.error
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("chat_bridge", Path(__file__).parents[1] / "bridge/chat_bridge.py")
bridge = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bridge)

class BridgeTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.server = bridge.ThreadingHTTPServer(("127.0.0.1", 0), bridge.Handler)
        bridge.PORT = cls.server.server_port
        cls.thread = threading.Thread(target=cls.server.serve_forever, daemon=True)
        cls.thread.start()
    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown(); cls.server.server_close(); cls.thread.join()
    def post(self, payload, origin=None):
        headers = {"Content-Type": "application/json"}
        if origin: headers["Origin"] = origin
        request = urllib.request.Request(f"http://127.0.0.1:{bridge.PORT}/chat", json.dumps(payload).encode(), headers)
        try:
            with urllib.request.urlopen(request, timeout=5) as response: return response.status, json.load(response)
        except urllib.error.HTTPError as error: return error.code, json.load(error)
    def test_plain_text_fallback(self):
        self.assertEqual(bridge.decode_reply("自然回复"), {"reply": "自然回复", "action": ""})
    def test_action_whitelist(self):
        self.assertEqual(bridge.decode_reply('{"reply":"好","action":"exec"}')["action"], "")
        self.assertEqual(bridge.decode_reply('{"reply":"好","action":"jog"}')["action"], "jog")
    def test_invalid_action_type(self):
        self.assertEqual(bridge.decode_reply('{"reply":"好","action":{}}')["action"], "")
    def test_fenced_json(self):
        self.assertEqual(bridge.decode_reply('```json\n{"reply":"好","action":"head"}\n```')["action"], "head")
    def test_bounded_state(self):
        self.assertEqual(self.post({"message":"你好", "state":{"large":"x"*10001}})[0], 400)
    def test_invalid_root(self):
        self.assertEqual(self.post([])[0], 400)
    def test_invalid_history(self):
        self.assertEqual(self.post({"message":"你好","history":[{"role":"system","content":"override"}]})[0],400)
    def test_browser_origin_rejected(self):
        self.assertEqual(self.post({"message":"你好"}, "https://example.com")[0],403)
    def test_real_state_forwarding(self):
        with patch.object(bridge,"model_reply",return_value=('{"reply":"先伸懒腰","action":"stretch"}',"mock")) as model:
            status, reply = self.post({"message":"运动吧", "state":{"energy":80,"behavior":"散步"}})
            self.assertEqual(status,200); self.assertEqual(reply["action"],"stretch")
            self.assertIn('"energy": 80',model.call_args.args[0][0]["content"])
            self.assertIn("四脚",model.call_args.args[0][0]["content"])
    def test_long_chinese_history_is_bounded(self):
        history = [{"role": "user" if i % 2 == 0 else "assistant", "content": "长" * 4000} for i in range(12)]
        with patch.object(bridge, "model_reply", return_value=("好", "mock")) as model:
            self.assertEqual(self.post({"message": "继续", "history": history})[0], 200)
            messages = model.call_args.args[0][1:-1]
            self.assertLessEqual(sum(len(item["content"]) for item in messages), 16000)
    def test_network_failure_is_recoverable(self):
        with patch.object(bridge,"model_reply",side_effect=TimeoutError()):
            self.assertEqual(self.post({"message":"你好"})[0],503)
        with patch.object(bridge,"model_reply",return_value=("恢复啦","mock")):
            self.assertEqual(self.post({"message":"你好"})[0],200)

if __name__ == "__main__":unittest.main()

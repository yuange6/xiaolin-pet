"""Memory-free DeepSeek bridge for the Godot desktop pet.

No chat or key is saved by this process. The key is supplied by the user via
DEEPSEEK_API_KEY, never bundled with a public release.
"""
import json
import os
import getpass
import subprocess
import sys
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HOST = "127.0.0.1"
PORT = 8766
KEY_PATH = Path(os.environ.get("LOCALAPPDATA", str(Path.home()))) / "XiaolinPet" / "deepseek-key.dpapi"
LEGACY_KEY_PATH = KEY_PATH.parent.parent / "Xiaolin" / "deepseek-key.dpapi"
KEY_CACHE = None
PERSONA = (
    "你是小凛，银白狐耳少女桌宠。聪明、好奇、自然，技术问题认真分析。"
    "不编造事实，不盲目附和。你可以协助规划、分析和起草，但不能声称已执行操作。"
)


def model_reply(messages):
    key = load_key()
    if not key:
        raise ValueError("未配置 DeepSeek API Key；基础对话仍可离线使用")
    body = json.dumps({"model": os.environ.get("DEEPSEEK_MODEL", "deepseek-chat"),
                       "messages": messages, "stream": False}, ensure_ascii=False).encode()
    request = urllib.request.Request(
        "https://api.deepseek.com/chat/completions", body,
        {"Content-Type": "application/json", "Authorization": "Bearer " + key})
    with urllib.request.urlopen(request, timeout=60) as response:
        data = json.load(response)
    return data["choices"][0]["message"]["content"], "DeepSeek"


def _protect(script, variable, value):
    env = os.environ.copy()
    env[variable] = value
    # Use the inbox Windows PowerShell modules. A developer's PSModulePath may
    # point at PowerShell 7 modules that Windows PowerShell cannot load.
    env.pop("PSMODULEPATH", None)
    env["PSModulePath"] = str(Path(os.environ.get("SystemRoot", "C:/Windows")) /
                               "System32" / "WindowsPowerShell" / "v1.0" / "Modules")
    result = subprocess.run(["powershell.exe", "-NoProfile", "-NonInteractive", "-Command", script],
                            env=env, capture_output=True, timeout=15,
                            creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
    if result.returncode:
        raise RuntimeError("Windows 用户密钥保护失败")
    return result.stdout.decode("utf-8").strip()


def save_key(key):
    if not key.strip():
        raise ValueError("API Key 不能为空")
    encrypted = _protect("$s=ConvertTo-SecureString $env:XIAOLIN_SECRET -AsPlainText -Force; "
                         "[Console]::Write(($s | ConvertFrom-SecureString))", "XIAOLIN_SECRET", key.strip())
    KEY_PATH.parent.mkdir(parents=True, exist_ok=True)
    KEY_PATH.write_text(encrypted, encoding="utf-8")


def load_key():
    global KEY_CACHE
    override = os.environ.get("DEEPSEEK_API_KEY", "").strip()
    if override:
        return override
    if KEY_CACHE is not None:
        return KEY_CACHE
    path = KEY_PATH if KEY_PATH.exists() else LEGACY_KEY_PATH
    if not path.exists():
        return ""
    encrypted = path.read_text(encoding="utf-8")
    KEY_CACHE = _protect("$s=ConvertTo-SecureString $env:XIAOLIN_PROTECTED; "
                         "$p=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($s); "
                         "try {[Console]::Write([Runtime.InteropServices.Marshal]::PtrToStringBSTR($p))} "
                         "finally {[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($p)}",
                         "XIAOLIN_PROTECTED", encrypted)
    return KEY_CACHE


class Handler(BaseHTTPRequestHandler):
    def log_message(self, _format, *_args):
        pass  # Avoid logging prompts or credentials.

    def send_json(self, status, data):
        body = json.dumps(data, ensure_ascii=False).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/status":
            try:
                configured = bool(load_key())
            except (OSError, RuntimeError):
                configured = False
            return self.send_json(200, {"model": "DeepSeek 已配置" if configured else "DeepSeek 未配置；基础对话可用"})
        return self.send_json(404, {"error": "接口不存在"})

    def do_POST(self):
        if self.path != "/chat":
            return self.send_json(404, {"error": "接口不存在"})
        try:
            size = int(self.headers.get("Content-Length", "0"))
            if not 0 < size <= 25000:
                raise ValueError("请求大小不合法")
            data = json.loads(self.rfile.read(size))
            message = data.get("message", "")
            history = data.get("history", [])
            if not isinstance(message, str) or not message.strip() or len(message) > 4000:
                raise ValueError("消息不能为空，且不能超过 4000 字")
            if not isinstance(history, list) or len(history) > 12:
                raise ValueError("会话上下文过长")
            clean = []
            for item in history:
                if not isinstance(item, dict) or item.get("role") not in ("user", "assistant"):
                    raise ValueError("会话格式不合法")
                content = item.get("content")
                if not isinstance(content, str) or len(content) > 4000:
                    raise ValueError("会话内容过长")
                clean.append({"role": item["role"], "content": content})
            reply, provider = model_reply([{"role": "system", "content": PERSONA}, *clean,
                                           {"role": "user", "content": message}])
            return self.send_json(200, {"reply": reply, "provider": provider})
        except (ValueError, TypeError, json.JSONDecodeError) as exc:
            return self.send_json(400, {"error": str(exc)})
        except (urllib.error.URLError, KeyError, IndexError, TimeoutError, RuntimeError, OSError) as exc:
            return self.send_json(503, {"error": "模型不可用：" + type(exc).__name__})


def main():
    if "--setup" in sys.argv:
        key = getpass.getpass("请输入你自己的 DeepSeek API Key（输入时不显示）：") if sys.stdin.isatty() else sys.stdin.readline().strip()
        save_key(key)
        print("密钥已用 Windows 当前用户加密保存。", flush=True)
        return
    if "--clear-key" in sys.argv:
        KEY_PATH.unlink(missing_ok=True)
        print("已删除本机 DeepSeek Key。", flush=True)
        return
    server = ThreadingHTTPServer((HOST, PORT), Handler)
    print(f"小凛聊天桥接已启动：http://{HOST}:{PORT}", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    main()

"""Qwen lab: try and call Qwen3-TTS 1.7B and Qwen3 0.6B on this Mac from a web page or curl. Nothing goes online.
GET / is the page. POST /speak takes JSON {text, language, voice, seed, temperature, format} and streams
24 kHz 16-bit mono PCM while it is being made, or returns one WAV with "format": "wav".
POST /chat takes JSON {messages, temperature, think, max_tokens, format} and streams JSON lines, or one with "format": "json"."""
import io, json, os, queue, subprocess, sys, threading, time, wave, webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.request import urlopen
here = Path(__file__).resolve().parent
sys.path.insert(0, str(here.parent))
from akane_voice import VOICES  # Also keeps the libraries offline.

PORT = int(os.environ.get("LAB_PORT", 8017))
IDLE = 1800  # Seconds without a request before it quits and gives about 3.4 GB back.
RATE = 24000
LANGUAGES = ["Chinese", "English", "Japanese", "Korean", "German", "French", "Russian", "Portuguese", "Spanish", "Italian"]
jobs, ready, last = queue.Queue(), threading.Event(), time.time()
folder = Path.home() / "Library/Application Support/M-01"
can_chat = (folder / "mlx-env/bin/python").exists() and (folder / "Qwen3-0.6B-4bit/model.safetensors").exists()
chat, chatting = None, threading.Lock()


class Bad(Exception):
    pass


def number(body, key, default, low, high, kind=(int, float)):
    value = body.get(key, default)
    if isinstance(value, bool) or not isinstance(value, kind) or not low <= value <= high:
        raise Bad(f"{key} 要是 {low} 到 {high} 的數字")
    return value


def check_chat(body):
    if not isinstance(body, dict):
        raise Bad("內容要是 JSON 物件")
    talk, think = body.get("messages"), body.get("think", False)
    if not isinstance(talk, list) or not 1 <= len(talk) <= 60 or not all(
            isinstance(m, dict) and m.get("role") in ("system", "user", "assistant") and isinstance(m.get("content"), str) for m in talk):
        raise Bad('messages 要是 1 到 60 則 {"role": "system、user 或 assistant", "content": "文字"}')
    if talk[-1]["role"] != "user" or not talk[-1]["content"].strip() or sum(len(m["content"]) for m in talk) > 16000:
        raise Bad("最後一則要是 user 的文字，全部加起來最多 16000 個字")
    if not isinstance(think, bool) or body.get("format", "stream") not in ("stream", "json"):
        raise Bad("think 要是 true 或 false，format 要是 stream 或 json")
    return {"messages": [{"role": m["role"], "content": m["content"]} for m in talk], "think": think, "format": body.get("format", "stream"),
            "temperature": number(body, "temperature", .7, 0, 1.5), "max_tokens": number(body, "max_tokens", 1024, 1, 4096, int)}


def check(body):
    """Everything from outside is checked here; raises Bad with a message for the person."""
    if not isinstance(body, dict):
        raise Bad("內容要是 JSON 物件")
    job = {"language": body.get("language", "Chinese"), "format": body.get("format", "pcm")}
    if job["language"] not in LANGUAGES:
        raise Bad("language 要是其中之一：" + ", ".join(LANGUAGES))
    if job["format"] not in ("pcm", "wav"):
        raise Bad("format 要是 pcm 或 wav")
    look, seed, _ = VOICES.get(job["language"], VOICES["English"])
    for key, default, most in (("text", "", 1000), ("voice", look, 600)):
        value = body.get(key, default)
        if not isinstance(value, str) or not value.strip() or len(value) > most:
            raise Bad(f"{key} 要是 1 到 {most} 個字的文字")
        job[key] = value.strip()
    job["seed"] = number(body, "seed", seed, 0, 2**31 - 1, int)
    job["temperature"] = number(body, "temperature", .9, .1, 1.5)
    # The model sometimes never stops; this is well above what the text can need.
    job["limit"] = round(min(300, sum(.45 if ord(c) > 0x2E80 else .2 for c in job["text"]) + 3), 1)
    return job


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *_):
        pass  # What is said stays out of the terminal.

    def reply(self, code, data, kind="application/json; charset=utf-8", **more):
        if not isinstance(data, bytes):
            data = json.dumps(data, ensure_ascii=False).encode()
        self.send_response(code)
        for k, v in {"Content-Type": kind, "Content-Length": len(data), "Cache-Control": "no-store", **more}.items():
            self.send_header(k.replace("_", "-"), str(v))
        self.end_headers()
        self.wfile.write(data)

    def ours(self):
        # A web site pointing its own name at this Mac would arrive under that name.
        if self.headers.get("Host") in (f"127.0.0.1:{PORT}", f"localhost:{PORT}"):
            return True
        self.close_connection = True
        self.reply(403, {"error": "只接受這台 Mac 的要求"})

    def do_GET(self):
        if not self.ours():
            return
        if self.path == "/":
            self.reply(200, (here / "index.html").read_bytes(), "text/html; charset=utf-8")
        elif self.path == "/state":
            self.reply(200, {"lab": True, "ready": ready.is_set(), "chat": can_chat, "languages": LANGUAGES,
                             "akane": {k: {"voice": v[0], "seed": v[1]} for k, v in VOICES.items()}})
        else:
            self.reply(404, {"error": "沒有這個頁面"})

    def do_POST(self):
        global last
        last = time.time()
        if not self.ours():
            return
        # Other sites can post plain forms here without asking, but not JSON.
        size = self.headers.get("Content-Length", "")
        if self.headers.get("Content-Type", "").split(";")[0] != "application/json" or not size.isdigit() or int(size) > 100000:
            self.close_connection = True
            return self.reply(415, {"error": "要用 application/json，最多 100000 位元組"})
        raw = self.rfile.read(int(size))
        if self.path == "/quit":
            self.reply(200, {})
            return jobs.put(None)
        if self.path not in ("/speak", "/chat"):
            return self.reply(404, {"error": "沒有這個功能"})
        try:
            job = (check if self.path == "/speak" else check_chat)(json.loads(raw))
        except (Bad, ValueError) as e:
            return self.reply(400, {"error": str(e) if isinstance(e, Bad) else "看不懂這段 JSON"})
        if self.path == "/chat":
            return self.chat(job)
        job["out"], job["gone"] = queue.Queue(), threading.Event()
        jobs.put(job)
        try:
            self.answer(job)
        except OSError:
            self.close_connection = True
        finally:
            job["gone"].set()  # Stops the model when the listener has left.

    def stream(self, kind, **more):
        self.send_response(200)
        for k, v in {"Content-Type": kind, "Cache-Control": "no-store", "Transfer-Encoding": "chunked", **more}.items():
            self.send_header(k.replace("_", "-"), str(v))
        self.end_headers()

    def part(self, data):
        self.wfile.write(b"%x\r\n%s\r\n" % (len(data), data))
        self.wfile.flush()

    def chat(self, job):
        global chat
        if not can_chat:
            return self.reply(503, {"error": "這台 Mac 還沒安裝 Qwen3 0.6B，安裝方式在 README"})
        with chatting:  # One answer at a time.
            text, finished, live = "", False, job["format"] == "stream"
            try:
                if chat is None or chat.poll() is not None:
                    chat = subprocess.Popen([folder / "mlx-env/bin/python", "-I", here / "chat.py"], stdin=subprocess.PIPE,
                                            stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
                if live:
                    self.stream("application/x-ndjson; charset=utf-8")
                chat.stdin.write(json.dumps(job).encode() + b"\n")
                chat.stdin.flush()
                while not finished:
                    line = chat.stdout.readline()
                    row = json.loads(line) if line else {"error": "聊天模型意外結束"}
                    finished = "text" not in row
                    text += row.get("text", "")
                    if live:
                        self.part(json.dumps(row, ensure_ascii=False).encode() + b"\n")
                if live:
                    self.wfile.write(b"0\r\n\r\n")
                else:
                    self.reply(500 if "error" in row else 200, row if "error" in row else {"text": text, **row["done"]})
            except OSError:
                self.close_connection = True
            finally:
                if not finished and chat:
                    chat.kill()  # The reader left mid-answer; loading again takes about a second.
                    chat.wait()

    def answer(self, job):
        parts = iter(job["out"].get, None)
        if job["format"] == "wav":
            sound = list(parts)
            if not sound or sound[-1] is False:
                return self.reply(500, {"error": "這次沒有產生出聲音"})
            data = io.BytesIO()
            with wave.open(data, "wb") as w:
                w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
                w.writeframes(b"".join(sound))
            return self.reply(200, data.getvalue(), "audio/wav", X_Limit=job["limit"])
        self.stream("application/octet-stream", X_Sample_Rate=RATE, X_Limit=job["limit"])
        for part in parts:
            if part is False:
                self.close_connection = True  # No closing chunk: the page sees a broken answer, not a short one.
                return
            self.part(part)
        self.wfile.write(b"0\r\n\r\n")


def speak(model, np, mx, job):
    mx.random.seed(job["seed"])
    for r in model.generate_voice_design(text=job["text"], language=job["language"], instruct=job["voice"], stream=True,
                                         streaming_interval=.4, temperature=job["temperature"], max_tokens=int(job["limit"] * 12.5)):
        if job["gone"].is_set():
            return
        sound = np.array(r.audio, dtype=np.float32).reshape(-1)
        if len(sound):
            job["out"].put((sound.clip(-1, 1) * 32767).astype("<i2").tobytes())


def main():
    url = f"http://127.0.0.1:{PORT}/"
    show = "LAB_QUIET" not in os.environ
    try:
        server = ThreadingHTTPServer(("127.0.0.1", PORT), Handler)
    except OSError:
        try:
            running = json.load(urlopen(url + "state", timeout=3)).get("lab")
        except Exception:
            running = False
        if not running:
            sys.exit(f"連接埠 {PORT} 被其他程式使用。可以改用：LAB_PORT=8018")
        print("Qwen 實驗室已經開著：" + url, file=sys.stderr)
        return webbrowser.open(url) if show else None
    server.daemon_threads = True
    threading.Thread(target=server.serve_forever, daemon=True).start()
    print(f"Qwen 實驗室：{url}\n關閉這個視窗就會結束，閒置 30 分鐘也會自動結束。", file=sys.stderr)
    if show:
        webbrowser.open(url)
    import mlx.core as mx, numpy as np
    from mlx_audio.tts.utils import load_model
    model = load_model(str(Path.home() / "Library/Application Support/M-01/voice/Qwen3-TTS-VoiceDesign-4bit"))
    ready.set()
    # One at a time, on the thread that loaded the model.
    while True:
        try:
            job = jobs.get(timeout=60)
        except queue.Empty:
            if time.time() - last > IDLE:
                return
            continue
        if job is None:
            return
        try:
            speak(model, np, mx, job)
        except Exception as e:
            print("產生失敗：", type(e).__name__, e, file=sys.stderr)
            job["out"].put(False)
        job["out"].put(None)
        mx.clear_cache()


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        pass

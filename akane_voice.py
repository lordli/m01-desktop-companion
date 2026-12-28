"""Akane's own voice. Reads one JSON request per line, answers with id + size + a WAV, quits when idle.
Text stays off argv and the filesystem, and nothing here goes online."""
import io, json, os, queue, struct, sys, threading, wave
from pathlib import Path
os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", TOKENIZERS_PARALLELISM="false")
out = os.fdopen(os.dup(1), "wb")
os.dup2(2, 1)  # The libraries print; only audio may reach the app.

LOOK = "26歲成年女性，{}咬字清晰，不裝可愛，不是小女孩的聲音。音色中音、明亮俐落，傲嬌，嘴上不耐煩但藏著關心，語氣有起伏。"
# language: (description, seed, seconds a character may take before the take counts as runaway)
VOICES = {
    "Chinese": ("26歲成年女性，台灣國語口音，咬字清晰，不裝可愛，不是小女孩的聲音。音色中音、明亮俐落，傲嬌，嘴上不耐煩但藏著關心，語氣有起伏。", 7, .45),
    "Japanese": ("母語是日語，標準東京腔。" + LOOK.format(""), 8, .30),
    "English": (LOOK.format("英語流利自然，"), 7, .13),
    "Korean": ("母語是韓語，標準首爾腔。" + LOOK.format(""), 7, .35),
}
IDLE = float(os.environ.get("AKANE_IDLE", 90))
inbox, latest = queue.Queue(), 0


def listen():
    global latest
    for line in sys.stdin:
        job = json.loads(line)
        latest = job["id"]
        inbox.put(job)
    os._exit(0)  # The app is gone.


def take(model, np, mx, job):
    look, seed, pace = VOICES[job["language"]]
    limit = len(job["text"]) * pace + 3
    for attempt in range(3):
        mx.random.seed(seed + attempt)
        parts, length = [], 0
        for r in model.generate_voice_design(text=job["text"], language=job["language"], instruct=look, stream=True,
                                             streaming_interval=.5, max_tokens=int(limit * 12.5)):
            if job["id"] != latest:
                return b""
            parts.append(np.array(r.audio, dtype=np.float32).reshape(-1))
            length += len(parts[-1])
        if 0 < length / model.sample_rate < limit - .3:
            break
        print("runaway", attempt, file=sys.stderr)
    else:
        return b""
    sound = np.concatenate(parts)
    sound *= .8 / max(.05, float(abs(sound).max()))
    data = io.BytesIO()
    with wave.open(data, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(model.sample_rate)
        w.writeframes((sound * 32767).astype("<i2").tobytes())
    return data.getvalue()


def main():
    threading.Thread(target=listen, daemon=True).start()
    import mlx.core as mx, numpy as np
    from mlx_audio.tts.utils import load_model
    model = load_model(str(Path.home() / "Library/Application Support/M-01/voice/Qwen3-TTS-VoiceDesign-4bit"))
    while True:
        try:
            job = inbox.get(timeout=IDLE)
        except queue.Empty:
            os._exit(0)  # Gives about 3 GB back.
        sound = take(model, np, mx, job) if job["id"] == latest else b""
        mx.clear_cache()
        out.write(struct.pack("<II", job["id"], len(sound)) + sound)
        out.flush()


if __name__ == "__main__":
    main()

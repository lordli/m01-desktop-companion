"""The chat half of the lab, run by M-01's own mlx-lm environment. One JSON request per line in;
{"text"} lines while it writes, then one {"done"} or {"error"} line. Ends when the lab does."""
import json, os, sys, time
from pathlib import Path
os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", TOKENIZERS_PARALLELISM="false")
out = os.fdopen(os.dup(1), "w", encoding="utf-8")
os.dup2(2, 1)  # The libraries print; only answers may reach the lab.
from mlx_lm import load, stream_generate
from mlx_lm.sample_utils import make_sampler


def say(row):
    out.write(json.dumps(row, ensure_ascii=False) + "\n")
    out.flush()


model, tokenizer = load(str(Path.home() / "Library/Application Support/M-01/Qwen3-0.6B-4bit"))
for line in sys.stdin:
    job = json.loads(line)
    try:
        prompt = tokenizer.apply_chat_template(job["messages"], add_generation_prompt=True, enable_thinking=job["think"])
        # Top-p and top-k are the ones Qwen recommends for each mode.
        sampler = make_sampler(temp=job["temperature"], top_p=.95 if job["think"] else .8, top_k=20)
        began, r = time.time(), None
        for r in stream_generate(model, tokenizer, prompt, max_tokens=job["max_tokens"], sampler=sampler):
            if r.text:
                say({"text": r.text})
        say({"done": {"prompt_tokens": r.prompt_tokens, "tokens": r.generation_tokens, "tokens_per_second": round(r.generation_tps, 1),
                      "seconds": round(time.time() - began, 2), "cut": r.finish_reason == "length"}})
    except Exception as e:
        print(type(e).__name__, e, file=sys.stderr)
        say({"error": "模型沒有完成這次回答"})

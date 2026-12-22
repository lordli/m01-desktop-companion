"""One offline generation. Input stays off argv and the filesystem."""
import os, sys
from pathlib import Path
os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", TOKENIZERS_PARALLELISM="false")
from mlx_lm import load, generate
from mlx_lm.sample_utils import make_sampler

root = Path.home() / "Library/Application Support/M-01"
model, tokenizer = load(str(root / "Qwen3-0.6B-4bit"))
system, text = sys.stdin.read().split("\n", 1)
prompt = tokenizer.apply_chat_template(
    [{"role":"system", "content":system}, {"role":"user", "content":text}],
    add_generation_prompt=True, enable_thinking=False)
sampler = make_sampler(temp=0.65, top_p=0.9) if "碎念" in system else make_sampler(temp=0)
print(generate(model, tokenizer, prompt=prompt, sampler=sampler, max_tokens=80, verbose=False).strip())

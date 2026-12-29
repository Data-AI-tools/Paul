"""Writes a tiny GGUF model with random weights, for the tests.

It answers nonsense, but it loads and reads like a real one.
Usage: python3 tests/tiny_model.py <file.gguf>
"""
import pathlib
import random
import struct
import sys

WIDTH, HEADS, HEAD, FEED, LAYERS = 32, 4, 8, 64, 2
# What Paul tells his model, so that it reads it in few pieces.
SAMPLE = " ".join(" ".join(p.read_text().split()) for p in sorted((pathlib.Path(__file__).parent.parent / "src/thinking").glob("*.txt")))


def text(s):
    b = s.encode()
    return struct.pack("<Q", len(b)) + b


def value(v):
    if isinstance(v, bool):
        return struct.pack("<I?", 7, v)
    if isinstance(v, int):
        return struct.pack("<II", 4, v)
    if isinstance(v, float):
        return struct.pack("<If", 6, v)
    if isinstance(v, str):
        return struct.pack("<I", 8) + text(v)
    kind = 8 if isinstance(v[0], str) else 6 if isinstance(v[0], float) else 5
    body = b"".join(text(x) if kind == 8 else struct.pack("<f" if kind == 6 else "<i", x) for x in v)
    return struct.pack("<IIQ", 9, kind, len(v)) + body


def vocabulary():
    special = ["<unk>", "<s>", "</s>"] + [f"<0x{b:02X}>" for b in range(256)] + ["<|im_start|>", "<|im_end|>"]
    plain = SAMPLE.replace(" ", "▁")
    pairs = sorted({plain[i:i + 2] for i in range(len(plain) - 1)})
    pairs += sorted({plain[i:i + 4] for i in range(len(plain) - 3)})
    letters = sorted(set("▁" + plain + "ABCDEFGHIJKLMNOPQRSTUVWXYZ"))
    kinds = [2, 3, 3] + [6] * 256 + [3, 3] + [1] * (len(letters) + len(pairs))
    scores = [0.0] * len(special) + [-10.0] * len(letters) + [-float(i + 1) / 100 for i in range(len(pairs))]
    return special + letters + pairs, kinds, scores


def shapes(words):
    yield "token_embd.weight", (WIDTH, words)
    yield "output_norm.weight", (WIDTH,)
    yield "output.weight", (WIDTH, words)
    for i in range(LAYERS):
        parts = dict(attn_norm=(WIDTH,), ffn_norm=(WIDTH,), attn_q=(WIDTH, WIDTH), attn_k=(WIDTH, WIDTH // 2),
                     attn_v=(WIDTH, WIDTH // 2), attn_output=(WIDTH, WIDTH), attn_q_norm=(HEAD,), attn_k_norm=(HEAD,),
                     ffn_gate=(WIDTH, FEED), ffn_up=(WIDTH, FEED), ffn_down=(FEED, WIDTH))
        for name, shape in parts.items():
            yield f"blk.{i}.{name}.weight", shape


def write(path):
    random.seed(7)
    tokens, kinds, scores = vocabulary()
    facts = {
        "general.architecture": "qwen3", "qwen3.context_length": 4096, "qwen3.embedding_length": WIDTH,
        "qwen3.block_count": LAYERS, "qwen3.feed_forward_length": FEED, "qwen3.attention.head_count": HEADS,
        "qwen3.attention.head_count_kv": HEADS // 2, "qwen3.attention.key_length": HEAD,
        "qwen3.attention.value_length": HEAD, "qwen3.attention.layer_norm_rms_epsilon": 1e-6,
        "qwen3.rope.freq_base": 10000.0, "tokenizer.ggml.model": "llama", "tokenizer.ggml.tokens": tokens,
        "tokenizer.ggml.scores": scores, "tokenizer.ggml.token_type": kinds, "tokenizer.ggml.bos_token_id": 1,
        "tokenizer.ggml.eos_token_id": tokens.index("<|im_end|>"), "tokenizer.ggml.add_bos_token": False,
    }
    table, data = b"", b""
    tensors = list(shapes(len(tokens)))
    for name, shape in tensors:
        count = 1
        for side in shape:
            count *= side
        table += text(name) + struct.pack(f"<I{len(shape)}QIQ", len(shape), *shape, 0, len(data))
        numbers = [1.0] * count if "norm" in name else [random.gauss(0, 0.2) for _ in range(count)]
        data += struct.pack(f"<{count}f", *numbers)
        data += bytes(-len(data) % 32)
    head = b"GGUF" + struct.pack("<IQQ", 3, len(tensors), len(facts))
    head += b"".join(text(k) + value(v) for k, v in facts.items()) + table
    with open(path, "wb") as f:
        f.write(head + bytes(-len(head) % 32) + data)


write(sys.argv[1])

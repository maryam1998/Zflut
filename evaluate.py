"""Compare published vs compressed model on testset/. Writes results.tsv and prints a summary."""
import collections, json, pathlib, sys, time
import numpy as np
from common import read_wav, score

def greedy(dec, hidden, prompt, eos, suppress, begin_suppress, max_len=448):
    inputs = {i.name: i for i in dec.get_inputs()}
    names = [o.name for o in dec.get_outputs()]
    past = {}
    for n, i in inputs.items():
        if n.startswith("past_key_values"):
            past[n] = np.zeros((1, i.shape[1] if isinstance(i.shape[1], int) else 6, 0,
                                i.shape[3] if isinstance(i.shape[3], int) else 64), np.float32)
    tokens, feed, cached = list(prompt), list(prompt), False
    while len(tokens) < max_len:
        f = {"input_ids": np.array([feed], np.int64), "encoder_hidden_states": hidden, **past}
        if "use_cache_branch" in inputs:
            f["use_cache_branch"] = np.array([cached])
        out = dict(zip(names, dec.run(None, f)))
        logits = out["logits"][0, -1].copy()
        logits[suppress] = -np.inf
        if len(tokens) == len(prompt):
            logits[begin_suppress] = -np.inf
        nxt = int(logits.argmax())
        if nxt == eos:
            break
        for n in past:
            # the cached branch returns dummy cross-attention tensors: keep the first ones
            if not (cached and ".encoder." in n):
                past[n] = out[n.replace("past_key_values", "present")]
        tokens.append(nxt); feed, cached = [nxt], True
    return tokens[len(prompt):]

def main():
    import onnxruntime as ort
    from transformers import WhisperFeatureExtractor, WhisperTokenizerFast
    m = pathlib.Path("model"); ts = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "testset")
    fe = WhisperFeatureExtractor.from_pretrained(m)
    tok = WhisperTokenizerFast.from_pretrained(m)
    gc = json.loads((m / "generation_config.json").read_text())
    # the model was trained with <|en|> as the placeholder for Sorani
    prompt = tok.convert_tokens_to_ids(["<|startoftranscript|>", "<|en|>", "<|transcribe|>", "<|notimestamps|>"])
    eos = tok.convert_tokens_to_ids("<|endoftext|>")
    rows = [l.split("\t", 3) for l in (ts / "manifest.tsv").read_text(encoding="utf-8").splitlines()]
    opt = ort.SessionOptions(); opt.intra_op_num_threads = 4
    load = lambda f: ort.InferenceSession(str(m / "onnx" / f), opt, providers=["CPUExecutionProvider"])
    dec = load("decoder_model_merged_quantized.onnx")
    hyps, report = {}, []
    for label, enc_file in [("published", "encoder_model.onnx"), ("int8", "encoder_model_int8.onnx")]:
        enc = load(enc_file); spent = audio = 0; hyps[label] = []
        for name, *_ in rows:
            x = read_wav(ts / name)
            t0 = time.perf_counter()
            mel = fe(x, sampling_rate=16000, return_tensors="np")["input_features"].astype(np.float32)
            hidden = enc.run(None, {enc.get_inputs()[0].name: mel})[0]
            ids = greedy(dec, hidden, prompt, eos, gc.get("suppress_tokens", []), gc.get("begin_suppress_tokens", []))
            spent += time.perf_counter() - t0; audio += len(x) / 16000
            hyps[label].append(tok.decode(ids, skip_special_tokens=True).strip())
        wer, cer, cer_ns = score([(r[3], h) for r, h in zip(rows, hyps[label])])
        report.append(f"{label:10s} WER {wer:5.1f}%  CER {cer:5.1f}%  CER(no spaces) {cer_ns:5.1f}%  PC RTF {spent / audio:.2f}")
        groups = collections.defaultdict(list)
        for r, h in zip(rows, hyps[label]):
            groups[r[1]].append((r[3], h)); groups["gender=" + r[2]].append((r[3], h))
        for g, p in sorted(groups.items()):
            report.append(f"    {g:28s} n={len(p):3d}  CER {score(p)[1]:5.1f}%")
    with open("results.tsv", "w", encoding="utf-8") as f:
        f.write("file\tspeaker\treference\tpublished\tint8\n")
        for i, r in enumerate(rows):
            f.write(f"{r[0]}\t{r[1]}\t{r[3]}\t{hyps['published'][i]}\t{hyps['int8'][i]}\n")
    pathlib.Path("summary.txt").write_text("\n".join(report), encoding="utf-8")
    print("\n".join(report))

if __name__ == "__main__":
    main()

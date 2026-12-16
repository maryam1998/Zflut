"""Pick N sentences from many speakers of Common Voice ckb (CC0) -> testset/*.wav + manifest.tsv"""
import argparse, collections, csv, pathlib, random, subprocess, sys

ap = argparse.ArgumentParser()
ap.add_argument("cv_dir", help="folder with validated.tsv and clips/")
ap.add_argument("--n", type=int, default=100)
ap.add_argument("--per-speaker", type=int, default=5)
ap.add_argument("--out", default="testset")
a = ap.parse_args()
cv, out = pathlib.Path(a.cv_dir), pathlib.Path(a.out)
out.mkdir(exist_ok=True)
csv.field_size_limit(10**7)
with open(cv / "validated.tsv", encoding="utf-8") as f:
    rows = list(csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE))
random.Random(42).shuffle(rows)
by_spk = collections.defaultdict(list)
for r in rows:
    by_spk[r["client_id"]].append(r)
picked, seen = [], set()
# round-robin so that speakers are spread as widely as possible
for turn in range(a.per_speaker):
    for spk, lst in by_spk.items():
        if len(picked) >= a.n:
            break
        while lst:
            r = lst.pop()
            if r["sentence"] not in seen:
                seen.add(r["sentence"]); picked.append(r); break
ids = {}
with open(out / "manifest.tsv", "w", encoding="utf-8") as f:
    for i, r in enumerate(picked):
        spk = ids.setdefault(r["client_id"], f"spk{len(ids) + 1:02d}")   # no real IDs kept
        name = f"{i:03d}.wav"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(cv / "clips" / r["path"]),
                        "-ar", "16000", "-ac", "1", "-sample_fmt", "s16", str(out / name)], check=True)
        f.write(f"{name}\t{spk}\t{r.get('gender') or '-'}\t{r['sentence']}\n")
print(f"{len(picked)} sentences, {len(ids)} speakers -> {out}")
if len(picked) < 50 or len(ids) < 5:
    sys.exit("WARNING: fewer than 50 sentences or 5 speakers")

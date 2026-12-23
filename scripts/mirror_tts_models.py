#!/usr/bin/env python3
"""مدل‌های TTS را از Hugging Face می‌گیرد و در Release مخزن می‌گذارد (اجرا در GitHub Actions).

فایلی که قبلاً منتشر شده دوباره آپلود نمی‌شود (نسخه ثابت می‌ماند).
"""
import hashlib, json, os, re, subprocess, sys, tempfile, time, urllib.parse, urllib.request

TAG = "tts-models-v1"  # هم‌سان با ModelCatalog.TTS_MIRROR
HF = "https://huggingface.co/"
ESPEAK_REPO = "csukuangfj/vits-piper-en_US-amy-low"

FILES = {
    "csukuangfj2/sherpa-onnx-supertonic-3-tts-int8-2026-05-11": [
        "duration_predictor.int8.onnx", "text_encoder.int8.onnx", "vector_estimator.int8.onnx",
        "vocoder.int8.onnx", "tts.json", "unicode_indexer.bin", "voice.bin"],
    "csukuangfj/kokoro-multi-lang-v1_0": [
        "model.onnx", "voices.bin", "tokens.txt", "lexicon-us-en.txt",
        "lexicon-zh.txt", "date-zh.fst", "number-zh.fst"],
    "MahtaFetrat/Mana-Persian-Piper": ["fa_IR-mana-medium.onnx", "fa_IR-mana-medium.onnx.json"],
    "RevgeAI/vekol-tts-ckb-edge": ["model.onnx", "model.onnx.json"],
}
PIPER = """fa_IR-amir-medium fa_IR-ganji-medium fa_IR-ganji_adabi-medium fa_IR-reza_ibrahim-medium
en_US-lessac-low en_US-amy-low en_US-danny-low en_US-kathleen-low en_GB-alan-low
en_GB-southern_english_female-low de_DE-thorsten-low de_DE-karlsson-low de_DE-kerstin-low
de_DE-ramona-low de_DE-pavoque-low fr_FR-siwis-low fr_FR-gilles-low es_ES-carlfm-x_low
it_IT-riccardo-x_low ar_JO-kareem-low zh_CN-huayan-x_low""".split()
for v in PIPER:
    FILES["csukuangfj/vits-piper-" + v] = [v + ".onnx", "tokens.txt"]
DIRS = [("csukuangfj/kokoro-multi-lang-v1_0", "dict"), (ESPEAK_REPO, "espeak-ng-data")]


def asset_name(path):
    """⚠️ همین قانون در ModelCatalog.assetName هم هست"""
    return "".join(chr(b) if re.match(rb"[A-Za-z0-9.\-]", bytes([b])) else "_%02x" % b
                   for b in path.encode("utf-8"))


def http(url, tries=4):
    for i in range(tries):
        try:
            return urllib.request.urlopen(url, timeout=120)
        except Exception as e:
            if i == tries - 1:
                raise
            print("retry", url, e, flush=True)
            time.sleep(10 * (i + 1))


def gh(*args, check=True):
    return subprocess.run(["gh", *args], check=check, capture_output=True, text=True)


def upload(paths, clobber=False):
    for i in range(0, len(paths), 20):
        batch = paths[i:i + 20]
        for attempt in range(5):
            r = gh("release", "upload", TAG, *batch, "--clobber", check=False)
            if r.returncode == 0:
                break
            print(r.stderr, flush=True)
            time.sleep(60 * (attempt + 1))
        else:
            sys.exit("upload failed")


def tree(repo, rev, sub):
    url = f"{HF}api/models/{repo}/tree/{rev}/{sub}?recursive=true"
    out = []
    while url:
        r = http(url)
        out += [o for o in json.load(r) if o["type"] == "file"]
        m = re.search(r'<([^>]+)>;\s*rel="next"', r.headers.get("Link") or "")
        url = m.group(1) if m else None
    return out


def main():
    if gh("release", "view", TAG, check=False).returncode != 0:
        gh("release", "create", TAG, "--latest=false", "--title", "TTS models v1", "--notes",
           "Unmodified copies of third-party TTS models. Each keeps the license of its source repo "
           "(see VERSIONS.txt). Downloaded by the app; do not delete.")
    repo_name = os.environ["GITHUB_REPOSITORY"]
    rid = gh("api", f"repos/{repo_name}/releases/tags/{TAG}", "--jq", ".id").stdout.strip()
    have = set(gh("api", "--paginate", f"repos/{repo_name}/releases/{rid}/assets",
                  "--jq", ".[].name").stdout.split())
    work = tempfile.mkdtemp()

    def previous(name):
        if name not in have:
            return {}
        gh("release", "download", TAG, "-p", name, "-D", work, "--clobber")
        with open(os.path.join(work, name), encoding="utf-8") as f:
            return dict(line.rstrip("\n").split("  ", 1)[::-1] for line in f if "  " in line)

    sums, versions = previous("SHA256SUMS.txt"), previous("VERSIONS.txt")  # name -> value
    revs = {}

    def rev_of(repo):
        if repo not in revs:
            revs[repo] = versions.get(repo) or json.load(http(f"{HF}api/models/{repo}"))["sha"]
            versions[repo] = revs[repo]
        return revs[repo]

    def mirror(repo, path):
        name = asset_name(f"{repo}/{path}")
        if name in have:
            return
        local = os.path.join(work, name)
        digest = hashlib.sha256()
        with http(f"{HF}{repo}/resolve/{rev_of(repo)}/{urllib.parse.quote(path)}") as r, \
                open(local, "wb") as out:
            while chunk := r.read(1 << 20):
                out.write(chunk)
                digest.update(chunk)
        sums[name] = digest.hexdigest()
        pending.append(local)

    def flush():
        upload(pending)
        for p in pending:
            os.remove(p)
        pending.clear()
        for fname, data in (("SHA256SUMS.txt", sums), ("VERSIONS.txt", versions)):
            p = os.path.join(work, fname)
            with open(p, "w", encoding="utf-8") as f:
                f.writelines(f"{v}  {k}\n" for k, v in sorted(data.items()))
            upload([p])

    pending = []
    for repo, files in FILES.items():
        print("==", repo, flush=True)
        for path in files:
            mirror(repo, path)
        flush()
    for repo, sub in DIRS:
        print("==", repo, sub, flush=True)
        entries = tree(repo, rev_of(repo), sub)
        for i, o in enumerate(entries):
            mirror(repo, o["path"])
            if len(pending) >= 40:
                flush()
                print(i + 1, "/", len(entries), flush=True)
        flush()
        # فهرست آخر از همه: فقط وقتی همه‌ی فایل‌ها منتشر شده‌اند
        listing = os.path.join(work, "list-" + asset_name(f"{repo}/{sub}") + ".json")
        with open(listing, "w", encoding="utf-8") as f:
            json.dump([{"path": o["path"], "size": o.get("size", 0)} for o in entries], f)
        upload([listing])
    print("done")


if __name__ == "__main__":
    main()

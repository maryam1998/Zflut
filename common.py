import re, unicodedata, wave
import numpy as np

def normalize(t):
    """Fair comparison: unify Arabic/Kurdish letter variants, digits, punctuation."""
    t = unicodedata.normalize("NFC", t)
    t = t.replace("ه‌", "ە")               # heh+ZWNJ -> ae
    t = t.translate(str.maketrans("كيى٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹", "کیی01234567890123456789"))
    t = re.sub("[ً-ٟـ‌-‏]", "", t)
    t = "".join(" " if unicodedata.category(c)[0] in "PS" else c for c in t)
    return " ".join(t.split()).lower()

def edits(a, b):
    row = list(range(len(b) + 1))
    for i, x in enumerate(a, 1):
        prev, row[0] = row[0], i
        for j, y in enumerate(b, 1):
            prev, row[j] = row[j], min(row[j] + 1, row[j - 1] + 1, prev + (x != y))
    return row[-1]

def score(pairs):
    """WER, CER, CER-without-spaces (%) over (reference, hypothesis) pairs."""
    out = []
    for split in (str.split, list, lambda s: list(s.replace(" ", ""))):
        e = n = 0
        for r, h in pairs:
            r, h = split(normalize(r)), split(normalize(h))
            e += edits(r, h); n += len(r)
        out.append(100 * e / max(n, 1))
    return out

def read_wav(path):
    with wave.open(str(path)) as w:
        assert (w.getframerate(), w.getnchannels(), w.getsampwidth()) == (16000, 1, 2), f"need 16k mono s16: {path}"
        return np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float32) / 32768

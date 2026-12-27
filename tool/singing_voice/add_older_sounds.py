"""Adds to the singing voice the consonants of the older pronunciation, which
its German speaker does not have, from a Classical Arabic voice.

    add_older_sounds.py MODEL.onnx MODEL.onnx.json VOICE.bin

VOICE.bin is what build_voice.py wrote, or this did before; it is rewritten.
Each sound is taken as what it does to the Arabic speaker's own vowels and put
on the singer's, so that the two are heard as one voice. Arabic has no e or o:
they are given what is halfway between a and i, and between a and u.
"""

import os
import struct
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_voice as bv  # noqa: E402

# As the reader spells them, and in the phonetic alphabet.
OLDER = {"w": "w", "ḥ": "ħ", "ʿ": "ʕ", "ṭ": "tˤ", "ṣ": "sˤ", "q": "q",
         "ḡ": "ɣ", "ḏ": "ð", "ṯ": "θ"}
VOICELESS = {"ḥ", "ṭ", "ṣ", "q", "ṯ"}
BETWEEN = {"e": ("a", "i"), "o": ("a", "u")}
LOUD = {"a": 0, "e": -0.5, "i": -2, "o": -0.5, "u": -2}
BASE = 20 * np.log10(0.2)
WIDTH = bv.BINS + len(bv.BANDS) - 1


def start(model, config):
    bv.IPA.update(OLDER)
    bv.VOICELESS |= VOICELESS
    # Alone, this voice hurries each sound past; among words it does not.
    bv.CARRIER = [("qˈaːla ʔ", " hˈaːðaː."), ("qˈaːla m", " hˈaːðaː.")]
    bv.open_model(model, config)


def stretch(rows, count):
    """[rows] over again in [count] frames."""
    at = np.linspace(0, len(rows) - 1, count)
    low = np.floor(at).astype(int)
    high = np.minimum(low + 1, len(rows) - 1)
    part = (at - low)[:, None]
    return rows[low] * (1 - part) + rows[high] * part


def parts(u):
    """Before, in and after the consonant."""
    rows = np.hstack([np.clip(u["spec"], -100, None), u["band"]])
    return [rows[:u["c0"]], rows[u["c0"]:u["c1"]], rows[u["c1"]:]]


def halfway(a, b):
    out = []
    for x, y in zip(a, b):
        count = round((len(x) + len(y)) / 2)
        out.append((stretch(x, count) + stretch(y, count)) / 2 if count else x)
    return out


def main(model, config, path):
    old = open(path, "rb").read()
    assert old[:4] in (b"HQV1", b"HQV2") and old[4] == bv.BINS
    vowels, consonants = old[6], old[7]
    at = 8 + vowels * WIDTH
    held = np.frombuffer(old[8:at], np.uint8).reshape(vowels, WIDTH)
    held = {v: held[n, :bv.BINS] / 2 - 100 for n, v in enumerate(bv.VOWELS)}
    for _ in range(2 * consonants * vowels):
        at += 3 + old[at] * WIDTH

    # Plain consonants too, to know the speaker's vowels by.
    said = [*OLDER, "b", "d", "s", "l", "n", "k"]
    jobs = [(k, c, v) for k in (0, 1) for c in said for v in "aiu"]
    with ProcessPoolExecutor(12, initializer=start,
                             initargs=(model, config)) as pool:
        units = list(pool.map(bv.unit, jobs, chunksize=3))
    for u in units:
        u["spec"] = u["spec"] - bv.level(bv.outer(u)) + BASE + LOUD[u["v"]]
    # From the speaker's vowels to the singer's, and from mouth to mouth.
    turn = {v: held[v] - np.median(
        [bv.outer(u).mean(0) for u in units
         if u["v"] == v and u["c"] not in OLDER], axis=0) for v in "aiu"}
    # The speakers' mouths differ smoothly; what is left is the vowels'.
    mouth = np.convolve(np.pad(np.mean(list(turn.values()), axis=0), 4, "edge"),
                        np.ones(9) / 9, "valid")
    done = {}
    for u in units:
        if u["c"] not in OLDER:
            continue
        before, itself, after = parts(u)
        n = bv.BINS
        for rows in (before, after):
            rows[:, :n] += turn[u["v"]]
        # The mouth's own difference inside, the vowel's at the edges.
        for i, row in enumerate(itself):
            edge = min(i + 1, len(itself) - i) / 6
            t = min(1, edge)
            row[:n] += mouth * t + turn[u["v"]] * (1 - t)
        done[u["kind"], u["c"], u["v"]] = [before, itself, after]
    for k in (0, 1):
        for c in OLDER:
            for v, (a, b) in BETWEEN.items():
                away = []
                for w in (a, b):
                    x, m, y = (p.copy() for p in done[k, c, w])
                    for rows in (x, y):
                        rows[:, :bv.BINS] += held[v] - held[w]
                    away.append([x, m, y])
                done[k, c, v] = halfway(*away)

    out = bytearray(b"HQV2" + old[4:at] + bytes([len(OLDER)]))
    for k in (0, 1):
        for c in OLDER:
            for v in bv.VOWELS:
                x, m, y = done[k, c, v]
                rows = np.vstack([x, m, y])
                spec = np.clip(np.round((rows[:, :bv.BINS] + 100) * 2), 0, 255)
                band = np.clip(rows[:, bv.BINS:] * 255, 0, 255)
                out += struct.pack("<BBB", len(rows), len(x), len(x) + len(m))
                out += np.hstack([spec, band]).astype(np.uint8).tobytes()
                print(k, c, v, len(x), len(m), len(y),
                      f"{bv.level(m[:, :bv.BINS]):.1f}", file=sys.stderr)
    open(path, "wb").write(out)


if __name__ == "__main__":
    main(*sys.argv[1:])

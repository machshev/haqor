"""Measures the singing voice from a text-to-speech voice: each consonant
between and after each vowel, as spectral frames every 5 ms.

    build_voice.py MODEL.onnx MODEL.onnx.json OUT.bin

See tool/build-singing-voice.sh, which fetches the model and runs this, and
lib/src/singing/singer.dart, which reads the result and sings from it.
"""

import json
import struct
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
import onnx
import onnxruntime as ort
import pyworld as pw

RATE, HOP, STEP = 22050, 256, 0.005
BINS = 44
BANDS = [0, 1000, 3000, 6000, RATE / 2]
MARGIN = 18  # frames of vowel kept on each side
TAKES = 5
CARRIER = [("", "."), ("", ".")]
CONSONANTS = ["'", "b", "v", "g", "d", "h", "z", "kh", "t", "y", "k", "l",
              "m", "n", "s", "p", "f", "ts", "r", "sh"]
IPA = {"'": "ʔ", "g": "ɡ", "kh": "x", "y": "j", "sh": "ʃ", "e": "ɛ"}
VOICELESS = {"kh", "t", "k", "s", "p", "f", "ts", "sh"}
VOWELS = ["a", "e", "i", "o", "u"]
CENTRES = 700 * (10 ** (np.linspace(
    0, 2595 * np.log10(1 + RATE / 2 / 700), BINS) / 2595) - 1)


def open_model(model_path, config_path):
    global session, ids_of
    model = onnx.load(model_path)
    # The length of each sound is worked out inside: ask for it too.
    ceil = next(n for n in model.graph.node if n.op_type == "Ceil")
    model.graph.output.append(onnx.helper.make_tensor_value_info(
        ceil.output[0], onnx.TensorProto.FLOAT, None))
    options = ort.SessionOptions()
    options.intra_op_num_threads = 1
    session = ort.InferenceSession(
        model.SerializeToString(), options, providers=["CPUExecutionProvider"])
    ids_of = json.load(open(config_path))["phoneme_id_map"]


def say(phonemes):
    ids = [*ids_of["^"], *ids_of["_"]]
    for p in phonemes:
        ids += [*ids_of[p], *ids_of["_"]]
    ids += ids_of["$"]
    audio, lengths = session.run(None, {
        "input": np.array([ids], dtype=np.int64),
        "input_lengths": np.array([len(ids)], dtype=np.int64),
        "scales": np.array([0.25, 1.35, 0.0], dtype=np.float32),
    })
    return audio.squeeze().astype(np.float64), lengths.squeeze() * HOP / RATE


def take(kind, c, v):
    """One saying of a consonant, between the words of [CARRIER] if any."""
    consonant, vowel = IPA.get(c, c), IPA.get(v, v)
    text = (f"{vowel}ːˈ{consonant}{vowel}ː." if kind == 0
            else f"ˈ{vowel}ː{consonant}.")
    before, after = CARRIER[kind]
    text = before + text.rstrip(".") + after
    audio, lengths = say(text)
    ends = np.cumsum(lengths)
    # Each phoneme has a blank before and after, shared with its neighbours.
    edge = lambda n: ends[2 * n + 1] - lengths[2 * n + 1] / 2
    at = text.index(consonant, len(before) + 1)
    c0 = round(edge(at) / STEP)
    c1 = round(edge(at + len(consonant)) / STEP)
    f0, t = pw.harvest(audio, RATE, f0_floor=71, f0_ceil=300, frame_period=5)
    f0 = pw.stonemask(audio, f0, t, RATE)
    power = pw.cheaptrick(audio, f0, t, RATE, fft_size=1024)
    noise = pw.d4c(audio, f0, t, RATE, fft_size=1024)
    hz = np.linspace(0, RATE / 2, 513)
    spec = np.array([np.interp(CENTRES, hz, r)
                     for r in 10 * np.log10(power + 1e-12)])
    band = np.array([[np.sqrt((r[(hz >= lo) & (hz <= hi)] ** 2).mean())
                      for lo, hi in zip(BANDS, BANDS[1:])] for r in noise])
    band[f0 == 0] = 1
    if c in VOICELESS:
        band[c0 + 1:c1 - 1] = 1
    lo = max(0, c0 - MARGIN)
    hi = min(len(spec), c1 + (MARGIN if kind == 0 else 6))
    return dict(kind=kind, c=c, v=v, c0=c0 - lo, c1=min(c1, hi) - lo,
                spec=spec[lo:hi], band=band[lo:hi])


LINEAR = np.linspace(0, RATE / 2, 257)


def level(spec):
    """The power of frames, over evenly spaced frequencies."""
    rows = [np.interp(LINEAR, CENTRES, r) for r in np.atleast_2d(spec)]
    return 10 * np.log10((10 ** (np.array(rows) / 10)).mean())


def outer(u):
    """The vowel's frames furthest from the consonant."""
    parts = [u["spec"][:6]] + ([u["spec"][-6:]] if u["kind"] == 0 else [])
    return np.concatenate(parts)


def unit(job):
    """The take nearest to all the others, sound by sound."""
    takes = [take(*job) for _ in range(TAKES)]

    def shape(u):
        s, n = u["spec"], len(u["spec"])
        points = np.concatenate([np.linspace(0, u["c0"], 6),
                                 np.linspace(u["c0"], u["c1"], 8)[1:],
                                 np.linspace(u["c1"], n - 1, 6)[1:]])
        return s[np.clip(points.round().astype(int), 0, n - 1)]

    shapes = [np.clip(shape(u), -80, None) for u in takes]
    far = [sum(np.abs(a - b).mean() for b in shapes) for a in shapes]
    return takes[int(np.argmin(far))]


def main(model, config, out):
    jobs = [(k, c, v) for k in (0, 1) for c in CONSONANTS for v in VOWELS]
    with ProcessPoolExecutor(12, initializer=open_model,
                             initargs=(model, config)) as pool:
        units = list(pool.map(unit, jobs, chunksize=5))
    # Each vowel held: a real one, the nearest to the mean of them all.
    held = {}
    for v in VOWELS:
        those = [u for u in units if u["v"] == v and u["kind"] == 0]
        means = [outer(u).mean(0) for u in those]
        means = [m - level(m) for m in means]
        middle = np.median(means, axis=0)
        best = int(np.argmin([np.abs(m - middle)[:34].mean() for m in means]))
        band = np.median([u["band"][:6].mean(0) for u in those], axis=0)
        held[v] = (means[best], band)
    # Held vowels are as loud as one another but for the close ones.
    loud = {"a": 0, "e": -0.5, "i": -2, "o": -0.5, "u": -2}
    base = 20 * np.log10(0.2)
    pack = lambda s: np.clip(np.round((s + 100) * 2), 0, 255).astype(np.uint8)
    with open(out, "wb") as f:
        f.write(struct.pack("<4sBBBB", b"HQV1", BINS, len(BANDS) - 1,
                            len(VOWELS), len(CONSONANTS)))

        def frames(spec, band):
            rows = np.hstack([pack(spec),
                              np.clip(band * 255, 0, 255).astype(np.uint8)])
            f.write(rows.tobytes())

        for v in VOWELS:
            spec, band = held[v]
            frames((spec + base + loud[v])[None], band[None])
        for u in units:
            gain = base + loud[u["v"]] - level(outer(u))
            f.write(struct.pack("<BBB", len(u["spec"]), u["c0"], u["c1"]))
            frames(u["spec"] + gain, u["band"])
            print(u["kind"], u["c"], u["v"], len(u["spec"]), u["c0"], u["c1"],
                  f"{gain:.1f}", file=sys.stderr)


if __name__ == "__main__":
    main(*sys.argv[1:])

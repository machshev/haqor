"""Run with python3 tool/index_hymns.py BOOK.pdf > assets/green_hymns.json.

Uses Poppler pdftotext on the 781-page music edition. Never write the
extracted pages to an asset. Keep only sorted terms and short openings.
"""
import json
import re
import subprocess
import sys
import unicodedata
from collections import defaultdict

STOP = set("""
a an and as at be but by for from if in into is it its of on or so that
the then this to was we were with all are do hath he her him his i me
my our she thee their them they thou thy us who will ye you your o
""".split())


MUSIC = set("mf mp pp ff dim cresc rit rall poco accel unison organ voices descant verse verses".split())


def terms(text):
    text = unicodedata.normalize("NFKD", text).replace("\u0300", "")
    text = text.lower().replace("’", "'")
    text = re.sub(r"\b([a-z]+)'s\b", r"\1", text)
    text = text.replace("heav'n", "heaven").replace("ev'ry", "every")
    text = text.replace("pow'r", "power").replace("o'er", "over")
    text = text.replace("pray'r", "prayer")
    text = re.sub(r"\bth'(?=[a-z])", "", text)
    return set(re.findall("[a-z]{2,}", text.replace("'", ""))) - STOP - MUSIC


def lyrics(body):
    # Prefer unsyllabified stanzas. A few anthems only have underlaid words.
    start = re.search(r"^\s*1\s+[‘“A-Z]", body, re.M)
    if start:
        body = body[start.start():]
    for line in body.splitlines():
        if not re.search("[a-z]{2}", line) or re.search(
            r"permission|published|reserved|Contents|Psalm \d|=|©|\b(?:18|19|20)\d{2}\b|"
            r"groups?\b|organist|each verse|last verses|following anthem|"
            r"\b(?:music|words):|cop(ycare|yright)|administered|"
            r"\b(?:Unison|Organ|Voices|Tune|Chorus|Refrain)\b", line, re.I
        ):
            continue
        line = re.sub(r"(?:\s+-)+\s+", "", line)
        yield re.sub(r"\s+-\s*|-\s+", "", line)


def build(pages):
    openings = {}
    for line in "\n".join(pages[673:681]).splitlines():
        match = re.fullmatch(r"(.+?)\.{3,}\s*(\d+)\s*", line)
        if match:
            openings[int(match[2])] = match[1].strip()
    bodies = defaultdict(str)
    previous = 0
    for page in pages[19:648]:
        number = int(re.search(r"\d+", page)[0])
        if number - previous not in (0, 1):
            raise ValueError("Unexpected hymn numbering")
        previous = number
        bodies[number] += page.split("Subject to copyright")[0] + "\n"
    if set(openings) != set(bodies) or sorted(bodies) != list(range(1, 439)):
        raise ValueError("Expected all 438 hymns and openings")
    for number in sorted(bodies):
        opening = openings[number]
        preview = re.split(r"(?<=[.!?])", opening, maxsplit=1)[0]
        words = terms(" ".join(lyrics(bodies[number]))) | terms(opening)
        yield [number, preview, sorted(words)]


if __name__ == "__main__":
    raw = subprocess.check_output(["pdftotext", "-layout", sys.argv[1], "-"])
    pages = [""] + unicodedata.normalize("NFKC", raw.decode()).split("\f")
    json.dump({"ignore": sorted(STOP), "hymns": list(build(pages))},
              sys.stdout, ensure_ascii=False, separators=(",", ":"))

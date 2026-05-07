"""
YouTube Transcript Converter -- FastAPI backend.

GET  /                serves the single-page UI (templates/index.html)
POST /api/convert     { "url": "..." } -> markdown transcript + extractive summary
GET  /api/health      basic health check

Run with:  uvicorn app:app --reload --port 8000
"""

from __future__ import annotations

import json
import math
import re
import urllib.parse
import urllib.request
from pathlib import Path

from fastapi import FastAPI, HTTPException
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel
from youtube_transcript_api import YouTubeTranscriptApi
from youtube_transcript_api._errors import (
    NoTranscriptFound,
    TranscriptsDisabled,
    VideoUnavailable,
)


BASE_DIR = Path(__file__).resolve().parent
TEMPLATES_DIR = BASE_DIR / "templates"
STATIC_DIR = BASE_DIR / "static"
STATIC_DIR.mkdir(exist_ok=True)
INDEX_PATH = TEMPLATES_DIR / "index.html"

app = FastAPI(title="YouTube Transcript Converter")
app.mount("/static", StaticFiles(directory=str(STATIC_DIR)), name="static")


# -----------------------------------------------------------------------------
# Models
# -----------------------------------------------------------------------------

class ConvertRequest(BaseModel):
    url: str


class ConvertResponse(BaseModel):
    title: str
    author: str
    video_id: str
    duration_sec: float
    word_count: int
    entry_count: int
    transcript_md: str
    summary_md: str
    ai_text: str


# -----------------------------------------------------------------------------
# URL parsing / metadata
# -----------------------------------------------------------------------------

VIDEO_ID_PATTERNS = [
    re.compile(r"(?:youtube\.com/watch\?(?:[^&]*&)*v=)([A-Za-z0-9_-]{11})"),
    re.compile(r"(?:youtu\.be/)([A-Za-z0-9_-]{11})"),
    re.compile(r"(?:youtube\.com/(?:embed|v|shorts|live)/)([A-Za-z0-9_-]{11})"),
    re.compile(r"(?:youtube\.com/.*[?&]v=)([A-Za-z0-9_-]{11})"),
]


def extract_video_id(url: str) -> str | None:
    if not url:
        return None
    raw = url.strip()
    if re.fullmatch(r"[A-Za-z0-9_-]{11}", raw):
        return raw
    for pat in VIDEO_ID_PATTERNS:
        m = pat.search(raw)
        if m:
            return m.group(1)
    return None


def fetch_metadata(video_id: str) -> tuple[str, str]:
    """Best-effort title + channel name via YouTube's public oEmbed endpoint."""
    try:
        oe_url = (
            "https://www.youtube.com/oembed?url="
            + urllib.parse.quote(f"https://www.youtube.com/watch?v={video_id}", safe="")
            + "&format=json"
        )
        req = urllib.request.Request(oe_url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=8) as r:
            meta = json.loads(r.read())
        return meta.get("title", "Untitled video"), meta.get("author_name", "Unknown channel")
    except Exception:
        return "Untitled video", "Unknown channel"


# -----------------------------------------------------------------------------
# Markdown builders
# -----------------------------------------------------------------------------

def format_timestamp(seconds: float) -> str:
    s = int(seconds)
    h, rem = divmod(s, 3600)
    m, sec = divmod(rem, 60)
    if h:
        return f"{h:02d}:{m:02d}:{sec:02d}"
    return f"{m:02d}:{sec:02d}"


def build_transcript_md(title: str, author: str, video_id: str, entries: list[dict]) -> str:
    lines = [
        f"# {title}",
        "",
        f"**Channel:** {author}  ",
        f"**Video:** https://www.youtube.com/watch?v={video_id}",
        "",
        "## Transcript",
        "",
    ]
    for e in entries:
        text = e["text"].replace("\n", " ").strip()
        if not text:
            continue
        lines.append(f"**[{format_timestamp(e['start'])}]** {text}")
        lines.append("")
    return "\n".join(lines)


_STOPWORDS = set(
    """a an the and or but if while is are was were be been being have has had do does did doing
    of in on at by for to from with as it its this that these those they them their there here
    what who whom whose which when where why how not no nor so than too very can will just
    should now also then over under again into out off up down all any both each few more most
    other some such own same i me my we us our you your he him his she her about would could
    should might may shall must like get got going go went come came see saw say said know knew
    think thought really thing things people one two new way back well even still right yeah
    okay actually pretty kind sort lot lots want wanted need needed make made take took give
    gave find found use used dont doesnt didnt wont wouldnt couldnt shouldnt hasnt havent hadnt
    isnt arent wasnt werent""".split()
)

_WORD_RE = re.compile(r"[a-zA-Z][a-zA-Z'\-]{2,}")


def _words(text: str) -> list[str]:
    return _WORD_RE.findall(text.lower())


def build_ai_text(title: str, author: str, video_id: str, entries: list[dict]) -> str:
    """Plain-text transcript suitable for pasting into an AI as context.

    No timestamps, no Markdown -- just a small header and the full transcript
    grouped into paragraphs at natural sentence boundaries.
    """
    full = " ".join(e["text"].replace("\n", " ").strip() for e in entries if e["text"].strip())
    full = re.sub(r"\s+", " ", full).strip()

    # Split on sentence-final punctuation followed by an opener-cased word.
    sentences = re.split(r"(?<=[.!?])\s+(?=[A-Z\"'(])", full)
    sentences = [s.strip() for s in sentences if s.strip()]
    if not sentences:
        sentences = [full] if full else []

    # Pack sentences into paragraphs of ~80-120 words / max 5 sentences.
    paragraphs: list[str] = []
    current: list[str] = []
    current_words = 0
    for s in sentences:
        n = len(s.split())
        current.append(s)
        current_words += n
        if current_words >= 80 or len(current) >= 5:
            paragraphs.append(" ".join(current))
            current = []
            current_words = 0
    if current:
        paragraphs.append(" ".join(current))

    header = (
        f"Title: {title}\n"
        f"Channel: {author}\n"
        f"Source: https://www.youtube.com/watch?v={video_id}\n"
        f"---\n"
    )
    return header + "\n" + "\n\n".join(paragraphs) + "\n"


def build_summary_md(title: str, author: str, video_id: str, entries: list[dict]) -> str:
    full_text = " ".join(e["text"].replace("\n", " ").strip() for e in entries if e["text"].strip())
    full_text = re.sub(r"\s+", " ", full_text).strip()

    sentences = re.split(r"(?<=[.!?])\s+(?=[A-Z\"'(])", full_text)
    sentences = [s.strip() for s in sentences if len(s.strip().split()) >= 4]
    if not sentences:
        sentences = [full_text] if full_text else []

    freq: dict[str, int] = {}
    for w in _words(full_text):
        if w not in _STOPWORDS:
            freq[w] = freq.get(w, 0) + 1

    def score(sentence: str) -> float:
        ws = [w for w in _words(sentence) if w not in _STOPWORDS]
        if not ws:
            return 0.0
        return sum(freq.get(w, 0) for w in ws) / math.sqrt(len(ws))

    n_summary = max(3, min(12, len(sentences) // 6))
    ranked = sorted(range(len(sentences)), key=lambda i: -score(sentences[i]))
    top_idx = sorted(ranked[:n_summary])
    summary_sents = [sentences[i] for i in top_idx]

    top_terms = [w for w, _ in sorted(freq.items(), key=lambda kv: -kv[1])[:10]]
    word_total = len([w for w in full_text.split() if w])
    read_min = max(1, round(word_total / 180))

    parts = [
        f"# Summary: {title}",
        "",
        f"**Channel:** {author}  ",
        f"**Length:** ~{word_total:,} words, ~{read_min} min read  ",
        f"**Source:** https://www.youtube.com/watch?v={video_id}",
        "",
        "## Key Points",
        "",
    ]
    for s in summary_sents:
        parts.append(f"- {s}")
    parts.append("")
    parts.append("## Top Terms")
    parts.append("")
    parts.append(", ".join(f"`{w}`" for w in top_terms))
    parts.append("")
    parts.append("## TL;DR")
    parts.append("")
    parts.append(summary_sents[0] if summary_sents else (full_text[:300] or "No content."))
    return "\n".join(parts)


# -----------------------------------------------------------------------------
# Routes
# -----------------------------------------------------------------------------

@app.get("/")
async def index():
    return FileResponse(INDEX_PATH, media_type="text/html")


@app.post("/api/convert", response_model=ConvertResponse)
async def convert(payload: ConvertRequest):
    video_id = extract_video_id(payload.url)
    if not video_id:
        raise HTTPException(
            status_code=400,
            detail="Couldn't find a YouTube video ID in that URL. Try a standard youtube.com/watch?v=... or youtu.be/... link.",
        )

    try:
        api = YouTubeTranscriptApi()
        fetched = list(api.fetch(video_id))
    except (TranscriptsDisabled, NoTranscriptFound):
        raise HTTPException(status_code=404, detail="This video has no transcript available.")
    except VideoUnavailable:
        raise HTTPException(status_code=404, detail="This video is unavailable.")
    except Exception as e:
        raise HTTPException(status_code=502, detail=f"Couldn't fetch transcript: {e}")

    entries = [
        {"text": (e.text or "").replace("\n", " ").strip(), "start": float(e.start)}
        for e in fetched
        if (e.text or "").strip()
    ]
    if not entries:
        raise HTTPException(status_code=404, detail="This video's transcript came back empty.")

    title, author = fetch_metadata(video_id)

    transcript_md = build_transcript_md(title, author, video_id, entries)
    summary_md = build_summary_md(title, author, video_id, entries)
    ai_text = build_ai_text(title, author, video_id, entries)

    full_text = " ".join(e["text"] for e in entries)
    word_count = len([w for w in full_text.split() if w])

    return ConvertResponse(
        title=title,
        author=author,
        video_id=video_id,
        duration_sec=entries[-1]["start"] if entries else 0.0,
        word_count=word_count,
        entry_count=len(entries),
        transcript_md=transcript_md,
        summary_md=summary_md,
        ai_text=ai_text,
    )


@app.get("/api/health")
async def health():
    return {"ok": True}

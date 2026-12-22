#!/usr/bin/env python3
"""Normalize the pinned Arabic sources into one compact, offline-ready JSONL format."""
from __future__ import annotations
import gzip, json, re
from pathlib import Path

ROOT = Path("build/hadith-source-audit")
SRC = ROOT / "source-payload"
OUT = ROOT / "normalized"
SAMT_BOOKS = ["bukhari", "muslim", "abudawud", "tirmidhi", "nasai", "ibnmajah", "malik", "ahmad", "darimi", "adabmufrad"]
JAGUAR_BOOKS = {
    "riyadussalihin": "riyadussalihin.json", "shamail": "shamail.json",
    "bulugh": "bulugh.json", "mishkat": "mishkat.json",
    "nawawi40": "nawawi40.json", "qudsi40": "qudsi40.json",
    "shahwaliullah40": "shahwaliullah40.json",
}
ARABIC_MARKS = re.compile(r"[\u064B-\u065F\u0670\u0640]")
WHITESPACE = re.compile(r"\s+")

def search_normalize(value: str) -> str:
    value = ARABIC_MARKS.sub("", value)
    value = value.translate(str.maketrans({"أ":"ا", "إ":"ا", "آ":"ا", "ٱ":"ا", "ى":"ي", "ة":"ه"}))
    return WHITESPACE.sub(" ", value).strip()

def emit(book_id: str, records: list[dict], meta: dict) -> dict:
    OUT.mkdir(parents=True, exist_ok=True)
    target = OUT / f"{book_id}.jsonl.gz"
    ids, missing, count = set(), [], 0
    with gzip.open(target, "wt", encoding="utf-8", newline="\n", compresslevel=9) as f:
        for r in records:
            rid = str(r.get("id") or "").strip()
            text = str(r.get("text") or "").strip()
            if not rid:
                raise ValueError(f"{book_id}: record has no stable id")
            if rid in ids:
                raise ValueError(f"{book_id}: duplicate stable id {rid}")
            ids.add(rid)
            if not text:
                missing.append(rid)
            obj = {
                "id": rid, "number": str(r.get("number") or "").strip(),
                "book_title": r.get("book_title"), "chapter_title": r.get("chapter_title"),
                "text": text, "search_text": str(r.get("search_text") or search_normalize(text)),
                "isnad": r.get("isnad"), "matn": r.get("matn"),
                "source_reference": r.get("source_reference"),
                "source": r["source"], "edition": r.get("edition"),
            }
            f.write(json.dumps(obj, ensure_ascii=False, separators=(",", ":")) + "\n")
            count += 1
    return {"records": count, "missing_text": len(missing), "missing_ids": missing,
            "compressed_bytes": target.stat().st_size, "path": target.name, **meta}

def from_samt(book: str) -> tuple[list[dict], dict]:
    path = SRC / "samt" / f"{book}.jsonl.gz"
    records = []
    with gzip.open(path, "rt", encoding="utf-8") as f:
        for line in f:
            raw = json.loads(line)
            records.append({
                "id": raw.get("id"), "number": raw.get("number"),
                "book_title": (raw.get("kitab") or {}).get("title"),
                "chapter_title": (raw.get("bab") or {}).get("title"),
                "text": raw.get("text"), "search_text": raw.get("text_plain"),
                "isnad": raw.get("isnad"), "matn": raw.get("matn"),
                "source_reference": raw.get("id"), "source": "samt-qa",
                "edition": (raw.get("edition") or {}).get("name"),
            })
    return records, {"source_file": f"samt/{book}.jsonl.gz", "vowelled": False}

def from_jaguar(book: str, filename: str) -> tuple[list[dict], dict]:
    data = json.loads((SRC / "jaguar" / filename).read_text(encoding="utf-8"))
    records = []
    for group in data.get("books") or []:
        group_no, group_title = group.get("book_number"), group.get("name_ar")
        chapters = {str(c.get("chapter_number")): c.get("name_ar") for c in group.get("chapters") or []}
        for h in group.get("hadiths") or []:
            n = str(h.get("hadith_number") or "").strip()
            chapter_no = h.get("chapter_number")
            records.append({
                "id": f"{book}:{group_no if group_no is not None else '0'}:{n}",
                "number": n, "book_title": group_title,
                "chapter_title": chapters.get(str(chapter_no)) if chapter_no is not None else None,
                "text": h.get("text_ar"), "search_text": search_normalize(h.get("text_ar") or ""),
                "isnad": h.get("isnad_ar"), "matn": h.get("matn_ar"),
                "source_reference": h.get("reference"), "source": "Jaguar16", "edition": None,
            })
    for h in data.get("hadiths") or []:
        n = str(h.get("hadith_number") or "").strip()
        records.append({
            "id": f"{book}:{n}", "number": n, "book_title": None, "chapter_title": None,
            "text": h.get("text_ar"), "search_text": search_normalize(h.get("text_ar") or ""),
            "isnad": h.get("isnad_ar"), "matn": h.get("matn_ar"),
            "source_reference": h.get("reference"), "source": "Jaguar16", "edition": None,
        })
    return records, {"source_file": f"jaguar/{filename}", "vowelled": "source-provided/mixed"}

def main() -> None:
    manifest = {
        "format_version": 1,
        "language": "ar",
        "attribution": [
            {"source": "samt-qa/open-hadith-data", "url": "https://github.com/samt-qa/open-hadith-data", "license": "CC BY 4.0 for structured data/corrections; classical Arabic hadith texts are public domain"},
            {"source": "Jaguar16/open-hadith-data", "url": "https://github.com/Jaguar16/open-hadith-data", "license": "CC0 for structured data and Arabic hadith texts; English translations are excluded"},
        ],
        "collections": {},
        "total_records": 0,
    }
    for book in SAMT_BOOKS:
        rows, meta = from_samt(book)
        manifest["collections"][book] = emit(book, rows, meta)
    for book, filename in JAGUAR_BOOKS.items():
        rows, meta = from_jaguar(book, filename)
        manifest["collections"][book] = emit(book, rows, meta)
    values = list(manifest["collections"].values())
    manifest["total_records"] = sum(v["records"] for v in values)
    manifest["complete_text_records"] = sum(v["records"] - v["missing_text"] for v in values)
    manifest["missing_text_records"] = sum(v["missing_text"] for v in values)
    manifest["quality_status"] = "incomplete_missing_text" if manifest["missing_text_records"] else "complete"
    (OUT / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps({
        "total_records": manifest["total_records"],
        "complete_text_records": manifest["complete_text_records"],
        "missing_text_records": manifest["missing_text_records"],
        "books": {k: v["records"] for k, v in manifest["collections"].items()},
    }, ensure_ascii=False, indent=2))

if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Prepare all 17 standard offline collections and available expanded Arabic editions."""
from __future__ import annotations

import csv
import json
import pathlib
import time
import urllib.error
import urllib.request
import zipfile

TAG = "v1.1.0"
URL = f"https://github.com/Jaguar16/open-hadith-data/releases/download/{TAG}/collections-json.zip"
COLLECTIONS = {
    "bukhari": ("صحيح البخاري", "الإمام محمد بن إسماعيل البخاري"),
    "muslim": ("صحيح مسلم", "الإمام مسلم بن الحجاج"),
    "abudawud": ("سنن أبي داود", "الإمام أبو داود السجستاني"),
    "tirmidhi": ("جامع الترمذي", "الإمام محمد بن عيسى الترمذي"),
    "nasai": ("سنن النسائي", "الإمام أحمد بن شعيب النسائي"),
    "ibnmajah": ("سنن ابن ماجه", "الإمام محمد بن يزيد ابن ماجه"),
    "malik": ("موطأ الإمام مالك", "الإمام مالك بن أنس"),
    "ahmad": ("مسند الإمام أحمد", "الإمام أحمد بن حنبل"),
    "darimi": ("سنن الدارمي", "الإمام عبد الله الدارمي"),
    "adab": ("الأدب المفرد", "الإمام محمد بن إسماعيل البخاري"),
    "riyadussalihin": ("رياض الصالحين", "الإمام يحيى بن شرف النووي"),
    "shamail": ("الشمائل المحمدية", "الإمام محمد بن عيسى الترمذي"),
    "bulugh": ("بلوغ المرام", "الإمام أحمد بن علي ابن حجر العسقلاني"),
    "mishkat": ("مشكاة المصابيح", "الإمام محمد بن عبد الله الخطيب التبريزي"),
    "nawawi40": ("الأربعون النووية", "الإمام يحيى بن شرف النووي"),
    "qudsi40": ("الأربعون القدسية", "أحاديث قدسية مختارة"),
    "shahwaliullah40": ("أربعون شاه ولي الله", "الإمام شاه ولي الله الدهلوي"),
}

# The checked-in expanded, fully vocalized CSV source currently covers these nine books.
EXPANDED_CSV = {
    "bukhari": "data/raw/bukhari/sahih_al-bukhari_ahadith_mushakkala_mufassala.utf8.csv",
    "muslim": "data/raw/muslim/sahih_muslim_ahadith_mushakkala_mufassala.utf8.csv",
    "abudawud": "data/raw/abu_dawud/sunan_abu-dawud_ahadith_mushakkala_mufassala.utf8.csv",
    "tirmidhi": "data/raw/tirmidhi/sunan_al-tirmidhi_ahadith_mushakkala_mufassala.utf8.csv",
    "nasai": "data/raw/nasai/sunan_al-nasai_ahadith_mushakkala_mufassala.utf8.csv",
    "ibnmajah": "data/raw/ibn_majah/sunan_ibn-maja_ahadith_mushakkala_mufassala.utf8.csv",
    "malik": "data/raw/muwatta_malik/maliks_muwataa_ahadith_mushakkala_mufassala.utf8.csv",
    "ahmad": "data/raw/musnad_ahmad/musnad_ahmad_ibn-hanbal_ahadith_mushakkala.utf8.csv",
    "darimi": "data/raw/darimi/sunan_al-darimi_ahadith_mushakkala_mufassala.utf8.csv",
}

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "data" / "hadith_v1"
OUT.mkdir(parents=True, exist_ok=True)
archive = ROOT / "build" / "collections-json.zip"
archive.parent.mkdir(parents=True, exist_ok=True)
def download_with_retry(url: str, destination, *, timeout: int = 180) -> None:
    """Download a source file with bounded retries for transient upstream failures."""
    request = urllib.request.Request(
        url,
        headers={
            "User-Agent": "Hadithi-data-builder",
            "Accept": "*/*",
            "Connection": "close",
        },
    )
    last_error = None
    for attempt in range(1, 7):
        try:
            with urllib.request.urlopen(request, timeout=timeout) as response:
                with destination.open("wb") as target:
                    while chunk := response.read(1024 * 1024):
                        target.write(chunk)
            if destination.stat().st_size == 0:
                raise RuntimeError(f"Downloaded an empty file from {url}")
            return
        except (urllib.error.HTTPError, urllib.error.URLError, TimeoutError, ConnectionError, OSError) as error:
            last_error = error
            # Retry rate limits, server errors, and transient network failures.
            status = getattr(error, "code", None)
            if status is not None and status < 500 and status != 429:
                raise
            if attempt == 6:
                break
            delay = min(60, 5 * (2 ** (attempt - 1)))
            print(
                f"Temporary download failure (attempt {attempt}/6): {error}. "
                f"Retrying in {delay}s...",
                flush=True,
            )
            time.sleep(delay)
    raise RuntimeError(f"Could not download {url} after 6 attempts: {last_error}") from last_error


download_with_retry(URL, archive, timeout=240)

with zipfile.ZipFile(archive) as zf:
    names = zf.namelist()
    for collection_id in COLLECTIONS:
        candidates = [
            n for n in names
            if pathlib.PurePosixPath(n).name.lower() == f"{collection_id}.json"
        ]
        if not candidates:
            raise RuntimeError(f"Missing standard JSON for {collection_id}; inspected {len(names)} archive entries")
        raw = zf.read(candidates[0])
        data = json.loads(raw)
        if data.get("collection", {}).get("id") != collection_id:
            raise RuntimeError(f"Collection id mismatch for {collection_id}")
        count = 0
        if isinstance(data.get("books"), list):
            for book in data["books"]:
                for hadith in book.get("hadiths", []):
                    if not hadith.get("text_ar"):
                        raise RuntimeError(f"Arabic text missing in standard {collection_id}")
                    count += 1
        elif isinstance(data.get("hadiths"), list):
            count = len(data["hadiths"])
            if not all(h.get("text_ar") for h in data["hadiths"]):
                raise RuntimeError(f"Arabic text missing in standard {collection_id}")
        else:
            raise RuntimeError(f"Unexpected standard JSON schema for {collection_id}")
        if count == 0:
            raise RuntimeError(f"Empty standard collection: {collection_id}")
        destination = OUT / f"{collection_id}.json"
        destination.write_bytes(raw)
        print(f"STANDARD | {collection_id} | {count} records | {len(raw)} bytes")

for collection_id, relative_path in EXPANDED_CSV.items():
    source = ROOT / relative_path
    if not source.is_file():
        raise RuntimeError(f"Missing expanded CSV source: {relative_path}")
    hadiths = []
    with source.open("r", encoding="utf-8-sig", newline="") as stream:
        for row in csv.reader(stream):
            if not row:
                continue
            if len(row) < 2 or not row[0].strip() or not row[1].strip():
                raise RuntimeError(f"Malformed expanded CSV row in {relative_path}")
            item = {"hadith_number": row[0].strip(), "text_ar": row[1].strip()}
            if len(row) > 2 and row[2].strip():
                item["explanation_ar"] = row[2].strip()
            hadiths.append(item)
    if not hadiths:
        raise RuntimeError(f"Empty expanded CSV: {relative_path}")
    expanded = {
        "collection": {"id": collection_id},
        "hadiths": hadiths,
    }
    destination = OUT / f"{collection_id}_expanded.json"
    encoded = json.dumps(expanded, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    destination.write_bytes(encoded)
    print(f"EXPANDED | {collection_id} | {len(hadiths)} records | {len(encoded)} bytes")

license_url = f"https://raw.githubusercontent.com/Jaguar16/open-hadith-data/{TAG}/DATA_LICENSE.md"
download_with_retry(license_url, OUT / "DATA_LICENSE.md", timeout=60)
print(f"Prepared {len(COLLECTIONS)} bundled standard collections and {len(EXPANDED_CSV)} optional expanded collections.")

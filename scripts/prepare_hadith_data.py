#!/usr/bin/env python3
"""Fetch pinned Jaguar16 data and publish only the 17 Hadithi collections."""
from __future__ import annotations
import json
import pathlib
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
    "ahmad": ("مسند أحمد", "الإمام أحمد بن حنبل"),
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
ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "data" / "hadith_v1"
OUT.mkdir(parents=True, exist_ok=True)
archive = ROOT / "build" / "collections-json.zip"
archive.parent.mkdir(parents=True, exist_ok=True)
request = urllib.request.Request(URL, headers={"User-Agent": "Hadithi-data-builder"})
with urllib.request.urlopen(request, timeout=180) as response, archive.open("wb") as target:
    while chunk := response.read(1024 * 1024):
        target.write(chunk)

with zipfile.ZipFile(archive) as zf:
    names = zf.namelist()
    for collection_id in COLLECTIONS:
        candidates = [
            n for n in names
            if pathlib.PurePosixPath(n).name.lower() == f"{collection_id}.json"
            and "collection" in n.lower()
        ]
        if not candidates:
            raise RuntimeError(f"Missing source JSON for {collection_id}; archive entries inspected: {len(names)}")
        raw = zf.read(candidates[0])
        data = json.loads(raw)
        collection = data.get("collection", {})
        if collection.get("id") != collection_id:
            raise RuntimeError(f"Collection id mismatch for {collection_id}")
        count = 0
        if isinstance(data.get("books"), list):
            for book in data["books"]:
                for hadith in book.get("hadiths", []):
                    if not hadith.get("text_ar"):
                        raise RuntimeError(f"Arabic text missing in {collection_id}")
                    count += 1
        elif isinstance(data.get("hadiths"), list):
            count = len(data["hadiths"])
            if any(not h.get("text_ar") for h in data["hadiths"]):
                raise RuntimeError(f"Arabic text missing in {collection_id}")
        else:
            raise RuntimeError(f"Unexpected JSON schema for {collection_id}")
        if count == 0:
            raise RuntimeError(f"Empty collection: {collection_id}")
        destination = OUT / f"{collection_id}.json"
        destination.write_bytes(raw)
        print(f"{collection_id}: {count} records -> {destination.relative_to(ROOT)}")

license_url = "https://raw.githubusercontent.com/Jaguar16/open-hadith-data/v1.1.0/DATA_LICENSE.md"
with urllib.request.urlopen(license_url, timeout=60) as response:
    (OUT / "DATA_LICENSE.md").write_bytes(response.read())
print(f"Prepared {len(COLLECTIONS)} collections from Jaguar16/{TAG}; Arabic-only app display.")

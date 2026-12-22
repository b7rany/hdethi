#!/usr/bin/env python3
"""Fetch pinned Arabic hadith datasets and audit their contents before app integration.

No downloaded source data is committed by this script. It verifies release checksums,
inspects the archive manifests and JSON shapes, then writes a compact audit report.
"""
from __future__ import annotations

import hashlib
import json
import os
import sys
import urllib.request
import zipfile
from pathlib import Path
from typing import Any

ROOT = Path("build/hadith-source-audit")
CACHE = ROOT / "downloads"
REPORT = ROOT / "source-audit.json"

SOURCES = {
    "samt": {
        "url": "https://github.com/samt-qa/open-hadith-data/releases/download/v0.1.0/open-hadith-data-0.1.0.zip",
        "sha256": "7d3a5f32f9a509affbb6921b8bbeaf589261e844a1e9db2a2779ea7797f20d7d",
        "license": "CC BY 4.0 for dataset structure/corrections; classical hadith text public domain",
    },
    "jaguar": {
        "url": "https://github.com/Jaguar16/open-hadith-data/releases/download/v1.1.0/collections-json.zip",
        "sha256": "13ffb061ea3afbfb009c015d76daf4a5c131fa966574f77ab8c2841a019972d2",
        "license": "CC0 for structured data and Arabic texts; English translations excluded",
    },
}

def download(name: str, spec: dict[str, str]) -> Path:
    CACHE.mkdir(parents=True, exist_ok=True)
    target = CACHE / f"{name}.zip"
    if not target.exists() or sha256(target) != spec["sha256"]:
        request = urllib.request.Request(spec["url"], headers={"User-Agent": "Hadithi-Source-Audit/1.0"})
        digest = hashlib.sha256()
        size = 0
        tmp = target.with_suffix(".zip.part")
        with urllib.request.urlopen(request, timeout=120) as response, tmp.open("wb") as out:
            while True:
                chunk = response.read(1024 * 1024)
                if not chunk:
                    break
                out.write(chunk)
                digest.update(chunk)
                size += len(chunk)
                print(f"{name}: downloaded {size:,} bytes", flush=True)
        actual = digest.hexdigest()
        if actual != spec["sha256"]:
            tmp.unlink(missing_ok=True)
            raise RuntimeError(f"{name} SHA-256 mismatch: expected {spec['sha256']}, got {actual}")
        tmp.replace(target)
    return target

def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()

def json_shape(value: Any) -> dict[str, Any]:
    if isinstance(value, list):
        first = value[0] if value else None
        return {"root": "array", "records": len(value), "first_keys": sorted(first) if isinstance(first, dict) else []}
    if isinstance(value, dict):
        for key in ("hadiths", "data", "items", "books"):
            child = value.get(key)
            if isinstance(child, list):
                first = child[0] if child else None
                return {"root": "object", "root_keys": sorted(value), "array_key": key,
                        "records": len(child), "first_keys": sorted(first) if isinstance(first, dict) else []}
        return {"root": "object", "root_keys": sorted(value)}
    return {"root": type(value).__name__}

def inspect_samt(path: Path) -> dict[str, Any]:
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        manifest_name = next((n for n in names if n.endswith("manifest.json")), None)
        if not manifest_name:
            raise RuntimeError("samt release archive has no manifest.json")
        manifest = json.loads(z.read(manifest_name))
        return {
            "archive_entries": len(names),
            "manifest_path": manifest_name,
            "manifest": manifest,
            "jsonl_files": [n for n in names if n.endswith(".jsonl.gz")],
            "sqlite_files": [n for n in names if n.endswith(".sqlite")],
        }

def inspect_jaguar(path: Path) -> dict[str, Any]:
    entries = []
    with zipfile.ZipFile(path) as z:
        for info in z.infolist():
            if not info.filename.lower().endswith(".json") or info.is_dir():
                continue
            item: dict[str, Any] = {"path": info.filename, "compressed_bytes": info.compress_size,
                                    "uncompressed_bytes": info.file_size}
            try:
                with z.open(info) as f:
                    head = f.read(2 * 1024 * 1024)
                parsed = json.loads(z.read(info).decode("utf-8"))
                item.update(json_shape(parsed))
            except Exception as exc:
                item["inspection_error"] = str(exc)
            entries.append(item)
    return {"archive_entries": len(z.namelist()), "json_files": entries}

def main() -> None:
    ROOT.mkdir(parents=True, exist_ok=True)
    result: dict[str, Any] = {
        "purpose": "Pinned source acquisition and inventory only; not yet imported into the app.",
        "selected_app_collections": [
            "bukhari", "muslim", "abudawud", "tirmidhi", "nasai", "ibnmajah",
            "malik", "ahmad", "darimi", "riyad_as_salihin", "shamail",
            "bulugh_al_maram", "adab_al_mufrad", "mishkat_al_masabih",
            "nawawi40", "hadith_qudsi40", "shah_waliullah40",
        ],
        "sources": {},
    }
    for name, spec in SOURCES.items():
        archive = download(name, spec)
        source: dict[str, Any] = {
            "url": spec["url"], "sha256": sha256(archive), "bytes": archive.stat().st_size,
            "license_note": spec["license"],
        }
        source["inventory"] = inspect_samt(archive) if name == "samt" else inspect_jaguar(archive)
        result["sources"][name] = source
    REPORT.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Audit report written: {REPORT}")
    print(f"Selected books: {len(result['selected_app_collections'])}")

if __name__ == "__main__":
    main()

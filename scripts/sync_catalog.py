#!/usr/bin/env python3
"""Sync catalog.json from https://chukysoca.com/phan-mem/ while preserving installer metadata and overrides."""

from __future__ import annotations

import argparse
import html
import json
import re
import sys
import urllib.request
from html.parser import HTMLParser
from pathlib import Path
from typing import Any

DEFAULT_SOURCE_URL = "https://chukysoca.com/phan-mem/"
USER_AGENT = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) TTCA-Catalog-Sync/1.0"
METADATA_KEYS = ("installer", "silent_args", "timeout_seconds", "detect_name")


def normalize_text(value: str) -> str:
    text = html.unescape(value)
    text = " ".join(text.split())
    text = re.sub(r"\(\s+", "(", text)
    text = re.sub(r"\s+\)", ")", text)
    return text.strip()


def make_key(category: str, name: str) -> str:
    return f"{normalize_text(category).upper()} :: {normalize_text(name).upper()}"


class ChukysocaParser(HTMLParser):
    """Parse <div class="download-group"> blocks on https://chukysoca.com/phan-mem/."""

    def __init__(self) -> None:
        super().__init__()
        self.categories: list[dict[str, Any]] = []

        self._depth = 0
        self._group_depth: int | None = None
        self._heading_depth: int | None = None
        self._in_heading_span = False
        self._heading_buf: list[str] = []

        self._name_depth: int | None = None
        self._in_title_link = False
        self._current_href = ""
        self._link_buf: list[str] = []

        self._current_category: dict[str, Any] | None = None

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        self._depth += 1
        attr_map = dict(attrs)
        classes = set((attr_map.get("class") or "").split())

        if tag == "div":
            if "download-group" in classes:
                self._group_depth = self._depth
                self._current_category = {"category": "", "items": []}
            elif self._group_depth is not None and "download-heading" in classes:
                self._heading_depth = self._depth
                self._heading_buf = []
            elif self._group_depth is not None and "download-name" in classes:
                self._name_depth = self._depth

        elif tag == "span" and self._heading_depth is not None:
            if "toggle" not in classes and not self._heading_buf:
                self._in_heading_span = True

        elif tag == "a" and self._name_depth is not None:
            href = (attr_map.get("href") or "").strip()
            if href:
                self._in_title_link = True
                self._current_href = href
                self._link_buf = []

    def handle_data(self, data: str) -> None:
        if self._in_heading_span:
            self._heading_buf.append(data)
        elif self._in_title_link:
            self._link_buf.append(data)

    def handle_endtag(self, tag: str) -> None:
        if tag == "span" and self._in_heading_span:
            self._in_heading_span = False
            if self._current_category is not None:
                self._current_category["category"] = normalize_text("".join(self._heading_buf))

        elif tag == "a" and self._in_title_link:
            self._in_title_link = False
            name = normalize_text("".join(self._link_buf))
            if self._current_category is not None and name and self._current_href:
                self._current_category["items"].append(
                    {
                        "name": name,
                        "url": self._current_href,
                    }
                )
            self._current_href = ""
            self._link_buf = []

        elif tag == "div":
            if self._heading_depth == self._depth:
                self._heading_depth = None
            elif self._name_depth == self._depth:
                self._name_depth = None
            elif self._group_depth == self._depth:
                self._group_depth = None
                if (
                    self._current_category
                    and self._current_category["category"]
                    and self._current_category["items"]
                ):
                    self.categories.append(self._current_category)
                self._current_category = None

        self._depth -= 1


def fetch_html(url: str, timeout: int) -> str:
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        charset = resp.headers.get_content_charset() or "utf-8"
        return resp.read().decode(charset, errors="replace")


def load_overrides(path: Path) -> dict[str, dict[str, Any]]:
    if not path.is_file():
        return {}
    raw = json.loads(path.read_text(encoding="utf-8"))
    overrides = raw.get("overrides", {})
    normalized: dict[str, dict[str, Any]] = {}
    for k, v in overrides.items():
        if "::" in k and isinstance(v, dict):
            cat, name = k.split("::", 1)
            normalized[make_key(cat, name)] = v
    return normalized


def merge_catalog(
    existing: list[dict[str, Any]],
    scraped: list[dict[str, Any]],
    overrides: dict[str, dict[str, Any]],
) -> tuple[list[dict[str, Any]], dict[str, list[str]]]:
    existing_by_key: dict[str, dict[str, Any]] = {}
    existing_by_url: dict[str, dict[str, Any]] = {}
    existing_cat_case: dict[str, str] = {}

    for cat in existing:
        cat_name = normalize_text(cat.get("category", ""))
        existing_cat_case[cat_name.upper()] = cat_name
        for item in cat.get("items", []):
            key = make_key(cat_name, item.get("name", ""))
            existing_by_key[key] = item
            if isinstance(item.get("url"), str):
                existing_by_url[item["url"]] = item

    report: dict[str, list[str]] = {"added": [], "updated": [], "removed": [], "overridden": []}
    seen_existing_keys: set[str] = set()
    merged: list[dict[str, Any]] = []

    for s_cat in scraped:
        raw_cat_name = normalize_text(s_cat["category"])
        # Preserve existing uppercase styling if category already exists in catalog.json
        cat_name = existing_cat_case.get(raw_cat_name.upper(), raw_cat_name.upper())
        merged_items: list[dict[str, Any]] = []

        for s_item in s_cat["items"]:
            name = normalize_text(s_item["name"])
            url = s_item["url"].strip()
            key = make_key(cat_name, name)
            override = overrides.get(key, {})

            if override.get("exclude"):
                continue

            old = existing_by_key.get(key) or existing_by_url.get(url)
            if old is not None:
                seen_existing_keys.add(key)
                # Preserve existing display name casing if identical ignoring case
                if normalize_text(old.get("name", "")).lower() == name.lower():
                    name = normalize_text(old["name"])

            new_item: dict[str, Any] = {"name": name, "url": url}

            # Preserve existing installer metadata
            if old is not None:
                for meta_key in METADATA_KEYS:
                    if meta_key in old:
                        new_item[meta_key] = old[meta_key]

            # Apply explicit overrides (e.g. pinned official vendor URL)
            if override:
                if "url" in override:
                    new_item["url"] = override["url"]
                    report["overridden"].append(f"{cat_name} -> {name} ({override['url']})")
                for meta_key in METADATA_KEYS:
                    if meta_key in override:
                        new_item[meta_key] = override[meta_key]

            if old is None:
                report["added"].append(f"{cat_name} -> {name}: {new_item['url']}")
            elif old.get("url") != new_item["url"]:
                report["updated"].append(
                    f"{cat_name} -> {name}: {old.get('url')} -> {new_item['url']}"
                )

            merged_items.append(new_item)

        if merged_items:
            merged.append({"category": cat_name, "items": merged_items})

    for cat in existing:
        cat_name = normalize_text(cat.get("category", ""))
        for item in cat.get("items", []):
            key = make_key(cat_name, item.get("name", ""))
            if key not in seen_existing_keys:
                report["removed"].append(f"{cat_name} -> {item.get('name')}: {item.get('url')}")

    return merged, report


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Sync catalog.json from chukysoca.com/phan-mem/."
    )
    parser.add_argument(
        "--source-url",
        default=DEFAULT_SOURCE_URL,
        help=f"Source download page URL (default: {DEFAULT_SOURCE_URL})",
    )
    parser.add_argument(
        "--catalog",
        default="catalog.json",
        help="Path to catalog.json (default: catalog.json)",
    )
    parser.add_argument(
        "--overrides",
        default="scripts/sync_overrides.json",
        help="Path to overrides JSON (default: scripts/sync_overrides.json)",
    )
    parser.add_argument(
        "--write",
        action="store_true",
        help="Write merged result back to catalog.json (otherwise dry-run).",
    )
    parser.add_argument("--timeout", type=int, default=20, help="HTTP timeout in seconds.")
    args = parser.parse_args()

    catalog_path = Path(args.catalog)
    existing: list[dict[str, Any]] = []
    if catalog_path.is_file():
        existing = json.loads(catalog_path.read_text(encoding="utf-8"))

    overrides = load_overrides(Path(args.overrides))

    print(f"Fetching {args.source_url} ...")
    page_html = fetch_html(args.source_url, args.timeout)

    html_parser = ChukysocaParser()
    html_parser.feed(page_html)
    scraped = html_parser.categories

    if not scraped:
        print(
            "ERROR: Could not parse any download categories from source page. "
            "Check if website HTML structure changed.",
            file=sys.stderr,
        )
        return 1

    merged, report = merge_catalog(existing, scraped, overrides)

    total_items = sum(len(c["items"]) for c in merged)
    print(f"Parsed {len(merged)} categories, {total_items} items.")
    for section, title in (
        ("added", "Added"),
        ("updated", "Updated URLs"),
        ("removed", "Removed"),
        ("overridden", "Pinned Overrides"),
    ):
        entries = report[section]
        if entries:
            print(f"\n{title} ({len(entries)}):")
            for line in entries:
                print(f"  - {line}")

    if not any(report[k] for k in ("added", "updated", "removed")):
        print("\nNo changes detected compared to current catalog.json.")

    if args.write:
        output = json.dumps(merged, ensure_ascii=False, indent=2) + "\n"
        catalog_path.write_text(output, encoding="utf-8")
        print(f"\nWrote updated catalog to {catalog_path}.")
    else:
        print("\nDry-run mode (pass --write to update catalog.json).")

    return 0


if __name__ == "__main__":
    sys.exit(main())

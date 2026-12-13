#!/usr/bin/env python3
"""Validate catalog.json schema, consistency, and optionally verify live download URLs."""

from __future__ import annotations

import argparse
import concurrent.futures
import json
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Any

ALLOWED_ITEM_KEYS = {
    "name",
    "url",
    "installer",
    "silent_args",
    "timeout_seconds",
    "detect_name",
}

USER_AGENT = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) TTCA-Catalog-Validator/1.0"


def validate_schema(data: Any) -> tuple[list[str], list[str]]:
    errors: list[str] = []
    warnings: list[str] = []

    if not isinstance(data, list) or not data:
        return ["Root JSON must be a non-empty array of category objects."], warnings

    seen_categories: set[str] = set()
    url_to_items: dict[str, list[str]] = {}

    for c_idx, cat in enumerate(data):
        prefix = f"Category[{c_idx}]"
        if not isinstance(cat, dict):
            errors.append(f"{prefix}: must be an object.")
            continue

        cat_name = cat.get("category")
        if not isinstance(cat_name, str) or not cat_name.strip():
            errors.append(f"{prefix}: 'category' must be a non-empty string.")
            cat_label = prefix
        else:
            cat_label = f"Category '{cat_name}'"
            norm_cat = " ".join(cat_name.split()).lower()
            if norm_cat in seen_categories:
                errors.append(f"{cat_label}: duplicate category name.")
            seen_categories.add(norm_cat)

        items = cat.get("items")
        if not isinstance(items, list) or not items:
            errors.append(f"{cat_label}: 'items' must be a non-empty array.")
            continue

        seen_names_in_cat: set[str] = set()
        for i_idx, item in enumerate(items):
            iprefix = f"{cat_label} -> Item[{i_idx}]"
            if not isinstance(item, dict):
                errors.append(f"{iprefix}: must be an object.")
                continue

            unknown_keys = set(item.keys()) - ALLOWED_ITEM_KEYS
            if unknown_keys:
                warnings.append(
                    f"{iprefix}: unknown keys {sorted(unknown_keys)} (check TTCA.exe compatibility)."
                )

            name = item.get("name")
            if not isinstance(name, str) or not name.strip():
                errors.append(f"{iprefix}: 'name' must be a non-empty string.")
                item_label = iprefix
            else:
                item_label = f"{cat_label} -> '{name}'"
                norm_name = " ".join(name.split()).lower()
                if norm_name in seen_names_in_cat:
                    errors.append(f"{item_label}: duplicate item name in category.")
                seen_names_in_cat.add(norm_name)

            url = item.get("url")
            if not isinstance(url, str) or not url.strip():
                errors.append(f"{item_label}: 'url' must be a non-empty string.")
            else:
                parsed = urllib.parse.urlparse(url)
                if parsed.scheme not in {"http", "https"} or not parsed.netloc:
                    errors.append(f"{item_label}: invalid URL '{url}'.")
                elif " " in url:
                    errors.append(f"{item_label}: URL contains unencoded space '{url}'.")
                else:
                    url_to_items.setdefault(url, []).append(item_label)

                    # Detect Java version mismatch between display name and URL (e.g. 8u251 -> 8u121)
                    if isinstance(name, str):
                        name_java = re.search(r"\b(\d+u\d+)\b", name, re.IGNORECASE)
                        url_java = re.search(r"\b(\d+u\d+)\b", url, re.IGNORECASE)
                        if (
                            name_java
                            and url_java
                            and name_java.group(1).lower() != url_java.group(1).lower()
                        ):
                            warnings.append(
                                f"{item_label}: version mismatch between name ({name_java.group(1)}) "
                                f"and URL ({url_java.group(1)}): {url}"
                            )

            if "installer" in item:
                inst = item["installer"]
                if not isinstance(inst, str) or not inst.strip():
                    errors.append(f"{item_label}: 'installer' must be a non-empty string.")

            if "silent_args" in item:
                sargs = item["silent_args"]
                if not isinstance(sargs, list) or not all(
                    isinstance(a, str) and a.strip() for a in sargs
                ):
                    errors.append(
                        f"{item_label}: 'silent_args' must be an array of non-empty strings."
                    )

            if "timeout_seconds" in item:
                timeout = item["timeout_seconds"]
                if (
                    isinstance(timeout, bool)
                    or not isinstance(timeout, int)
                    or not (10 <= timeout <= 7200)
                ):
                    errors.append(
                        f"{item_label}: 'timeout_seconds' must be an integer between 10 and 7200."
                    )

            if "detect_name" in item:
                dname = item["detect_name"]
                if not isinstance(dname, str) or not dname.strip():
                    errors.append(f"{item_label}: 'detect_name' must be a non-empty string.")

    for url, refs in url_to_items.items():
        if len(refs) > 1:
            warnings.append(f"Duplicate URL shared by {len(refs)} items ({', '.join(refs)}): {url}")

    return errors, warnings


def check_single_url(item_label: str, url: str, timeout: int, retries: int) -> tuple[str, str, bool, str]:
    headers = {"User-Agent": USER_AGENT}
    last_err = ""

    for attempt in range(retries + 1):
        for method in ("HEAD", "GET"):
            req_headers = dict(headers)
            if method == "GET":
                req_headers["Range"] = "bytes=0-0"
            req = urllib.request.Request(url, method=method, headers=req_headers)
            try:
                with urllib.request.urlopen(req, timeout=timeout) as resp:
                    status = resp.status
                    ctype = (resp.headers.get("Content-Type") or "").lower()
                    clen = resp.headers.get("Content-Length") or resp.headers.get("Content-Range") or "?"
                    if "text/html" in ctype:
                        return (
                            item_label,
                            url,
                            False,
                            f"HTTP {status} returned HTML (possible soft-404): Content-Type={ctype}",
                        )
                    return (item_label, url, True, f"HTTP {status} ({clen})")
            except urllib.error.HTTPError as e:
                if method == "HEAD" and e.code in (403, 405, 501):
                    continue
                last_err = f"HTTP {e.code} {e.reason}"
                break
            except Exception as e:
                last_err = str(e)
                break

        if attempt < retries:
            time.sleep(1.5 * (attempt + 1))

    return (item_label, url, False, last_err)


def check_links(data: list[dict[str, Any]], timeout: int, retries: int, workers: int) -> list[str]:
    tasks: list[tuple[str, str]] = []
    for cat in data:
        cat_name = cat.get("category", "?")
        for item in cat.get("items", []):
            if isinstance(item.get("url"), str):
                tasks.append((f"{cat_name} -> {item.get('name', '?')}", item["url"]))

    link_errors: list[str] = []
    print(f"Checking {len(tasks)} URLs with {workers} workers...")

    with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as executor:
        futures = [
            executor.submit(check_single_url, label, url, timeout, retries)
            for label, url in tasks
        ]
        for fut in concurrent.futures.as_completed(futures):
            label, url, ok, detail = fut.result()
            if ok:
                print(f"  [OK]   {label}: {detail}")
            else:
                msg = f"{label}: {detail} ({url})"
                print(f"  [FAIL] {msg}", file=sys.stderr)
                link_errors.append(msg)

    return link_errors


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate TCT_CKS catalog.json.")
    parser.add_argument(
        "catalog",
        nargs="?",
        default="catalog.json",
        help="Path to catalog.json (default: catalog.json)",
    )
    parser.add_argument(
        "--check-links",
        action="store_true",
        help="Verify that every URL is reachable and does not return HTML.",
    )
    parser.add_argument("--timeout", type=int, default=20, help="HTTP timeout in seconds.")
    parser.add_argument("--retries", type=int, default=2, help="HTTP retry count.")
    parser.add_argument("--workers", type=int, default=8, help="Concurrent HTTP workers.")
    args = parser.parse_args()

    catalog_path = Path(args.catalog)
    if not catalog_path.is_file():
        print(f"ERROR: File not found: {catalog_path}", file=sys.stderr)
        return 1

    try:
        data = json.loads(catalog_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as e:
        print(f"ERROR: Invalid JSON in {catalog_path}: {e}", file=sys.stderr)
        return 1

    errors, warnings = validate_schema(data)

    for w in warnings:
        print(f"[WARN]  {w}")
    for e in errors:
        print(f"[ERROR] {e}", file=sys.stderr)

    if errors:
        print(f"\nSchema validation FAILED with {len(errors)} error(s).", file=sys.stderr)
        return 1

    total_items = sum(len(cat["items"]) for cat in data)
    print(
        f"Schema validation PASSED: {len(data)} categories, {total_items} items, "
        f"{len(warnings)} warning(s)."
    )

    if args.check_links:
        link_errors = check_links(data, args.timeout, args.retries, args.workers)
        if link_errors:
            print(f"\nLink check FAILED: {len(link_errors)} broken URL(s).", file=sys.stderr)
            return 1
        print("Link check PASSED: all URLs reachable.")

    return 0


if __name__ == "__main__":
    sys.exit(main())
